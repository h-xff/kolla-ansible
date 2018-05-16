#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function test_ironic_logged {
    # Assumes init-runonce has been executed.
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate

    # Smoke test ironic API.
    local baremetal_driver_list
    baremetal_driver_list=$(openstack baremetal driver list)
    openstack baremetal node list
    openstack baremetal port list
    # Ironic Inspector API
    openstack baremetal introspection rule list

    openstack baremetal node power off tk0
    openstack baremetal node manage tk0
    openstack baremetal node provide tk0
    openstack baremetal node validate tk0

    # Dump packets at various points.
    net_id=$(openstack network show public1 -f value -c id)
    ns=qdhcp-$net_id
    (sudo ip netns exec $ns tcpdump -eni any -vvvv > /tmp/logs/ansible/tcpdump-ns) &
    pid1=$!
    (sudo tcpdump -eni br0 -vvvv > /tmp/logs/ansible/tcpdump-br0) &
    pid2=$!

    echo "TESTING: Server creation"
    attempt=1
    while ! openstack --debug server create --wait --image cirros --flavor test-rc --key-name mykey --network public1 kolla_bm_boot_test_$attempt; do
        echo "Failed creating server, attempt $attempt - retrying"
        attempt=$((attempt+1))
        if [[ $attempt -eq 10 ]]; then
            return 1
        fi
        sleep 10
    done
    openstack --debug server list
    # If the status is not ACTIVE, print info and exit 1
    if [[ $(openstack server show kolla_bm_boot_test_$attempt -f value -c status) != "ACTIVE" ]]; then
        echo "FAILED: Instance is not active"
        openstack --debug server show kolla_bm_boot_test_$attempt
        sudo kill $pid1
        sudo kill $pid2
        sudo ip netns exec $ns iptables -L -v -n > /tmp/logs/ansible/ns-iptables-filter
        sudo ip netns exec $ns iptables -L -v -n -t nat > /tmp/logs/ansible/ns-iptables-nat
        sudo ip netns exec $ns sysctl -a > /tmp/logs/ansible/ns-sysctl
        return 1
    fi
    echo "SUCCESS: Server creation"

    echo "TESTING: Server deletion"
    openstack server delete --wait kolla_bm_boot_test_$attempt
    echo "SUCCESS: Server deletion"
}

function test_ironic {
    echo "Testing Ironic"
    test_ironic_logged > /tmp/logs/ansible/test-ironic 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Ironic failed. See ansible/test-ironic for details"
    else
        echo "Successfully tested Ironic. See ansible/test-ironic for details"
    fi
    return $result
}

test_ironic

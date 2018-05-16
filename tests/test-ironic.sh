#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function test_ironic_logged {
    # Assumes init-runonce has been executed.

    . /etc/kolla/admin-openrc.sh

    # NOTE(mgoddard): Installing python-ironicclient to site-packages fails
    # due to pip 10 distutils issue with ipaddress package.
    virtualenv ~/ironic-venv
    ~/ironic-venv/bin/pip install -U pip
    ~/ironic-venv/bin/pip install python-openstackclient python-ironicclient
    ~/ironic-venv/bin/openstack baremetal node list
    ~/ironic-venv/bin/openstack baremetal port list
    ~/ironic-venv/bin/openstack baremetal node power off tk0
    ~/ironic-venv/bin/openstack baremetal node manage tk0
    ~/ironic-venv/bin/openstack baremetal node provide tk0
    ~/ironic-venv/bin/openstack baremetal node validate tk0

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
        return 1
    fi
    echo "SUCCESS: Server creation"
    openstack server delete --wait kolla_bm_boot_test_$attempt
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

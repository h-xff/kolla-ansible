#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function sanity_check_ironic {
    # Assumes init-runonce has been executed.
    . /etc/kolla/admin-openrc.sh
    ~/ironic-venv/bin/openstack baremetal node list
    ~/ironic-venv/bin/openstack baremetal port list
    ~/ironic-venv/bin/openstack baremetal node create \
        --name node-0 \
        --driver fake-hardware \
        --boot-interface fake \
        --deploy-interface fake \
        --management-interface fake \
        --network-interface noop \
        --power-interface fake \
        --property cpu_arch=x86_64 \
        --resource-class rc0
    node_uuid=$(~/ironic-venv/bin/openstack baremetal node show node-0 -f value -c uuid)
    ~/ironic-venv/bin/openstack baremetal port create \
        00:11:22:33:44:55 \
        --node $node_uuid
    ~/ironic-venv/bin/openstack baremetal node power off node-0
    ~/ironic-venv/bin/openstack baremetal node manage node-0
    ~/ironic-venv/bin/openstack baremetal node provide node-0
    ~/ironic-venv/bin/openstack baremetal node validate node-0

    openstack flavor create \
        baremetal \
        --vcpus 1 \
        --ram 1024 \
        --disk 10 \
        --property resources:CUSTOM_RC0=1 \
        --property resources:VCPU=0 \
        --property resources:MEMORY_MB=0 \
        --property resources:DISK_GB=0 \
        --public

    wait_for_nova_resources

    attempt=1
    while ! openstack --debug server create --wait --image $(openstack image list | awk '/cirros/ {print $2}') --network demo-net --flavor baremetal kolla_bm_boot_test_$attempt; do
        echo "Failed creating server, attempt $attempt - retrying"
        attempt=$((attempt+1))
        if [[ $attempt -eq 10 ]]; then
            return 1
        fi
        sleep 10
    done
    openstack --debug server list
    # If the status is not ACTIVE, print info and exit 1
    openstack --debug server show kolla_bm_boot_test_$attempt | awk '{buf=buf"\n"$0} $2=="status" && $4!="ACTIVE" {failed="yes"}; END {if (failed=="yes") {print buf; exit 1}}'
    openstack server delete kolla_bm_boot_test_$attempt --wait
}

function test_openstack_logged {
    . /etc/kolla/admin-openrc.sh

    openstack --debug compute service list
    openstack --debug network agent list

    echo "TESTING: Server creation"
    openstack server create --wait --image cirros --flavor m1.tiny --key-name mykey --network demo-net kolla_boot_test
    openstack --debug server list
    # If the status is not ACTIVE, print info and exit 1
    if [[ $(openstack server show kolla_boot_test -f value -c status) != "ACTIVE" ]]; then
        echo "FAILED: Instance is not active"
        openstack --debug server show kolla_boot_test
        return 1
    fi
    echo "SUCCESS: Server creation"

    if echo $ACTION | grep -q "ceph"; then
        echo "TESTING: Cinder volume attachment"
        openstack volume create --size 2 test_volume
        openstack server add volume kolla_boot_test test_volume --device /dev/vdb
        openstack server remove volume kolla_boot_test test_volume
        echo "SUCCESS: Cinder volume attachment"
    fi

    echo "TESTING: Server deletion"
    openstack server delete --wait kolla_boot_test
    echo "SUCCESS: Server deletion"

    if echo $ACTION | grep -q "zun"; then
        echo "TESTING: Zun"
        openstack appcontainer service list
        openstack appcontainer host list
        openstack subnet set --no-dhcp demo-subnet
        sudo docker pull alpine
        sudo docker save alpine | openstack image create alpine --public --container-format docker --disk-format raw
        openstack appcontainer run --name test alpine sleep 1000
        attempt=1
        while [[ $(openstack appcontainer show test -f value -c status) != "Running" ]]; do
            echo "Container not running yet"
            attempt=$((attempt+1))
            if [[ $attempt -eq 10 ]]; then
                echo "Container failed to start"
                openstack appcontainer show test
                return 1
            fi
            sleep 10
        done
        openstack appcontainer list
        openstack appcontainer delete --force --stop test
        echo "SUCCESS: Zun"
    fi
    if [[ $ACTION == ironic ]]; then
        sanity_check_ironic
    fi
}

function test_openstack {
    echo "Testing OpenStack"
    test_openstack_logged > /tmp/logs/ansible/test-openstack 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing OpenStack failed. See ansible/test-openstack for details"
    else
        echo "Successfully tested OpenStack. See ansible/test-openstack for details"
    fi
    return $result
}

test_openstack

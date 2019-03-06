#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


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
        attempt=1
        while [[ $(openstack volume show test_volume -f value -c status) != "in-use" ]]; do
            echo "Volume not attached yet"
            attempt=$((attempt+1))
            if [[ $attempt -eq 10 ]]; then
                echo "Volume failed to attach"
                openstack volume show test_volume
                return 1
            fi
            sleep 10
        done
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

function run_tempest {
    echo "Preparing tempest config"
    IMAGE_ID=$(openstack image show cirros -c id -f value)
    FLAVOR_ID=1
    PUBLIC_NETWORK_ID=$(openstack network show public1 -c id -f value)
    RAW_INVENTORY=/etc/kolla/inventory

    cat >> /etc/kolla/globals.yml <<EOF
tempest_image_id: ${IMAGE_ID}
tempest_flavor_ref_id: ${FLAVOR_ID}
tempest_public_network_id: ${PUBLIC_NETWORK_ID}
tempest_floating_network_name: public1
EOF

    TEMPEST_BLACKLIST_FILE=$(mktemp)
    cat << EOF > "$TEMPEST_BLACKLIST_FILE"
tempest.api.compute.servers.test_list_server_filters.ListServerFiltersTestJSON
tempest.api.compute.admin.test_auto_allocate_network.AutoAllocateNetworkTest
tempest.api.compute.servers.test_create_server.ServersTestManualDisk
tempest.api.network.test_extensions.ExtensionsTestJSON
tempest.api.network.test_metering_extensions
tempest.scenario.test_network_basic_ops.TestNetworkBasicOps
tempest.scenario.test_security_groups_basic_ops.TestSecurityGroupsBasicOps
EOF

    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv reconfigure > /tmp/logs/ansible/run-tempest 2>&1
    sudo docker cp "$TEMPEST_BLACKLIST_FILE" tempest:/tempest/blacklist >> /tmp/logs/ansible/run-tempest 2>&1
    sudo docker exec tempest bash -c 'cd /tmp && tempest run --config-file /etc/tempest/tempest.conf --parallel --smoke' >> /tmp/logs/ansible/run-tempest 2>&1
}

test_openstack
run_tempest

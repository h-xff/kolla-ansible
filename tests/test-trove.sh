#!/bin/bash

# Test deployment of Trove.

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function register_trove_guest_image {
    trove_guest_agent_url=https://tarballs.opendev.org/openstack/trove/images/trove-master-guest-ubuntu-jammy.qcow2
    curl -o trove_guest_agent.qcow2 $trove_guest_agent_url
    openstack image create trove-guest-agent --file trove_guest_agent.qcow2  --tag trove --disk-format qcow2 --property hw_rng_model=virtio
}

function download_mysql_image {
    sudo ${container_engine} run -d --net=host -e REGISTRY_HTTP_ADDR=0.0.0.0:16400 --restart=always -v /opt/trove_registry/:/var/lib/registry --name trove_registry registry:2
    sudo ${container_engine} pull mysql:5.7
    sudo ${container_engine} tag mysql:5.7 127.0.0.1:16400/databases/mysql:5.7
    sudo ${container_engine} push 127.0.0.1:16400/databases/mysql:5.7
}

function create_trove_database {
    openstack datastore version create 5.7 mysql mysql "" --image-tags trove --active --default --version-number 5.7
}

function reconfigure_trove {
    openstack network create demo-net
    openstack subnet create --subnet-range 192.168.1.0/24 --network demo-net --gateway 192.168.1.1 demo-subnet
    openstack router create router01
    openstack router add subnet router01  demo-subnet
    openstack router set --external-gateway trove-mgmt-net router01
    mkdir -p /etc/kolla/config/trove
    cat << EOF > /etc/kolla/config/trove.conf
[DEFAULT]
docker_insecure_registries = "192.0.2.1:16400"
[network]
network_isolation = True
EOF
    cat << EOF > /etc/kolla/config/trove/trove-guestagent.conf
[mysql]
docker_image =  192.0.2.1:16400/databases/mysql
EOF
    RAW_INVENTORY=/etc/kolla/inventory
    deactivate
    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate
    kolla-ansible -i ${RAW_INVENTORY} --tags trove -vvv reconfigure &> /tmp/logs/ansible/reconfigure-trove
    deactivate
    source ~/openstackclient-venv/bin/activate
}

function test_trove {
    register_trove_guest_image

    download_mysql_image

    reconfigure_trove

    # Create datastore version
    openstack datastore version create 5.7 mysql mysql "" --image-tags trove --active --default --version-number 5.7

    # No sutiable flavor in default flavors, Create a flavor with 1C1G
    openstack flavor create --id 11 --ram 1024 --disk 10 --vcpus 1 trove-flavor

    # Smoke test.
    openstack database instance list

    # Create mysql instance
    demo_net_id=$(openstack network show demo-net -f value -c id)
    openstack database instance create mysql-1 --size 1 --nic net-id=$demo_net_id --flavor 11 --databases test --users userA:password --datastore mysql --datastore-version 5.7  --allowed-cidr 0.0.0.0/0

    while [[ $(openstack database instance show mysql-1 -f value -c operating_status) != "HEALTHY" ]]; do
        echo "Mysql instance is not running yet"
        attempt=$((attempt+1))
        if [[ $attempt -eq 20 || $(openstack database instance show mysql-1 -f value -c operating_status) == "ERROR" ]]; then
            echo "database instance failed to start"
            openstack database instance show mysql-1
            server_id=$(openstack database instance show mysql-1 -f value -c server_id)
            openstack server show $server_id
            openstack console log show $server_id
            subnetid=$(openstack subnet show trove-mgmt-subnet -f value -c id)
            instance_ip=$(openstack port list --server $server_id -f json -c "Fixed IP Addresses" | jq -r --arg subnetid "$subnetid"  '.[] | select(."Fixed IP Addresses"[0].subnet_id == $subnetid) |."Fixed IP Addresses"[0].ip_address')
            ssh -i /etc/kolla/trove-taskmanager/trove_ssh_key ssh -v -o BatchMode=yes -o StrictHostKeyChecking=no ubuntu@$instance_ip ip a
            ssh -i /etc/kolla/trove-taskmanager/trove_ssh_key ssh -v -o BatchMode=yes -o StrictHostKeyChecking=no ubuntu@$instance_ip ip r
            ssh -i /etc/kolla/trove-taskmanager/trove_ssh_key ssh -v -o BatchMode=yes -o StrictHostKeyChecking=no ubuntu@$instance_ip cat /var/log/trove/trove-guestagent.log
            return 1
        fi
        sleep 180
    done

    openstack database instance delete mysql-1
}

function test_trove_logged {
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate
    test_trove
}

function test_trove_setup {
    echo "Testing Trove"
    test_trove_logged > /tmp/logs/ansible/test-trove 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Trove failed. See ansible/test-trove for details"
    else
        echo "Successfully tested Trove. See ansible/test-trove for details"
    fi
    return $result
}

container_engine=${CONTAINER_ENGINE:-docker}
test_trove_setup

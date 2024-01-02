#!/bin/bash

# Test deployment of magnum, trove and designate.

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function test_magnum_clusters {
    export FCOS_VERSION="39.20231119.3.0"
    wget https://builds.coreos.fedoraproject.org/prod/streams/stable/builds/${FCOS_VERSION}/x86_64/fedora-coreos-${FCOS_VERSION}-openstack.x86_64.qcow2.xz
    unxz fedora-coreos-${FCOS_VERSION}-openstack.x86_64.qcow2.xz
    openstack image create --disk-format=qcow2 --container-format=bare --file=fedora-coreos-${FCOS_VERSION}-openstack.x86_64.qcow2 --property os_distro='fedora-coreos' fedora-coreos-latest
    rm -f fedora-coreos-${FCOS_VERSION}-openstack.x86_64.qcow2.xz
    openstack coe cluster list
    openstack coe cluster template list
    openstack coe cluster template create kubernetes-cluster-template --image fedora-coreos-latest --external-network public1 --dns-nameserver 8.8.8.8 --master-flavor m1.small --flavor m1.small --coe kubernetes
    openstack coe cluster create kubernetes-cluster --cluster-template kubernetes-cluster-template --master-count 1 --node-count 1 --keypair mykey

    local attempt
    attempt=1
    while [[ $(openstack coe cluster show kubernetes-cluster -f value -c status) != "CREATE_COMPLETE" ]]; do
        echo "kubernetes-cluster deployment not finished yet"
        attempt=$((attempt+1))
        if [[ $attempt -eq 10 ]]; then
            echo "kubernetes-cluster deployment failed"
            openstack coe cluster show kubernetes-cluster
            return 1
        fi
        sleep 10
    done
}

function test_trove {
    # smoke test
    openstack database instance list
    openstack database cluster list
}

function test_designate {
    # Smoke test.
    openstack zone list --all

    # Create a default zone for fixed and floating IPs, then reconfigure nova
    # and neutron to use it.
    openstack zone create --email admin@example.org example.org.
    ZONE_ID=$(openstack zone show example.org. -f value -c id)

    mkdir -p /etc/kolla/config/designate/
    cat << EOF > /etc/kolla/config/designate/designate-sink.conf
[handler:nova_fixed]
zone_id = ${ZONE_ID}
[handler:neutron_floatingip]
zone_id = ${ZONE_ID}
EOF

    RAW_INVENTORY=/etc/kolla/inventory
    deactivate
    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate
    kolla-ansible -i ${RAW_INVENTORY} --tags designate -vvv reconfigure &> /tmp/logs/ansible/reconfigure-designate
    deactivate
    source ~/openstackclient-venv/bin/activate

    # Create an instance, and check that its name resolves.
    openstack server create --wait --image cirros --flavor m1.tiny --key-name mykey --network demo-net dns-test --wait
    attempt=1
    while true; do
        IP=$(dig +short @192.0.2.1 dns-test.example.org. A)
        if [[ -n $IP ]]; then
            break
        fi
        attempt=$((attempt+1))
        if [[ $attempt -eq 10 ]]; then
            echo "Failed to resolve dns-test.example.org."
            openstack recordset list ${ZONE_ID}
            exit 1
        fi
        sleep 10
    done
}

function test_magnum_logged {
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate
    test_magnum_clusters
    test_designate
    test_trove
}

function test_magnum {
    echo "Testing Magnum, Trove and Designate"
    test_magnum_logged > /tmp/logs/ansible/test-magnum 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Magnum, Trove and Designate failed. See ansible/test-magnum for details"
    else
        echo "Successfully tested Magnum, Trove and Designate . See ansible/test-magnum for details"
    fi
    return $result
}

test_magnum

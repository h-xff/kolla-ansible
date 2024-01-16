#!/bin/bash

# Test deployment of magnum, trove and designate.

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function test_magnum_clusters {
    openstack coe cluster list
    openstack coe cluster template list
}

function test_trove {
    # smoke test
    openstack database instance list
    openstack database cluster list
}

function test_designate {
    # Smoke test.
    openstack zone list --all

    SERVER_NAME="my_vm"
    SERVER_NAME_SANITIZED=$(echo ${SERVER_NAME} | sed -e 's/_/-/g')
    DNS_DOMAIN="floating.example.org."

    openstack zone create --email admin@example.org ${DNS_DOMAIN}

    openstack network create --dns-domain ${DNS_DOMAIN} tenant-dns-test
    openstack subnet create --subnet-range 192.168.99.0/24 --network tenant-dns-test tenant-dns-test

    openstack router create router-dns-test
    openstack router set --external-gateway public1 router-dns-test
    openstack router add subnet router-dns-test tenant-dns-test

    openstack server create --image cirros --flavor m1.tiny --network tenant-dns-test  ${SERVER_NAME}

    SERVER_ID=$(openstack server show ${SERVER_NAME} -f value -c id)
    PORT_ID=$(openstack port list --device-id ${SERVER_ID} -f value -c ID)

    openstack floating ip create public1 --port ${PORT_ID}

    if openstack recordset list ${DNS_DOMAIN} -f value -c name | grep -q "${SERVER_NAME_SANITIZED}\.${DNS_DOMAIN}"; then
	echo "[i] Test neutron external DNS integration, list records (Floating IP associated with port) - PASS"
    else
	echo "[e] Test neutron external DNS integration, list records (Floating IP associated with port) - FAIL"
        exit 1
    fi

    attempt=1
    while true; do
        IP=$(dig +short @192.0.2.1 ${SERVER_NAME_SANITIZED}.${DNS_DOMAIN} A)
        if [[ -n $IP ]]; then
            break
        fi
        attempt=$((attempt+1))
        if [[ $attempt -eq 10 ]]; then
            echo "Failed to resolve ${SERVER_NAME_SANITIZED}.${DNS_DOMAIN}"
            openstack recordset list ${DNS_DOMAIN}
            exit 1
        fi
        sleep 10
    done
 
    FLOATING_IP_ID=$(openstack floating ip list --port ${PORT_ID} -f value -c ID)
    openstack server remove floating ip ${SERVER_ID} ${FLOATING_IP_ID}

    DNS_DOMAIN="floating-2.example.org."
    DNS_NAME="my-floatingip"
    openstack zone create --email admin@example.org ${DNS_DOMAIN}
    openstack floating ip create --dns-domain ${DNS_DOMAIN} --dns-name ${DNS_NAME} public1


    if openstack recordset list ${DNS_DOMAIN} -f value -c name | grep -q "${DNS_NAME}\.${DNS_DOMAIN}"; then
	echo "[i] Test neutron external DNS integration, list records (Floating IP user assigned dns opts) - PASS"
    else
	echo "[e] Test neutron external DNS integration, list records (Floating IP user assigned dns opts) - FAIL"
        exit 1
    fi

    attempt=1
    while true; do
        IP=$(dig +short @192.0.2.1 ${DNS_NAME}.${DNS_DOMAIN} A)
        if [[ -n $IP ]]; then
            break
        fi
        attempt=$((attempt+1))
        if [[ $attempt -eq 10 ]]; then
            echo "Failed to resolve ${DNS_NAME}.${DNS_DOMAIN}"
            openstack recordset list ${DNS_DOMAIN}
            exit 1
        fi
        sleep 10
    done



#    # Create a default zone for fixed and floating IPs, then reconfigure nova
#    # and neutron to use it.
#    openstack zone create --email admin@example.org example.org.
#    openstack network set --dns-domain example.org. demo-net
#    SUBNET_ID=$(openstack subnet list --network demo-net -f value -c ID)
#    openstack subnet set --dns-publish-fixed-ip ${SUBNET_ID}


#    ZONE_ID=$(openstack zone show example.org. -f value -c id)
#
#    mkdir -p /etc/kolla/config/designate/
#    cat << EOF > /etc/kolla/config/designate/designate-sink.conf
#[handler:nova_fixed]
#zone_id = ${ZONE_ID}
#[handler:neutron_floatingip]
#zone_id = ${ZONE_ID}
#EOF

    #RAW_INVENTORY=/etc/kolla/inventory
    #deactivate
    #source $KOLLA_ANSIBLE_VENV_PATH/bin/activate
    #kolla-ansible -i ${RAW_INVENTORY} --tags designate -vvv reconfigure &> /tmp/logs/ansible/reconfigure-designate
    #deactivate
    #source ~/openstackclient-venv/bin/activate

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

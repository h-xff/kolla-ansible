#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

export PYTHONUNBUFFERED=1


function init_runonce {
    . /etc/kolla/admin-openrc.sh

    if [[ $HAS_UPGRADE == 'yes' ]]; then
        . ~/openstackclient-venv/bin/activate
        echo "Initialising OpenStack resources via init-runonce"
        KOLLA_DEBUG=1 tools/init-runonce |& gawk '{ print strftime("%F %T"), $0; }' &> /tmp/logs/ansible/init-runonce

        . /etc/kolla/admin-openrc.sh
        . ~/openstackclient-venv/bin/activate


        openstack project create ${TEST_PROJECT_NAME}
        openstack user create --password ${TEST_PROJECT_PASS} ${TEST_PROJECT_USER}
        for role in $(echo "${TEST_PROJECT_ROLES}" | tr -s ' ' | tr ',' '\n'); do
            openstack role add --project ${TEST_PROJECT_NAME} --user ${TEST_PROJECT_USER} ${role}
        done

        openstack router create --project ${TEST_PROJECT_NAME} ${TEST_PROJECT_NAME}-router
        openstack network create --project ${TEST_PROJECT_NAME} ${TEST_PROJECT_NAME}-net

        SUBNET_CREATE_EXTRA=""

        if [[ $IP_VERSION -eq 6 ]]; then
            SUBNET_CREATE_EXTRA="${SUBNET_CREATE_EXTRA} --ipv6-ra-mode dhcpv6-stateful"
            SUBNET_CREATE_EXTRA="${SUBNET_CREATE_EXTRA} --ipv6-address-mode dhcpv6-stateful"
        fi

        openstack subnet create --project ${TEST_PROJECT_NAME} --ip-version ${IP_VERSION} \
            --subnet-range ${TEST_NET_CIDR} --network ${TEST_PROJECT_NAME}-net \
            --gateway ${TEST_NET_GATEWAY} --dns-nameserver ${TEST_NET_DNS} \
            ${SUBNET_CREATE_EXTRA} ${TEST_PROJECT_NAME}-subnet
        openstack router add subnet ${TEST_PROJECT_NAME}-router ${TEST_PROJECT_NAME}-subnet
        openstack network set --share public1
        if [[ $IP_VERSION -eq 4 ]]; then
            openstack router set --external-gateway public1 ${TEST_PROJECT_NAME}-router
        else
            openstack router set --external-gateway public1 \
                --fixed-ip subnet=public1-subnet,ip-address=${EXT_NET_TEST_ROUTER_ADDR} \
                ${TEST_PROJECT_NAME}-router
        fi

        KOLLA_PROJECT_PROJECT_ID=$(openstack project list | awk -v p="${TEST_PROJECT_NAME}" '$0 ~ p {print $2}')
        KOLLA_PROJECT_SEC_GROUP=$(openstack security group list --project ${KOLLA_PROJECT_PROJECT_ID} | awk '/ default / {print $2}')

        openstack security group rule create --ingress --ethertype IPv${IP_VERSION} \
            --protocol icmp ${KOLLA_PROJECT_SEC_GROUP}
        openstack security group rule create --ingress --ethertype IPv${IP_VERSION} \
            --protocol tcp --dst-port 22 ${KOLLA_PROJECT_SEC_GROUP}
        # Open heat-cfn so it can run on a different host
        openstack security group rule create --ingress --ethertype IPv${IP_VERSION} \
            --protocol tcp --dst-port 8000 ${KOLLA_PROJECT_SEC_GROUP}
        openstack security group rule create --ingress --ethertype IPv${IP_VERSION} \
            --protocol tcp --dst-port 8080 ${KOLLA_PROJECT_SEC_GROUP}

        openstack quota set --instances 40 ${KOLLA_PROJECT_PROJECT_ID}
        openstack quota set --cores 40 ${KOLLA_PROJECT_PROJECT_ID}
        openstack quota set --ram 96000 ${KOLLA_PROJECT_PROJECT_ID}

        . /etc/kolla/${TEST_PROJECT_NAME}-openrc.sh
        cp ~/.ssh/id_ecdsa ~/.ssh/id_ecdsa_${TEST_PROJECT_NAME}
        cp ~/.ssh/id_ecdsa.pub ~/.ssh/id_ecdsa_${TEST_PROJECT_NAME}.pub
        openstack keypair create --user ${TEST_PROJECT_NAME} --public-key ~/.ssh/id_ecdsa_${TEST_PROJECT_NAME}.pub ${TEST_PROJECT_NAME}-key

    else
        . ${KOLLA_ANSIBLE_VENV_PATH}/bin/activate
        # Admin project
        kolla-ansible -i ${KOLLA_INVENTORY_PATH} -vvv init \
            -e init_ip_version=${IP_VERSION} \
            -e init_project_net=${DEMO_NET_NAME} \
            -e init_project_subnet_name=${DEMO_SUBNET_NAME} \
            -e init_project_router_name=${DEMO_ROUTER_NAME} \
            -e init_project_ssh_key_filename=${DEMO_KEY_FILENAME} \
            -e init_project_ssh_key_name=${DEMO_KEY_NAME} \
            -e init_project_subnet_cidr=${DEMO_NET_CIDR} \
            -e init_project_subnet_dns=${DEMO_NET_DNS} \
            -e init_project_subnet_gateway=${DEMO_NET_GATEWAY} \
            -e init_external_subnet_cidr=${EXT_NET_CIDR} \
            -e init_external_subnet_allocation_start=${EXT_NET_RANGE_START} \
            -e init_external_subnet_allocation_end=${EXT_NET_RANGE_END} \
            -e init_external_subnet_gateway=${EXT_NET_GATEWAY} \
            -e init_project_router_address=${EXT_NET_DEMO_ROUTER_ADDR} &> /tmp/logs/ansible/init-runonce

        # Testing project
        kolla-ansible -i ${KOLLA_INVENTORY_PATH} -vvv init \
            -e init_project=${TEST_PROJECT} \
            -e init_ip_version=${IP_VERSION} \
            -e init_project_subnet_cidr=${TEST_NET_CIDR} \
            -e init_project_subnet_dns=${TEST_NET_DNS} \
            -e init_project_subnet_gateway=${TEST_NET_GATEWAY} \
            -e init_external_subnet_cidr=${EXT_NET_CIDR} \
            -e init_external_subnet_allocation_start=${EXT_NET_RANGE_START} \
            -e init_external_subnet_allocation_end=${EXT_NET_RANGE_END} \
            -e init_external_subnet_gateway=${EXT_NET_GATEWAY} \
            -e init_project_router_address=${EXT_NET_TEST_ROUTER_ADDR} &>> /tmp/logs/ansible/init-runonce
    fi

    if [[ $IP_VERSION -eq 6 ]]; then
        if [[ $HAS_UPGRADE == 'yes' ]]; then
            # NOTE(yoctozepto): In case of IPv6 there is no NAT support in Neutron,
            # so we have to set up native routing. Static routes are the simplest.
            sudo ip route add ${DEMO_NET_CIDR} via ${EXT_NET_DEMO_ROUTER_ADDR}
        else
            sudo ip route add ${DEMO_NET_CIDR} via ${EXT_NET_DEMO_ROUTER_ADDR}
            sudo ip route add ${TEST_NET_CIDR} via ${EXT_NET_TEST_ROUTER_ADDR}
        fi
    fi
}


init_runonce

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

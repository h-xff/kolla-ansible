#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

export PYTHONUNBUFFERED=1


function init_runonce {
    RAW_INVENTORY=/etc/kolla/inventory
    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate
    echo "Initialising OpenStack resources"
    set +e
    pip3 freeze
    kolla-ansible -i ${RAW_INVENTORY} -vvv init \
        -e init_project_subnet_cidr=${DEMO_NET_CIDR} \
        -e init_project_subnet_dns=${DEMO_NET_DNS} \
        -e init_project_subnet_gateway=${DEMO_NET_GATEWAY} \
        -e init_external_subnet_cidr=${EXT_NET_CIDR} \
        -e init_external_subnet_allocation_start=${EXT_NET_RANGE_START} \
        -e init_external_subnet_allocation_end=${EXT_NET_RANGE_END} \
        -e init_external_subnet_gateway=${EXT_NET_GATEWAY} \
        &> /tmp/logs/ansible/init-runonce
    set -e
    return 0
}

init_runonce

#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

export PYTHONUNBUFFERED=1


function init_runonce {
    RAW_INVENTORY=/etc/kolla/inventory
    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate
    echo "Initialising OpenStack resources"
    echo "############################################################################################" >> /tmp/logs/ansible/kevko-debug 
    echo "#### KEVKO Script init-core-openstack function init_runonce ################################" >> /tmp/logs/ansible/kevko-debug
    echo "############################################################################################" >> /tmp/logs/ansible/kevko-debug
    pip freeze >> /tmp/logs/ansible/kevko-debug
    env >> /tmp/logs/ansible/kevko-debug
    python -c "import importlib; sdk = importlib.import_module('openstack'); print(f'OPENSTACKSDK ->  {sdk.__path__[0]} -> {sdk.version.__version__}'); import openstack" >> /tmp/logs/ansible/kevko-debug 2>&1
    ansible -m setup localhost >> /tmp/logs/ansible/kevko-debug
    kolla-ansible -i ${RAW_INVENTORY} -vvv init \
        -e init_project_subnet_cidr=${DEMO_NET_CIDR} \
        -e init_project_subnet_dns=${DEMO_NET_DNS} \
        -e init_project_subnet_gateway=${DEMO_NET_GATEWAY} \
        -e init_external_subnet_cidr=${EXT_NET_CIDR} \
        -e init_external_subnet_allocation_start=${EXT_NET_RANGE_START} \
        -e init_external_subnet_allocation_end=${EXT_NET_RANGE_END} \
        -e init_external_subnet_gateway=${EXT_NET_GATEWAY} \
        >> /tmp/logs/ansible/init-runonce
}

init_runonce

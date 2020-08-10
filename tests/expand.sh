#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function expand {
    RAW_INVENTORY=/etc/kolla/inventory

    . ~/openstackclient-venv/bin/activate
    export OS_TOKEN=$(. /etc/kolla/admin-openrc.sh && openstack token issue -f value -c id)
    export OS_ENDPOINT=$(. /etc/kolla/admin-openrc.sh && openstack endpoint list --service keystone --interface internal -f value -c URL)/v3
    openstack project list
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv --limit ${EXPAND_HOST} prechecks &> /tmp/logs/ansible/expand-prechecks
    if tools/kolla-ansible -i ${RAW_INVENTORY} -vvv --limit ${EXPAND_HOST} deploy &> /tmp/logs/ansible/expand-limit-xfail; then
        echo "Expected deploy --limit to fail"
        exit 1
    fi
    openstack project list
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv deploy &> /tmp/logs/ansible/expand
    openstack project list
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv --limit ${EXPAND_HOST} deploy &> /tmp/logs/ansible/expand-limit
    openstack project list
}


expand

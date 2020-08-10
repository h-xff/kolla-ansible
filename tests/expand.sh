#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function expand {
    RAW_INVENTORY=/etc/kolla/inventory

    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv --limit secondary1 prechecks &> /tmp/logs/ansible/expand-prechecks
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv --limit secondary1 deploy &> /tmp/logs/ansible/expand
}


expand

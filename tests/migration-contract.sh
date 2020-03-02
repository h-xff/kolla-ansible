#!/bin/bash

set -o xtrace
set -o errexit


function migration_contract {
    RAW_INVENTORY=/etc/kolla/inventory

    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv prechecks &> /tmp/logs/ansible/migration-contract-prechecks
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv deploy &> /tmp/logs/ansible/migration-contract
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv check &> /tmp/logs/ansible/migration-contract-check
}


migration_contract

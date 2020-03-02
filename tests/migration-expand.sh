#!/bin/bash

set -o xtrace
set -o errexit


function migration_expand {
    RAW_INVENTORY=/etc/kolla/inventory

    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv prechecks &> /tmp/logs/ansible/migration-expand-prechecks
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv deploy &> /tmp/logs/ansible/migration-expand
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv check &> /tmp/logs/ansible/migration-expand-check
}


migration_expand

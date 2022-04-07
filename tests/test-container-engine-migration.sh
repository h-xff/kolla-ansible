#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

# Enable unbuffered output
export PYTHONUNBUFFERED=1

function test_container_engine_migration_logged {
    echo "MIGRATION: Migrating from Docker to Podman"
    sed -i "s/\(kolla_container_engine:\s*\).*/\1podman/" /etc/kolla/globals.yml
    RAW_INVENTORY=/etc/kolla/inventory
    source ${KOLLA_ANSIBLE_VENV_PATH}/bin/activate
    kolla-ansible -i ${RAW_INVENTORY} -vvv migrate-container-engine
    echo "SUCCESS: Migrated from Docker to Podman"
    echo "TESTING: Migrated Openstack functionality"
    tests/test-core-openstack.sh
    echo "SUCCESS: Tested migrated Openstack functionality"
}

function test_container_engine_migration {
    echo "Testing container engine migration from Docker"
    test_container_engine_migration_logged > /tmp/logs/ansible/test-container-engine-migration 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing container engine migration failed. See ansible/test-container-engine-migration for details"
    else
        echo "Successfully tested container engine migration. See ansible/test-container-engine-migration for details"
    fi
    return $result
}

test_container_engine_migration

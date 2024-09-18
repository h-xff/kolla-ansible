#!/bin/bash

set -o xtrace
set -o errexit
set -o nounset
set -o pipefail

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function mariadb_stop {
    echo "Stopping the database cluster"
    kolla-ansible -i ${RAW_INVENTORY} -vvv stop --yes-i-really-really-mean-it --tags mariadb --skip-tags common
    if [[ $(sudo ${container_engine} ps -q | grep mariadb | wc -l) -ne 0 ]]; then
        echo "Failed to stop MariaDB cluster"
        return 1
    fi
}

function mariadb_recovery {
    # Recover the database cluster.
    echo "Recovering the database cluster"
    kolla-ansible -i ${RAW_INVENTORY} -vvv mariadb_recovery --tags mariadb --skip-tags common
}

function test_recovery {
    # Stop all nodes in the cluster, then recover.
    mariadb_stop
    mariadb_recovery
}

function test_backup {
    # Let's wait for 20 seconds because a MariaDB restore
    # was just initiated before this function, so let's
    # give ProxySQL/HAProxy a moment to get oriented.
    echo "Sleeping for 20 seconds"
    sleep 20
    echo "Performing backup"
    kolla-ansible -i ${RAW_INVENTORY} -vvv mariadb_backup --full
    # Sleep for 30 seconds, not because it's absolutely necessary.
    # The full backup is already completed at this point, as the
    # ansible job is waiting for the completion of the backup script
    # in the container on the controller side. It’s more of an
    # attempt at a "sort of" simulation of the usual elapsed time
    # since the last full backup for the incremental job, as some
    # data gets written within those 30 seconds.
    echo "Sleeping for 30 seconds"
    sleep 30
    kolla-ansible -i ${RAW_INVENTORY} -vvv mariadb_backup --incremental
}

function test_mariadb_logged {
    RAW_INVENTORY=/etc/kolla/inventory
    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate
    test_recovery
    test_backup
}

function test_mariadb {
    echo "Testing MariaDB"
    test_mariadb_logged > /tmp/logs/ansible/test-mariadb 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing MariaDB failed. See ansible/test-mariadb for details"
    else
        echo "Successfully tested MariaDB. See ansible/test-mariadb for details"
    fi
    return $result
}

container_engine="${1:-docker}"
test_mariadb

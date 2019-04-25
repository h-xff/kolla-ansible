#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function test_mariadb_logged {
    RAW_INVENTORY=/etc/kolla/inventory

    # Perform a database backup.
    echo "Performing a full database backup"
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv mariadb_backup

    # Check that the backup file exists.
    if [[ $(sudo bash -c 'ls /var/lib/docker/volumes/mariadb_backup/_data/mysqlbackup*' | wc -l) -ne 1 ]]; then
        echo "Unable to find MariaDB full backup file in /var/lib/docker/volumes/mariadb_backup/_data"
        return 1
    fi

    # Perform an incremental database backup.
    echo "Performing an incremental database backup"
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv mariadb_backup --incremental

    # Check that the backup file exists.
    if [[ $(sudo bash -c 'ls /var/lib/docker/volumes/mariadb_backup/_data/incremental-*-mysqlbackup*' | wc -l) -ne 1 ]]; then
        echo "Unable to find MariaDB incremental backup file in /var/lib/docker/volumes/mariadb_backup/_data"
        return 1
    fi

    # TODO: Test DB restore from backup.

    # Stop MariaDB containers.
    echo "Stopping MariaDB containers"
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv stop --yes-i-really-really-mean-it --tags mariadb --skip-tags common
    if [[ $(docker ps -q | wc -l) -ne 0 ]]; then
        echo "Failed to stop MariaDB cluster"
        return 1
    fi

    # Recover the database cluster.
    echo "Recovering the database cluster"
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv mariadb_recovery

    # Remove the xtrabackup container which has exited, and would cause the
    # container check in check-failure.sh to fail.
    sudo docker rm xtrabackup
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

test_mariadb

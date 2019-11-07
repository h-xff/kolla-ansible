#!/bin/bash

set -o xtrace
set -o errexit
set -o nounset
set -o pipefail

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function mariadb_stop {
    echo "Stopping the database cluster"
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv stop --yes-i-really-really-mean-it --tags mariadb --skip-tags common
    if [[ $(sudo docker ps -q | grep mariadb | wc -l) -ne 0 ]]; then
        echo "Failed to stop MariaDB cluster"
        return 1
    fi
}

function mariadb_recovery {
    # Recover the database cluster.
    echo "Recovering the database cluster"
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv mariadb_recovery --tags mariadb --skip-tags common
}

function copy_back {
    mariadb_stop

    sudo docker run \
        --rm \
        --volumes-from mariadb \
        --name dbrestore \
        --volume mariadb_backup:/backup \
        ${MARIADB_IMAGE} \
        /bin/bash -c ' \
            rm -rf /var/lib/mysql/* && \
            rm -rf /var/lib/mysql/\.[^\.]* && \
            mariabackup --copy-back --target-dir /backup/restore/full
        '
}

function mariadb_deploy_containers {
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv deploy-containers --tags mariadb --skip-tags common
}

function test_recovery {
    # Stop all nodes in the cluster, then recover.
    mariadb_stop
    mariadb_recovery
}

function test_full_backup {
    # Perform a database backup.
    echo "Performing a full database backup"
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv mariadb_backup

    # Check that the backup file exists.
    if [[ $(sudo bash -c 'ls /var/lib/docker/volumes/mariadb_backup/_data/mysqlbackup*' | wc -l) -ne 1 ]]; then
        echo "Unable to find MariaDB full backup file in /var/lib/docker/volumes/mariadb_backup/_data"
        return 1
    fi

    # Prepare the backup.
    sudo docker run \
        --rm \
        --volumes-from mariadb \
        --name dbrestore \
        --volume mariadb_backup:/backup \
        ${MARIADB_IMAGE} \
        /bin/bash -c ' \
            set -x && \
            cd /backup && \
            rm -rf /backup/restore && \
            mkdir -p /backup/restore/full && \
            gunzip mysqlbackup-*.xbc.xbs.gz && \
            mbstream -x -C /backup/restore/full/ < mysqlbackup-*.xbc.xbs && \
            mariabackup --prepare --target-dir /backup/restore/full \
        '

    copy_back
    mariadb_deploy_containers
}

function test_incremental_backup {
    # We can't use the previous full backup, because the database was restored
    # to before the backup was taken, and doesn't include the backup in the
    # PERCONA_SCHEMA database xtrabackup_history table. Take another.

    # Clean up previous full backup files.
    sudo bash -c 'rm -f /var/lib/docker/volumes/mariadb_backup/_data/mysqlbackup*'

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

    # Prepare the backup.
    sudo docker run \
        --rm \
        --volumes-from mariadb \
        --name dbrestore \
        --volume mariadb_backup:/backup \
        ${MARIADB_IMAGE} \
        /bin/bash -c ' \
            set -x && \
            cd /backup && \
            rm -rf /backup/restore && \
            mkdir -p /backup/restore/full && \
            mkdir -p /backup/restore/inc && \
            gunzip mysqlbackup-*.qp.xbc.xbs.gz && \
            gunzip incremental-*-mysqlbackup-*.qp.xbc.xbs.gz && \
            mbstream -x -C /backup/restore/full/ < mysqlbackup-*.qp.xbc.xbs && \
            mbstream -x -C /backup/restore/inc < incremental-*-mysqlbackup-*.qp.xbc.xbs && \
            mariabackup --prepare --target-dir /backup/restore/full && \
            mariabackup --prepare --incremental-dir=/backup/restore/inc --target-dir /backup/restore/full \
        '

    copy_back
    mariadb_deploy_containers
}

function test_mariadb_logged {
    RAW_INVENTORY=/etc/kolla/inventory
    test_recovery
    test_full_backup
    test_incremental_backup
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

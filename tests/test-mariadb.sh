#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function copy_back {
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv stop --yes-i-really-really-mean-it --tags mariadb --skip-tags common
    if [[ $(docker ps -q | wc -l) -ne 0 ]]; then
        echo "Failed to stop MariaDB cluster"
        return 1
    fi

    sudo rm -rf /var/lib/docker/volumes/mariadb/_data/{,.}*

    sudo docker run \
        -it \
        --rm \
        --volumes-from mariadb \
        --name dbrestore \
        --volume mariadb_backup:/backup \
        --volume mariadb_restore:/restore \
        ${MARIABACKUP_IMAGE} \
        /bin/bash -c ' \
            mariabackup --copy-back --target-dir /restore/full
        '
}

function mariadb_recovery {
    # Recover the database cluster.
    echo "Recovering the database cluster"
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv mariadb_recovery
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
        -it \
        --rm \
        --volumes-from mariadb \
        --name dbrestore \
        --volume mariadb_backup:/backup \
        --volume mariadb_restore:/restore \
        ${MARIABACKUP_IMAGE} \
        /bin/bash -c ' \
            set -x && \
            cd /backup && \
            mkdir -p /restore/full && \
            gunzip mysqlbackup-*.xbc.xbs.gz && \
            mbstream -x -C /restore/full/ < mysqlbackup-*.xbc.xbs && \
            mariabackup --prepare --target-dir /restore/full \
        '

    copy_back
    mariadb_recovery

    # Clean up.
    sudo docker volume rm mariadb_restore
}

function test_incremental_backup {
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
        -it \
        --volumes-from mariadb \
        --name dbrestore \
        --volume mariadb_backup:/backup \
        --volume mariadb_restore:/restore \
        ${MARIABACKUP_IMAGE} \
        /bin/bash -c ' \
            set -x && \
            cd /backup && \
            mkdir -p /restore/full && \
            mkdir -p /restore/inc/11 && \
            gunzip mysqlbackup-*.qp.xbc.xbs.gz && \
            gunzip incremental-11-mysqlbackup-*.qp.xbc.xbs.gz && \
            mbstream -x -C /restore/full/ < mysqlbackup-*.qp.xbc.xbs && \
            mbstream -x -C /restore/inc/1 < incremental-11-mysqlbackup-*.qp.xbc.xbs && \
            mariabackup --prepare --target-dir /restore/full && \
            mariabackup --prepare --incremental-dir=/restore/inc/11 --target-dir /restore/full \
        '

    copy_back
    mariadb_recovery

    # Clean up.
    sudo docker volume rm mariadb_restore
}

function test_mariadb_logged {
    RAW_INVENTORY=/etc/kolla/inventory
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

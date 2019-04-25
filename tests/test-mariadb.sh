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
        ${XTRABACKUP_IMAGE} \
        /bin/bash -c ' \
            innobackupex --copy-back /restore/full
        '

    # Recover the database cluster.
    echo "Recovering the database cluster"
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv mariadb_recovery

    # Remove the xtrabackup container which has exited, and would cause the
    # container check in check-failure.sh to fail.
    sudo docker rm xtrabackup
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

    sudo docker run \
        -it \
        --rm \
        --volumes-from mariadb \
        --name dbrestore \
        --volume mariadb_backup:/backup \
        ${XTRABACKUP_IMAGE} \
        /bin/bash -c ' \
            set -x && \
            cd /backup && \
            mkdir -p /restore/full && \
            cat mysqlbackup-*.xbc.xbs | xbstream -x -C /restore/full/ && \
            innobackupex --decompress /restore/full && \
            find /restore && \
            find /restore -name *.qp -exec rm {} \; && \
            find /restore && \
            innobackupex --apply-log /restore/full \
        '

    copy_back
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

    sudo docker run \
        -it \
        --volumes-from mariadb \
        --name dbrestore \
        --volume mariadb_backup:/backup \
        ${XTRABACKUP_IMAGE} \
        /bin/bash -c ' \
            set -x && \
            cd /backup && \
            mkdir -p /restore/full && \
            mkdir -p /restore/inc/11 && \
            cat mysqlbackup-*.qp.xbc.xbs | xbstream -x -C /restore/full/ && \
            cat incremental-11-mysqlbackup-*.qp.xbc.xbs | xbstream -x -C /restore/inc/11 && \
            innobackupex --decompress /restore/full && \
            innobackupex --decompress /restore/inc/11 && \
            find /restore -name *.qp -exec rm {} \; && \
            innobackupex --apply-log --redo-only /restore/full && \
            innobackupex --apply-log --redo-only --incremental-dir=/restore/inc/11 /restore/full && \
            innobackupex --apply-log /restore/full \
        '

    copy_back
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

#!/bin/bash

copy_logs() {
    set +o errexit

    cp -rnL /var/lib/docker/volumes/kolla_logs/_data/* /tmp/logs/kolla/
    cp -rnL /etc/kolla/* /tmp/logs/kolla_configs/
    cp -rvnL /var/log/* /tmp/logs/system_logs/


    if [[ -x "$(command -v journalctl)" ]]; then
        journalctl --no-pager > /tmp/logs/system_logs/syslog.txt
        journalctl --no-pager -u docker.service > /tmp/logs/system_logs/docker.log
    else
        cp /var/log/upstart/docker.log /tmp/logs/system_logs/docker.log
    fi

    sudo cp -r /etc/sudoers.d /tmp/logs/system_logs/
    sudo cp /etc/sudoers /tmp/logs/system_logs/sudoers.txt

    df -h > /tmp/logs/system_logs/df.txt
    free  > /tmp/logs/system_logs/free.txt
    sudo parted -l > /tmp/logs/system_logs/parted-l.txt
    mount > /tmp/logs/system_logs/mount.txt
    env > /tmp/logs/system_logs/env.txt

    if [ `command -v dpkg` ]; then
        dpkg -l > /tmp/logs/system_logs/dpkg-l.txt
    fi
    if [ `command -v rpm` ]; then
        rpm -qa > /tmp/logs/system_logs/rpm-qa.txt
    fi

    # final memory usage and process list
    ps -eo user,pid,ppid,lwp,%cpu,%mem,size,rss,cmd > /tmp/logs/system_logs/ps.txt

    # docker related information
    (docker info && docker images && docker ps -a) > /tmp/logs/system_logs/docker-info.txt

    sudo chmod -R 777 /tmp/logs

    # rename files to .txt; this is so that when displayed via
    # logs.openstack.org clicking results in the browser shows the
    # files, rather than trying to send it to another app or make you
    # download it, etc.

    # firstly, rename all .log files to .txt files
    for f in $(find /tmp/logs/ -name "*.log"); do
        sudo mv $f ${f/.log/.txt}
    done

    # append .txt to all kolla config file
    find /tmp/logs/kolla_configs -type f -exec mv '{}' '{}'.txt \;

    # Compress all text logs
    find /tmp/logs/ -iname '*.txt' -execdir gzip -9 {} \+
    find /tmp/logs/ -iname '*.json' -execdir gzip -9 {} \+

    set -o errexit
}

check_failure() {
    # Command failures after this point can be expected
    set +o errexit

    docker images
    docker ps -a
    # All docker container's status are created, restarting, running, removing,
    # paused, exited and dead. Containers without running status are treated as
    # failure. removing is added in docker 1.13, just ignore it now.
    failed_containers=$(docker ps -a --format "{{.Names}}" \
        --filter status=created \
        --filter status=restarting \
        --filter status=paused \
        --filter status=exited \
        --filter status=dead)

    for failed in ${failed_containers}; do
        docker logs --tail all ${failed} > /tmp/logs/docker_logs/${failed}
    done

    copy_logs

    if [[ -n "$failed_containers" ]]; then
        exit 1;
    fi
}

check_failure

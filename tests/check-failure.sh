#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


check_podman_failures() {
    echo "check_podman_failures: podman ps -a"
    sudo podman ps -a
    if sudo grep -q  '_9998-kolla-settings.py' /etc/kolla/horizon/config.json; then
        failed_containers=$(sudo podman ps -a --format "{{.Names}}" \
            --filter status=created \
            --filter status=paused \
            --filter status=exited \
            --filter status=unknown)
    else
        failed_containers=$(sudo podman ps -a --format "{{.Names}}" \
            --filter status=created \
            --filter status=paused \
            --filter status=exited \
            --filter status=unknown | grep -v 'horizon')
    fi

    for container in $failed_containers; do
        podman inspect $container
        podman logs $container
    done
}


check_podman_unhealthies() {
    echo "check_podman_unhealthies: podman ps -a"
    sudo podman ps -a
    if sudo grep -q  '_9998-kolla-settings.py' /etc/kolla/horizon/config.json; then
        unhealthy_containers=$(sudo podman ps -a --format "{{.Names}}" \
            --filter health=unhealthy)
    else
        unhealthy_containers=$(sudo podman ps -a --format "{{.Names}}" \
            --filter health=unhealthy | grep -v 'horizon')
    fi
}


check_docker_failures() {
    # All docker container's status are created, restarting, running, removing,
    # paused, exited and dead. Containers without running status are treated as
    # failure. removing is added in docker 1.13, just ignore it now.
    # In addition to that, containers in unhealthy state (from healthchecks)
    # are treated as failure.
    echo "check_docker_failures: docker ps -a"
    sudo docker ps -a
    if sudo grep -q  '_9998-kolla-settings.py' /etc/kolla/horizon/config.json; then
        failed_containers=$(sudo docker ps -a --format "{{.Names}}" \
            --filter status=created \
            --filter status=restarting \
            --filter status=paused \
            --filter status=exited \
            --filter status=dead)
    else
        failed_containers=$(sudo docker ps -a --format "{{.Names}}" \
            --filter status=created \
            --filter status=restarting \
            --filter status=paused \
            --filter status=exited \
            --filter status=dead | grep -v horizon)
    fi

    for container in $failed_containers; do
        docker inspect $container
        docker logs $container
    done
}


check_docker_unhealthies() {
    echo "check_docker_unhealthies: docker ps -a"
    sudo docker ps -a
    if sudo grep -q  '_9998-kolla-settings.py' /etc/kolla/horizon/config.json; then
        unhealthy_containers=$(sudo docker ps -a --format "{{.Names}}" \
            --filter health=unhealthy)
    else
        unhealthy_containers=$(sudo docker ps -a --format "{{.Names}}" \
            --filter health=unhealthy | grep -v 'horizon')
    fi
}

check_failure_logged() {
    if [ "$CONTAINER_ENGINE" = "docker" ]; then
        check_docker_failures
        check_docker_unhealthies
    elif [ "$CONTAINER_ENGINE" = "podman" ]; then
        check_podman_failures
        check_podman_unhealthies
    else
        echo "Invalid container engine: ${CONTAINER_ENGINE}"
        exit 1
    fi

    if [[ -n "$unhealthy_containers" ]]; then
        exit 1;
    fi

    if [[ -n "$failed_containers" ]]; then
        exit 1;
    fi
}

check_failure() {
    echo "Check failures"
    log_file=/tmp/logs/ansible/check-container-failures
    if [[ -f $log_file ]]; then
        log_file=${log_file}-upgrade
    fi
    check_failure_logged > $log_file 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Check failures - failed. See ansible/check-container-failures for details"
    else
        echo "Check failures - passed. See ansible/check-container-failures for details"
    fi
    return $result
}

check_failure

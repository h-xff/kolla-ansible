#!/bin/bash

set -o xtrace
set -o errexit

export PYTHONUNBUFFERED=1


function test_senlin_logged {
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate

    echo "TESTING: Senlin"

    # NOTE(yoctozepto): Senlin has no service list API endpoint as of Train release
    # listing clusters (one of Senlin resources) instead to check liveness of the internal API endpoint
    openstack --debug cluster list

    openstack --debug cluster build info

    echo "SUCCESS: Senlin"
}

function test_senlin {
    echo "Testing Senlin"
    log_file=/tmp/logs/ansible/test-senlin
    if [[ -f $log_file ]]; then
        log_file=${log_file}-upgrade
    fi
    test_senlin_logged > $log_file 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Senlin failed. See ansible/test-senlin for details"
    else
        echo "Successfully tested Senlin. See ansible/test-senlin for details"
    fi
    return $result
}


test_senlin

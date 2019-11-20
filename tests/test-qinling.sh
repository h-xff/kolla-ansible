#!/bin/bash

set -o xtrace
set -o errexit

export PYTHONUNBUFFERED=1

function test_qinling_logged {
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate

    echo "TESTING: Qinling"
    
    # NOTE(yoctozepto): Qinling has no service list API endpoint as of Train release
    # listing functions instead to check liveness of API endpoint
    openstack function list

    # TODO(yoctozepto): real tests

    echo "SUCCESS: Qinling"
}

function test_qinling {
    echo "Testing Qinling"
    log_file=/tmp/logs/ansible/test-qinling
    if [[ -f $log_file ]]; then
        log_file=${log_file}-upgrade
    fi
    test_qinling_logged > $log_file 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Qinling failed. See ansible/test-qinling for details"
    else
        echo "Successfully tested Qinling. See ansible/test-qinling for details"
    fi
    return $result
}

test_qinling

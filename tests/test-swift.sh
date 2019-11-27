#!/bin/bash

set -o xtrace
set -o errexit

export PYTHONUNBUFFERED=1


function test_swift_logged {
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate

    echo "TESTING: Swift"

    openstack --debug container create test_container

    echo "Hello, Swift!" > /tmp/swift_test_object

    openstack --debug object create test_container /tmp/swift_test_object

    rm -f /tmp/swift_test_object

    openstack --debug container show test_container

    openstack --debug object store account show

    echo "SUCCESS: Swift"
}

function test_swift {
    echo "Testing Swift"
    log_file=/tmp/logs/ansible/test-swift
    if [[ -f $log_file ]]; then
        log_file=${log_file}-upgrade
    fi
    test_swift_logged > $log_file 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Swift failed. See ansible/test-swift for details"
    else
        echo "Successfully tested Swift. See ansible/test-swift for details"
    fi
    return $result
}


test_swift

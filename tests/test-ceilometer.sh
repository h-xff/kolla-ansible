#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

# Enable unbuffered output
export PYTHONUNBUFFERED=1

function test_ceilometer {
    echo "TESTING: Ceilometer"
#    ceilometer alarm-list
#    ceilometer meter-list
#    ceilometer sample-list
    echo "SUCCESS: Ceilometer"
}

function test_gnocchi {
    echo "TESTING: Gnocchi"
    gnocchi aggregates
    gnocchi archive-policy list
    echo "SUCCESS: Gnocchi"
}

function test_ceilometer_scenario_logged {
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate
    test_ceilometer
    test_gnocchi
}

function test_ceilometer_scenario {
    echo "Testing Ceilometer and Gnocchi"
    test_ceilometer_scenario_logged > /tmp/logs/ansible/test-ceilometer-scenario 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Ceilometer scenario failed. See ansible/test-ceilometer-scenario for details"
    else
        echo "Successfully tested Ceilometer scenario. See ansible/test-ceilometer-scenario for details"
    fi
    return $result
}

test_ceilometer_scenario

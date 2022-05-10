#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

# Enable unbuffered output
export PYTHONUNBUFFERED=1

function test_haproxy_scenario_logged {
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate

    openstack endpoint list 
}

function test_haproxy_scenario {
    echo "Testing HAProxy"
    test_haproxy_scenario_logged > /tmp/logs/ansible/test-haproxy-scenario 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing HAProxy scenario failed. See ansible/test-haproxy-scenario for details"
    else
        echo "Successfully tested HAProxy scenario. See ansible/test-haproxy-scenario for details"
    fi
    return $result
}

test_haproxy_scenario

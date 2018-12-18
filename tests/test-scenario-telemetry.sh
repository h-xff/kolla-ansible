#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function test_scenario_telemetry_logged {
    # TODO(egonzalez): Add some tests
    echo "Test telemetry logged"
}

function test_scenario_telemetry {
    echo "Testing Scenario Telemetry"
    test_scenario_telemetry_logged > /tmp/logs/ansible/test-scenario-telemetry 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Scenario Telemetry failed. See ansible/test-scenario-telemetry for details"
    else
        echo "Successfully Scenario Telemetry. See ansible/test-scenario-telemetry for details"
    fi
    return $result
}

test_scenario_telemetry

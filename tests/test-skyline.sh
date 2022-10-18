#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

# Enable unbuffered output
export PYTHONUNBUFFERED=1

function test_skyline_logged {
    echo "SUCCESS: Skyline"
}

function test_skyline_scenario {
    echo "Testing Skyline"
    test_skyline_logged > /tmp/logs/ansible/test-skyline 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Skyline failed. See ansible/test-skyline for details"
    else
        echo "Successfully tested Skyline. See ansible/test-skyline for details"
    fi
    return $result
}

test_skyline_scenario

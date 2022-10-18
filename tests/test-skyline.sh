#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

# Enable unbuffered output
export PYTHONUNBUFFERED=1

function test_skyline_scenario {
    echo "Testing Skyline"
}

test_skyline_scenario

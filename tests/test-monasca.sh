#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function install_requirements {
    echo "TESTING: Install requirements"
    sudo -H pip install --ignore-installed -U "python-monascaclient"
}

function test_monasca_metrics {
    monasca metric-list
    monasca alarm-list
    monasca notification-list
}

function test_monasca_logs {
    # TODO
    echo "Write me"
}

function test_monasca_logged {
    . /etc/kolla/admin-openrc.sh
    install_requirements
    test_monasca_metrics
    test_monasca_logs
}

function test_monasca {
    echo "Testing Monasca"
    test_monasca_logged > /tmp/logs/ansible/test-monasca 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Scenario NFV failed. See ansible/test-monasca for details"
    else
        echo "Successfully tested Monasca. See ansible/test-monasca for details"
    fi
    return $result
}

test_monasca

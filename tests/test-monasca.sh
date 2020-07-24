#!/bin/bash

set -o xtrace
set -o errexit


function test_monasca {
    # Run Monasca Tempest plugin against deployment
    cd ~
    python3 -m venv tempest-venv

    mkdir /etc/tempest
    cat << EOT > /etc/tempest/tempest.conf
    [auth]
    admin_username = "$OS_USERNAME"
    admin_project_name = "$OS_PROJECT_NAME"
    admin_password = "$OS_PASSWORD"
    admin_domain_name = "$OS_PROJECT_DOMAIN_NAME"

    [identity]
    uri_v3 = "$OS_AUTH_URL"
    EOT

    source tempest-venv/bin/activate
    pip install tempest
    pip install monasca-tempest-plugin
    tempest init monasca_tempest
    # TODO(dszumski): A small number of these fail occasionally since InfluxDB doesn't always
    # immediately return dimensions after a metric is written. Need to patch Monasca Tempest
    # plugin.
    tempest run --workspace monasca_tempest --regex monasca_tempest_tests.tests.api

    # TODO(dszumski): Log tests are still a work in progress. Approximate list:
    # - openstack service create logs + endpoint (or add support to Tempest plugin for configuring it)
    # - openstack service create logs_search + endpoint (for Elastic)
    # - Support for configuring message field in logs (hardcoded in Tempest to message)
    # - Investigate single test which always fails

    # Run some CLI commands
    MONASCA_PROJECT_ID=$(openstack project list --user monasca-agent -f value -c ID)
    monasca metric-list --tenant-id "$MONASCA_PROJECT_ID"
    monasca alarm-list
    monasca notification-list
}

function test_monasca_logged {
    . /etc/kolla/admin-openrc.sh
    # Activate virtualenv to access Monasca client
    . ~/openstackclient-venv/bin/activate
    test_monasca
}

function test_monasca {
    echo "Testing Monasca"
    test_monasca_logged > /tmp/logs/ansible/test-monasca 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Monasca test failed. See ansible/test-monasca for details"
    else
        echo "Successfully tested Monasca. See ansible/test-monasca for details"
    fi
    return $result
}

test_monasca

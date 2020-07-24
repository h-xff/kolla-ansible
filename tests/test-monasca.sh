#!/bin/bash

set -o xtrace
set -o errexit
set -o nounset
set -o pipefail

function test_monasca {
    # Run Monasca Tempest plugin against deployment

    # TODO(dszumski): Investigate
    openstack role create monasca-user

    source tempest-venv/bin/activate
    pip install tempest
    # TODO(dszumski): Remove fork when patch is merged
    pip install git+https://github.com/stackhpc/monasca-tempest-plugin.git@feature/configuration
    tempest init monasca_tempest

    # Set Tempest user credentials. Note that we can't do this using env vars, since access is
    # blocked. We also can't write to /etc/tempest.
    cat >> ./monasca_tempest/etc/tempest.conf <<EOF
[auth]
admin_username=$(grep -Po 'export OS_USERNAME=\K.*' /etc/kolla/admin-openrc.sh)
admin_project_name=$(grep -Po 'export OS_PROJECT_NAME=\K.*' /etc/kolla/admin-openrc.sh)
admin_password=$(grep -Po 'export OS_PASSWORD=\K.*' /etc/kolla/admin-openrc.sh)
admin_domain_name=$(grep -Po 'export OS_PROJECT_DOMAIN_NAME=\K.*' /etc/kolla/admin-openrc.sh)

[identity]
uri_v3=$(grep -Po 'export OS_AUTH_URL=\K.*' /etc/kolla/admin-openrc.sh)

[monitoring]
log_query_message_field="log.message"
catalog_type_log_query="log-storage"
catalog_type_logs="logging"
log_uri_path="v2.0/logs"
log_api_max_log_size=10485760
log_project_id_path: _source, meta, tenantId
EOF

    # Run metrics tests
    # TODO(dszumski): A small number of these fail occasionally since InfluxDB doesn't always
    # immediately return dimensions after a metric is written. Need to patch Monasca Tempest
    # plugin.
    tempest run --workspace monasca_tempest --regex monasca_tempest_tests.tests.api

    # Run logging tests
    tempest run --workspace monasca_tempest --regex monasca_tempest_tests.tests.log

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
    result=$?
    if [[ $result != 0 ]]; then
        echo "Failed running Monasca tests"
        return $result
    fi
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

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
    # Check that the monitoring endpoints are registered
    openstack endpoint list -f value --service monitoring --interface internal -c URL
    openstack endpoint list -f value --service monitoring --interface public -c URL

    # Run some CLI commands
    MONASCA_PROJECT_ID=$(openstack project list --user monasca-agent -f value -c ID)
    monasca metric-list --tenant-id "$MONASCA_PROJECT_ID"
    monasca alarm-list
    monasca notification-list

    # Test the metric pipeline by waiting for some metrics to arrive from the
    # Monasca Agent. If the metric doesn't yet exist, nothing is returned.
    METRIC_STATS_CMD="monasca metric-statistics mem.free_mb --tenant-id $MONASCA_PROJECT_ID COUNT -1"
    for i in {1..60}; do sleep 1 && $METRIC_STATS_CMD | grep 'mem.free_mb' && break; done
}

function test_monasca_logs {
    # Check that the logging endpoints are registered
    openstack endpoint list -f value --service logging --interface internal -c URL
    openstack endpoint list -f value --service logging --interface public -c URL

    # Test the logging pipeline by waiting for some logs to arrive from
    # Fluentd into the Monasca Elasticsearch index
    # TODO: Use index name set in config

    # Test the metric pipeline by waiting for some metrics to arrive from the
    # Monasca Agent. If the metric doesn't yet exist, nothing is returned.
    # NOTE(dszumski): When querying logs via the Monasca Log API *is*
    # supported, we can replace this in favour of calling querying the Log API.
    ELASTICSEARCH_URL=$(sudo cat /etc/kolla/haproxy/haproxy.cfg | \
                      grep -m1 -a5 elasticsearch | grep bind | awk '{print $2}')
    for i in {1..60}; do sleep 1 && curl -s -X GET "$ELASTICSEARCH_URL/_cat/indices?v" | grep 'monasca-' && break; done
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
        echo "Monasca test failed. See ansible/test-monasca for details"
    else
        echo "Successfully tested Monasca. See ansible/test-monasca for details"
    fi
    return $result
}

test_monasca

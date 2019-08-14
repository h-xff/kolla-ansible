#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function test_ceph_components {
    sudo docker exec ceph-mgr-primary bash -c "ceph -s"
}

function test_ceph_logged {
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate
    test_ceph_components
}

function test_ceph {
    echo "Testing Ceph"
    log_file=/tmp/logs/ansible/test-ceph
    test_ceph_logged > $log_file 2>&1
    result=$?
    if [[ $result != 0 ]]; then
        echo "Testing Ceph failed. See ansible/test-ceph for details"
    else
        echo "Successfully tested Ceph. See ansible/test-ceph for details"
    fi
    return $result
}

test_ceph

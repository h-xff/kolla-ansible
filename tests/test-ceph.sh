#!/bin/bash

set -o xtrace
set -o errexit
set -o pipefail

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function test_ceph_components {
    sudo docker exec ceph-mgr-primary bash -c "ceph -s"
    sudo docker exec ceph-mgr-primary bash -c "ceph mds stat"
}

function test_ceph_manila {
    # Create share-type cephfs
    manila type-create cephfstype false
    # Create cephfs share
    manila create --share-type cephfstype --name cephshare1 cephfs 1
    # Print cephshare1
    manila show cephshare1
    # Check if cephshare1 status == available
    if ! manila show cephshare1 | awk '$2=="status" && $4=="available" {rc = 1}; END { exit !rc }'; then
        echo "FAILED: Manila share is not available"
        manila --debug show cephshare1
        return 1
    fi
    # List export locations
    manila share-export-location-list cephshare1
    # Create testuser and allow access to cephshare1
    manila access-allow cephshare1 cephx testuser
    # Dump testuser keyring to file
    sudo docker exec ceph-mgr-primary \
        ceph --name=client.manila --keyring=/etc/ceph/manila.keyring \
        auth get-or-create client.testuser -o /etc/ceph/testuser.keyring
    ls -l /etc/ceph
    sudo yum repolist
}

function test_ceph_logged {
    . /etc/kolla/admin-openrc.sh
    . ~/openstackclient-venv/bin/activate
    test_ceph_components
    test_ceph_manila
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

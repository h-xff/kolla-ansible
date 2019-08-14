#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function deploy_ceph_ansible {
    echo "Deploy ceph ansible"
}

deploy_ceph_ansible

#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function deploy_ceph {
    dnf install -y cephadm
    cephadm prepare-host
    mkdir -p /etc/ceph
    cephadm bootstrap --allow-fqdn-hostname --skip-monitoring-stack --skip-firewalld -—mon-ip $MON_IP
    cephadm shell -- ceph -s
}

deploy_ceph_ansible

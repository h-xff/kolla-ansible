#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function deploy_ceph_ansible {
    RAW_INVENTORY=/etc/kolla/inventory
    CEPH_ANSIBLE_DIR=${CEPH_ANSIBLE_DIR:-/usr/share/ceph-ansible}

    export ANSIBLE_ROLES_PATH="${ANSIBLE_ROLES_PATH}:${CEPH_ANSIBLE_DIR}/roles"
    export ANSIBLE_LIBRARY="${ANSIBLE_LIBRARY}:${CEPH_ANSIBLE_DIR}/library"
    export ANSIBLE_ACTION_PLUGINS="${ANSIBLE_ACTION_PLUGINS}:${CEPH_ANSIBLE_DIR}/plugins/actions"
    export ANSIBLE_CALLBACK_PLUGINS="${ANSIBLE_CALLBACK_PLUGINS}:${CEPH_ANSIBLE_DIR}/plugins/actions"

    tools/kolla-ansible -i ${RAW_INVENTORY} -vvvv deploy-ceph &> /tmp/logs/ansible/deploy-ceph
}

deploy_ceph_ansible

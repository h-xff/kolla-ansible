#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function deploy_ceph_ansible {
    RAW_INVENTORY=/etc/kolla/inventory

    export ANSIBLE_ROLES_PATH="${ANSIBLE_ROLES_PATH}:/usr/share/ceph-ansible/roles"
    export ANSIBLE_LIBRARY="${ANSIBLE_LIBRARY}:/usr/share/ceph-ansible/library"
    export ANSIBLE_ACTION_PLUGINS="${ANSIBLE_ACTION_PLUGINS}:/usr/share/ceph-ansible/plugins/actions"
    export ANSIBLE_CALLBACK_PLUGINS="${ANSIBLE_CALLBACK_PLUGINS}:/usr/share/ceph-ansible/plugins/actions"

    tools/kolla-ansible -i ${RAW_INVENTORY} -vvvv deploy-ceph &> /tmp/logs/ansible/deploy-ceph
}

deploy_ceph_ansible

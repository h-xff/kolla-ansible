#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function setup_ceph_ansible {
    # Prepare virtualenv for ceph-ansible deployment
    python3 -m venv --system-site-packages ~/ceph-venv
    ~/ceph-venv/bin/pip install -IU pip
    ~/ceph-venv/bin/pip install -Ir requirements.txt
    ~/ceph-venv/bin/pip install -IU selinux
    ~/ceph-venv/bin/pip show -f kolla-ansible
}

function deploy_ceph_ansible {
    RAW_INVENTORY=/etc/kolla/inventory
    CEPH_ANSIBLE_DIR=${CEPH_ANSIBLE_DIR:-/usr/share/ceph-ansible}
    KOLLA_ANSIBLE_DIR=${KOLLA_ANSIBLE_DIR:-/usr/share/kolla-ansible}

    . ~/ceph-venv/bin/activate
    export ANSIBLE_ROLES_PATH="${ANSIBLE_ROLES_PATH:-${KOLLA_ANSIBLE_DIR}/ansible/roles:${CEPH_ANSIBLE_DIR}/roles}"
    export ANSIBLE_LIBRARY="${ANSIBLE_LIBRARY:-${KOLLA_ANSIBLE_DIR}/ansible/library:${CEPH_ANSIBLE_DIR}/library}"
    export ANSIBLE_ACTION_PLUGINS="${ANSIBLE_ACTION_PLUGINS:-${KOLLA_ANSIBLE_DIR}/ansible/action_plugins:${CEPH_ANSIBLE_DIR}/plugins/actions}"
    export ANSIBLE_CALLBACK_PLUGINS="${ANSIBLE_CALLBACK_PLUGINS:-${KOLLA_ANSIBLE_DIR}/ansible/action_plugins:${CEPH_ANSIBLE_DIR}/plugins/callback}"
    export ANSIBLE_FILTER_PLUGINS="${ANSIBLE_FILTER_PLUGINS:-${KOLLA_ANSIBLE_DIR}/ansible/filter_plugins:${CEPH_ANSIBLE_DIR}/plugins/filter}"

    cp site-container.yml.sample site-container.yml
    ansible-playbook -i ${RAW_INVENTORY} -e @${KOLLA_ANSIBLE_DIR}/ansible/group_vars/all.yml -e @/etc/kolla/globals.yml -vvv site-container.yml --skip-tags=with_pkg &> /tmp/logs/ansible/deploy-ceph
}

setup_ceph_ansible
deploy_ceph_ansible

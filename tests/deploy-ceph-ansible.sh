#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function setup_ceph_ansible {
    # Prepare virtualenv for ceph-ansible deployment
    virtualenv ~/ceph-venv
    ~/ceph-venv/bin/pip install -U pip
    ~/ceph-venv/bin/pip install -r ${CEPH_ANSIBLE_DIR}/requirements.txt
    ~/ceph-venv/bin/pip install -U selinux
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

    ls -l /usr/lib/python2.7/site-packages/kolla_ansible/ &> /tmp/logs/ansible/deploy-ceph
    python ${KOLLA_ANSIBLE_DIR}/ansible/filter_plugins/address.py &> /tmp/logs/ansible/deploy-ceph
    tools/kolla-ansible -i ${RAW_INVENTORY} -vvv deploy-ceph &> /tmp/logs/ansible/deploy-ceph
}

setup_ceph_ansible
deploy_ceph_ansible

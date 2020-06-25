#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function setup_ceph_ansible {
    # Prepare virtualenv for ceph-ansible deployment
    python3 -m venv --system-site-packages ~/ceph-venv
    if [[ "$IS_UPGRADE" == "True" ]]; then
        git checkout $CEPH_PREVIOUS_RELEASE
    fi
    ~/ceph-venv/bin/pip install -Ir requirements.txt
    ~/ceph-venv/bin/pip install -IU selinux
}

# TODO(mnasiadka): revert back to using ansible_python_interpreter=auto when
# ansible bug #70168 is fixed (2.9.11 probably)
function deploy_ceph_ansible {
    RAW_INVENTORY=/etc/kolla/ceph-inventory

    . ~/ceph-venv/bin/activate

    if [[ "$IS_UPGRADE" == "True" ]]; then
        ansible-playbook -i ${RAW_INVENTORY} -e ceph_docker_image_tag=$CEPH_PREVIOUS_TAG -e ansible_python_interpreter=$PYTHON_INTERPRETER -e @/etc/kolla/ceph-ansible.yml -vvv site-container.yml --skip-tags=with_pkg &> /tmp/logs/ansible/deploy-ceph
        git checkout $CEPH_RELEASE
        ~/ceph-venv/bin/pip install -Ir requirements.txt
        cp site-container.yml.sample site-container.yml
        ansible-playbook -i ${RAW_INVENTORY} -e ansible_python_interpreter=$PYTHON_INTERPRETER -e @/etc/kolla/ceph-ansible.yml -vvv infrastructure-playbooks/rolling_update.yml -e ireallymeanit=yes --skip-tags=with_pkg &> /tmp/logs/ansible/deploy-ceph
    else
        cp site-container.yml.sample site-container.yml
        ansible-playbook -i ${RAW_INVENTORY} -e ansible_python_interpreter=$PYTHON_INTERPRETER -e @/etc/kolla/ceph-ansible.yml -vvv site-container.yml --skip-tags=with_pkg &> /tmp/logs/ansible/deploy-ceph
    fi
}

setup_ceph_ansible
deploy_ceph_ansible

#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function deploy {
    RAW_INVENTORY=/etc/kolla/inventory

    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate

    #TODO(inc0): Post-deploy complains that /etc/kolla is not writable. Probably we need to include become there
    sudo chmod -R 777 /etc/kolla
    # generate self-signed certificates for the optional internal TLS tests
    if [[ "$TLS_ENABLED" = "True" ]]; then
        kolla-ansible -i ${RAW_INVENTORY} -vvv certificates > /tmp/logs/ansible/certificates
    fi
    # Actually do the deployment
    kolla-ansible -i ${RAW_INVENTORY} -vvv prechecks &> /tmp/logs/ansible/deploy-prechecks
    set +e
    kolla-ansible -i ${RAW_INVENTORY} -vvv pull -t common &> /tmp/logs/ansible/pull
    sudo podman pull ${PODMAN_REPO}/openstack.kolla/cron:master-rocky-9 >> /tmp/logs/ansible/deploy 2>&1
    curl -L -v https://${PODMAN_REPO}/v2 >> /tmp/logs/ansible/deploy 2>&1
    curl -L -v https://${PODMAN_REPO}/v2/ >> /tmp/logs/ansible/deploy 2>&1
    #kolla-ansible -i ${RAW_INVENTORY} -vvv deploy &> /tmp/logs/ansible/deploy
    #kolla-ansible -i ${RAW_INVENTORY} -vvv post-deploy &> /tmp/logs/ansible/post-deploy

    #if [[ $HAS_UPGRADE == 'no' ]]; then
    #    kolla-ansible -i ${RAW_INVENTORY} -vvv validate-config &> /tmp/logs/ansible/validate-config
    #fi
}


deploy

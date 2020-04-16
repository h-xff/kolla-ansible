#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function deploy {
    RAW_INVENTORY=/etc/kolla/inventory

    #TODO(inc0): Post-deploy complains that /etc/kolla is not writable. Probably we need to include become there
    sudo chmod -R 777 /etc/kolla
    # generate self-signed certificates for the optional internal TLS tests
    kolla-ansible -i ${RAW_INVENTORY} -vvv certificates > /tmp/logs/ansible/certificates

    kolla-ansible -i ${RAW_INVENTORY} -vvv prechecks &> /tmp/logs/ansible/deploy-prechecks
    kolla-ansible -i ${RAW_INVENTORY} -vvv pull &> /tmp/logs/ansible/pull

    # deploy haproxy and lets encrypt containers
    kolla-ansible -i ${RAW_INVENTORY} -vvv deploy -t loadbalancer &> /tmp/logs/ansible/deploy-loadbalancer
    kolla-ansible -i ${RAW_INVENTORY} -vvv deploy -t letsencrypt &> /tmp/logs/ansible/deploy-letsencrypt

    # move the old root certificate, used for other certificates (like rabbit)
    mv /etc/kolla/certificates/ca/root.crt /etc/kolla/certificates/ca/self-signed-root.crt

    # store the pebble root certificate
    curl -k -s -o /etc/kolla/certificates/ca/root.crt -v https://127.0.0.1:15000/roots/0

    # deploy rest of the containers
    kolla-ansible -i ${RAW_INVENTORY} -vvv deploy  -e "enable_loadbalancer=false" -e "enable_letsencrypt=false"  &> /tmp/logs/ansible/deploy

    kolla-ansible -i ${RAW_INVENTORY} -vvv post-deploy &> /tmp/logs/ansible/post-deploy
    kolla-ansible -i ${RAW_INVENTORY} -vvv check &> /tmp/logs/ansible/check-deploy
}


deploy

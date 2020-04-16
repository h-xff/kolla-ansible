#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1


function deploy {
    echo "#################################################"
    echo "${OS_CACERT}"
    env
    find /etc/kolla/
    echo "#################################################"
    RAW_INVENTORY=/etc/kolla/inventory

    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate

    #TODO(inc0): Post-deploy complains that /etc/kolla is not writable. Probably we need to include become there
    sudo chmod -R 777 /etc/kolla
    # generate self-signed certificates for the optional internal TLS tests
    kolla-ansible -i ${RAW_INVENTORY} -vvv certificates > /tmp/logs/ansible/certificates

    kolla-ansible -i ${RAW_INVENTORY} -vvv prechecks &> /tmp/logs/ansible/deploy-prechecks
    kolla-ansible -i ${RAW_INVENTORY} -vvv pull &> /tmp/logs/ansible/pull

    # deploy haproxy and lets encrypt containers
    kolla-ansible -i ${RAW_INVENTORY} -vvv deploy -t loadbalancer &> /tmp/logs/ansible/deploy-loadbalancer
    kolla-ansible -i ${RAW_INVENTORY} -vvv deploy -t letsencrypt &> /tmp/logs/ansible/deploy-letsencrypt

    # To get our testing code to use Pebble without HTTPS errors
    # we need to obtain pebble.minica.pem CA certificate and inject
    # to containers.
    #
    # https://github.com/letsencrypt/pebble/tree/main/test/certs
    curl -L -o /etc/kolla/certificates/ca/pebble-minica.crt https://raw.githubusercontent.com/letsencrypt/pebble/main/test/certs/pebble.minica.pem

    # Every time pebble start generate
    # CA Root and Intermediate Certificates
    #
    # Note that the CA's root and intermediate certificates are
    # regenerated on every launch. They can be retrieved by a GET request
    # to https://localhost:15000/roots/0 and https://localhost:15000/intermediates/0
    # respectively.
    #
    # https://github.com/letsencrypt/pebble/tree/main

    curl -k -s -o /etc/kolla/certificates/ca/pebble.crt -v https://127.0.0.1:15000/roots/0

    # Combine ca certs to one file 
    # 
    # NOTE (kevko): Normally this is not needed, but zuul have a test-dashboard.sh
    # script to verify dashboard, as I don't want to modify test-dashboard.sh script
    # and add conditional which cacert should be used, let's just combine these cacerts.

    echo "#################################################"
    echo "${OS_CACERT}"
    env
    find /etc/kolla/

    cat /etc/kolla/certificates/ca/pebble-minica.crt >> ${OS_CACERT}
    cat /etc/kolla/certificates/ca/pebble.crt >> ${OS_CACERT}

    rm -f /etc/kolla/certificates/ca/pebble-minica.crt
    rm -f /etc/kolla/certificates/ca/pebble.crt

    # deploy the containers
    kolla-ansible -i ${RAW_INVENTORY} -vvv deploy  &> /tmp/logs/ansible/deploy

    kolla-ansible -i ${RAW_INVENTORY} -vvv post-deploy &> /tmp/logs/ansible/post-deploy
}


deploy

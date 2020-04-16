#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function init_pebble {

    sudo echo "[i] Pulling letsencrypt/pebble" > /tmp/logs/ansible/letsencrypt-scenario
    sudo docker pull letsencrypt/pebble &>> /tmp/logs/ansible/letsencrypt-scenario

    sudo echo "[i] Force removing old pebble container" &>> /tmp/logs/ansible/letsencrypt-scenario
    sudo docker rm -f pebble &>> /tmp/logs/ansible/letsencrypt-scenario

    sudo echo "[i] Run new pebble container" &>> /tmp/logs/ansible/letsencrypt-scenario
    sudo docker run --name pebble --rm -d -e "PEBBLE_VA_NOSLEEP=1" -e "PEBBLE_VA_ALWAYS_VALID=1" --net=host letsencrypt/pebble &>> /tmp/logs/ansible/letsencrypt-scenario

    sudo echo "[i] Wait for pebble container be up" &>> /tmp/logs/ansible/letsencrypt-scenario
    # wait until pebble starts
    while ! sudo docker logs pebble | grep -q "Listening on"; do
        sleep 1
    done
    sudo echo "[i] Wait for pebble container done" &>> /tmp/logs/ansible/letsencrypt-scenario

    sudo echo "[i] Pebble container logs" &>> /tmp/logs/ansible/letsencrypt-scenario
    sudo docker logs pebble &>> /tmp/logs/ansible/letsencrypt-scenario
}

function pebble_cacert {
    mkdir -p /etc/kolla/certificates
    chmod 0770 /etc/kolla/certificates

    mkdir -p /etc/kolla/certificates/ca
    chmod 0770 /etc/kolla/certificates/ca

    # To get our testing code to use Pebble without HTTPS errors
    # we need to obtain pebble.minica.pem CA certificate and inject
    # to containers.
    #
    # https://github.com/letsencrypt/pebble/tree/main/test/certs
    sudo echo "[i] Download pebble-minica.crt from https://raw.githubusercontent.com/letsencrypt/pebble/main/test/certs/pebble.minica.pem" &>> /tmp/logs/ansible/letsencrypt-scenario
    curl -L -o /etc/kolla/certificates/ca/pebble-minica.crt https://raw.githubusercontent.com/letsencrypt/pebble/main/test/certs/pebble.minica.pem &>> /tmp/logs/ansible/letsencrypt-scenario

    # Every time pebble start generate
    # CA Root and Intermediate Certificates
    #
    # Note that the CA's root and intermediate certificates are
    # regenerated on every launch. They can be retrieved by a GET request
    # to https://localhost:15000/roots/0 and https://localhost:15000/intermediates/0
    # respectively.
    #
    # https://github.com/letsencrypt/pebble/tree/main

    sudo echo "[i] Download CA root and Intermediate Certificates from  https://127.0.0.1:15000/roots/0" &>> /tmp/logs/ansible/letsencrypt-scenario
    curl -k -s -o /etc/kolla/certificates/ca/pebble.crt -v https://127.0.0.1:15000/roots/0 &>> /tmp/logs/ansible/letsencrypt-scenario

    # Combine ca certs to one file 
    # 
    # NOTE (kevko): Normally this is not needed, but zuul have a test-dashboard.sh
    # script to verify dashboard, as I don't want to modify test-dashboard.sh script
    # and add conditional which cacert should be used, let's just combine these cacerts.


    sudo echo "[i] Combine all certs to /etc/kolla/certificates/ca/root.pem" &>> /tmp/logs/ansible/letsencrypt-scenario
    cat /etc/kolla/certificates/ca/pebble-minica.crt >> /etc/kolla/certificates/ca/root.pem
    cat /etc/kolla/certificates/ca/pebble.crt >> /etc/kolla/certificates/ca/root.pem

    rm -f /etc/kolla/certificates/ca/pebble-minica.crt
    rm -f /etc/kolla/certificates/ca/pebble.crt
    find /etc/kolla/certificates &>> /tmp/logs/ansible/letsencrypt-scenario
}

function deploy {

    RAW_INVENTORY=/etc/kolla/inventory

    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate

    #TODO(inc0): Post-deploy complains that /etc/kolla is not writable. Probably we need to include become there
    sudo chmod -R 777 /etc/kolla

    sudo echo "[i] Run kolla-ansible prechecks" &>> /tmp/logs/ansible/letsencrypt-scenario
    kolla-ansible -i ${RAW_INVENTORY} -vvv prechecks &>> /tmp/logs/ansible/letsencrypt-scenario
    sudo echo "[i] Run kolla-ansible pull" &>> /tmp/logs/ansible/letsencrypt-scenario
    kolla-ansible -i ${RAW_INVENTORY} -vvv pull &>> /tmp/logs/ansible/letsencrypt-scenario
    sudo echo "[i] Run kolla-ansible deploy" &>> /tmp/logs/ansible/letsencrypt-scenario
    kolla-ansible -i ${RAW_INVENTORY} -vvv deploy &>> /tmp/logs/ansible/letsencrypt-scenario
    sudo echo "[i] Run kolla-ansible post-deploy" &>> /tmp/logs/ansible/letsencrypt-scenario
    kolla-ansible -i ${RAW_INVENTORY} -vvv post-deploy &>> /tmp/logs/ansible/letsencrypt-scenario
}

function stop_pebble {
    sudo echo "[i] Stop pebble container" &>> /tmp/logs/ansible/letsencrypt-scenario
    sudo docker logs pebble &>> /tmp/logs/ansible/letsencrypt-scenario
    sudo echo "[i] Remove pebble container" &>> /tmp/logs/ansible/letsencrypt-scenario
    sudo docker rm -f pebble &>> /tmp/logs/ansible/letsencrypt-scenario
}

function check_internal_fqdn {
    sudo echo "[i] Ping internal fqdn" &>> /tmp/logs/ansible/letsencrypt-scenario
    ping -c 5 kolla.example.com &>> /tmp/logs/ansible/letsencrypt-scenario
}

check_internal_fqdn
init_pebble
pebble_cacert
deploy
stop_pebble

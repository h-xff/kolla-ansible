#!/bin/bash

set -o xtrace
set -o errexit

# Enable unbuffered output for Ansible in Jenkins.
export PYTHONUNBUFFERED=1

function init_pebble {

    sudo echo "[i] Pulling letsencrypt/pebble" > /tmp/logs/ansible/certificates
    sudo docker pull letsencrypt/pebble &>> /tmp/logs/ansible/certificates

    sudo echo "[i] Force removing old pebble container" &>> /tmp/logs/ansible/certificates
    sudo docker rm -f pebble &>> /tmp/logs/ansible/certificates

    sudo echo "[i] Run new pebble container" &>> /tmp/logs/ansible/certificates
    sudo docker run --name pebble --rm -d -e "PEBBLE_VA_NOSLEEP=1" -e "PEBBLE_VA_ALWAYS_VALID=1" --net=host letsencrypt/pebble &>> /tmp/logs/ansible/certificates

    sudo echo "[i] Wait for pebble container be up" &>> /tmp/logs/ansible/certificates
    # wait until pebble starts
    while ! sudo docker logs pebble | grep -q "Listening on"; do
        sleep 1
    done
    sudo echo "[i] Wait for pebble container done" &>> /tmp/logs/ansible/certificates

    sudo echo "[i] Pebble container logs" &>> /tmp/logs/ansible/certificates
    sudo docker logs pebble &>> /tmp/logs/ansible/certificates
}

function pebble_cacert {

    sudo docker cp pebble:/test/certs/pebble.minica.pem /etc/kolla/certificates/ca/pebble-root.crt
    sudo curl -k -s -o /etc/kolla/certificates/ca/pebble.crt -v https://127.0.0.1:15000/roots/0
}

function certificates {

    RAW_INVENTORY=/etc/kolla/inventory
    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate

    # generate self-signed certificates for the optional internal TLS tests
    if [[ "$TLS_ENABLED" = "True" ]]; then
        kolla-ansible -i ${RAW_INVENTORY} -vvv certificates > /tmp/logs/ansible/certificates
        if [[ -e "/etc/debian_version" ]]; then
            echo "[i] /etc/debian_version exists" >> /tmp/logs/ansible/certificates 2>&1
            sudo mkdir -p /usr/local/share/ca-certificates/kolla
            sudo find /etc/kolla/certificates/ca/ -type f -exec cp {} /usr/local/share/ca-certificates/kolla/ \;
            sudo update-ca-certificates >> /tmp/logs/ansible/certificates 2>&1
        elif [[ -e "/etc/redhat-release" || -e "/etc/openEuler-release" ]]; then
            echo "[i] /etc/redhat-release or /etc/openEuler-release exists" >> /tmp/logs/ansible/certificates
            sudo find /etc/kolla/certificates/ca/ -type f -exec cp {} /etc/pki/ca-trust/source/anchors/ \;
            sudo update-ca-trust >> /tmp/logs/ansible/certificates 2>&1
        else
            echo "[i] Something other" >> /tmp/logs/ansible/certificates
            ls -la /etc/ >> /tmp/logs/ansible/certificates
        fi
    fi
    if [[ "$LE_ENABLED" = "True" ]]; then
        init_pebble
        pebble_cacert
    fi

    #TODO(inc0): Post-deploy complains that /etc/kolla is not writable. Probably we need to include become there
    sudo chmod -R 777 /etc/kolla
}


function deploy {

    RAW_INVENTORY=/etc/kolla/inventory
    source $KOLLA_ANSIBLE_VENV_PATH/bin/activate

    #TODO(inc0): Post-deploy complains that /etc/kolla is not writable. Probably we need to include become there
    sudo chmod -R 777 /etc/kolla

    certificates

    # Actually do the deployment
    kolla-ansible -i ${RAW_INVENTORY} -vvv prechecks &> /tmp/logs/ansible/deploy-prechecks
    kolla-ansible -i ${RAW_INVENTORY} -vvv pull &> /tmp/logs/ansible/pull
    kolla-ansible -i ${RAW_INVENTORY} -vvv deploy &> /tmp/logs/ansible/deploy
    if [[ $HAS_UPGRADE == 'yes' ]]; then
        kolla-ansible -i ${RAW_INVENTORY} -vvv post-deploy &> /tmp/logs/ansible/post-deploy
        cp /etc/kolla/admin-openrc.sh /etc/kolla/${TEST_PROJECT_NAME}-openrc.sh
        sed -i "s/export OS_PROJECT_NAME='admin'/export OS_PROJECT_NAME='${TEST_PROJECT_NAME}'/g" /etc/kolla/${TEST_PROJECT_NAME}-openrc.sh
        sed -i "s/export OS_TENANT_NAME='admin'/export OS_TENANT_NAME='${TEST_PROJECT_NAME}'/g" /etc/kolla/${TEST_PROJECT_NAME}-openrc.sh
        sed -i "s/export OS_USERNAME='admin'/export OS_USERNAME='${TEST_PROJECT_NAME}'/g" /etc/kolla/${TEST_PROJECT_NAME}-openrc.sh
        sed -i "s/\(export OS_PASSWORD=\)\(.*\)/\1'${TEST_PROJECT_PASS}'/g" /etc/kolla/${TEST_PROJECT_NAME}-openrc.sh
    else
        # Admin project
        kolla-ansible -i ${RAW_INVENTORY} -vvv post-deploy &> /tmp/logs/ansible/post-deploy

        . /etc/kolla/admin-openrc.sh

        # Additional testing project
        kolla-ansible -i ${RAW_INVENTORY} -vvv post-deploy -e init_project="${TEST_PROJECT_NAME}" -e init_project_username="${TEST_PROJECT_USER}" -e init_project_password="${TEST_PROJECT_PASS}" -e init_project_roles="${TEST_PROJECT_ROLES}" &>> /tmp/logs/ansible/post-deploy
    fi

    if [[ $HAS_UPGRADE == 'no' ]]; then
        kolla-ansible -i ${RAW_INVENTORY} -vvv validate-config &> /tmp/logs/ansible/validate-config
    fi
}


deploy

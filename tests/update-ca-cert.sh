#!/bin/bash

set -o xtrace
set -o errexit

function update_ca_cert_logged {
    sudo docker logs pebble
    # update environment variables
    sudo echo "export OS_CACERT=/tmp/combined_cert.pem" >> /etc/kolla/admin-openrc.sh
    sudo echo "export OS_AUTH_URL=https://primary:35357/v3" >> /etc/kolla/admin-openrc.sh

    cat /etc/kolla/admin-openrc.sh
}

function update_ca_cert {
    echo "Update CA Cert"
    update_ca_cert_logged &> /tmp/logs/ansible/update-ca-cert
}

update_ca_cert

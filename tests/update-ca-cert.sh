#!/bin/bash

set -o xtrace
set -o errexit

function update_ca_cert_logged {
    curl -k -s -o /tmp/root.crt -v https://${PEBBLE_HOST}:15000/roots/0
    curl -k -s -o /tmp/intermediate.crt https://${PEBBLE_HOST}:15000/intermediates/0

    sudo cat /tmp/root.crt /tmp/intermediate.crt > /tmp/combined_cert.pem

    sudo rm /tmp/root.crt

    sudo rm /tmp/intermediate.crt

    sudo echo "export OS_CACERT=/tmp/combined_cert.pem" >> /etc/kolla/admin-openrc.sh

    cat /etc/kolla/admin-openrc.sh
}

function update_ca_cert {
    echo "Update CA Cert"
    update_ca_cert_logged &> /tmp/logs/ansible/update-ca-cert
}

update_ca_cert

#!/bin/bash

set -o xtrace
set -o errexit

function init_pebble_logged {
    sudo docker pull letsencrypt/pebble

    # clean up old containers
    sudo docker stop pebble || true && docker rm pebble || true

    sudo docker run --name pebble --rm -d -e "PEBBLE_VA_NOSLEEP=1" -e "PEBBLE_VA_ALWAYS_VALID=1" --net=host letsencrypt/pebble

    # wait until pebble starts
    while ! sudo docker logs pebble | grep -q "Listening on";
    do
        sleep 1
    done

    sudo docker logs pebble

    curl -k -s -o /tmp/root.crt -v https://127.0.0.1:15000/roots/0
    curl -k -s -o /tmp/intermediate.crt https://127.0.0.1:15000/intermediates/0

    cat /tmp/root.crt /tmp/intermediate.crt > /tmp/pebble_cacert.pem

    cat /tmp/pebble_cacert.pem

    rm /tmp/root.crt

    rm /tmp/intermediate.crt
}

function init_pebble {
    echo "Initialising Pebble"
    init_pebble_logged &> /tmp/logs/ansible/start-pebble
}

init_pebble

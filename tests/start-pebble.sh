#!/bin/bash

set -o xtrace
set -o errexit

function init_pebble_logged {
    sudo docker pull letsencrypt/pebble

    sudo docker run --name --rm pebble -d -e "PEBBLE_VA_NOSLEEP=1" -p 5002:5002 -p 14000:14000 -p 15000:15000 -p 8055:8055 letsencrypt/pebble

    sleep 1m

    sudo docker logs pebble
}

function init_pebble {
    echo "Initialising Pebble"
    init_pebble_logged &> /tmp/logs/ansible/start-pebble
}

init_pebble

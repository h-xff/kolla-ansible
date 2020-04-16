#!/bin/bash

set -o xtrace
set -o errexit

function stop_pebble_logged {
    sudo rm /tmp/combined_cert.pem

    sudo docker logs pebble

    sudo docker stop pebble
}

function stop_pebble {
    echo "Stoppinging Pebble"
    stop_pebble_logged &> /tmp/logs/ansible/stop-pebble
}

stop_pebble

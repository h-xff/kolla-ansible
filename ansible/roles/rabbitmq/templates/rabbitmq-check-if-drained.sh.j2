#!/usr/bin/env bash

set -euo pipefail

# Accept duration as first argument
# default to 600 seconds (10 minutes)

MAX_DURATION="${1:-600}"
INTERVAL=30
START_TIME=$(date +%s)

while true; do
    rabbitmq_node_name=$(rabbitmqctl status | grep "Node name" | awk -F ':' '{print $2}' | sed -e 's/^\ *//g')

    leader_count=0
    total=0

    for q in $(rabbitmqctl list_queues name type -q | awk '$2 == "quorum" { print $1 }'); do
        leader=$(rabbitmq-diagnostics quorum_status --vhost / "$q" 2>/dev/null | grep -i leader | awk '{print $2}')
        if [[ -n "${leader}" ]]; then
            if [[ "${leader}" == "${RABBITMQ_NODE_NAME}" ]]; then
                ((leader_count++))
            fi
        else
            echo "Warning: Unable to get leader for queue: ${q}"
        fi
        total=$((total+1))
    done

    echo "RabbitMQ node: ${rabbitmq_node_name}"
    echo "Total quorum queues checked: ${total}"
    echo "Queues led by this host: ${leader_count}"

    if [[ "${leader_count}" -gt 0 ]]; then
        echo "This host is currently a leader for some quorum queues. Drain is required."
    else
        echo "Drained was successful. This host does not hold leadership for any quorum queue."
        exit 0
    fi

    now=$(date +%s)
    elapsed=$((now - START_TIME))
    if [ "${elapsed}" -ge "${MAX_DURATION}" ]; then
        echo "Timeout reached: draining did not complete within ${MAX_DURATION} seconds."
        exit 1
    fi

    sleep "$INTERVAL"
done

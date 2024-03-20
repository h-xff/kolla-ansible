#!/bin/bash

source /home/rally/kolla.rc

mkdir -p /home/rally/.rally/reports

if ! rally deployment list | grep -q kolla; then
    rally deployment create --fromenv --name=kolla
fi

if ! rally verify list | grep -q tempest-verifier; then
    if rally verify list-verifiers | grep -q tempest-verifier; then
        VERIFIER_ID=$(rally verify list-verifiers | grep tempest-verifier | awk '{print $2}')
        rally verify start --id ${VERIFIER_ID} --pattern tempest.api.compute.images.test_list_image_filters.ListImageFiltersTestJSON.test_list_images_with_detail_filter_by_server_ref
    else
        rally verify create-verifier --type tempest --name tempest-verifier
        rally verify start --id ${VERIFIER_ID} --pattern tempest.api.compute.images.test_list_image_filters.ListImageFiltersTestJSON.test_list_images_with_detail_filter_by_server_ref
    fi
fi

if rally verify list | grep -q tempest-verifier; then
    VERIFICATION=$(rally verify list | grep tempest-verifier | tail -n 1  | awk '{print $2}')
    rally verify report --type html --to /home/rally/.rally/reports/tempest.html --uuid ${VERIFICATION}
fi

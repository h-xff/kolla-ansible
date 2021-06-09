#!/usr/bin/env python3

# Kolla Ansible fluentd tests.
# Uses py.test and TestInfra.

import pytest

TSV_LOG_FILE = '/var/log/kolla/fluentd/fluentd-tsv-logger.log'


def validate_fluentd(programs, unmatched):
    expected = {
        'apache-error', 'neutron-openvswitch-agent',
        'keystone-apache-admin-access', 'nova-conductor', 'keystone',
        'nova-manage', 'nova-metadata-access', 'glance-api', 'nova-scheduler',
        'nova-compute', 'heat-api-error', 'nova-api-error',
        'keystone-apache-public-access', 'neutron-l3-agent',
        'neutron-metadata-agent', 'neutron-server', 'nova-api',
        'heat-api-access', 'keystone-apache-public-error', 'horizon-access',
        'nova-api-access', 'rabbit', 'neutron-dhcp-agent',
        'keystone-apache-admin-error', 'placement-api-access',
        'heat-api-cfn-access', 'heat-api', 'heat-engine', 'nova-novncproxy',
        'heat-api-cfn', 'mariadb', 'fluent', 'nova-metadata-error', 'haproxy',
        'glance-tls-proxy', 'neutron-tls-proxy'
    }
    missing = expected - programs
    assert not missing, "Missing programs: %s" % ", ".join(missing)
    assert not unmatched, "Unmatched events: %s" % ", ".join(unmatched)


def test_fluentd(host):
    with host.sudo():
        tsv_file = host.file(TSV_LOG_FILE)
        assert tsv_file.exists
        tsv = tsv_file.content_string

    programs = set()
    unmatched = set()
    for line in tsv.splitlines():
        values = line.split('\t')
        try:
            tag, hostname, programname = values
        except:
            print("Unable to parse line", line)
            pass
        else:
            tag = tag.strip()
            programname = programname.strip()
            if tag == 'unmatched':
                unmatched.add(programname)
            if programname:
                programs.add(programname)
    print("Programs", programs)
    print("Unmatched", unmatched)
    validate_fluentd(programs, unmatched)


def test_failure(host):
    host.check_output("/bin/bash tests/check-failure.sh")


def test_configs(host):
    host.check_output("/bin/bash tests/check-configs.sh")


def test_logs(host):
    host.check_output("/bin/bash tests/check-logs.sh")

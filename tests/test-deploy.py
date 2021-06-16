#!/usr/bin/env python3

# Kolla Ansible fluentd tests.
# Uses py.test and TestInfra.


def test_failure(host):
    host.check_output("/bin/bash tests/check-failure.sh")


def test_configs(host):
    host.check_output("/bin/bash tests/check-config.sh")


def test_logs(host):
    host.check_output("/bin/bash tests/check-logs.sh")

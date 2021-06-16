#!/usr/bin/env python3

# Licensed under the Apache License, Version 2.0 (the "License"); you may
# not use this file except in compliance with the License. You may obtain
# a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS, WITHOUT
# WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied. See the
# License for the specific language governing permissions and limitations
# under the License.

# Kolla Ansible post-deployment tests.
# Uses py.test and TestInfra.


def test_failure(host):
    host.check_output("/bin/bash tests/check-failure.sh")


def test_configs(host):
    host.check_output("/bin/bash tests/check-config.sh")


def test_logs(host):
    host.check_output("/bin/bash tests/check-logs.sh")

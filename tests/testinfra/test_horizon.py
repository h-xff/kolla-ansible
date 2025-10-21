# Copyright 2018 Red Hat, Inc.
#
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

from util import take_screenshots

def test_horizon_screenshot(host):

    shots = (
        ('https://api.sms-lab.cloud', None, 'horizon-main-page.png'),
        ('https://api.sms-lab.cloud/auth/login', None, 'horizon-after-login.png')
    )

    take_screenshots(host, shots)

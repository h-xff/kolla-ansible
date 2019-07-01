# Copyright 2019 Radosław Piliszek (yoctozepto)
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.


def is_including_nova_computes(compute_services, nova_compute_hosts):
    lookup_dict = {}
    for service in compute_services:
        lookup_dict[service['Host']] = service

    for host in nova_compute_hosts:
        host_service = lookup_dict.get(host)
        if host_service is None \
                or host_service['State'] is not 'up' \
                or host_service['Status'] is not 'enabled':
            return False

    return True


class TestModule(object):
    ''' Nova tests '''

    def tests(self):
        return {
            'including_nova_computes': is_including_nova_computes,
        }

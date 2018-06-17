#!/usr/bin/env python

# Copyright 2018 Maciej Kucia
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

from ansible import errors


class FilterModule(object):
    """IP addresses filters"""

    def filters(self):
        return {
            'kolla_first_intf_address': self.kolla_first_intf_address
        }

    @staticmethod
    def kolla_first_intf_address(interface):
        """returns ip address on interface

        If ipv4 is not available then first global ipv6 address is returned
        """
        def _filter_addresses(_interface):
            return [i for i in _interface['ipv6'] if i['scope'] == 'global']
        try:
            return interface['ipv4']['address']
        except KeyError:
            try:
                return next(_filter_addresses(interface))['address']
            except KeyError:
                raise errors.AnsibleFilterError('No available address')

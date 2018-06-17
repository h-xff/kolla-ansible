#!/usr/bin/env python
class FilterModule(object):
    def filters(self):
        return {
            'kolla_first_intf_address': self.first_intf_address
        }

    def first_intf_address(self, interface):
        """ returns ip address on interface. If ipv4 is not available then first global ipv6 address is returned"""
        def _filter_addresses(_interface):
            return [i for i in _interface['ipv6'] if i['scope'] == 'global']
        try:
            return interface['ipv4']['address']
        except KeyError:
            try:
                return next(_filter_addresses(interface))['address']
            except KeyError:
                return ''

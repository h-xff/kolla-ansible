#!/usr/bin/env python

# Copyright 2018 Samsung Electronics Co., Ltd.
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

from oslotest import base

from kolla_ansible.cmd.genpwd import genpwd
from kolla_ansible.cmd.genpwd import KOLLA_PASSWORDS_SCHEMAS


class GenpwdTest(base.BaseTestCase):

    def test_schema_keys(self):
        schemas = {
            'type1': {
                'skip': lambda _: False,
                'generator': lambda: 'type1',
                'keys': ['regular_password']
            },
            'type2': {
                'skip': lambda _: False,
                'generator': lambda: 'type2',
                'keys': ['irregular_password']
            },
            'DEFAULT': {
                'skip': lambda _: False,
                'generator': lambda: 'type3',
                'keys': []
            }
        }
        passwords = {
            'regular_password': None,
            'irregular_password': None,
            'default_password': None,
        }
        expected = {
            'regular_password': 'type1',
            'irregular_password': 'type2',
            'default_password': 'type3',
        }
        genpwd(passwords, schemas=schemas)
        self.assertEqual(expected, passwords)

    def test_skipping(self):
        schemas = {
            'type1': {
                'skip': lambda _: True,
                'keys': ['p1']
            },
            'type2': {
                'skip': lambda _: False,
                'generator': lambda: 'changed',
                'keys': ['p2']
            },
            'type3': {
                'skip': lambda p: not p.endswith('change'),
                'generator': lambda: 'changed',
                'keys': ['p3', 'p4']
            },
        }
        passwords = {
            'p1': 'unchanged',
            'p2': 'unchanged',
            'p3': 'unchanged-change',
            'p4': 'unchanged',
        }
        expected = {
            'p1': 'unchanged',
            'p2': 'changed',
            'p3': 'changed',
            'p4': 'unchanged',
        }
        genpwd(passwords, schemas=schemas)
        self.assertEqual(expected, passwords)

    def test_consistent_schema(self):
        keys_types = {}
        for schema_name, schema in KOLLA_PASSWORDS_SCHEMAS.iteritems():
            for key in schema['keys']:
                if key in keys_types.keys():
                    raise Exception(
                        'Single key must be related to single type but '
                        'found in ({}) and in ({})'.format(
                            schema_name, keys_types[key])
                    )
                keys_types[key] = schema_name

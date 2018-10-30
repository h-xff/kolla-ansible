#!/usr/bin/env python

# Copyright 2018 StackHPC Ltd.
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

import imp
import os

from oslotest import base

PROJECT_DIR = os.path.abspath(os.path.join(os. path.dirname(__file__), '../'))
MERGE_YAML_FILE = os.path.join(PROJECT_DIR,
                               'ansible/action_plugins/merge_yaml.py')

merge_yaml = imp.load_source('merge_yaml', MERGE_YAML_FILE)


DUMMY_FLAT_CONF = {
    'foo': 'bar',
    'egg': 'spam'
}

DUMMY_NESTED_CONF = {
    'foo': {
        'a': 'b',
        'c': 30
    },
    'bar': {
        'a': False,
        'b': 'INFO'
    }
}


class MergeYamlConfigTest(base.BaseTestCase):

    def test_merge_no_update(self):
        actual = merge_yaml.Utils.update_nested_conf(DUMMY_FLAT_CONF, {})
        self.assertDictEqual(actual, DUMMY_FLAT_CONF)

    def test_merge_flat_update_key(self):
        actual = merge_yaml.Utils.update_nested_conf(
            DUMMY_FLAT_CONF, {'egg': 'ham'})
        expected = {
            'foo': 'bar',
            'egg': 'ham'
        }
        self.assertDictEqual(actual, expected)

    def test_merge_flat_new_key(self):
        actual = merge_yaml.Utils.update_nested_conf(
            DUMMY_FLAT_CONF, {'spam': 'ham'})
        expected = {
            'foo': 'bar',
            'egg': 'spam',
            'spam': 'ham'
        }
        self.assertDictEqual(actual, expected)

    def test_merge_nested_update_key(self):
        actual = merge_yaml.Utils.update_nested_conf(
            DUMMY_NESTED_CONF, {'foo': {'a': 10}})
        expected = {
            'foo': {
                'a': 10,
                'c': 30
            },
            'bar': {
                'a': False,
                'b': 'INFO'
            }
        }
        self.assertDictEqual(actual, expected)

    def test_merge_nested_new_key(self):
        actual = merge_yaml.Utils.update_nested_conf(
            DUMMY_NESTED_CONF, {'egg': {'spam': 10}})
        expected = {
            'foo': {
                'a': 'b',
                'c': 30,
            },
            'bar': {
                'a': False,
                'b': 'INFO'
            },
            'egg': {
                'spam': 10,
            }
        }
        self.assertDictEqual(actual, expected)

    def test_merge_nested_new_nested_key(self):
        actual = merge_yaml.Utils.update_nested_conf(
            DUMMY_NESTED_CONF, {'foo': {'spam': 10}})
        expected = {
            'foo': {
                'a': 'b',
                'c': 30,
                'spam': 10,
            },
            'bar': {
                'a': False,
                'b': 'INFO'
            }
        }
        self.assertDictEqual(actual, expected)

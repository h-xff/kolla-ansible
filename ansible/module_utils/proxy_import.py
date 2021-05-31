#!/usr/bin/env python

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

# flake8: noqa

# NOTE(hinermar): Importing from modules and module_utils from podman
# namespace simultaneously for some reason raises ModuleNotFoundError.
# This indirect import is meant as workaround to prevent this error.

import re

ARGUMENTS_SPEC_CONTAINER = None
with open(
    '/root/.ansible/collections/ansible_collections/containers/'\
    'podman/plugins/module_utils/podman/podman_container_lib.py',
    'r'
) as fh:
    source = fh.read()

    match = re.findall('dict\(.*\)\n\)', source, re.DOTALL)

    ARGUMENTS_SPEC_CONTAINER = eval(match[0])

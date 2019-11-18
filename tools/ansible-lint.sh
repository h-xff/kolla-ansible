#!/bin/bash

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

export ANSIBLE_LIBRARY=./ansible/library
export ANSIBLE_ACTION_PLUGINS=./ansible/action_plugins
export ANSIBLE_FILTER_PLUGINS=./ansible/filter_plugins

for ROLE in ansible/roles/*/; do
    ansible-lint -p ${ROLE} 2>/dev/null || rc=$?
done

exit $rc

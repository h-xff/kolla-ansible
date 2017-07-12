#!/usr/bin/env python

# Copyright 2017 Duong, Ha-Quang <duonghq@vn.fujitsu.com>
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

DOCUMENTATION = '''
---
plugin: not_run_all
short_description: Plugin for Ansible strategy
description:
     - Allowed task with 'not_run_all' tag can be run same as serial function.
     The'serial_ratio' tag affects how many hosts will run in a batch.
options:
  not_run_all:
    description:
      - Mark the task should run in 'not_run_all strategy'
    required: True
    type: any type
  serial_ratio:
    description:
      - Specific how many percent hosts will run in a batch
    default: 0.5
    required: False
    type: float
author: duonghq, donghm
'''

EXAMPLES = '''
Restart glance_api in a batch with 30% of hosts:

- hosts: glance_api
  strategy: not_run_all
  tasks:
    - name: Restart glance-api container
      vars:
        not_run_all: true
        serial_ratio: 0.3
      become: true
      kolla_docker:
        ...
      when:
        ...
'''

from ansible.playbook.task import Task
from ansible.plugins.strategy.linear import (StrategyModule
                                             as LinearStrategyModule)
from six import with_metaclass


class StrategyModule(with_metaclass(type, LinearStrategyModule)):
    def __init__(self, tqm):
        super(StrategyModule, self).__init__(tqm)
        self._pending_host = {}
        self._original_length = 0

    def _get_next_task_lockstep(self, hosts, iterator):
        rvals = {}
        noop_task = Task()
        noop_task.action = 'meta'
        noop_task.args['_raw_params'] = 'noop'
        noop_task.set_loader(iterator._play._loader)

        if len(self._pending_host) > 0:
            rvals = self._pending_host[:self._batch_size]
            self._pending_host = self._pending_host[self._batch_size:]
        else:
            host_tasks = super(StrategyModule, self) \
                ._get_next_task_lockstep(hosts, iterator)
            if len(host_tasks) > 0:
                _, current_task = host_tasks[0]
                if current_task and current_task.get_vars() \
                                      .get('not_run_all') is not None:
                    serial_ratio = current_task.get_vars() \
                                          .get('serial_ratio')
                    if serial_ratio is None:
                        serial_ratio = 0.5
                    else:
                        if serial_ratio.isdigit():
                            serial_ratio = float(serial_ratio)
                        else:
                            serial_ratio = 0.5
                    self._batch_size = \
                        int(self._original_length * serial_ratio)

                    self._original_length = len(host_tasks)
                    self._pending_host = host_tasks[(self._batch_size):]
                    rvals = host_tasks[:(self._batch_size)]
                else:
                    rvals = host_tasks

        return rvals

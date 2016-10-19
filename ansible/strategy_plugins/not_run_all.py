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


from ansible.playbook.task import Task
from ansible.plugins.strategy.linear import (StrategyModule
                                             as LinearStrategyModule)
from six import with_metaclass

from ansible.utils.display import Display
display = Display()


class StrategyModule(with_metaclass(type, LinearStrategyModule)):
    def __init__(self, tqm):
        super(StrategyModule, self).__init__(tqm)
        self._pending_host = {}
        self.curr_tqm = tqm

    def _get_next_task_lockstep(self, hosts, iterator):
        rvals = {}
        noop_task = Task()
        noop_task.action = 'meta'
        noop_task.args['_raw_params'] = 'noop'
        noop_task.set_loader(iterator._play._loader)

        if len(self._pending_host) > 0:
            display.v("Run remaining hosts")
            rvals = self._pending_host
            self._pending_host = {}
        else:
            display.v("Run first half of all hosts")
            host_tasks = super(StrategyModule, self) \
                ._get_next_task_lockstep(hosts, iterator)
            display.v("Host task " + str(len(host_tasks)))
            if len(host_tasks) > 0:
                self._pending_host = host_tasks[int(len(host_tasks) / 2):]
                rvals = host_tasks[:(int(len(host_tasks) / 2))]

        for host in hosts:
            if host not in rvals:
                rvals.append((host, noop_task))

        return rvals

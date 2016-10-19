#!/usr/bin/env python

from __future__ import (absolute_import, division, print_function)
from ansible.plugins.strategy.linear import StrategyModule as LinearStrategyModule

__metaclass__ = type

from ansible.utils.display import Display
display = Display()

class StrategyModule(LinearStrategyModule):
    def __init__(self, tqm):
        super(StrategyModule, self).__init__(tqm)
        self._pending_host = {}
        self.curr_tqm = tqm

    def _get_next_task_lockstep(self, hosts, iterator):
        rvals = {}
        if len(self._pending_host) > 0:
            rvals = self._pending_host
            self._pending_host = {}
        else:
            host_tasks = super(StrategyModule, self)._get_next_task_lockstep(
                    hosts, iterator)
            display.v("Host task " + str(len(host_tasks)))
            if len(host_tasks) > 0:
                self._pending_host = host_tasks[:(int(len(host_tasks) / 2))]
                rvals = host_tasks[int(len(host_tasks) / 2):]

        return rvals

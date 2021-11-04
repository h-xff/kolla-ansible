#!/usr/bin/env python

# Copyright 2015 Sam Yaple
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

import datetime
import dbus
from jinja2 import Environment
from jinja2.loaders import FileSystemLoader
import os


class SystemdWorker(object):
    def __init__(self, module):
        # module fields
        self.module = module
        self.params = self.module.params
        self.changed = False
        self.result = {}

        # systemd
        self.manager = self.get_manager()
        self.service_name = self.params.get('name') + '-container.service'
        self.job_mode = 'replace'
        self.sysdir = '/etc/systemd/system/'

        # templating
        self.template = 'service_template.j2'
        self.env = Environment(
            loader=FileSystemLoader(os.getcwd() + '/module_utils/templates'),
            autoescape=True
        )

    def get_manager(self):
        """Get systemd manager"""

        sysbus = dbus.SystemBus()
        systemd1 = sysbus.get_object(
            'org.freedesktop.systemd1',
            '/org/freedesktop/systemd1'
        )
        return dbus.Interface(systemd1, 'org.freedesktop.systemd1.Manager')

    # NOTE: unused
    def get_unit(self, service_name=None):
        """Check if service is managed by systemd"""

        if not service_name:
            service_name = self.service_name

        manager = self.manager or self.get_manager()
        unit_list = manager.ListUnits()

        for service in unit_list:
            if str(service[0]) == service_name:
                return self.dbus_to_dict(service)

        return None

    # NOTE: unused
    def dbus_to_dict(self, service):
        """Converts unit info from dbus.Struct to dict"""

        keys = [
            'name',
            'description',
            'load_state',
            'active_state',
            'sub_state',
            'following',
            'object_path',
            'job_id',
            'job_type',
            'job_path'
        ]
        service_dict = dict()

        for i, data in enumerate(service):
            if type(data) is dbus.UInt32:
                data = int(data)
            else:
                data = str(data)

            service_dict[keys[i]] = data

        return service_dict

    def check_systemd(self, service_name=None):
        """Check if service file exists."""

        if not service_name:
            service_name = self.service_name

        manager = self.manager or self.get_manager()
        unit_list = manager.ListUnits()

        for service in unit_list:
            if str(service[0]) == service_name:
                return True

        return False

    def start_container(self):
        return self.perform_action(
            'StartUnit',
            self.service_name,
            self.job_mode
        )

    def restart_container(self):
        return self.perform_action(
            'RestartUnit',
            self.service_name,
            self.job_mode
        )

    def stop_container(self):
        return self.perform_action(
            'StopUnit',
            self.service_name,
            self.job_mode
        )

    def perform_action(self, function, *args):
        """Perform selected action and return results"""

        try:
            result = getattr(self.manager, function)(*args)
        except Exception as e:
            result = None
            error_msg = e

        self.changed = bool(result)
        self.result = dict(
            changed=bool(result),
            failed=(result is None),
            result=(error_msg if (result is None) else str(result))
        )

        return result

    def get_template(self):
        """Create and prepare template environment"""

        template = self.env.get_template(self.template)

        # register functions
        template.globals['get_timestamp'] = lambda: (
            datetime.datetime.now().strftime("%a %b %d %H:%M:%S %Z %Y")
        )

        return template

    def generate_unit_file(self, container_info):
        """Create unit file for container"""

        if not container_info:
            raise

        template = self.get_template()

        container_dict = dict(
            name=self.params.get('name'),
            id=container_info.get('Id')
        )

        file_content = template.render(
            container=container_dict,
        )

        with open(self.sysdir + self.service_name, 'w') as f:
            f.write(file_content)
        getattr(self.manager, 'Reload')
        self.perform_action('EnableUnitFiles',
                            [self.service_name], False, True)

    def remove_unit_file(self):
        try:
            os.remove(self.sysdir + self.service_name)
        except FileNotFoundError:
            pass

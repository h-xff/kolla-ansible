# Copyright 2025 Tietoevry
#
# Licensed under the Apache License, Version 2.0 (the "License"); you may
# not use this file except in compliance with the License. You may obtain
# a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS, WITHOUT
# WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied. See the
# License for the specific language governing permissions and limitations
# under the License.

from cliff.command import Command
from cliff.lister import Lister

from kolla_ansible.cli.commands import _choose_playbooks
from kolla_ansible.cli.commands import KollaAnsibleMixin
from kolla_ansible.cli.helpers.config_manager import ConfigManager

from kolla_ansible import __version__ as kolla_version


class ConfigGenerateLegacy(KollaAnsibleMixin, Command):
    def take_action(self, parsed_args):
        super().take_action(parsed_args)

        self.app.LOG.info('Generating config on deployment node')

        extra_vars = {}
        extra_vars["kolla_action"] = "config-generate"
        extra_vars["kolla_config_generation"] = "legacy"
        playbooks = _choose_playbooks(parsed_args)

        self.run_playbooks(parsed_args, playbooks, extra_vars=extra_vars)

        self.app.LOG.info('Config generated on deployment node')


class ConfigGenerateModern(KollaAnsibleMixin, Command):
    """Generate config on deployment node."""

    def get_parser(self, prog_name):
        parser = super().get_parser(prog_name)
        group = parser.add_argument_group(
            "Kolla-ansible configuration comment")
        group.add_argument(
            "-m",
            dest="deployment_comment",
            type=str,
            help="User comment for newly generated configuration"
        )
        return parser

    def take_action(self, parsed_args):
        super().take_action(parsed_args)

        cfm = ConfigManager()

        self.app.LOG.info(
            f'Generating config with ID "{cfm.id}" on deployment node')

        extra_vars = {}
        extra_vars["config_id"] = cfm.id
        extra_vars["kolla_action"] = "config-generate"
        extra_vars["kolla_config_generation"] = "modern"
        extra_vars["deployment_comment"] = parsed_args.deployment_comment
        extra_vars["kolla_version"] = str(kolla_version)
        playbooks = _choose_playbooks(parsed_args)

        self.run_playbooks(parsed_args, playbooks, extra_vars=extra_vars)

        self.app.LOG.info(
            f'Config with ID "{cfm.id}" generated on deployment node')


class ConfigList(KollaAnsibleMixin, Lister):
    def take_action(self, parsed_args):
        all_configs = ConfigManager.get_all_configs()
        all_configs.sort(key=lambda x: x.creation_date, reverse=True)
        columns = ("id", "date", "comment")
        rows = [x.format_row_basic_info() for x in all_configs]

        return (columns, rows)


class ConfigCopy(KollaAnsibleMixin, Command):

    def get_parser(self, prog_name):
        parser = super().get_parser(prog_name)
        group = parser.add_argument_group("Kolla-ansible configuration ID")
        group.add_argument(
            "--config-id",
            type=str,
            help="Selects specific pre-generated config",
            required=True
        )
        return parser

    def take_action(self, parsed_args):

        cfm = ConfigManager.from_existing_id(parsed_args.config_id)

        self.app.LOG.info(
            f'Uploading config with ID "{cfm.id}" to remote nodes')

        extra_vars = {}
        extra_vars["config_id"] = cfm.id
        extra_vars["kolla_action"] = "config-copy"
        playbooks = _choose_playbooks(parsed_args)

        self.run_playbooks(parsed_args, playbooks, extra_vars=extra_vars)

        self.app.LOG.info(
            f'Config with ID "{cfm.id}" uploaded to remote nodes')

class ConfigDetails(KollaAnsibleMixin, Lister):

    def get_parser(self, prog_name):
        parser = super().get_parser(prog_name)
        group = parser.add_argument_group("Kolla-ansible configuration ID")
        group.add_argument(
            "--config-id",
            type=str,
            help="Selects specific pre-generated config",
            required=True
        )
        return parser

    def take_action(self, parsed_args):
        self.app.LOG.info("Showing details for configuration")

        cfm = ConfigManager.from_existing_id(parsed_args.config_id)

        return cfm.format_config_details()

class ConfigExport(KollaAnsibleMixin, Command):
    def take_action(self, parsed_args):
        raise NotImplementedError


class ConfigImport(KollaAnsibleMixin, Command):
    def take_action(self, parsed_args):
        raise NotImplementedError


class ConfigDestroy(KollaAnsibleMixin, Command):
    def take_action(self, parsed_args):
        raise NotImplementedError


class ConfigDiff(KollaAnsibleMixin, Command):
    def take_action(self, parsed_args):
        raise NotImplementedError


class ConfigValidate(KollaAnsibleMixin, Command):
    """Validate configuration files for enabled OpenStack services"""

    def take_action(self, parsed_args):
        self.app.LOG.info("Validate configuration files for enabled "
                          "OpenStack services")

        extra_vars = {}
        extra_vars["kolla_action"] = "config_validate"

        playbooks = _choose_playbooks(parsed_args)

        self.run_playbooks(parsed_args, playbooks, extra_vars=extra_vars)

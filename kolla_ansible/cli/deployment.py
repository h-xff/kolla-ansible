# Copyright Tietoevry 2025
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

from kolla_ansible.cli.base import _choose_playbooks
from kolla_ansible.cli.base import KollaAnsibleDeploymentMixin
from kolla_ansible.cli.base import KollaAnsibleMixin
from kolla_ansible.cli.helpers.config_manager import ConfigManager


# Serial is not recommended and disabled by default.
# Users can enable it by configuring the variable.
ANSIBLE_SERIAL = 0


def override_parsed_args(parsed_args, cfm: ConfigManager):
    """Function to override source files for deployment.

    All relevant configuration files and inventory were archived
    at the moment of generating configuration. This function ensures
    that during deployment, those files are used.

    This is a very crude implementation just to show the intended
    functionality. Proper implementation will require a little more care.
    """

    parsed_args.inventory = cfm.inventory
    parsed_args.kolla_config_path = f"/etc/kolla/{cfm.id}"

    return parsed_args


class Deploy(KollaAnsibleDeploymentMixin, Command):
    """Generate config, bootstrap and start all Kolla Ansible containers"""

    def take_action(self, parsed_args):
        self.app.LOG.info("Deploying OpenStack")

        if parsed_args.config_id:
            self.take_action_modern(parsed_args)
        else:
            self.take_action_legacy(parsed_args)

    def take_action_legacy(self, parsed_args):
        # TODO(r-krcek): Remove when migrated to modern config system

        self.app.LOG.info("Using legacy configuration approach")
        extra_vars = {}
        extra_vars["kolla_action"] = "deploy"

        playbooks = _choose_playbooks(parsed_args)
        self.run_playbooks(parsed_args, playbooks, extra_vars=extra_vars)

    def take_action_modern(self, parsed_args):
        self.app.LOG.info("Using modern configuration approach")

        cfm = ConfigManager.from_existing_id(parsed_args.config_id)

        extra_vars = {}
        extra_vars["kolla_action"] = "deploy"
        extra_vars["config_id"] = parsed_args.config_id
        extra_vars["kolla_config_generation"] = "modern"

        playbooks = _choose_playbooks(parsed_args)
        parsed_args = override_parsed_args(parsed_args, cfm)

        self.run_playbooks(parsed_args, playbooks, extra_vars=extra_vars)


class DeployContainers(KollaAnsibleMixin, Command):
    """Only deploy and start containers (no config updates or bootstrapping)"""

    def take_action(self, parsed_args):
        self.app.LOG.info("Deploying Containers")

        extra_vars = {}
        extra_vars["kolla_action"] = "deploy-containers"

        playbooks = _choose_playbooks(parsed_args)

        self.run_playbooks(parsed_args, playbooks, extra_vars=extra_vars)


class Postdeploy(KollaAnsibleMixin, Command):
    """Do post deploy on deploy node"""

    def take_action(self, parsed_args):
        self.app.LOG.info("Post-Deploying Playbooks")

        playbooks = _choose_playbooks(parsed_args, "post-deploy")

        self.run_playbooks(parsed_args, playbooks)


class Reconfigure(KollaAnsibleDeploymentMixin, Command):
    """Reconfigure enabled OpenStack service"""

    def take_action(self, parsed_args):
        self.app.LOG.info("Reconfigure OpenStack service")

        if parsed_args.config_id:
            self.take_action_modern(parsed_args)
        else:
            self.take_action_legacy(parsed_args)

    def take_action_modern(self, parsed_args):
        self.app.LOG.info("Using modern configuration approach")

        cfm = ConfigManager.from_existing_id(parsed_args.config_id)

        extra_vars = {}
        extra_vars["kolla_action"] = "reconfigure"
        extra_vars["kolla_serial"] = ANSIBLE_SERIAL
        extra_vars["kolla_config_generation"] = "modern"
        extra_vars["config_id"] = parsed_args.config_id

        playbooks = _choose_playbooks(parsed_args)
        parsed_args = override_parsed_args(parsed_args, cfm)

        self.run_playbooks(parsed_args, playbooks, extra_vars=extra_vars)

    def take_action_legacy(self, parsed_args):
        self.app.LOG.info("Using legacy configuration approach")

        extra_vars = {}
        extra_vars["kolla_action"] = "reconfigure"
        extra_vars["kolla_serial"] = ANSIBLE_SERIAL

        playbooks = _choose_playbooks(parsed_args)

        self.run_playbooks(parsed_args, playbooks, extra_vars=extra_vars)


class Upgrade(KollaAnsibleDeploymentMixin, Command):
    """Upgrade existing OpenStack Environment"""

    # TODO(r-krcek): Make upgrade compatible with modern config method

    def take_action(self, parsed_args):
        self.app.LOG.info("Upgrading OpenStack Environment")

        extra_vars = {}
        extra_vars["kolla_action"] = "upgrade"
        extra_vars["kolla_serial"] = ANSIBLE_SERIAL

        playbooks = _choose_playbooks(parsed_args)

        self.run_playbooks(parsed_args, playbooks, extra_vars=extra_vars)

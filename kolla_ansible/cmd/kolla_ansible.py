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

import os
import subprocess

from ansible.cli.playbook import PlaybookCLI
from ansible.cli.arguments import option_helpers as opt_help
from pathlib import Path
from ansible.utils.display import Display
from ansible.module_utils.ansible_release import __version__ as ansible_version

display = Display()

ANSIBLE_VERSION_MIN = "2.15"
ANSIBLE_VERSION_MAX = "2.16"
ANSIBLE_SERIAL = 0

class KollaAnsibleCLI(PlaybookCLI):
    name = "kolla-ansible"

    def init_parser(self):

        # create parser for CLI options
        super(PlaybookCLI, self).init_parser()

        base_dir = self.find_base_dir()

        opt_help.add_connect_options(self.parser)
        opt_help.add_meta_options(self.parser)
        opt_help.add_runas_options(self.parser)
        opt_help.add_subset_options(self.parser)
        opt_help.add_check_options(self.parser)
        opt_help.add_inventory_options(self.parser)
        opt_help.add_runtask_options(self.parser)
        opt_help.add_vault_options(self.parser)
        opt_help.add_fork_options(self.parser)
        opt_help.add_module_options(self.parser)

        # ansible playbook specific opts
        self.parser.add_argument(
            "--syntax-check",
            dest="syntax",
            action="store_true",
            help="perform a syntax check on the playbook, but do not execute it",
        )
        self.parser.add_argument(
            "--list-tasks",
            dest="listtasks",
            action="store_true",
            help="list all tasks that would be executed",
        )
        self.parser.add_argument(
            "--list-tags",
            dest="listtags",
            action="store_true",
            help="list all available tags",
        )
        self.parser.add_argument(
            "--step",
            dest="step",
            action="store_true",
            help="one-step-at-a-time: confirm each task before running",
        )
        self.parser.add_argument(
            "--start-at-task",
            dest="start_at_task",
            help="start the playbook at the task matching this name",
        )

        # kolla-ansible specific arguments
        ansible_args = self.parser.add_argument_group("Kolla Ansible Options")
        ansible_args.add_argument(
            "--passwords", help="Kolla Ansible passwords file", dest="passwords_file"
        )
        ansible_args.add_argument(
            "--configdir",
            help="Kolla Ansible config directory",
            dest="config_dir",
            default=Path("/etc/kolla"),
            type=Path,
        )

        # kollla-ansible specific actions
        subparsers = self.parser.add_subparsers(
            title="Kolla Ansible Actions", help="Kolla Ansible specific actions"
        )
        subparsers.required = True

        install_deps_parser = subparsers.add_parser(
            "install-deps", help="Install Ansible Galaxy dependencies"
        )
        install_deps_parser.set_defaults(special_actions=self.install_deps)

        prechecks_parser = subparsers.add_parser(
            "prechecks", help="Do pre-deployment checks for hosts"
        )
        prechecks_parser.set_defaults(extra_extra_vars=["kolla_action=precheck"])

        mariadb_recovery_parser = subparsers.add_parser(
            "mariadb_recovery", help="Recover a completely stopped mariadb cluster"
        )
        mariadb_recovery_parser.set_defaults(extra_extra_vars=["kolla_action=deploy"])
        mariadb_recovery_parser.set_defaults(
            playbook=base_dir / "ansible/mariadb_recovery.yml"
        )

        mariadb_backup_parser = subparsers.add_parser(
            "mariadb_backup", help="Take a backup of MariaDB databases"
        )
        mariadb_backup_parser.add_argument(
            "--full",
            action="store_const",
            const="full",
            default="full",
            dest="mariadb_backup_type",
            help="Full backup (default)",
        )
        mariadb_backup_parser.add_argument(
            "--incremental",
            action="store_const",
            const="incremental",
            dest="mariadb_backup_type",
            help="Incremental backup",
        )
        mariadb_backup_parser.set_defaults(extra_extra_vars=["kolla_action=backup"])
        mariadb_backup_parser.set_defaults(
            playbook=base_dir / "ansible/mariadb_backup.yml"
        )

        bootstrap_parser = subparsers.add_parser(
            "bootstrap-servers", help="Bootstrap servers with kolla deploy dependencies"
        )
        bootstrap_parser.set_defaults(
            extra_extra_vars=["kolla_action=boostrap-servers"]
        )
        bootstrap_parser.set_defaults(playbook=base_dir / "ansible/kolla-host.yml")

        destroy_parser = subparsers.add_parser(
            "destroy",
            help="Destroy Kolla containers, volumes and host configuration. THIS CHANGE IS IRREVERSIBLE!",
        )
        destroy_parser.add_argument(
            "--yes-i-really-really-mean-it",
            action="store_true",
            dest="kolla_destroy_confirm",
            help="Confirm destruction of deployment",
            required=True,
        )
        destroy_parser.add_argument(
            "--include-images",
            action="store_true",
            dest="kolla_destroy_images",
            help="Also destroy Kolla images",
        )
        destroy_parser.add_argument(
            "--include-dev",
            action="store_true",
            dest="kolla_destroy_dev",
            help="Also destroy dev mode repos",
        )
        destroy_parser.set_defaults(playbook=base_dir / "ansible/destroy.yml")

        deploy_parser = subparsers.add_parser(
            "deploy", help="Deploy and start all kolla containers"
        )
        deploy_parser.set_defaults(extra_extra_vars=["kolla_action=deploy"])

        deploy_bifrost_parser = subparsers.add_parser(
            "deploy-bifrost", help="Deploy and start bifrost container"
        )
        deploy_bifrost_parser.set_defaults(extra_extra_vars=["kolla_action=deploy"])
        deploy_bifrost_parser.set_defaults(playbook=base_dir / "ansible/bifrost.yml")

        deploy_servers_parser = subparsers.add_parser(
            "deploy-servers", help="Enroll and deploy servers with bifrost"
        )
        deploy_servers_parser.set_defaults(
            extra_extra_vars=["kolla_action=deploy-servers"]
        )
        deploy_servers_parser.set_defaults(playbook=base_dir / "ansible/bifrost.yml")

        deploy_containers_parser = subparsers.add_parser(
            "deploy-containers",
            help="Only deploy and start containers (no config updates or bootstrapping)",
        )
        deploy_containers_parser.set_defaults(
            extra_extra_vars=["kolla_action=deploy-containers"]
        )

        gather_facts_playbook = subparsers.add_parser(
            "gather-facts", help="Gather Ansible facts"
        )
        gather_facts_playbook.set_defaults(
            playbook=base_dir / "ansible/gather-facts.yml"
        )

        post_deploy_parser = subparsers.add_parser(
            "post-deploy", help="Do post deploy on deploy node"
        )
        post_deploy_parser.set_defaults(playbook=base_dir / "ansible/post-deploy.yml")

        pull_parser = subparsers.add_parser(
            "pull",
            help="Pull all images for containers (only pulls, no running container changes)",
        )
        pull_parser.set_defaults(extra_extra_vars=["kolla_action=pull"])

        rabbit_reset_parser = subparsers.add_parser(
            "rabbitmq-reset-state", help="Force reset the state of RabbitMQ"
        )
        rabbit_reset_parser.set_defaults(
            playbook=base_dir / "ansible/rabbitmq-reset-state.yml"
        )

        reconfigure_parser = subparsers.add_parser(
            "reconfigure", help="Reconfigure OpenStack service"
        )
        reconfigure_parser.set_defaults(extra_extra_vars=["kolla_action=reconfigure", f"kolla_serial={ANSIBLE_SERIAL}"])

        stop_parser = subparsers.add_parser("stop", help="Stop Kolla containers")
        stop_parser.add_argument(
            "--yes-i-really-really-mean-it",
            action="store_true",
            dest="kolla_stop_confirm",
            help="Confirm stop of deployment",
            required=True,
        )
        stop_parser.set_defaults(extra_extra_vars=["kolla_action=stop"])

        certificates_parser = subparsers.add_parser(
            "certificates",
            help="Generate self-signed certificate for TLS *For Development Only*",
        )
        certificates_parser.set_defaults(playbook=base_dir / "ansible/certificates.yml")

        octavia_cert_parser = subparsers.add_parser(
            "octavia-certificates", help="Generate certificates for octavia deployment"
        )
        octavia_cert_parser.add_argument(
            "--check-expiry",
            type=int,
            metavar="<days>",
            help="Check if certificates expire within that many days",
            dest="kolla_octavia_expiry_limit",
        )
        octavia_cert_parser.set_defaults(
            playbook=base_dir / "ansible/octavia-certificates.yml"
        )

        upgrade_parser = subparsers.add_parser(
            "upgrade", help="Upgrades existing OpenStack Environment"
        )
        upgrade_parser.set_defaults(extra_extra_vars=["kolla_action=upgrade", f"kolla_serial={ANSIBLE_SERIAL}"])

        upgrade_bifrost_parser = subparsers.add_parser(
            "upgrade-bifrost", help="Upgrades an existing bifrost container"
        )
        upgrade_bifrost_parser.set_defaults(extra_extra_vars=["kolla_action=upgrade"])
        upgrade_bifrost_parser.set_defaults(playbook=base_dir / "ansible/bifrost.yml")

        genconfig_parser = subparsers.add_parser(
            "genconfig",
            help="Generate configuration files for enabled OpenStack services",
        )
        genconfig_parser.set_defaults(extra_extra_vars=["kolla_action=config"])

        validate_config_parser = subparsers.add_parser(
            "validate-config",
            help="Validate configuration files for enabled OpenStack services",
        )
        validate_config_parser.set_defaults(
            extra_extra_vars=["kolla_action=config_validate"]
        )

        prune_parser = subparsers.add_parser(
            "prune-images", help="Prune orphaned Kolla images"
        )
        prune_parser.add_argument(
            "--yes-i-really-really-mean-it",
            action="store_true",
            dest="kolla_prune_confirm",
            help="Confirm pruning of deployment",
            required=True,
        )
        prune_parser.set_defaults(playbook=base_dir / "ansible/prune-images.yml")

        nova_parser = subparsers.add_parser(
            "nova-libvirt-cleanup", help="Clean up disabled nova-libvirt containers"
        )
        nova_parser.set_defaults(playbook=base_dir / "ansible/nova-libvirt-cleanup.yml")

    @classmethod
    def check_ansible_version(
        self, current_version: str, min_version: str, max_version: str
    ) -> bool:
        """Check if the current ansible version is within the supported range"""
        version_tuple = lambda version: tuple(int(x) for x in version.split("."))[0:2]
        current_version = version_tuple(ansible_version)
        max_version = version_tuple(ANSIBLE_VERSION_MAX)
        min_version = version_tuple(ANSIBLE_VERSION_MIN)
        if min_version <= current_version <= max_version:
            return True
        return False

    def install_deps(self) -> None:
        reqs_file = self.find_base_dir() / "requirements.yml"
        command = [
            "ansible-galaxy",
            "collection",
            "install",
            "-r",
            str(reqs_file),
            "--force",
        ]
        subprocess.run(command)

    def find_base_dir(self) -> Path:
        """Find base directory that contains the ansible playbooks"""

        dir_name = Path(__file__).parent.resolve()

        if "SNAP" in os.environ:
            base_dir = Path(os.environ["SNAP"] / "share" / "kolla-ansible")
        # but make sure the code is actaulyl called at virtual env - this wiuld fix local exection while in venv!
        elif "VIRTUAL_ENV" in os.environ:
            base_dir = Path(os.environ["VIRTUAL_ENV"]) / "share" / "kolla-ansible"

        elif dir_name.is_relative_to("/usr/lib"):
            base_dir = Path("/usr/share/kolla-ansible")

        elif dir_name.is_relative_to("/usr/local/lib"):
            base_dir = Path("/usr/local/share/kolla-ansible")

        elif dir_name.is_relative_to(Path("~/.local/lib").expanduser()):
            base_dir = Path("~/.local/share/kolla-ansible").expanduser()

        else:
            # running from source code
            base_dir = dir_name.parent.parent

        return base_dir

    def find_extra_globals(self, config_dir: Path) -> list:
        """Find extra global variables from the globals.d directory
        and return them as a list wiht each file prepended with @
        to be passed to ansible extra_vars"""

        globalsd_dir = config_dir / "globals.d"
        yml_files = globalsd_dir.glob("*.yml")
        globalsd_options = []

        for f in yml_files:
            globalsd_options.append(f"@{f.resolve()}")

        return globalsd_options

    def post_process_args(self, options):
        """Post proccess parser arguments before calling ansible.
        Add kolla ansible specific variables."""

        options = super(PlaybookCLI, self).post_process_args(options)
        site_playbook = self.find_base_dir() / "ansible/site.yml"

        # NOTE(r-krcek): Argaprse default cannot be used, becuase config_dir
        # is passed as one of the arguments

        # Kolla ansible config dir and globals.yml
        options.extra_vars.append(f"config_dir={options.config_dir}")
        options.extra_vars.append(f"@{options.config_dir / 'globals.yml'}")

        # Kolla ansible passwords file
        if not options.passwords_file:
            options.passwords_file = Path(options.config_dir) / "passwords.yml"
        options.extra_vars.append(f"@{options.passwords_file}")

        # Replace ansible default invetory
        if options.inventory == ["/etc/ansible/hosts"]:
            options.inventory = [str(options.config_dir / "multinode")]

        # Extra globals.d files
        extra_globals_options = self.find_extra_globals(options.config_dir)
        options.extra_vars.extend(extra_globals_options)

        # Extra extra vars
        options.extra_vars.extend(options.extra_extra_vars)

        # Set action playbook
        if hasattr(options, "playbook"):
            options.args = [options.playbook]
        else:
            options.args = [site_playbook.resolve()]

        # MariaDB
        if hasattr(options, "mariadb_backup_type"):
            options.extra_vars.append(
                f"mariadb_backup_type={options.mariadb_backup_type}"
            )

        # Octavia
        if hasattr(options, "check_expiry"):
            options.extra_vars.append(f"octavia_certs_check_expiry=yes")
            options.extra_vars.append(
                f"octavia_certs_expiry_limit={options.kolla_octavia_expiry_limit}"
            )

        # Destroy
        if hasattr(options, "kolla_destroy_confirm"):
            if hasattr(options, "kolla_destroy_images"):
                options.extra_vars.append(f"destroy_include_images=yes")
            if hasattr(options, "kolla_destroy_dev"):
                options.extra_vars.append(f"destroy_include_dev=yes")

        display.verbosity = options.verbosity
        self.validate_conflicts(options, runas_opts=True, fork_opts=True)

        print(f"Using playbook: {options.args[0].resolve()}")
        print(f"Using inventories: {', '.join(options.inventory)}")
        print(f"Extra variables: {', '.join(options.extra_vars)}")

        return options


def main(args=None):
    # Check for version comptaibility
    version_good = KollaAnsibleCLI.check_ansible_version(
        ansible_version, ANSIBLE_VERSION_MIN, ANSIBLE_VERSION_MAX
    )

    if not version_good:
        display.error(
            f"Ansible version {ansible_version} is not in range {ANSIBLE_VERSION_MIN} - {ANSIBLE_VERSION_MAX}"
        )
        exit(1)

    # Pass arguments to the KollaAnsibleCLI
    KollaAnsibleCLI.cli_executor(args)


if __name__ == "__main__":
    main()

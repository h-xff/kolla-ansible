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

import ansible_runner
import io
import json
import os
from pathlib import Path
import re
import sys

sys.path.append(str(Path.home()) + '/.ansible/collections')
sys.path.append('/usr/share/ansible/collections')

from container_worker import ContainerWorker                    # noqa: E402
from ansible_collections.containers.podman\
    .plugins.modules.podman_image import PodmanImageManager     # noqa: E402
from ansible_collections.containers.podman\
    .plugins.modules.podman_volume import PodmanVolumeManager   # noqa: E402
from ansible_collections.containers.podman\
    .plugins.modules.podman_container_info import get_containers_facts  # noqa: E402,E501
from ansible_collections.containers.podman\
    .plugins.module_utils.podman.podman_container_lib import PodmanManager  # noqa: E402,E501


class PodmanWorker(ContainerWorker):

    def __init__(self, module):
        super().__init__(module)

        # ensure ansible-runner has its data dir
        self.runner_dir = '/tmp/kolla-ansible/ansible-runner/'
        if not os.path.exists(self.runner_dir):
            os.makedirs(self.runner_dir)

    def run_module(self, module_name, args):
        sys.stdout = io.StringIO()    # suppress ansible output

        result = ansible_runner.run(
            private_data_dir=self.runner_dir,
            host_pattern='localhost',
            module=module_name,
            module_args=args,
            json_mode=True
        )

        raw_err = result.stderr.read()
        raw_out = result.stdout.read()
        lines = result.stdout.readlines()
        out = lines[2]

        # trim output
        start = re.compile('"res": ').search(out).span()[1]
        out = out[start:]
        end = re.compile(', "start":').search(out).span()[0]
        out = out[:end]

        try:
            return_dict = json.loads(out)
        except(json.decoder.JSONDecodeError):
            # construct simple dictionary
            return_dict = dict(
                rc=result.rc,
                changed=(result.status == 'successful' and raw_err == ''),
                failed=(result.status != 'successful' or raw_err != ''),
                stderr=raw_err,
                stdout=raw_out
            )

        sys.stdout = sys.__stdout__    # restore stdout

        return return_dict

    def call_podman_containers(self):
        """Perform action using podman_container ansible module"""

        new_module_params = dict(
            name=None,
            executable="podman",
            state="started",
            image=None,
            annotation={},
            authfile=None,
            blkio_weight=None,
            blkio_weight_device={},
            cap_add=[],  # aliases=['capabilities']),
            cap_drop=[],
            cgroup_parent=None,
            cgroupns=None,
            cgroups=None,
            cidfile=None,
            cmd_args=[],
            conmon_pidfile=None,
            command=None,
            cpu_period=None,
            cpu_rt_period=None,
            cpu_rt_runtime=None,
            cpu_shares=None,
            cpus=None,
            cpuset_cpus=None,
            cpuset_mems=None,
            detach=True,
            debug=False,
            detach_keys=None,
            device=[],
            device_read_bps=[],
            device_read_iops=[],
            device_write_bps=[],
            device_write_iops=[],
            dns=None,  # aliases=['dns_servers']),
            dns_option=None,  # aliases=['dns_opts']),
            dns_search=None,  # aliases=['dns_search_domains']),
            entrypoint=None,
            env={},
            env_file=None,
            env_host=None,
            etc_hosts={},  # aliases=['add_hosts']),
            expose=[],
            force_restart=False,  # aliases=['restart']),
            gidmap=[],
            group_add=[],  # aliases=['groups']),
            healthcheck=None,
            healthcheck_interval=None,
            healthcheck_retries=None,
            healthcheck_start_period=None,
            healthcheck_timeout=None,
            hostname=None,
            http_proxy=None,
            image_volume=None,
            image_strict=False,
            init=None,
            init_path=None,
            interactive=None,
            ip=None,
            ipc=None,  # aliases=['ipc_mode']),
            kernel_memory=None,
            labels={},  # aliases=['label']),
            label_file=None,
            log_driver=None,
            log_level=None,
            log_opt=dict(),
            mac_address=None,
            memory=None,
            memory_reservation=None,
            memory_swap=None,
            memory_swappiness=None,
            mount=None,
            network=['host'],  # aliases=['net', 'network_mode']),
            no_hosts=None,
            oom_kill_disable=None,
            oom_score_adj=None,
            pid_mode='private',  # aliases=['pid']),
            pids_limit=None,
            pod=None,
            privileged=None,
            publish=[],  # aliases=['ports', 'published', 'published_ports']),
            publish_all=None,
            read_only=None,
            read_only_tmpfs=None,
            recreate=False,
            restart_policy=None,
            rm=False,  # aliases=['remove', 'auto_remove']),
            rootfs=None,
            security_opt=[],
            shm_size=None,
            sig_proxy=None,
            stop_signal=None,
            stop_timeout=None,
            subgidname=None,
            subuidname=None,
            sysctl={},
            systemd=None,
            tmpfs={},
            tty=None,
            uidmap=[],
            ulimit=[],  # aliases=['ulimits']),
            user=None,
            userns=None,  # aliases=['userns_mode']),
            uts=None,
            volume=[],  # aliases=['volumes']),
            volumes_from=[],
            workdir=None,  # aliases=['working_dir'])
        )
        module_keys = new_module_params.keys()
        for key, value in self.params.items():
            if key in module_keys and value is not None:
                new_module_params[key] = value

        exist = True

        info = self.get_container_info()

        if info == []:
            exist = False

        different = False
        if exist:
            params = self.params.copy()
            different = self.check_container_differs()
            self.params = params

        if self.params.get('pid_mode', False):
            new_module_params['pid'] = self.params.get('pid_mode')

        if self.params.get('cgroupns_mode', False):
            new_module_params['cgroupns'] = self.params.get('cgroupns_mode')

        if self.params.get('command', False):
            new_module_params['command'] = self.params.get('command')

        if self.params.get('environment', False):
            new_module_params['env'] = self.params['environment']

        if self.params.get('volumes', False):
            new_module_params['volume'] = self.params.get('volumes')

        if self.params.get('restart_policy', False) == 'no':
            new_module_params['rm'] = 'yes'

        if self.params.get('action') == 'restart_container':
            new_module_params['force_restart'] = 'yes'

        new_module_params['state'] = self.decide_container_state()

        self.module.params = new_module_params
        self.params = new_module_params

        if self.params.get('action') == 'recreate_or_restart_container':
            self.recreate_or_restart_container()

        if self.params.get('healthcheck', False):
            health = self.params.get('healthcheck')
            new_module_params['healthcheck'] = health.get(
                'test', None)[1]
            new_module_params['healthcheck_interval'] = health.get(
                'interval', None) + 's'
            new_module_params['healthcheck_retries'] = health.get(
                'retries', None)
            new_module_params['healthcheck_start_period'] = health.get(
                'start_period', None) + 's'
            new_module_params['healthcheck_timeout'] = health.get(
                'timeout', None) + 's'

        self.module.params = new_module_params
        self.params = new_module_params

        if different or not exist:
            self.results = None
            self.results = PodmanManager(self.module,
                                         self.module.params).execute()
        else:
            self.results = dict(
                rc=0,
                changed=False,
                failed=False,
                stderr="",
                stdout=""
            )

        self.module.exit_json(**self.results)

    def call_podman_info(self):
        """Perform action using podman_containers_info ansible module"""

        action = self.params.get('action')

        if action == 'compare_container':
            if self.check_container_differs():
                self.changed = True
            return self.changed

        elif action == 'get_container_env':
            self.get_container_env()

        elif action == 'get_container_state':
            self.get_container_state()

    def call_podman_image(self):
        """Perform action using podman_image ansible module"""
        new_argument_spec = dict(
            name=None,
            tag=None,
            pull=True,
            push=False,
            path=None,
            force=False,
            state="present",
            validate_certs=True,  # aliases=['tlsverify', 'tls_verify']),
            executable='podman',
            auth_file=None,
            username=None,
            password=None,
            ca_cert_dir=None,
            build=dict(
                type='dict',
                aliases=['build_args', 'buildargs'],
                default={},
                options=dict(
                    annotation={},
                    force_rm=False,
                    format="oci",
                    cache=True,
                    rm=True,
                    volume=[],
                    extra_args=None,
                ),
            ),
            push_args=dict(
                type='dict',
                default={},
                options=dict(
                    compress=None,
                    format=None,
                    remove_signatures=None,
                    sign_by=None,
                    dest=None,         # aliases=['destination'],),
                    transport=None,
                ),
            ),
        )

        module_keys = new_argument_spec.keys()
        for key, value in self.params.items():
            if key in module_keys and value is not None:
                new_argument_spec['key'] = value

        if self.params.get('action') in ['pull_image', 'ensure_image']:
            new_argument_spec['state'] = 'present'
        elif self.params.get('action') in ['remove_image']:
            new_argument_spec['state'] = 'absent'

        sys.stderr.write(self.module.get_bin_path(
            self.module.params['executable'], required=True))
        new_argument_spec['executable'] = self.module.get_bin_path(
            self.module.params['executable'], required=True)
        if self.params.get('image', False):
            new_argument_spec['name'] = self.params.get('image')
        self.module.params = new_argument_spec

        results = dict(
            changed=False,
            actions=[],
            podman_actions=[],
            image={},
        )
        PodmanImageManager(self.module, results)
        self.module.exit_json(**results)

    def call_podman_volume(self):
        """Perform action using podman_volume ansible module"""
        new_argument_spec = dict(
            state="present",
            name=None,
            label={},
            driver=None,
            options=[],
            recreate=False,
            executable="podman",
            debug=False
        )
        module_keys = new_argument_spec.keys()

        for key, value in self.params.items():
            if key in module_keys and value is not None:
                new_argument_spec[key] = value

        if self.params.get('action') in ['create_volume']:
            new_argument_spec['state'] = 'present'
        elif self.params.get('action') in ['remove_volume']:
            new_argument_spec['state'] = 'absent'

        self.module.params = new_argument_spec
        PodmanVolumeManager(self.module).execute()

    def __call_podman_volume(self):
        args = 'name=' + self.params.get('name')

        if self.params.get('recreate', False):
            args += ' recreate=yes'
        if self.params.get('executable', False):
            args += ' executable=' + self.params.get('executable')
        action = self.params.get('action')
        if action == 'create_volume':
            args += ' state=present'
        elif action == 'remove_volume':
            args += ' state=absent'

        result = self.run_module('containers.podman.podman_volume', args)
        self.changed = result['changed']
        return result

    def decide_container_state(self):
        """Decide container state based on action"""

        action = self.params.get('action')

        if action in ['remove_container', 'stop_and_remove_container']:
            return 'absent'
        if action == 'stop_container':
            return 'stopped'
        if action in ['start_container']:
            return 'started'

        return 'started'

    def recreate_or_restart_container(self):
        """Perform action recreate_or_restart"""

        # get strategy
        strategy = self.params.get(
            'environment', dict()).get('KOLLA_CONFIG_STRATEGY')

        if strategy == 'COPY_ONCE' or self.check_container_differs():
            # try pulling latest image
            args = ''
            if self.params.get('auth_username'):
                args += 'username=' + self.params.get('auth_username') + ' '
                args += 'password=' + self.params.get('auth_password') + ' '
            args += 'name=' + self.params.get('image')

            self.run_module('containers.podman.podman_image', args)

            self.params['recreate'] = 'yes'

        elif strategy == 'COPY_ALWAYS':
            self.params['force_restart'] = 'yes'

    def restart_container_systemd(self):
        args = 'name=' + self.params.get('name') + '-container'
        args += ' state=restarted'
        result = self.run_module('systemd', args)
        self.changed = result['changed']
        return result

    def get_container_info(self):
        new_module_params = dict(
            executable='podman',
            name=None
        )

        old_module_params = self.module.params
        new_module_params['name'] = self.module.params['name']
        self.module.params = new_module_params
        name = self.module.params['name']
        if type(name) is not list:
            new_module_params['name'] = name = [name]

        executable = self.module.get_bin_path(
            self.module.params['executable'], required=True)
        inspect_results, out, err = get_containers_facts(
            self.module, executable, name)

        self.module.params = old_module_params
        if inspect_results == []:
            return []
        if inspect_results is None:
            return []

        return inspect_results[0]    # get actual facts dictionary

    def check_image(self):
        info = self.run_module('containers.podman.podman_image_info',
                               'name=' + self.params.get('image'))

        if info == []:
            return []
        if info is None:
            return []

        return info.get('images')[0]

    def compare_image(self, container_info=None):
        def parse_tag(tag):
            splits = tag.rsplit('/', 1)
            return splits[-1]

        container_info = container_info or self.get_container_info()
        if not container_info:
            return True

        new_image = self.check_image()
        current_image = container_info['Image']
        if not new_image:
            return True

        new_tag = self.params.get('image')
        current_tag = container_info['Config']['Image']

        if new_image['Id'] != current_image:
            return True
        # compare name:tag
        elif parse_tag(new_tag) != parse_tag(current_tag):
            return True

    def compare_volumes(self, container_info):
        def check_slash(string):
            if string[-1] != '/':
                return string + '/'
            else:
                return string

        raw_volumes, binds = self.generate_volumes()
        raw_vols, current_binds = self.generate_volumes(
            container_info['HostConfig'].get('Binds'))

        current_vols = list()
        volumes = list()
        for vol in raw_vols:
            current_vols.append(check_slash(vol))
        for vol in raw_volumes:
            volumes.append(check_slash(vol))

        if not volumes:
            volumes = list()
        if not current_vols:
            current_vols = list()
        if not current_binds:
            current_binds = list()

        volumes.sort()
        current_vols.sort()

        if set(volumes).symmetric_difference(set(current_vols)):
            return True

        new_binds = list()
        new_current_binds = list()
        if binds:
            for k, v in binds.items():
                k = check_slash(k)
                v['bind'] = check_slash(v['bind'])
                new_binds.append(
                    "{}:{}:{}".format(k, v['bind'], v['mode']))

        if current_binds:
            for k, v in current_binds.items():
                k = check_slash(k)
                v['bind'] = check_slash(v['bind'])
                new_current_binds.append(
                    "{}:{}:{}".format(k, v['bind'], v['mode']))

        if set(new_binds).symmetric_difference(set(new_current_binds)):
            return True

    def compare_pid_mode(self, container_info):
        new_pid_mode = self.params.get('pid_mode') or self.params.get('pid')
        current_pid_mode = container_info['HostConfig'].get('PidMode')

        if not current_pid_mode:
            current_pid_mode = None

        # podman default pid_mode
        if new_pid_mode is None and current_pid_mode == 'private':
            return False

        if new_pid_mode != current_pid_mode:
            return True

    def execute(self):
        """Decide requested action based on argument."""

        action = self.params.get('action')

        if action in ['compare_container',
                      'remove_container',
                      'start_container',
                      'stop_container',
                      'stop_and_remove_container']:
            return self.call_podman_containers()

        elif action in ['get_container_env',
                        'get_container_state']:
            return self.call_podman_info()

        elif action in ['ensure_image',
                        'pull_image',
                        'remove_image']:
            return self.call_podman_image()

        elif action in ['create_volume',
                        'remove_volume']:
            return self.__call_podman_volume()

        elif action in ['restart_container',
                        'recreate_or_restart_container']:
            return self.restart_container_systemd()

        elif action == 'compare_image':
            return self.compare_image()

    def get_info(self):
        new_module_params = dict(
            executable='podman',
            name=None
        )

        new_module_params['name'] = self.params['name']
        self.module.params = new_module_params
        name = self.module.params['name']
        if type(name) is not list:
            new_module_params['name'] = name = [name]

        executable = self.module.get_bin_path(
            self.module.params['executable'], required=True)
        # pylint: disable=unused-variable
        inspect_results, out, err = get_containers_facts(
            self.module, executable, name)

        results = {
            "changed": False,
            "containers": inspect_results,
            "stderr": err
        }

        self.module.exit_json(**results)

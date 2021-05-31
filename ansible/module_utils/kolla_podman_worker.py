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

import ansible_runner
import json
import os
import re
from shutil import rmtree

from ansible.module_utils.kolla_container_worker import ContainerWorker
<<<<<<< HEAD
from ansible.module_utils.kolla_systemd_worker import SystemdWorker

from ansible_collections.containers.podman\
    .plugins.modules.podman_container_info import get_containers_facts

from ansible.module_utils.proxy_import import ARGUMENTS_SPEC_CONTAINER
=======

from ansible_collections.containers.podman.plugins\
    .module_utils.podman.podman_container_lib import ARGUMENTS_SPEC_CONTAINER
>>>>>>> afc4fc27b... This change adds basic deployment based on podman containers


class AnsibleResult():
    def __init__(self, runner_result):
        self.rc = runner_result.rc
        stderr = runner_result.stderr.read()
        self.result = self.__get_result_dict__(runner_result.stdout)
        self.changed = self.result.get('changed',
                                       (runner_result.status ==
                                        'successful' and stderr == ''))
        self.result.pop('changed')
        self.failed = (runner_result.status != 'successful' or stderr != '')

    def __get_result_dict__(self, stdout):
        lines = stdout.readlines()
        out = lines[-2]

        # trim output
        start = re.compile('"res": ').search(out).span()[1]
        out = out[start:]
        end = re.compile(', "start":').search(out).span()[0]
        out = out[:end]

        try:
            return_dict = json.loads(out)
        except(json.decoder.JSONDecodeError):
            return_dict = dict()

        return return_dict

    def to_dict(self):
        return dict(
            rc=self.rc,
            changed=self.changed,
            failed=self.failed,
            result=self.result
        )


class PodmanWorker(ContainerWorker):

    def __init__(self, module) -> None:
        super().__init__(module)

<<<<<<< HEAD
        # kolla_container_facts calls has no action and we don't
        # want systemd worker for it
        if self.params.get("action") is not None:
            self.systemd = SystemdWorker(self.params.get('name'), 'podman')

=======
>>>>>>> afc4fc27b... This change adds basic deployment based on podman containers
        # ensure ansible-runner has its data dir
        self.runner_dir = r'/tmp/kolla-ansible/ansible-runner/'
        if os.path.exists(self.runner_dir):
            rmtree(self.runner_dir)
        os.makedirs(self.runner_dir)

<<<<<<< HEAD
=======
        import q
        q(self.params.get('executable', 'None'))

>>>>>>> afc4fc27b... This change adds basic deployment based on podman containers
    def run_module(self, module_name, args, env=None):
        return AnsibleResult(
            ansible_runner.run(
                private_data_dir=self.runner_dir,
                host_pattern='localhost',
                module=module_name,
                module_args=args,
                extravars=env,
                json_mode=True,
                quiet=True
            )
        )

    def prepare_container_args(self, state, override={}):
        env = dict()
        args = dict(
            state=state,
            network='host'
        )

        if self.params.get('state', False):
            del self.params['state']

        if self.params.get('restart_policy', False) == 'no':
            args['rm'] = 'yes'

        # remap healthcheck
        if self.params.get('healthcheck', False):
            health = self.params.get('healthcheck')
            health_keys = [
                'healthcheck',
                'healthcheck_interval',
                'healthcheck_retries',
                'healthcheck_start_period',
                'healthcheck_timeout']
            health_list = []

            health_list.append(health.get(
                'test', None)[1])
            health_list.append(health.get(
                'interval', None) + 's')
            health_list.append(health.get(
                'retries', None))
            health_list.append(health.get(
                'start_period', None) + 's')
            health_list.append(health.get(
                'timeout', None) + 's')

            for key, value in zip(health_keys, health_list):
                if value is not None:
                    args[key] = value

            del self.params['healthcheck']

        convert_keys = dict(
            pid_mode='pid',
            cgroupns_mode='cgroupns',
            environment='env',
            volumes='volume',
            labels='label'
        )

        # remap differing args
        for key_orig, key_new in convert_keys.items():
            if key_orig in self.params:
                value = self.params.get(key_orig, None)

                if value is not None:
                    args[key_new] = value

        # record remaining args
        argument_keys = ARGUMENTS_SPEC_CONTAINER.keys()
        for key, value in self.params.items():
            if key in argument_keys and value is not None:
                args[key] = value

        # override original values if necessary
        if override:
            for key, value in override.items():
                args[key] = value

        # convert args to string
        arg_string = ''
        for key, value in args.items():
            if type(value) is dict:
                arg_string += key + '={{ ' + key + '_dict }} '

                env[key + '_dict'] = ('\"' + value + '\"')\
                    if ' ' in value else value
            elif type(value) is list:
                arg_string += key + '={{ ' + key + '_list }} '

                env[key + '_list'] = ('\"' + value + '\"')\
                    if ' ' in value else value
            else:
                if type(value) is bool:
                    value = str(value)
                if ' ' in value:
                    value = '\"' + value + '\"'

                arg_string += key + '=' + value + ' '

        return arg_string, env

    def prepare_image_args(self, state):
<<<<<<< HEAD
        """Perform action using podman_image ansible module"""

=======
>>>>>>> afc4fc27b... This change adds basic deployment based on podman containers
        args = f'state={ state } '
        args += f'name={ self.params.get("image") } '

        if self.params.get('auth_username'):
            args += f'username={ self.params.get("auth_username") } '
            args += f'password={ self.params.get("auth_password") } '

        if self.params.get('executable', False):
            args += f'executable={ self.params.get("executable") } '

        return args

    def prepare_volume_args(self, state):
        args = f' state={ state } '
        args += f'name={ self.params.get("name") } '
        return args

<<<<<<< HEAD
    def get_info(self):
        args = dict(
            executable='podman',
            name=None
        )

        args['name'] = self.params['name']
        self.module.params = args
        name = self.module.params['name']
        if type(name) is not list:
            args['name'] = name = [name]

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

    def check_image(self):
        res = self.run_module('containers.podman.podman_image_info',
                              'name=' + self.params.get('image'))
=======
    def check_image(self):
        res = self.run_module(
            'containers.podman.podman_image_info',
            'name=' + self.params.get('image')
        )
>>>>>>> afc4fc27b... This change adds basic deployment based on podman containers

        images = res.result.get('images', None)
        if not images:
            return []
        return images[0]

    def get_container_info(self):
<<<<<<< HEAD
        args = dict(
            executable='podman',
            name=None
        )

        old_module_params = self.module.params
        args['name'] = self.module.params['name']
        self.module.params = args
        name = self.module.params['name']
        if type(name) is not list:
            args['name'] = name = [name]

        executable = self.module.get_bin_path(
            self.module.params['executable'], required=True)
        inspect_results, out, err = get_containers_facts(
            self.module, executable, name)

        self.module.params = old_module_params
        if inspect_results == []:
            return {}
        if inspect_results is None:
            return {}

        return inspect_results[0]    # get actual facts dictionary

    def compare_container(self):
        if self.check_container_differs():
=======
        name = self.params.get('name')
        executable = self.module.get_bin_path(
            self.params['executable'], required=True)

        res = self.run_module(
            'containers.podman.podman_container_info',
            f'name={ name } executable={ executable }'
        )

        containers = res.result.get('containers', None)
        if containers == []:
            return {}
        if containers is None:
            return {}

        return containers[0]    # get actual facts dictionary

    def compare_container(self):
        if (
            self.check_container_differs() or
            self.systemd.check_unit_change()
        ):
>>>>>>> afc4fc27b... This change adds basic deployment based on podman containers
            self.changed = True
        return self.changed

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
                    "{}:{}:{}".format(k, v['bind'], v['mode'][0:2]))

        new_binds.sort()
        new_current_binds.sort()

        if set(new_binds).symmetric_difference(set(new_current_binds)):
            return True

    def pull_image(self):
        args = self.prepare_image_args('present')

        self.changed = self.compare_image()
<<<<<<< HEAD
        self.result = self.run_module(
            'containers.podman.podman_image',
            args
        )

    def remove_container(self):
=======
        res = self.run_module(
            'containers.podman.podman_image',
            args
        )
        self.result = res.result

    def remove_container(self):
        self.changed |= self.systemd.remove_unit_file()
>>>>>>> afc4fc27b... This change adds basic deployment based on podman containers
        if self.get_container_info():
            args, env = self.prepare_container_args('absent')

            self.run_module(
                'containers.podman.podman_container',
                args,
                env
            )

<<<<<<< HEAD
            self.systemd.remove_unit_file()

=======
>>>>>>> afc4fc27b... This change adds basic deployment based on podman containers
    def build_ulimits(self, ulimits):
        ulimits_opt = []
        for key, value in ulimits.items():
            soft = value.get('soft')
            hard = value.get('hard')
            # Converted to simple dictionary instead of Ulimit type
            ulimits_opt.append(dict(Name=key,
                                    Soft=soft,
                                    Hard=hard))
        return ulimits_opt

    def create_container(self):
        args, env = self.prepare_container_args('created')

        res = self.run_module(
            'containers.podman.podman_container',
            args,
            env
        )

        if res.failed:
            msg = res.to_dict()
            self.module.fail_json(**msg)
        else:
<<<<<<< HEAD
            info = self.get_container_info()
            self.systemd.generate_unit_file(info)
=======
            self.changed |= self.systemd.create_unit_file()
>>>>>>> afc4fc27b... This change adds basic deployment based on podman containers

    def recreate_or_restart_container(self):
        """Perform action recreate_or_restart"""

        exists = bool(self.get_container_info())
        strategy = self.params.get(
            'environment', dict()).get('KOLLA_CONFIG_STRATEGY')

        if not exists:
            self.start_container()
            return

        if strategy == 'COPY_ONCE' or self.check_container_differs():
            self.ensure_image()

            self.stop_container()
            self.remove_container()
            self.start_container()

        elif strategy == 'COPY_ALWAYS':
            self.restart_container()

    def start_container(self):
        if not self.check_image():
            self.pull_image()

        exists = bool(self.get_container_info())
        if exists and self.check_container_differs():
            self.stop_container()
            self.remove_container()
            exists = bool(self.get_container_info())

<<<<<<< HEAD
        if "BOOTSTRAP" in self.params.get("labels", list()):

=======
        if self.params.get('restart_policy') == 'no':
>>>>>>> afc4fc27b... This change adds basic deployment based on podman containers
            args, env = self.prepare_container_args('started')
            res = self.run_module(
                'containers.podman.podman_container',
                args,
                env
            )
            self.changed = res.changed
            return

        if not exists:
            self.create_container()
<<<<<<< HEAD
        self.systemd.start_container()

    def stop_container(self):
        self.changed = True
        if self.systemd.check_systemd():
            self.systemd.stop_container()
=======
            self.systemd.create_unit_file()
        if not self.systemd.start():
            self.module.fail_json(
                changed=True,
                msg="Timed out")

    def stop_container(self):
        self.changed = True
        if not self.params.get('restart_policy') == 'no':
            self.systemd.create_unit_file()
            self.systemd.stop()
>>>>>>> afc4fc27b... This change adds basic deployment based on podman containers
        else:
            args, env = self.prepare_container_args('stopped')

            self.run_module(
                'containers.podman.podman_container',
                args,
                env
            )

    def stop_and_remove_container(self):
        exists = bool(self.get_container_info())

        if exists:
            self.stop_container()
            self.remove_container()

    def restart_container(self):
        exists = bool(self.get_container_info())

        if not exists:
            self.module.fail_json(
                msg="No such container: {}".format(self.params.get('name'))
            )
        else:
<<<<<<< HEAD
            if self.systemd.check_systemd():
                self.systemd.restart_container()
                self.changed = True
            else:
                args, env = self.prepare_container_args('restarted')

                res = self.run_module(
                    'containers.podman.podman_container',
                    args,
                    env
                )
                self.systemd.generate_unit_file()

                self.changed = res.changed
                if self.changed:
                    self.result = res.result
=======
            self.changed = True
            self.systemd.create_unit_file()
            if not self.systemd.restart():
                self.module.fail_json(
                    changed=True,
                    msg="Timed out")
>>>>>>> afc4fc27b... This change adds basic deployment based on podman containers

    def create_volume(self):
        args = self.prepare_volume_args('present')
        res = self.run_module(
            'containers.podman.podman_volume',
            args
        )
        self.changed = res.changed
        if self.changed:
            self.result = res.result

    def remove_volume(self):
        args = self.prepare_volume_args('absent')

        res = self.run_module(
            'containers.podman.podman_volume',
            args
        )

        self.changed = res.changed
        if self.changed:
            self.result = res.result

    def remove_image(self):
        if self.check_image():
            args = self.prepare_image_args('absent')

            res = self.run_module(
                'containers.podman.podman_image',
                args
            )

            self.changed = res.changed
            if self.changed:
                self.result = res.result

    def ensure_image(self):
        if not self.check_image():
            self.pull_image()

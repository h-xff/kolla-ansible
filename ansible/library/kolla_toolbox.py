#!/usr/sbin/env python2

import docker
import json
import re


JSON_REG = re.compile('^(?P<host>\w+) \| (?P<status>\w+)!? =>(?P<stdout>.*)$', re.MULTILINE|re.DOTALL)
NON_JSON_REG = re.compile('^(?P<host>\w+) \| (?P<status>\w+)!? \| rc=(?P<exit_code>\d+) >>\n(?P<stdout>.*)\n$', re.MULTILINE|re.DOTALL)


def gen_commandline(params):
    command = 'ansible localhost'
    if params.get('module_name'):
        command += ' -m %s' % params.get('module_name')
    if params.get('module_args'):
        args = params.get('module_args')
        if isinstance(args, dict):
            args = ' '.join('{}={}'.format(key, value) for key, value in args.items())
        command += ' -a "%s"' % args
    return command


def main():
    specs = dict(
        module_name=dict(type='str'),
        module_args=dict(type='str')
        )
    module = AnsibleModule(argument_spec=specs, bypass_checks=True)
    client = docker.Client()
    output = None
    command_line = gen_commandline(module.params)
    kolla_toolbox = client.containers(all=True, filters=dict(name='kolla_toolbox'))
    if not kolla_toolbox:
        module.fail_json(msg='Can not find kolla_toolbox container in target')
    kolla_toolbox = kolla_toolbox[0]
    if kolla_toolbox['State'] != 'running':
        module.fail_json(msg='kolla_toolbox container is not running')

    job = client.exec_create(kolla_toolbox, command_line)
    output = client.exec_start(job)

    for exp in [JSON_REG, NON_JSON_REG]:
        m = exp.match(output)
        if m:
            inner_output = m.groupdict().get('stdout')
            break
    else:
        module.fail_json(msg='Can not parse the innter module output: %s' % output)
    try:
        module.exit_json(**json.loads(inner_output))
    except ValueError:
        module.exit_json(stdout=inner_output)


from ansible.module_utils.basic import *  # noqa
if __name__ == "__main__":
    main()

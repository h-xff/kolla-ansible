#!/usr/bin/env python3
from ansible.module_utils.basic import AnsibleModule
from podman import PodmanClient
''' Replacement for kolla_container_facts.py, while building
    openstack on podman.Using podman-py pip module
    from https://github.com/containers/podman-py'''

uri = "unix:///run/podman/podman.sock"


def main():
    argument_spec = dict(
        name=dict(required=False, type='list', default=[]),
        api_version=dict(required=False, type='str', default='auto')
    )

    module = AnsibleModule(argument_spec=argument_spec)
    results = dict(changed=False, _containers=[])
    with PodmanClient(base_url=uri) as client:
        containersList = client.containers.list()
        names = module.params.get('name')
        if names and not isinstance(names, list):
            names = [names]
        for container in containersList:
            for container_name in container.attrs['Names']:
                container_name = container_name[1:]
                if names and container_name not in names:
                    continue
                results['_containers'].append(container)
                results[container_name] = container.attrs
        module.exit_json(**results)
        print(results)


if __name__ == "__main__":
    main()

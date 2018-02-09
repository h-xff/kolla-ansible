import json
import os

import testinfra.utils.ansible_runner

testinfra_hosts = testinfra.utils.ansible_runner.AnsibleRunner(
    os.environ['MOLECULE_INVENTORY_FILE']).get_hosts('all')


def test_config_json(host):
    for service in ['api', 'conductor', 'inspector', 'pxe', 'dnsmasq']:
        d = host.file('/etc/kolla/ironic-%s' % service)
        assert d.exists
        assert d.is_directory
        assert d.user == 'root'
        assert d.group == 'root'
        f = host.file('/etc/kolla/ironic-%s/config.json' % service)
        assert f.exists
        assert f.is_file
        assert f.user == 'root'
        assert f.group == 'root'
        content = json.loads(f.content.decode())
        assert 'command' in content
        assert 'config_files' in content


def test_ironic_conf(host):
    for service in ['api', 'conductor']:
        f = host.file('/etc/kolla/ironic-%s/ironic.conf' % service)
        assert f.exists
        assert f.is_file
        assert f.user == 'root'
        assert f.group == 'root'


def test_inspector_conf(host):
    f = host.file('/etc/kolla/ironic-inspector/inspector.conf')
    assert f.exists
    assert f.is_file
    assert f.user == 'root'
    assert f.group == 'root'


def test_dnsmasq_conf(host):
    f = host.file('/etc/kolla/ironic-dnsmasq/dnsmasq.conf')
    assert f.exists
    assert f.is_file
    assert f.user == 'root'
    assert f.group == 'root'


def test_pxe_default(host):
    f = host.file('/etc/kolla/ironic-pxe/default')
    assert f.exists
    assert f.is_file
    assert f.user == 'root'
    assert f.group == 'root'


def test_pxe_ipa_images(host):
    for image in ['ironic-agent.kernel', 'ironic-agent.initramfs']:
        f = host.file('/etc/kolla/ironic-pxe/%s' % image)
        assert f.exists
        assert f.is_file
        assert f.user == 'root'
        assert f.group == 'root'

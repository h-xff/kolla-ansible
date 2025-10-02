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

import sys
import unittest
from unittest import mock

from kolla_ansible.cli import commands


class MockApp:
    """Mock application for testing"""
    def __init__(self, verbose_level=1):
        self.options = mock.Mock()
        self.options.verbose_level = verbose_level
        self.LOG = mock.Mock()


class MockParsedArgs:
    """Mock parsed arguments"""
    def __init__(self, playbook=None, extra_vars=None):
        self.playbook = playbook
        self.extra_vars = extra_vars or []


class TestHelperFunctions(unittest.TestCase):
    """Test helper functions"""

    @mock.patch('kolla_ansible.cli.commands.utils.get_data_files_path')
    def test_get_playbook_path(self, mock_get_path):
        mock_get_path.return_value = '/path/to/playbook.yml'
        result = commands._get_playbook_path('test-playbook')
        mock_get_path.assert_called_once_with('ansible', 'test-playbook.yml')
        self.assertEqual(result, '/path/to/playbook.yml')

    @mock.patch('kolla_ansible.cli.commands._get_playbook_path')
    def test_choose_playbooks_custom(self, mock_get_path):
        parsed_args = MockParsedArgs(playbook=['/custom/playbook.yml'])
        result = commands._choose_playbooks(parsed_args)
        self.assertEqual(result, ['/custom/playbook.yml'])
        mock_get_path.assert_not_called()

    @mock.patch('kolla_ansible.cli.commands._get_playbook_path')
    def test_choose_playbooks_default(self, mock_get_path):
        mock_get_path.return_value = '/path/to/site.yml'
        parsed_args = MockParsedArgs()
        result = commands._choose_playbooks(parsed_args, 'site')
        mock_get_path.assert_called_once_with('site')
        self.assertEqual(result, ['/path/to/site.yml'])


class TestKollaAnsibleMixin(unittest.TestCase):
    """Test KollaAnsibleMixin class"""

    def test_get_verbosity_args_verbose(self):
        mixin = commands.KollaAnsibleMixin()
        mixin.app = MockApp(verbose_level=3)
        result = mixin._get_verbosity_args()
        self.assertEqual(result, {'verbose_level': 2})

    def test_get_verbosity_args_quiet(self):
        mixin = commands.KollaAnsibleMixin()
        mixin.app = MockApp(verbose_level=0)
        result = mixin._get_verbosity_args()
        self.assertEqual(result, {'quiet': True})

    @mock.patch('kolla_ansible.cli.commands.ansible.run_playbooks')
    def test_run_playbooks_basic(self, mock_run):
        mixin = commands.KollaAnsibleMixin()
        mixin.app = MockApp(verbose_level=1)
        parsed_args = MockParsedArgs()
        
        mixin.run_playbooks(parsed_args, ['playbook.yml'])
        
        mock_run.assert_called_once()
        call_kwargs = mock_run.call_args[1]
        self.assertTrue('verbose_level' in call_kwargs or 'quiet' in call_kwargs)

    @mock.patch('kolla_ansible.cli.commands.ansible.run_playbooks')
    def test_run_playbooks_respects_custom_python_interpreter(self, mock_run):
        mixin = commands.KollaAnsibleMixin()
        mixin.app = MockApp(verbose_level=1)
        parsed_args = MockParsedArgs(
            extra_vars=['ansible_python_interpreter=/custom/python']
        )
        
        extra_vars = {'ansible_python_interpreter': '/default/python'}
        mixin.run_playbooks(parsed_args, ['playbook.yml'], extra_vars=extra_vars)
        
        # Should not have ansible_python_interpreter in extra_vars
        call_kwargs = mock_run.call_args[1]
        self.assertNotIn('ansible_python_interpreter', 
                         call_kwargs.get('extra_vars', {}))


class TestGatherFacts(unittest.TestCase):
    """Test GatherFacts command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.GatherFacts(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/gather-facts.yml']
        
        cmd.take_action(parsed_args)
        
        mock_choose.assert_called_once_with(parsed_args, 'gather-facts')
        cmd.run_playbooks.assert_called_once_with(
            parsed_args, ['/path/to/gather-facts.yml'])


class TestInstallDeps(unittest.TestCase):
    """Test InstallDeps command"""

    @mock.patch('kolla_ansible.cli.commands.ansible.install_galaxy_collections')
    def test_take_action(self, mock_install):
        cmd = commands.InstallDeps(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        parsed_args = MockParsedArgs()
        
        cmd.take_action(parsed_args)
        
        mock_install.assert_called_once()


class TestPrechecks(unittest.TestCase):
    """Test Prechecks command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.Prechecks(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/site.yml']
        
        cmd.take_action(parsed_args)
        
        mock_choose.assert_called_once()
        cmd.run_playbooks.assert_called_once()
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 'precheck')


class TestGenConfig(unittest.TestCase):
    """Test GenConfig command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.GenConfig(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/site.yml']
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 'config')


class TestReconfigure(unittest.TestCase):
    """Test Reconfigure command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.Reconfigure(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/site.yml']
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 'reconfigure')
        self.assertEqual(call_kwargs['extra_vars']['kolla_serial'], 0)


class TestValidateConfig(unittest.TestCase):
    """Test ValidateConfig command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.ValidateConfig(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 
                         'config_validate')


class TestBootstrapServers(unittest.TestCase):
    """Test BootstrapServers command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.BootstrapServers(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/kolla-host.yml']
        
        cmd.take_action(parsed_args)
        
        mock_choose.assert_called_once_with(parsed_args, 'kolla-host')
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 
                         'bootstrap-servers')
        self.assertEqual(call_kwargs['extra_vars']['ansible_python_interpreter'],
                         'auto_silent')


class TestPull(unittest.TestCase):
    """Test Pull command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.Pull(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 'pull')


class TestCertificates(unittest.TestCase):
    """Test Certificates command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.Certificates(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/certificates.yml']
        
        cmd.take_action(parsed_args)
        
        mock_choose.assert_called_once_with(parsed_args, 'certificates')


class TestOctaviaCertificates(unittest.TestCase):
    """Test OctaviaCertificates command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action_generate(self, mock_choose):
        cmd = commands.OctaviaCertificates(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/octavia-certificates.yml']
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['ansible_python_interpreter'],
                         sys.executable)
        self.assertNotIn('octavia_certs_check_expiry', 
                         call_kwargs['extra_vars'])

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action_check_expiry(self, mock_choose):
        cmd = commands.OctaviaCertificates(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        parsed_args.check_expiry = 30
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['octavia_certs_check_expiry'],
                         'yes')
        self.assertEqual(call_kwargs['extra_vars']['octavia_certs_expiry_limit'],
                         30)


class TestDeploy(unittest.TestCase):
    """Test Deploy command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.Deploy(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 'deploy')


class TestDeployContainers(unittest.TestCase):
    """Test DeployContainers command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.DeployContainers(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 
                         'deploy-containers')


class TestPostdeploy(unittest.TestCase):
    """Test Postdeploy command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.Postdeploy(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/post-deploy.yml']
        
        cmd.take_action(parsed_args)
        
        mock_choose.assert_called_once_with(parsed_args, 'post-deploy')


class TestUpgrade(unittest.TestCase):
    """Test Upgrade command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.Upgrade(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 'upgrade')
        self.assertEqual(call_kwargs['extra_vars']['kolla_serial'], 0)


class TestStop(unittest.TestCase):
    """Test Stop command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action_ignore_missing_true(self, mock_choose):
        cmd = commands.Stop(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        parsed_args.ignore_missing = True
        parsed_args.yes_i_really_really_mean_it = True
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 'stop')
        self.assertEqual(
            call_kwargs['extra_vars']['kolla_action_stop_ignore_missing'], 'yes')

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action_ignore_missing_false(self, mock_choose):
        cmd = commands.Stop(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        parsed_args.ignore_missing = False
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(
            call_kwargs['extra_vars']['kolla_action_stop_ignore_missing'], 'no')


class TestDestroy(unittest.TestCase):
    """Test Destroy command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action_with_options(self, mock_choose):
        cmd = commands.Destroy(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        parsed_args.include_dev = True
        parsed_args.include_images = True
        mock_choose.return_value = ['/path/to/destroy.yml']
        
        cmd.take_action(parsed_args)
        
        mock_choose.assert_called_once_with(parsed_args, 'destroy')
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 'destroy')
        self.assertEqual(call_kwargs['extra_vars']['destroy_include_dev'], 'yes')
        self.assertEqual(call_kwargs['extra_vars']['destroy_include_images'], 
                         'yes')

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action_without_options(self, mock_choose):
        cmd = commands.Destroy(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        parsed_args.include_dev = False
        parsed_args.include_images = False
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['destroy_include_dev'], 'no')
        self.assertEqual(call_kwargs['extra_vars']['destroy_include_images'], 
                         'no')


class TestPruneImages(unittest.TestCase):
    """Test PruneImages command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.PruneImages(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/prune-images.yml']
        
        cmd.take_action(parsed_args)
        
        mock_choose.assert_called_once_with(parsed_args, 'prune-images')


class TestBifrostDeploy(unittest.TestCase):
    """Test BifrostDeploy command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.BifrostDeploy(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/bifrost.yml']
        
        cmd.take_action(parsed_args)
        
        mock_choose.assert_called_once_with(parsed_args, 'bifrost')
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 'deploy')


class TestBifrostDeployServers(unittest.TestCase):
    """Test BifrostDeployServers command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.BifrostDeployServers(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 
                         'deploy-servers')


class TestBifrostUpgrade(unittest.TestCase):
    """Test BifrostUpgrade command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.BifrostUpgrade(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 'upgrade')


class TestRabbitMQResetState(unittest.TestCase):
    """Test RabbitMQResetState command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.RabbitMQResetState(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/rabbitmq-reset-state.yml']
        
        cmd.take_action(parsed_args)
        
        mock_choose.assert_called_once_with(parsed_args, 'rabbitmq-reset-state')


class TestMariaDBBackup(unittest.TestCase):
    """Test MariaDBBackup command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action_full_backup(self, mock_choose):
        cmd = commands.MariaDBBackup(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        parsed_args.mariadb_backup_type = 'full'
        mock_choose.return_value = ['/path/to/mariadb_backup.yml']
        
        cmd.take_action(parsed_args)
        
        mock_choose.assert_called_once_with(parsed_args, 'mariadb_backup')
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 'backup')
        self.assertEqual(call_kwargs['extra_vars']['mariadb_backup_type'], 
                         'full')

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action_incremental_backup(self, mock_choose):
        cmd = commands.MariaDBBackup(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        parsed_args.mariadb_backup_type = 'incremental'
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['mariadb_backup_type'], 
                         'incremental')


class TestMariaDBRecovery(unittest.TestCase):
    """Test MariaDBRecovery command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.MariaDBRecovery(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/mariadb_recovery.yml']
        
        cmd.take_action(parsed_args)
        
        mock_choose.assert_called_once_with(parsed_args, 'mariadb_recovery')
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 'deploy')


class TestNovaLibvirtCleanup(unittest.TestCase):
    """Test NovaLibvirtCleanup command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.NovaLibvirtCleanup(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/nova-libvirt-cleanup.yml']
        
        cmd.take_action(parsed_args)
        
        mock_choose.assert_called_once_with(parsed_args, 'nova-libvirt-cleanup')


class TestCheck(unittest.TestCase):
    """Test Check command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.Check(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        
        cmd.take_action(parsed_args)
        
        call_kwargs = cmd.run_playbooks.call_args[1]
        self.assertEqual(call_kwargs['extra_vars']['kolla_action'], 'check')


class TestMigrateContainerEngine(unittest.TestCase):
    """Test MigrateContainerEngine command"""

    @mock.patch('kolla_ansible.cli.commands._choose_playbooks')
    def test_take_action(self, mock_choose):
        cmd = commands.MigrateContainerEngine(mock.Mock(), mock.Mock())
        cmd.app = MockApp()
        cmd.run_playbooks = mock.Mock()
        parsed_args = MockParsedArgs()
        mock_choose.return_value = ['/path/to/migrate-container-engine.yml']
        
        cmd.take_action(parsed_args)
        
        mock_choose.assert_called_once_with(parsed_args, 
                                            'migrate-container-engine')


if __name__ == '__main__':
    unittest.main()

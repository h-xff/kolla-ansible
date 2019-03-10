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

import abc
import argparse
import hmac
import os
import random
import string
import sys

from cryptography import fernet
from cryptography.hazmat.backends import default_backend
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.primitives import serialization
from hashlib import md5
from oslo_utils import uuidutils
import six
import yaml

# NOTE(SamYaple): Update the search path to prefer PROJECT_ROOT as the source
#                 of packages to import if we are using local tools instead of
#                 pip installed kolla tools
PROJECT_ROOT = os.path.abspath(os.path.join(
    os.path.dirname(os.path.realpath(__file__)), '../..'))
if PROJECT_ROOT not in sys.path:
    sys.path.insert(0, PROJECT_ROOT)


@six.add_metaclass(abc.ABCMeta)
class SecretGenerator(object):
    @abc.abstractproperty
    def keys(self):
        raise NotImplemented()

    @abc.abstractmethod
    def generate(self):
        raise NotImplemented()

    def skip(self, field):
        return field is not None

    @classmethod
    def get_by_key_name(cls, ansible_variable_key):
        for generator in (
                SecretGeneratorRsa,
                SecretGeneratorHmac,
                SecretGeneratorUuid,
                SecretGeneratorFernet,
        ):
            if ansible_variable_key in generator.keys:
                return generator()
        return SecretGeneratorRegular()


class SecretGeneratorRegular(SecretGenerator):
    keys = None

    def generate(self, length=40):
        choices = string.ascii_letters + string.digits
        return ''.join(
            [random.SystemRandom().choice(choices) for _ in range(length)]
        )


class SecretGeneratorRsa(SecretGenerator):
    keys = [
        'bifrost_ssh_key',
        'keystone_ssh_key',
        'kolla_ssh_key',
        'nova_ssh_key',
    ]

    def generate(self, bits=4096):
        new_key = rsa.generate_private_key(
            public_exponent=65537,
            key_size=bits,
            backend=default_backend()
        )
        private_key = new_key.private_bytes(
            encoding=serialization.Encoding.PEM,
            format=serialization.PrivateFormat.PKCS8,
            encryption_algorithm=serialization.NoEncryption()
        ).decode()
        public_key = new_key.public_key().public_bytes(
            encoding=serialization.Encoding.OpenSSH,
            format=serialization.PublicFormat.OpenSSH
        ).decode()
        return {'private_key': private_key, 'public_key': public_key}

    def skip(self, field):
        no_keys_at_all = not field
        one_of_keys_empty = any(
            field.get(x) is None for x in ('private_key', 'public_key')
        )
        return not (no_keys_at_all or one_of_keys_empty)


class SecretGeneratorHmac(SecretGenerator):
    keys = [
        'designate_rndc_key',
        'osprofiler_secret',
    ]

    def generate(self):
        return hmac.new(
            uuidutils.generate_uuid().encode(),
            ''.encode(),
            md5
        ).hexdigest()


class SecretGeneratorUuid(SecretGenerator):
    keys = [
        'ceph_cluster_fsid',
        'cinder_rbd_secret_uuid',
        'designate_pool_id',
        'gnocchi_project_id',
        'gnocchi_resource_id',
        'gnocchi_user_id',
        'karbor_openstack_infra_id',
        'rbd_secret_uuid',
    ]

    def generate(self):
        return uuidutils.generate_uuid()


class SecretGeneratorFernet(SecretGenerator):
    keys = [
        'barbican_crypto_key',
    ]

    def generate(self):
        return fernet.Fernet.generate_key().decode()


def genpwd(passwords, generator=SecretGenerator):
    for ansible_variable_key, password in passwords.items():
        gen = generator.get_by_key_name(ansible_variable_key)
        if not gen.skip(password):
            passwords[ansible_variable_key] = gen.generate()
        else:
            print('Skipping {}'.format(ansible_variable_key))


def genpwd_file(passwords_file, generator=SecretGenerator):
    with open(passwords_file, 'r') as f:
        passwords = yaml.safe_load(f.read())

    genpwd(passwords, generator)

    with open(passwords_file, 'w') as f:
        f.write(yaml.safe_dump(passwords, default_flow_style=False))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        '-p', '--passwords', type=str,
        default=os.path.abspath('/etc/kolla/passwords.yml'),
        help=('Path to the passwords.yml file'))

    args = parser.parse_args()
    passwords_file = os.path.expanduser(args.passwords)
    genpwd_file(passwords_file, SecretGenerator)


if __name__ == '__main__':
    main()

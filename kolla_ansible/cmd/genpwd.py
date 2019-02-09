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
import yaml

# NOTE(SamYaple): Update the search path to prefer PROJECT_ROOT as the source
#                 of packages to import if we are using local tools instead of
#                 pip installed kolla tools
PROJECT_ROOT = os.path.abspath(os.path.join(
    os.path.dirname(os.path.realpath(__file__)), '../..'))
if PROJECT_ROOT not in sys.path:
    sys.path.insert(0, PROJECT_ROOT)


def rsa_generate(bits=4096):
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


def rsa_skip(password):
    no_keys_at_all = not password
    one_of_keys_empty = any(
        password.get(x) is None for x in ('private_key', 'public_key')
    )
    return not (no_keys_at_all or one_of_keys_empty)


def regular_password_generate(length=40):
    choices = string.ascii_letters + string.digits
    return ''.join(
        [random.SystemRandom().choice(choices) for _ in range(length)]
    )


def hmac_generate():
    return hmac.new(
        uuidutils.generate_uuid().encode(),
        ''.encode(),
        md5
    ).hexdigest()


def password_not_empty(password):
    return password is not None


KOLLA_PASSWORDS_SCHEMAS = {
    'uuid_keys': {  # These keys should be random uuids
        'skip': password_not_empty,
        'generator': uuidutils.generate_uuid,
        'keys': [
            'ceph_cluster_fsid',
            'rbd_secret_uuid',
            'cinder_rbd_secret_uuid',
            'gnocchi_project_id',
            'gnocchi_resource_id',
            'gnocchi_user_id',
            'designate_pool_id',
            'karbor_openstack_infra_id',
        ]
    },
    'ssh_keys': {  # SSH key pair
        'skip': rsa_skip,
        'generator': rsa_generate,
        'keys': [
            'kolla_ssh_key',
            'nova_ssh_key',
            'keystone_ssh_key',
            'bifrost_ssh_key',
        ]
    },
    'blank_keys': {  # If these keys are None, leave them as None
        'skip': lambda password: True,
        'keys': [
            'docker_registry_password',
        ]
    },
    'hmac_md5_keys': {  # HMAC-MD5 keys
        'skip': password_not_empty,
        'generator': hmac_generate,
        'keys': [
            'designate_rndc_key',
            'osprofiler_secret',
        ]
    },
    'fernet_keys': {  # Fernet keys
        'skip': password_not_empty,
        'generator': fernet.Fernet.generate_key,
        'keys': [
            'barbican_crypto_key',
        ]
    },
    'DEFAULT': {
        'skip': password_not_empty,
        'generator': regular_password_generate,
        'keys': [],
    }
}


def get_schema_for_key(schemas, key):
    for schema in schemas.values():
        for schema_key in schema['keys']:
            if schema_key == key:
                return schema
    return schemas['DEFAULT']


def genpwd(passwords, schemas=KOLLA_PASSWORDS_SCHEMAS):
    for ansible_variable_key, password in passwords.items():
        key_schema = get_schema_for_key(schemas, ansible_variable_key)
        if not key_schema['skip'](password):
            passwords[ansible_variable_key] = key_schema['generator']()
        else:
            print('Skipping {}'.format(ansible_variable_key))


def genpwd_file(passwords_file, schemas=KOLLA_PASSWORDS_SCHEMAS):
    with open(passwords_file, 'r') as f:
        passwords = yaml.safe_load(f.read())

    genpwd(passwords, schemas)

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
    genpwd_file(passwords_file, KOLLA_PASSWORDS_SCHEMAS)


if __name__ == '__main__':
    main()

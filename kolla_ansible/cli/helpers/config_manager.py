# Copyright 2025 Tietoevry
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

import os
import uuid
import yaml

from datetime import datetime


class KollaConfigError(BaseException):
    pass


class ConfigManager():
    id: str
    config_basedir: str
    creation_date: str
    inventory: list

    def __init__(self, config_basedir: str = "/etc/kolla", id: str = None):
        self.id = id if id is not None else str(uuid.uuid1())
        self.config_basedir = config_basedir
        self.creation_date = datetime.now().timestamp()

    @classmethod
    def from_existing_id(cls, existing_id: str,
                         config_basedir: str = "/etc/kolla"):
        details_file = os.path.join(
            config_basedir, existing_id, ".config_details.yml")

        if not os.path.exists(details_file):
            raise KollaConfigError(
                f"Invalid config ID! {details_file} file not found!")
        try:
            with open(details_file, "r") as f:
                config_details = yaml.safe_load(f)
        except FileNotFoundError:
            raise KollaConfigError(
                f"Invalid config ID! {details_file} details file not found!")
        except yaml.YAMLError as exc:
            raise KollaConfigError(
                f"Unable to parse the config details file at {exc}")

        cfm = cls.__new__(cls)
        cfm.id = existing_id
        cfm.config_basedir = config_basedir
        cfm.creation_date = config_details["creation_date"]
        cfm.inventory = config_details["inventory"]
        return cfm

    @classmethod
    def get_all_configs(cls, config_basedir: str = "/etc/kolla"):
        contents = os.listdir(config_basedir)
        config_ids = []
        for item in contents:
            details_file = os.path.join(config_basedir,
                                        item,
                                        ".config_details.yml")
            if os.path.exists(details_file):
                config_ids.append(item)
        return [cls.from_existing_id(x) for x in config_ids]

    def format_row(self):
        return [self.id, self.creation_date, "TBD: User comment"]

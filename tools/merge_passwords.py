#!/usr/bin/env python

import yaml
import argparse

parser = argparse.ArgumentParser()
parser.add_argument("--old", help="old password file", required=True)
parser.add_argument("--new", help="new password file", required=True)
parser.add_argument("--final", help="merged password file", required=True)
args = parser.parse_args()

with open(args.old) as old_file:
    old_passwords = yaml.load(old_file)

with open(args.new) as new_file:
    new_passwords = yaml.load(new_file)

new_passwords.update(old_passwords)

with open(args.final, "w") as destination:
    yaml.dump(new_passwords, destination)

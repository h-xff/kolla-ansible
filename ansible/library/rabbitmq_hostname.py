#!/usr/bin/env python

# Copyright(c) 2017, Oracle and/or its affiliates.  All Rights Reserved.
#
#    Licensed under the Apache License, Version 2.0 (the "License"); you may
#    not use this file except in compliance with the License. You may obtain
#    a copy of the License at
#
#         http://www.apache.org/licenses/LICENSE-2.0
#
#    Unless required by applicable law or agreed to in writing, software
#    distributed under the License is distributed on an "AS IS" BASIS, WITHOUT
#    WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied. See the
#    License for the specific language governing permissions and limitations
#    under the License.


import json
import re
import socket
import subprocess  # nosec
import sys


def error(msg):
    print(json.dumps({
        "failed": True,
        "msg": msg
    }))
    sys.exit(1)


if len(sys.argv) != 2:
    error("Need IP address as module argument")

try:
    args_file = sys.argv[1]
    args_line = file(args_file).read().strip("\n")
    args_re = re.compile('\s(?=(?:[^"]*"[^"]*")*[^"]*$)')
    args_arr = re.split(args_re, args_line)
    args = {a.split('=')[0]: a.split('=')[1].replace('"', '')
            for a in args_arr if a.find('=') > 0}
except Exception as e:
    error("Cannot read IP from input file: " + str(e))

# validate input - must be IPv4 adddress
try:
    ip = args['ip_address']
    socket.inet_pton(socket.AF_INET, ip)
except Exception as e:
    error("Received invalid IPv4 address: " + ip)

# Get DNS name registered for IP
try:
    hostname = socket.gethostbyaddr(ip)[0].split('.')[0]
except Exception as e:
    error("Failed to lookup hostname, failed")
else:
    answer = {"rabbitmq_host": hostname, "failed": False}

# If this ip belongs to this host also set ansible facts
args = ["/usr/sbin/ip", "addr"]
ip_entries = subprocess.check_output(args, shell=False)  # nosec
pattern = re.compile(" +inet (\d+\.\d+\.\d+\.\d+)")
addresses = re.findall(pattern, ip_entries)
if ip in addresses:
    answer["ansible_facts"] = {
        "rabbitmq_host": hostname, "rabbitmq_ip": ip
    }

print(json.dumps(answer))

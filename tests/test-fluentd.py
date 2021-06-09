#!/usr/bin/env python3

LOG_FILE = '/var/log/kolla/fluentd/fluentd-tsv-logger.log'


def validate(programs, unmatched):
    expected = {
        'apache-error', 'neutron-openvswitch-agent',
        'keystone-apache-admin-access', 'nova-conductor', 'keystone',
        'nova-manage', 'nova-metadata-access', 'glance-api', 'nova-scheduler',
        'nova-compute', 'heat-api-error', 'nova-api-error',
        'keystone-apache-public-access', 'neutron-l3-agent',
        'neutron-metadata-agent', 'neutron-server', 'nova-api',
        'heat-api-access', 'keystone-apache-public-error', 'horizon-access',
        'nova-api-access', 'rabbit', 'neutron-dhcp-agent',
        'keystone-apache-admin-error', 'placement-api-access',
        'heat-api-cfn-access', 'heat-api', 'heat-engine', 'nova-novncproxy',
        'heat-api-cfn', 'mariadb', 'fluent', 'nova-metadata-error'
    }
    missing = expected - programs
    if missing:
        raise Exception("Missing programs: %s" % ", ".join(missing))
    if unmatched:
        raise Exception("Unmatched events: %s" % ", ".join(unmatched))


def main():
    with open(LOG_FILE) as tsv:
        programs = set()
        unmatched = set()
        for line in tsv.readlines():
            values = line.split('\t')
            try:
                tag, hostname, programname = values
            except:
                print("Unable to parse line", line)
                pass
            else:
                tag = tag.strip()
                programname = programname.strip()
                if tag == 'unmatched':
                    unmatched.add(programname)
                if programname:
                    programs.add(programname)
    print("Programs", programs)
    print("Unmatched", unmatched)
    validate(programs, unmatched)


main()

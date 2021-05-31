#!/usr/bin/env bash

# NOTE(hinermar): Due to python dbus package being dependent on system
# packages it cannot be installed inside virtual environment the usual way.
# This can be corrected by giving the environment access to global
# site-packages, which in turn causes ansible package to not install inside
# the environment. When this happens our module_utils are linked to global
# site packages and then after tests they are unlinked by this script as to
# not clutter the global directory.

kolla_test_modules='/etc/kolla/kolla_test_modules'

if [[ -e ${kolla_test_modules} ]]; then
    while IFS= read -r file; do
        unlink ${file}
    done < ${kolla_test_modules}

    rm -f ${kolla_test_modules}
fi

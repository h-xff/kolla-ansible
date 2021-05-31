#!/usr/bin/env bash

# NOTE(hinermar): During deployment, Ansible handles module discovery
# through it's config file. In testing environment this feature is
# not present so it's necessary to link module files to environment
# package directory so they can be discovered by python interpreter.


local_module_utils=${1}/ansible/module_utils
global_module_utils=$(python3 -c 'import ansible as a; print(a.__path__[0])')/module_utils
env_module_utils=${2}/ansible/module_utils

kolla_test_modules='/etc/kolla/kolla_test_modules'

realpath $env_module_utils 2>/dev/null
if [[ $? == 0 ]]; then
    dest_module_utils=${env_module_utils}
    global_used=false
else
    dest_module_utils=${global_module_utils}
    >${kolla_test_modules}
    global_used=true
fi

for file_path in ${local_module_utils}/*; do
    file_name=$(basename ${file_path})
    source=$(realpath ${file_path})
    destination=$(realpath ${dest_module_utils})/${file_name}

    # exclude irrelevant files and directories
    if [[ ${file_name} =~ ^__.*?__$ ]]; then
        continue
    fi

    ln -fs ${source} ${destination}

    # save files linked to global site-packages for removal after tests finish
    if [[ ${global_used} = true ]]; then
        echo ${destination} >> ${kolla_test_modules}
    fi
done

if [[ -z "${OS_SYSTEM_SCOPE_SET}" ]]; then
  export OS_SYSTEM_SCOPE=all
  unset OS_SYSTEM_SCOPE_SET=True
  unset OS_PROJECT_DOMAIN_NAME=Default
  unset OS_PROJECT_NAME=admin
  unset OS_TENANT_NAME=admin
fi

if [[ ! -z "${OS_SYSTEM_SCOPE}" ]]; then
  echo $OS_SYSTEM_SCOPE
  unset OS_SYSTEM_SCOPE
  export OS_SYSTEM_SCOPE_SET=True
  export OS_PROJECT_DOMAIN_NAME=Default
  export OS_PROJECT_NAME=admin
  export OS_TENANT_NAME=admin
fi
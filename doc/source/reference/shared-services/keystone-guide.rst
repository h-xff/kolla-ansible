.. _keystone-guide:

===========================
Keystone - Identity service
===========================

Tokens
------

The Keystone token provider is configured via ``keystone_token_provider``. The
default value for this is ``fernet``.

Fernet Tokens
~~~~~~~~~~~~~

Fernet tokens require the use of keys that must be synchronised between
Keystone servers. Kolla Ansible deploys two containers to handle this -
``keystone_ssh`` is an SSH server, and ``keystone_fernet`` runs cron jobs
to rotate keys when necessary. In a multi-host control plane, these rotations
are performed by the hosts in a round-robin manner.

The following variables may be used to configure the token expiry and key
rotation.

``fernet_token_expiry``
    Keystone fernet token expiry in seconds. Default is 86400, or 1 day.
``fernet_allow_expired_window``
    Keystone window to allow expired fernet tokens. Default is 172800, or 2
    days.
``fernet_key_rotation_interval``
    Keystone fernet key rotation interval in seconds. Default is sum of token
    expiry and allow expired window - 3 days. This ensures the minimum number
    of keys are active. If this interval is lower than the sum of the token
    expiry and allow expired window, multiple active keys will be necessary.

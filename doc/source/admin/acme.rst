.. acme:

======================
ACME Challenge Support
======================

Kolla Ansible has two modes of ACME integration:

- External ACME client
- Kolla Ansible managed certbot with Let's Encrypt service

ACME http-01 challenge support
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

This guide describes how to configure Kolla Ansible to enable ACME http-01
challenge support.
As of Victoria, Kolla Ansible supports configuring HAProxy Horizon frontend
to proxy ACME http-01 challenge requests to selected external (not deployed
by Kolla Ansible) ACME client servers. These can be ad-hoc or regular servers.
This guide assumes general knowledge of ACME.

Do note ACME supports http-01 challenge only over official HTTP(S) ports, that
is 80 (for HTTP) and 443 (for HTTPS). Only Horizon is normally deployed on such
port with Kolla Ansible (other services use custom ports). This means that,
as of now, running Horizon is mandatory to support ACME http-01 challenge.

How To (External ACME client)
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

You need to determine the IP address (and port) of the ACME client server
used for http-01 challenge (e.g. the host you use to run certbot).
The default port is usually ``80`` (HTTP). Assuming the IP address of that host
is ``192.168.1.1``, the config would look like the following:

.. code-block:: yaml

  enable_horizon: "yes"
  acme_client_servers:
    - server certbot 192.168.1.1:80

``acme_client_servers`` is a list of HAProxy backend server directives. The
first parameter is the name of the backend server - it can be arbitrary and
is used for logging purposes.

After (re)deploying, you can proceed with running the client to host the
http-01 challenge files. Please ensure Horizon frontend responds on the domain
you request the certificate for.

To use the newly-generated key-cert pair, follow the :doc:`tls` guide.

Certificates Generated with Let's Encrypt Service
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

The Let's Encrypt service, which generates trusted, production ready TLS
certificates, is directly supported in Kolla Ansible. To use the Let's Encrypt
service, you must own domain names that resolve to the VIP addresses.

Configure the following options in ``globals.yml`` to match your domain names:

- ``kolla_internal_fqdn``
- ``kolla_external_fqdn``

Enable one or both the following options:

.. code-block:: yaml

  kolla_enable_tls_external: "yes"
  kolla_enable_tls_internal: "yes"

Enable the following options:

.. code-block:: yaml

  kolla_copy_ca_into_containers: "yes"
  enable_letsencrypt: "yes"
  kolla_admin_openrc_cacert: "{{ kolla_certificates_dir }}/ca/root.crt"
  letsencrypt_email: "example@email.org"

By enabling the Let's Encrypt service, the configuration for
``acme_client_servers`` is automatically configured.

Kolla Ansibile must be bootstrapped with self signed TLS certificates
before executing certbot. This can be performed using the ``certificates``
command.

.. code-block:: console

  kolla-ansible -i ~/multinode certificates

After deployment has completed, the Let's Encrypt container
will execute the "certbot" process to generate the trusted TLS certificates.
After the certificates are successfully generated, the HAProxy container will
replace the self signed certificates with the Let's Encrypt certificates. The
Let's Encrypt certificates will then be distributed to the other openstack
nodes that are running the HAProxy container.

The Let's Encrypt container will attempt to renew the certificates every 12
hours, and will automatically distribute new certificates to the OpenStack
deployment.

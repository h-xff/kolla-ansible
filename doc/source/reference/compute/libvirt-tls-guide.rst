.. libvirt-tls-guide:

===========
Libvirt TLS
===========

The default configuration of kolla-ansible is to run libvirt over tcp, with
auth disabled. As long as one takes steps to protect who can access the port
this works well. However, in the case where you want live-migration to be
allowed across hypervisors one may want to either add some level of
authentication to the connections or make sure VM data is passed between HV's
in a secure manner. To do this we can enable tls for libvirt and make nova use
it.

Use libvirt TLS
~~~~~~~~~~~~~~~

Libvirt TLS can be enabled in kolla-ansbile by setting the following option in
``/etc/kolla/globals.yml``:

.. code-block:: yaml

   libvirt_tls: "yes"

Creation of the TLS certificates is currently out-of-scope for kolla-ansible.
So you will need either use an already existing Internal CA or you will need to
generate your own offline CA. For the TLS communication to work correctly you
will have to supply kolla-ansible the following pieces of information:

* cacert.pem

  - This is the CA's public cert that all of the client and server certs are
    signed with. Libvirt and nova-compute will need this so it can verify that
    all the certs being used were signed by the CA and should be trusted.

* serverkey.pem

  - This is private key for the server, this is no different than the private
    key of an ssl cert. It should be carefully protected, just like the
    private key of an ssl cert.

* servercert.pem

  - This is the public cert for the server. Libvirt will present this cert to
    any connection made to the TLS port. This is no different than the public
    cert part of a standard ssl cert/key.

* clientkey.pem

  - This is the client private key, nova-compute/libvirt will use this
    when it is connecting to libvirt. Think of this as an ssh private_key
    and protect it in a similar manner.

* clientcert.pem

  - This is the client cert that nova-compute/libvirt will present when it is
    connection to libvirt. Think of this as the public side of an ssh key.

Kolla_ansible will for these files for each compute node in the following
locations and order:

- ``/etc/kolla/libvirt-tls/<hostname>/``
- ``/etc/kolla/libvirt-tls/``

In most cases you will want to have a unique set of server and client certs and
keys per HV and with a common CA cert. In this case you would place each of
the server/client cert and key pem files under
``/etc/kolla/libvirt-tls/<hostname>/`` and the CA cert under
``/etc/kolla/libvirt-tls``.

However, it is possible to make use of wildcard server cert and a single client
certificate that is shared by all servers. This will allow you to generate a
single client cert and a single server cert that is shared across every HV. In
this case you would store everything under ``/etc/kolla/libvirt-tls/``.

On more option for deployers who already have automation to get TLS certs onto
servers is to disable certificate management under ``/etc/kolla/globals.yaml``:

.. code-block:: yaml

   libvirt_tls_manage_certs: "no"

With this option disabled kolla-ansible will simply assume that certs and keys
are already installed in their correct locations. Deployers will be
responsible for making sure that the TLS certs/keys get placed in to the
correct container configuration directories on the servers so that they can get
copied into the nova-compute and nova-libvirt containers. With this option
disabled you will also be responsible for restarting the nova-compute and
nova-libvirt containers when the certs are updated. As kolla-ansible will not
be able to tell when the files have changed.

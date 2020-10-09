.. _centos8:

========
CentOS 8
========

This section covers use of Kolla Ansible on CentOS 8 in the Train release. From
the 9.1.0 release, Kolla Ansible supports both CentOS 7 and 8.

Feature removal
---------------

Note that the following features are not available on CentOS 8:

* integrated Ceph deployment. External Ceph intregration is still supported
* SCSI target daemon has been dropped in favour of LIO.
  ``cinder_target_helper`` is now ``lio`` by default on CentOS 8

Container images
----------------

For details on how to build images for CentOS 8, see the :kolla-doc:`Kolla
image building guide <admin/image-building.html#building-kolla-images>`. Note
that for the Train release only, Kolla Ansible applies a ``-centos8`` suffix
(configured via ``openstack_tag_suffix``) to image tags by default on CentOS 8
hosts. The default tag on CentOS 8 hosts is therefore ``train-centos8``. This
is to differentiate CentOS 7 and CentOS 8 container images.

The host and containers should use the same major version of CentOS.

Migrating from CentOS 7 to CentOS 8
-----------------------------------

This section describes how to migrate an existing deployment from CentOS 7 to
CentOS 8.

The Train release is the last release to support CentOS 7, and the first to
support CentOS 8. CentOS 7 users wishing to upgrade beyond Train must therefore
migrate to CentOS 8.

There is no supported upgrade path from CentOS 7 to CentOS 8. Since we want to
use the same major versions of CentOS in the host and containers, the hosts
must be reinstalled with CentOS 8 before CentOS 8 containers are deployed.
Where possible, this should be done in batches to avoid downtime. The high
level workflow is:

* deploy or upgrade to the Train release onto CentOS 7 hosts
* upgrade services where necessary to ensure compatibility with CentOS 8
* migrate hosts to CentOS 8 in batches

For each batch, the high level workflow is:

* remove the batch of hosts from the cluster
* reinstall the batch of hosts using CentOS 8 (out of scope for Kolla Ansible)
* bootstrap the batch of hosts
* deploy services to the batch of hosts

Note that in a multi-node system it is possible to have a mix of CentOS 7 and
CentOS 8 hosts while the migration takes place.

Service compatibility
~~~~~~~~~~~~~~~~~~~~~

RabbitMQ
########

CentOS 7 by default uses RabbitMQ 3.7.10. CentOS 8 only supports RabbitMQ
3.7.24+. It is therefore necessary to upgrade RabbitMQ containers on CentOS 7
hosts to be compatible with those on CentOS 8 hosts. This can be done by adding
the following in ``globals.yml``:

.. code-block:: yaml

   rabbitmq_use_3_7_24_on_centos7: true

Now upgrade RabbitMQ:

.. code-block:: console

   kolla-ansible -i <inventory> upgrade -t rabbitmq

Elasticsearch & Kibana
######################

CentOS 7 by default uses Elasticsearch and Kibana 5.x. CentOS 8 only suppports
6.x. It is therefore necessary to upgrade Elasticsearch and Kibana containers
on CentOS 7 hosts to be compatible with those on CentOS 8 hosts. This can be
done by adding the following in ``globals.yml``:

.. code-block:: yaml

   elasticsearch_use_v6: true
   kibana_use_v6: true

Now upgrade Elasticsearch & Kibana:

.. code-block:: console

   kolla-ansible -i <inventory> upgrade -t elasticsearch,kibana

Batched migration
~~~~~~~~~~~~~~~~~

TODO

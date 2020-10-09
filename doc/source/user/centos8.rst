.. _centos8:

========
CentOS 8
========

This section covers use of Kolla Ansible on CentOS 8 in the Train release. From
the 9.1.0 release, Kolla Ansible supports both CentOS 7 and 8. However, CentOS
7 is used by default, and some configuration changes are required to use CentOS
8.

Container images
----------------

For details on how to build images for CentOS 8, see the :kolla-doc:`Kolla
image building guide <admin/image-building.html#building-kolla-images>`. Note
that for the Train release only, Kolla Ansible applies a ``-centos8`` suffix
(configured via ``openstack_tag_suffix``) to image tags by default on CentOS 8
hosts. The default tag is therefore ``train-centos8``. This is to differentiate
CentOS 7 and CentOS 8 container images.

Migrating from CentOS 7 to CentOS 8
-----------------------------------

This section describes how to migrate an existing deployment from CentOS 7 to
CentOS 8. The high level workflow is:

* deploy or upgrade to the Train release onto CentOS 7 hosts
* upgrade services where necessary to ensure compatibility with CentOS 8
* in batches of hosts:

  * remove the batch of hosts from the cluster
  * reprovision the batch of hosts using CentOS 8
  * deploy services to the batch of hosts

Note that in a multinode system it is possible to have a mix of CentOS 7 and
CentOS 8 hosts while the migration takes place.

RabbitMQ
~~~~~~~~

CentOS 7 by default uses RabbitMQ 3.7.10. CentOS 8 only supports RabbitMQ
3.7.24+. It is therefore necessary to upgrade RabbitMQ containers on CentOS 7
hosts to be compatible with those on CentOS 8 hosts. This can be done by adding
the following in ``globals.yml``:

.. code-block:: yaml

   rabbitmq_use_3_7_24_on_centos7: true

Now redeploy RabbitMQ:

.. code-block:: console

   kolla-ansible -i <inventory> deploy -t rabbitmq

Elasticsearch & Kibana
~~~~~~~~~~~~~~~~~~~~~~

CentOS 7 by default uses Elasticsearch and Kibana 5.x. CentOS 8 only suppports
6.x. It is therefore necessary to upgrade Elasticsearch and Kibana containers
on CentOS 7 hosts to be compatible with those on CentOS 8 hosts. This can be
done by adding the following in ``globals.yml``:

.. code-block:: yaml

   elasticsearch_use_v6: true
   kibana_use_v6: true

Now redeploy Elasticsearch & Kibana:

.. code-block:: console

   kolla-ansible -i <inventory> deploy -t elasticsearch,kibana

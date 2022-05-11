.. cinder-guide-pure:

=====================================
Pure Storage FlashArray for OpenStack
=====================================

Pure Storage FlashArray Cinder Driver
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

To use the ``Pure Storage FlashArray iSCSI`` Cinder backend, enable and
configure the ``FlashArray iSCSI`` Cinder driver in ``/etc/kolla/globals.yml``.

.. code-block:: yaml

  enable_cinder_backend_pure_iscsi: "yes"

.. end

Also set the values for the following parameters in ``/etc/kolla/globals.yml``:

 * pure_api_token
 * pure_san_ip
 * pure_use_chap
 * pure_use_multipath
 * pure_iscsi_cidr_list
 * pure_eradicate_on_delete
 * pure_automatic_max_oversubscription_ratio

For details on how to use these parameters, refer to the
`Pure Storage Cinder Reference Guide<https://docs.openstack.org/cinder/latest/configuration/block-storage/drivers/pure-storage-driver.html>_`.

The use of this backend requires that the ``purestorage`` SDK package is
installed in the ``cinder-volume`` container. To do this follow the steps
outlined in the `kolla image building guide<https://docs.openstack.org/kolla/latest/admin/image-building.html>_`
particularly the ``Package Customisation`` and ``Custom Repos`` sections.

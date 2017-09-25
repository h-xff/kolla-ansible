Kolla Release process
=====================

.. warning::

  This document is not intended to be executed by no other than
  release liason or person with the permission of release liason
  or PTL during specific dates.
  **Please DO NOT execute this steps.**

This document aims to add knowledge for future release liason
and acts as sample guide to release new series, create milestones,
migrate bugs to other release and set stable and development
branchs in kolla project.

Example doing release from pike-rc1 to new queens release

Create new release in OpenStack gobernance
------------------------------------------

TBD

Create new release in current series
------------------------------------

Go to current series https://launchpad.net/kolla-ansible/+milestone/pike-rc1

In "Milestone information" section click in "Create release" button.

Fill required fields in form:

  - Date released: 2017-08-31

Click "create release" button to submit form.

Release is created.


Create next milestone
---------------------

Go to https://launchpad.net/kolla-ansible/pike

In "Milestones and releases" section click in "Create milestone" button.

Fill form with required fields:
  - name: pike-rc2
  - date targeted: 2017-09-08

Click "Create milestone" button to submit form.

pike-rc2 milestone is created.


Create new Series
-----------------

Go to https://launchpad.net/kolla-ansible

In "Series and milestones" section click in "Register a series"

Fill required fields in form:

  - name: Queens
  - Summary: OpenStack Queens Release

Submit form clicking in "Register series" button

Create first mileston in new series as done in "Create next milestone" section
of this doc.
Date can be retrieved from https://releases.openstack.org/queens/schedule.html


Set current stable branch
-------------------------

Go to https://launchpad.net/kolla-ansible/pike

In "Series information" click in "Status" and change from "Active Development"
to "Current Stable Release"

Click "Change" button to submit the change.

Branch now is current stable release.


Set new development branch
--------------------------

Go to https://launchpad.net/kolla-ansible/queens

In "Series information" click in "Project development focus"

Change "Development focus" to "kolla-ansible queens"

Click "Change" button to submit the change.

New series is current development focus branch.


Migrate active bugs to next release
-----------------------------------

Clone https://github.com/openstack-infra/release-tools.git repository.

::

   git clone https://github.com/openstack-infra/release-tools.git

In release-tools repo folder, install requirements and few dependencies

   pip install -U -r requirements.txt
   pip install lazr.restfulclient launchpadlib keyrings.alt

Migrate bugs from pike-rc1 to queens-1
This command will open a browser to authenticate in launchpad and create
a token.

  ./process_bugs.py  --milestone pike-rc1 --settarget queens-1 kolla-ansible

.. note::

   launchpad have limits in requests not moving all bugs. If this happens execute
   again the script until all active bugs are migrated.

Verify no bug is left in previous milestone at https://launchpad.net/kolla/pike/pike-rc1

..
 This work is licensed under a Creative Commons Attribution 3.0 Unported
 License.

 http://creativecommons.org/licenses/by/3.0/legalcode

..
 This template should be in ReSTructured text. The filename in the git
 repository should match the launchpad URL, for example a URL of
 https://blueprints.launchpad.net/kolla/+spec/awesome-thing should be named
 awesome-thing.rst . Please do not delete any of the sections in this
 template. If you have nothing to say for a whole section, just write: None
 For help with syntax, see http://www.sphinx-doc.org/en/stable/rest.html
 To test out your formatting, see http://www.tele3.cz/jbar/rest/rest.html

========
CentOS 8
========

https://blueprints.launchpad.net/kolla/+spec/centos-rhel-8
https://blueprints.launchpad.net/kolla-ansible/+spec/centos-rhel-8

CentOS 8 is here, and RDO support for CentOS 7 is going away.

Problem description
===================

Kolla images
------------

Train is the last release of OpenStack to support Python 2. Since CentOS 7
provides only limited support for Python 3, RDO plans to support only CentOS 8
for the Ussuri cycle.

While RDO Train initially only provided Python 2 based RPMs for CentOS 7, it is
expected that Python 3 based Train RPMs will be made available for CentOS 8. We
should therefore support building Train images with either CentOS 7 or CentOS 8
as a base. Both sets of images should be published to Dockerhub. The image
naming scheme will need to take account of the OS version, which it currently
does not.

Kolla Ansible
-------------

There is no supported upgrade path between CentOS 7 and 8 hosts - a full
reinstall is necessary. This provides us with one release (Train) that supports
both CentOS 7 and 8, with which we could perform a rolling reinstallation of
hosts. The cloud should continue to operate in this mixed 7/8 mode during the
migration.

Proposed change
===============

Kolla images - Ussuri
---------------------

Support for building CentOS 8 based container images will be added to Kolla
during the Ussuri cycle. Initially, this will be in parallel with CentOS 7
support, and controlled via the ``distro-package-manager`` configuration
option, which takes its default value from the base image tag (``7.*`` for
``yum``, ``8.*`` for ``dnf``).

New build and publishing CI jobs will be added for CentOS 8. We will use an
alternative Docker image tag to tag CentOS 8 images on Dockerhub:
``master-centos8``.

Once this work is complete, support for CentOS 7 will be removed. CentOS 8
images will then be tagged as ``master`` (or ``ussuri`` after branching). This
two-phase approach allows for a clean backport to Train.

Kolla images - Train
--------------------

The CentOS 8 support developed for Ussuri will be backported to the
stable/train branch. Since these changes are significant, we should advertise
this clearly to users who might not be expecting it on a stable branch.
Train images will be built and published for CentOS 7 and 8.

Security impact
---------------
How does this feature impact the securtiy of the deployed OpenStack.

Performance Impact
------------------
Does this feature impact the performance of the deployment or the
resultant OpenStack installation.

Alternatives
------------

This is an optional section, where it does apply we'd just like a demonstration
that some thought has been put into why the proposed approach is the best one.

Implementation
==============

Assignee(s)
-----------

Primary assignees:
  Marcin Juszkiewicz (hrw)
  Mark Goddard (mgoddard)
  Michal Nasiadka (mnasiadka)
  Radoslaw Pilisek (yoctozepto)

Work Items
----------

Work items or tasks -- break the feature up into the things that need to be
done to implement it. Those parts might end up being done by different people,
but we're mostly trying to understand the timeline for implementation.

Testing
=======
How are you proposing to test this feature.

Documentation Impact
====================
What documentation will be done to describe this feature to developers
and operators.

References
==========
Any links to external documentation.


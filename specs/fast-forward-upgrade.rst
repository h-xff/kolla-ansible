..
 This work is licensed under a Creative Commons Attribution 3.0 Unported
 License.

 http://creativecommons.org/licenses/by/3.0/legalcode


===========================
Online fast forward upgrade
===========================

Include the URL of your launchpad blueprint:

https://blueprints.launchpad.net/kolla/+spec/example

Fast forward upgrade is needed by many operators, due to they usually want
to skip 2-3 release in production.

Problem description
===================

Operators usually want to upgrade over more than one release. In Denver PTG,
Fast forward upgrade (FFU) has 2 days session and get some attention from
many developers and operators. Support for FFU should be done by both
services from theirself and from automation project.

As a deployment project, Kolla should provide mechanism to provide FFU
capability for user OpenStack service supports it.

FFU is time consuming progress, so we should do it online as far as possible.

Use cases
---------
1. Current OpenStack cluster is running on Ocata release, user run upgrade
   to Queens, with FFU enable, afterthat, user get OpenStack Queens.

Proposed change
===============

The spec consists of following changes for provide FFU support
in Kolla-Ansible.

Ansible strategy improvement: Support upgrade services in batch (currently we
can only upgrade all nodes or one-by-one)

Support configuration migration with genconfig action.

Provide new command/option to set current OpenStack version,
add option to set label for intermediate image version.


Security impact
---------------
This feature does not introduce any security impact.

Performance Impact
------------------
TBA

Implementation
==============

Assignee(s)
-----------

Primary assignee:
  Duong Ha-Quang <duonghq@vn.fujitsu.com>
  Eduardo Gonzalez <dabarren@gmail.com>


Milestones
----------

Target Milestone for completion:
  rocky-1

Work Items
----------

* Implement rolling upgrade for all ready OpenStack services
* Support multiple image versions
  Support configuration for multiple OpenStack versions.
* Support multiple OpenStack version deployment, there are 2 options here:
  - Pull/install intermediate Kolla-ansible version and use it for
    upgrade OpenStack version-by-version
  - Support upgrade to specific OpenStack version (for 2-3 latest version)

Testing
=======

TBA

Documentation Impact
====================
Both developer and operator documentation must be updated to reflect this
changes.

References
==========
Any links to external documentation.

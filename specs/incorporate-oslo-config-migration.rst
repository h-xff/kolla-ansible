..
   This work is licensed under a Creative Commons Attribution 3.0 Unported
 License.

 http://creativecommons.org/licenses/by/3.0/legalcode

==================================================
Incorporate oslo config migration in Kolla-ansible
==================================================

This blueprint specifies an approach to integrate Oslo config migration in Kolla-ansible, which is useful for apply FFU in Kolla end even non-FFU.

Problem description
===================

Two of the most important and challenging requirements in OpenStack upgrading are database migration and configuration migration. Database migration has been done by service itself and already implemented in Kolla but nothing for configuration migration.

Configuration migration is implemented partially in Oslo [1] and we should apply it in Kolla.

Requirements
============

Oslo configuration migration must be fully implemented in order to incorporate in any deployment tool.

Implementation base idea
========================

Due to Oslo config migration only works on concrete config file but not config template with external value, so we cannot migrate our template directly.

Oslo config migration needs service installed for working, so we need to make specific image and bring up (start) the corresponding container for Oslo config migration work.

Approach 1
==========

Migration configurations after it’s rendered in Ansible.

- Add option `--yes-i-really-really-want-migration-config` to Kolla CLI.
- Dry-run configuration render and migrate these, if any error occur in migration progress, abort current operation.
- Run actual genconfig action.

Approach 2
==========

Template and value migration

- Template migration: reimplement oslo config migration for work on template)
- Value migration: Gather all user configuration value files (user specified directory), try to generate all possible configuration file and create report for user to make decision, try to migrate as much as possible.

[1] https://review.openstack.org/#/c/520043/

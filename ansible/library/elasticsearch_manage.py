#!/usr/bin/python
import elasticsearch
import json
import os
import sys
import urllib2
import base64
import logging


def read_object_from_file(filename):
    obj = {}
    with open(filename, 'rb') as f:
        obj = json.loads(f.read().decode('utf-8'))
    return obj

def read_pkg_from_file(filename):
    obj = {}
    with open(filename, 'rb') as f:
         obj = json.loads(f.read().decode('utf-8'))
    return obj


class ElasticsearchManger(object):
    def __init__(self, module):
        self.module = module
        self.params = module.params
        self.changed = False
        self.filename = module.params['body_filename']
        self.id = module.params['id']
        self.index = module.params['index']
        self.doc_type = module.params['doc_type']   
        self.es = elasticsearch.Elasticsearch(
            [{'host': self.params['host'], 'port': self.params['port']}]) 
        self.body = read_object_from_file(self.filename)

    def search(self):
        self.changed = self.es.search(index, doc_type, body)

    def get(self):
        self.es.get(index, doc_type, id)

    def update(self):
        self.changed = self.es.update(self.index, self.doc_type, self.id, self.body)

    def delete(self):
        self.changed = self.es.delete(index, doc_type, id)
    
    def bulk(self):
        self.es.bulk(self.index, self.body)
    
    def create(self):
        if self.doc_type == "template":
           try:
              self.es.indices.put_template(self.id, self.body)
              self.changed = True
           except elasticsearch.exceptions.ConflictError:
              self.changed = False
        else:
           try:
              re = self.es.create(self.index, self.doc_type, self.id, self.body)
              self.changed = True
           except elasticsearch.exceptions.ConflictError:
              self.changed = False

def main():
    required_if = [
        ['actions', 'search', ['index']],
        ['actions', 'get', ['index', 'doc_type', 'id']],
        ['actions', 'update', ['index', 'doc_type', 'id']],
        ['actions', 'delete', ['index', 'doc_type', 'id']],
        ['actions', 'create', ['index', 'doc_type', 'id']],
        ['actions', 'bulk', ['index']]
     ]

    argument_spec=dict(
            actions=dict(requird=True, type='str',
                         choices=['create', 'search', 'update',
                                  'delete', 'get', 'bulk']),
            api_version=dict(requird=False, type='str', default='auto'),
            host=dict(requird=True, type='str', default="localhost"),
            port=dict(requird=True, type='str', default="9200"),
            name=dict(requird=False, type='str'),
            doc_type=dict(requird=False, type='str'),
            id=dict(requird=False, type='str'),
            index=dict(requird=False, type='str'),
            body_filename=dict(required=False, type='str')
    )

    module = AnsibleModule(
        argument_spec=argument_spec,
        required_if=required_if,
        bypass_checks=True
    )
  
    es = ElasticsearchManger(module)
    result = bool(getattr(es, module.params.get('actions'))())
    module.exit_json(changed=es.changed, result=result)


from ansible.module_utils.basic import *  # noqa
if __name__ == "__main__":
    main()

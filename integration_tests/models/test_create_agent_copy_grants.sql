{{ config(materialized='agent', static_analysis='off', meta={
    'comment': 'Integration test agent - exercises CREATE OR REPLACE AGENT with COPY GRANTS, COMMENT, and PROFILE together',
    'profile': '{"display_name": "Copy Grants Test Agent", "avatar": "default", "color": "blue"}',
    'create_or_replace': true,
    'copy_grants': true
}) }}
models:
  orchestration: auto
instructions:
  response: 'Integration test agent for the CREATE AGENT copy_grants/comment/profile clause-order regression test.'

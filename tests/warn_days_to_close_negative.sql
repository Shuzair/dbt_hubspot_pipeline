-- A deal that went through the pipeline should not have a close date before its create
-- date. The close date can be edited, so on real data it can happen. That is a question
-- for the person who owns the deal, not an error in the models, so this only warns.
-- Deals typed in after they had closed have no days to close at all (their close date can
-- really be earlier than their create date), so every value that is there is checked.
-- The demo data has no such deal.

{{ config(severity='warn') }}

select
    deal_id,
    created_date,
    close_date,
    days_to_close
from {{ ref('fct_deals') }}
where days_to_close < 0

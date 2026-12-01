-- A won deal with no amount adds nothing to the amount won. That is a question for
-- the person who owns the deal, not an error in the models, so this only warns.

{{ config(severity='warn') }}

select
    deal_id,
    deal_name,
    owner_id,
    close_date
from {{ ref('fct_deals') }}
where is_won
  and is_missing_amount

-- An open deal owned by someone who has left is a deal nobody is working on.
-- It only warns: the fix is in HubSpot, by giving the deal to someone else.

{{ config(severity='warn') }}

select
    deals.deal_id,
    deals.deal_name,
    owners.owner_name
from {{ ref('fct_deals') }} as deals
inner join {{ ref('dim_owners') }} as owners
    on owners.owner_id = deals.owner_id
where deals.is_open
  and not owners.is_active

-- One row each time HubSpot wrote a tracked deal property: here the amount and the owner.
-- The value is text, because one column holds every property. It is cast where it is used.
-- A cleared value can arrive as an empty text or as nothing; both become empty here.

select
    deal_id,
    name               as property_name,
    nullif(value, '')  as property_value,
    "timestamp"        as changed_at,
    source             as change_source
from {{ ref('hubspot_deal_property_history') }}

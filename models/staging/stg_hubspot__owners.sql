-- One row per HubSpot owner: a person deals can be assigned to.

select
    owner_id,
    first_name || ' ' || last_name as owner_name,
    is_active,
    created_at
from {{ ref('hubspot_owner') }}

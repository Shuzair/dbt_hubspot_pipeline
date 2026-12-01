-- One row per owner (sales rep), including people who have left.

select
    owner_id,
    owner_name,
    is_active,
    created_at
from {{ ref('stg_hubspot__owners') }}

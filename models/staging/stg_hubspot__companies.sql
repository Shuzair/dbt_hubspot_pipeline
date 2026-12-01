-- One row per company. subscriber_count is a custom property of this demo: how large the
-- creator's email list is.

select
    id                        as company_id,
    property_name             as company_name,
    property_subscriber_count as subscriber_count,
    property_createdate       as created_at,
    is_deleted
from {{ ref('hubspot_company') }}

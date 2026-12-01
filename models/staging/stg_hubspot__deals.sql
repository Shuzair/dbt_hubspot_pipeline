-- One row per deal, as it is in HubSpot now. Names and types only, plus two flags that
-- say which rows are not real deals. Nothing is filtered out here.

select
    deal_id,
    deal_pipeline_id                          as pipeline_id,
    deal_pipeline_stage_id                    as stage_id,
    owner_id,
    property_dealname                         as deal_name,
    property_amount                           as amount,
    property_createdate                       as created_at,
    cast(property_closedate as date)          as close_date,
    property_dealtype                         as deal_type,
    property_closed_lost_reason               as closed_lost_reason,
    coalesce(property_deal_source, 'unknown') as deal_source,
    is_deleted,
    lower(property_dealname) like 'test %'    as is_test,
    _fivetran_synced                          as synced_at
from {{ ref('hubspot_deal') }}

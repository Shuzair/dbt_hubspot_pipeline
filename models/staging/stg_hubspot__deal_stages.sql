-- One row each time HubSpot wrote a deal's stage. The same stage can be written twice in
-- a row; that is tidied up later, in int_hubspot__deal_stage_periods.

select
    deal_id,
    value        as stage_id,
    date_entered as entered_at,
    source       as change_source
from {{ ref('hubspot_deal_stage') }}

-- A finished stay ends after it starts. Two stage changes written at the same moment
-- would break the order of the history, so they are caught here.

select
    deal_id,
    stay_number,
    entered_at,
    exited_at
from {{ ref('fct_deal_stage_history') }}
where exited_at <= entered_at

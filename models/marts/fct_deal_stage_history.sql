-- One row per deal per stay in a stage. A deal that returns to a stage has two rows for it.

select
    stays.deal_id,
    stays.stay_number,
    stays.stage_id,
    stays.stage_label,
    stays.stage_order,
    stays.is_closed,
    stays.entered_at,
    stays.exited_at,
    stays.is_current,
    round({{ dbt.datediff('stays.entered_at', 'coalesce(stays.exited_at, as_of.as_of_at)', 'second') }} / 86400.0, 2) as days_in_stage,
    stays.previous_stage_id,
    stays.is_reopening,
    stays.is_backward_move,
    stays.stages_skipped
from {{ ref('int_hubspot__deal_stage_periods') }} as stays
inner join {{ ref('int_hubspot__valid_deals') }} as deals
    on deals.deal_id = stays.deal_id
cross join {{ ref('int_hubspot__data_as_of') }} as as_of

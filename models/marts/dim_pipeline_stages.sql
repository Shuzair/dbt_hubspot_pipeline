-- One row per stage of the pipeline.

select
    stage_id,
    pipeline_id,
    pipeline_label,
    stage_label,
    stage_order,
    probability,
    is_closed,
    is_closed_won,
    is_closed_lost
from {{ ref('stg_hubspot__pipeline_stages') }}

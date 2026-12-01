-- One row per stage of a deal pipeline, with the pipeline's name beside it.
--
-- The stage table says whether a stage is closed, not whether it is won or lost.
-- HubSpot gives a won stage a win probability of 100% and a lost stage 0%, so the
-- probability tells the two apart.

select
    stages.stage_id,
    stages.pipeline_id,
    pipelines.label                                as pipeline_label,
    stages.label                                   as stage_label,
    stages.display_order                           as stage_order,
    stages.probability,
    stages.is_closed,
    stages.is_closed and stages.probability = 1    as is_closed_won,
    stages.is_closed and stages.probability < 1    as is_closed_lost
from {{ ref('hubspot_deal_pipeline_stage') }} as stages
left join {{ ref('hubspot_deal_pipeline') }} as pipelines
    on pipelines.pipeline_id = stages.pipeline_id

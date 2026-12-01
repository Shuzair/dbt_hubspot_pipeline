-- One row per deal per stay in a stage.
--
-- HubSpot's history has one row each time the stage was written. Three steps turn that
-- into stays:
--   1. drop a row that writes the stage the deal was already in;
--   2. the stay ends when the next one starts;
--   3. compare each stay with the one before it, to see whether the deal moved forward,
--      jumped over stages, fell back, or was opened again after it had closed.

with entries as (

    select
        deal_id,
        stage_id,
        entered_at,
        lag(stage_id) over (partition by deal_id order by entered_at) as previous_stage_id
    from {{ ref('stg_hubspot__deal_stages') }}

),

changes as (

    select *
    from entries
    where previous_stage_id is null
       or previous_stage_id <> stage_id

),

stays as (

    select
        deal_id,
        stage_id,
        previous_stage_id,
        entered_at,
        lead(entered_at) over (partition by deal_id order by entered_at) as exited_at,
        row_number() over (partition by deal_id order by entered_at)     as stay_number
    from changes

)

select
    stays.deal_id,
    stays.stay_number,
    stays.stage_id,
    stages.stage_label,
    stages.stage_order,
    stages.probability,
    stages.is_closed,
    stages.is_closed_won,
    stages.is_closed_lost,
    stays.entered_at,
    stays.exited_at,
    stays.exited_at is null as is_current,
    stays.previous_stage_id,

    -- Opened again: the stay before this one was a closed stage.
    coalesce(previous_stages.is_closed, false) and not stages.is_closed as is_reopening,

    -- Fell back: from one open stage to an earlier open stage.
    coalesce(not previous_stages.is_closed and not stages.is_closed
             and stages.stage_order < previous_stages.stage_order, false) as is_backward_move,

    -- Jumped over: how many open stages lie between the last stage and this one. Counted
    -- only for a move from one open stage to a later open stage. A move into a closed stage
    -- counts 0, also when the deal was won from a stage before the last open one.
    case
        when not previous_stages.is_closed and not stages.is_closed
             and stages.stage_order > previous_stages.stage_order + 1
            then stages.stage_order - previous_stages.stage_order - 1
        else 0
    end as stages_skipped

from stays
left join {{ ref('stg_hubspot__pipeline_stages') }} as stages
    on stages.stage_id = stays.stage_id
left join {{ ref('stg_hubspot__pipeline_stages') }} as previous_stages
    on previous_stages.stage_id = stays.previous_stage_id

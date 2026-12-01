-- One row per month: what was created, what closed, and what was still open at the end.
-- Each measure says in its description which date puts a deal into a month.

with deals as (

    select * from {{ ref('fct_deals') }}

),

months as (

    -- Every month the data covers, and every month a deal closed in. The second part
    -- matters for a deal that was typed in with a close date from before the first day.
    select cast(date_trunc('month', date_day) as date) as month_start
    from {{ ref('int_hubspot__days') }}

    union

    select cast(date_trunc('month', close_date) as date)
    from deals
    where is_closed

),

created as (

    select
        cast(date_trunc('month', created_date) as date) as month_start,
        count(*)     as deals_created,
        sum(amount)  as amount_created
    from deals
    group by 1

),

closed as (

    select
        cast(date_trunc('month', close_date) as date)                                        as month_start,
        sum(case when is_won then 1 else 0 end)                                              as deals_won,
        sum(case when is_lost then 1 else 0 end)                                             as deals_lost,
        sum(case when is_won then amount end)                                                as amount_won,
        sum(case when is_won and deal_type = 'newbusiness' then amount end)                  as new_business_amount_won,
        sum(case when is_won and deal_type = 'existingbusiness' then amount end)             as expansion_amount_won,
        sum(case when is_won then monthly_amount end)                                        as monthly_amount_won,
        avg(case when is_won then amount end)                                                as average_won_amount,
        sum(case when is_won and closed_through_pipeline then 1 else 0 end)                  as deals_won_through_pipeline,
        sum(case when is_lost and closed_through_pipeline then 1 else 0 end)                 as deals_lost_through_pipeline,
        sum(case when is_won and closed_through_pipeline then days_to_close end)             as days_to_close_won_total,
        median(case when is_won and closed_through_pipeline then days_to_close end)          as median_days_to_close_won
    from deals
    where is_closed
    group by 1

),

month_ends as (

    select cast(date_trunc('month', date_day) as date) as month_start, max(date_day) as last_day
    from {{ ref('int_hubspot__days') }}
    group by 1

),

open_at_month_end as (

    select
        month_ends.month_start,
        count(pipeline.deal_id)        as open_deals_at_month_end,
        sum(pipeline.amount)           as open_amount_at_month_end,
        sum(pipeline.weighted_amount)  as weighted_amount_at_month_end
    from month_ends
    left join {{ ref('fct_pipeline_daily') }} as pipeline
        on pipeline.date_day = month_ends.last_day
    group by 1

)

select
    months.month_start,

    coalesce(created.deals_created, 0)  as deals_created,
    coalesce(created.amount_created, 0) as amount_created,

    coalesce(closed.deals_won, 0)       as deals_won,
    coalesce(closed.deals_lost, 0)      as deals_lost,
    coalesce(closed.amount_won, 0)      as amount_won,
    coalesce(closed.new_business_amount_won, 0) as new_business_amount_won,
    coalesce(closed.expansion_amount_won, 0)    as expansion_amount_won,
    coalesce(closed.monthly_amount_won, 0)      as monthly_amount_won,

    -- An average over the won deals that have an amount: a won deal without one is not counted as zero.
    cast(closed.average_won_amount as decimal(18, 2)) as average_won_amount,

    -- Win rate and days to close are worked out on the deals that went through the
    -- pipeline. A deal typed in after it closed is always a win, because nobody types in a
    -- deal they lost, so counting it would make the team look better than it is.
    coalesce(closed.deals_won_through_pipeline, 0)  as deals_won_through_pipeline,
    coalesce(closed.deals_lost_through_pipeline, 0) as deals_lost_through_pipeline,
    case when closed.deals_won_through_pipeline + closed.deals_lost_through_pipeline > 0
        then round(closed.deals_won_through_pipeline * 1.0
                   / (closed.deals_won_through_pipeline + closed.deals_lost_through_pipeline), 4) end as win_rate,

    closed.days_to_close_won_total,
    case when closed.deals_won_through_pipeline > 0
        then round(closed.days_to_close_won_total * 1.0 / closed.deals_won_through_pipeline, 1) end as average_days_to_close_won,
    closed.median_days_to_close_won,

    coalesce(open_at_month_end.open_deals_at_month_end, 0)      as open_deals_at_month_end,
    coalesce(open_at_month_end.open_amount_at_month_end, 0)     as open_amount_at_month_end,
    coalesce(open_at_month_end.weighted_amount_at_month_end, 0) as weighted_amount_at_month_end

from months
left join created
    on created.month_start = months.month_start
left join closed
    on closed.month_start = months.month_start
left join open_at_month_end
    on open_at_month_end.month_start = months.month_start

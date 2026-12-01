-- S01  deals won in March 2026: by close date | by the moment the close was recorded
select
    count(*) filter (close_date between date '2026-03-01' and date '2026-03-31'),
    count(*) filter (cast(closed_at as date) between date '2026-03-01' and date '2026-03-31')
from fct_deals
where is_won;

-- S02  win rate in March, as the project counts it (the deals marked counts_in_win_rate, by close date): won | closed | rate
select count(*) filter (is_won), count(*), round(100.0 * count(*) filter (is_won) / count(*), 2)
from fct_deals
where counts_in_win_rate and close_date between date '2026-03-01' and date '2026-03-31';

-- S02  the same with every closed deal counted: won | closed | rate
select count(*) filter (is_won), count(*), round(100.0 * count(*) filter (is_won) / count(*), 2)
from fct_deals
where is_closed and close_date between date '2026-03-01' and date '2026-03-31';

-- S02  every closed deal, by the moment the close was recorded: won | closed | rate
select count(*) filter (is_won), count(*), round(100.0 * count(*) filter (is_won) / count(*), 2)
from fct_deals
where is_closed and cast(closed_at as date) between date '2026-03-01' and date '2026-03-31';

-- S02  the March row of the monthly table: deals created | won through the pipeline | lost through the pipeline | win rate
select deals_created, deals_won_through_pipeline, deals_lost_through_pipeline, win_rate
from sales_metrics_monthly
where month_start = date '2026-03-01';

-- S03  win rate over the whole period, the deals marked counts_in_win_rate: won | closed | rate
select count(*) filter (is_won), count(*), round(100.0 * count(*) filter (is_won) / count(*), 2)
from fct_deals
where counts_in_win_rate;

-- S03  the same with every closed deal counted: won | closed | rate
select count(*) filter (is_won), count(*), round(100.0 * count(*) filter (is_won) / count(*), 2)
from fct_deals
where is_closed;

-- S03  the deals typed in after they closed: won | lost
select count(*) filter (is_won), count(*) filter (is_lost)
from fct_deals
where was_logged_closed;

-- S04  amount won in July to September: by close date | by the moment the close was recorded
select
    sum(amount) filter (close_date between date '2026-07-01' and date '2026-09-30'),
    sum(amount) filter (cast(closed_at as date) between date '2026-07-01' and date '2026-09-30')
from fct_deals
where is_won;

-- S04  the same with a typed-in deal placed by its close date and every other deal by the day its close was recorded: deals | amount
select count(*), sum(amount)
from fct_deals
where is_won
  and case when was_logged_closed then close_date else cast(closed_at as date) end
      between date '2026-07-01' and date '2026-09-30';

-- S06  average days to close, won deals: the days_to_close column | create date to close date with the typed-in deals counted | creation to the recorded close, every won deal
select
    round(avg(days_to_close), 2),
    round(avg(date_diff('day', created_date, close_date)), 2),
    round(avg(epoch(closed_at - created_at) / 86400.0), 2)
from fct_deals
where is_won;

-- S06  the deals typed in after they closed, create date to close date: deals | fewest days | most days | average | with days_to_close filled
select
    count(*),
    min(date_diff('day', created_date, close_date)),
    max(date_diff('day', created_date, close_date)),
    round(avg(date_diff('day', created_date, close_date)), 2),
    count(days_to_close)
from fct_deals
where was_logged_closed;

-- S06  creation to the recorded close, only the won deals that went through the pipeline: deals | average days | from existing customers | their median days
select
    count(*),
    round(avg(epoch(closed_at - created_at) / 86400.0), 2),
    count(*) filter (deal_type = 'existingbusiness'),
    round(median(epoch(closed_at - created_at) / 86400.0) filter (deal_type = 'existingbusiness'), 2)
from fct_deals
where is_won and closed_through_pipeline;

-- S07  median days to close, won from existing customers: the days_to_close column | create date to close date with the typed-in deals counted | creation to the recorded close, every won deal
select
    median(days_to_close),
    median(date_diff('day', created_date, close_date)),
    round(median(epoch(closed_at - created_at) / 86400.0), 2)
from fct_deals
where is_won and deal_type = 'existingbusiness';

-- S10  Contract sent in the funnel: deals that got that far | of them won | share won
select sum(deals_reached), sum(deals_won), round(100.0 * sum(deals_won) / sum(deals_reached), 2)
from sales_funnel
where stage_id = 'contractsent';

-- S10  the funnel deal by deal, the rows of Contract sent: deals | of them won | share won | rows of a deal that jumped over the stage
select count(*), count(*) filter (is_won), round(100.0 * count(*) filter (is_won) / count(*), 2), count(*) filter (not was_in_stage)
from sales_funnel_by_deal
where stage_id = 'contractsent';

-- S10  deals that had a stay in Contract sent: won | lost | still open | all
select count(*) filter (is_won), count(*) filter (is_lost), count(*) filter (is_open), count(*)
from fct_deals
where deal_id in (select deal_id from fct_deal_stage_history where stage_id = 'contractsent');

-- S10  deals won through the pipeline that never had a stay in Contract sent
select count(*)
from fct_deals
where is_won and closed_through_pipeline
  and deal_id not in (select deal_id from fct_deal_stage_history where stage_id = 'contractsent');

-- S13  open deals past their expected close date: deals | amount, with the last day of data counted
select count(*), sum(amount)
from fct_deals
where is_open and expected_close_date <= date '2026-10-31';

-- S13  the same, stopping a day early: deals | amount
select count(*), sum(amount)
from fct_deals
where is_open and expected_close_date < date '2026-10-31';

-- S16  stays in Qualified to buy that have ended: stays | median days
select count(*), round(median(days_in_stage), 2)
from fct_deal_stage_history
where stage_id = 'qualifiedtobuy' and exited_at is not null;

-- S16  the same stays by the stage that came next: next stage | stays | median days
select next_stay.stage_id, count(*), round(median(stay.days_in_stage), 2)
from fct_deal_stage_history as stay
join fct_deal_stage_history as next_stay
    on next_stay.deal_id = stay.deal_id and next_stay.entered_at = stay.exited_at
where stay.stage_id = 'qualifiedtobuy'
group by 1
order by 2 desc;

-- S16  ended stays that did not end in Closed lost: stays | median days
select count(*), round(median(stay.days_in_stage), 2)
from fct_deal_stage_history as stay
join fct_deal_stage_history as next_stay
    on next_stay.deal_id = stay.deal_id and next_stay.entered_at = stay.exited_at
where stay.stage_id = 'qualifiedtobuy' and next_stay.stage_id <> 'closedlost';

-- S17  close date more than 7 days before the recorded close: every closed deal | through the pipeline | typed in after it closed
select count(*), count(*) filter (closed_through_pipeline), count(*) filter (was_logged_closed)
from fct_deals
where is_closed and days_closed_before_recorded > 7;

-- S19  deals won in October: amount | monthly amount (each deal's amount divided by 12, rounded to cents)
select sum(amount), sum(monthly_amount)
from fct_deals
where is_won and close_date between date '2026-10-01' and date '2026-10-31';

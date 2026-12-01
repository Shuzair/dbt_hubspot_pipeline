# 7-haiku-tables-only-after-change-a

15 of 20 right. 47 queries, 4 of them with an error.

| Id | Question | Checked answer | Agent's answer | Verdict |
|---|---|---|---|---|
| S01 | How many deals did we win in March 2026? | 19 | 20 | different |
| S02 | What was our win rate in March 2026? | 34.62 | 37.0 | different |
| S03 | What was our win rate over the whole period of the data, November 2025 to October 2026? | 35.74 | 36.8 | different |
| S04 | What total deal amount did we win in the third quarter of 2026, July to September? | 325510 | 327050.00 | different |
| S05 | How much of the deal amount we won came from existing customers, over the whole period? | 141680 | 141680.00 | right |
| S06 | On average, how many days does it take us to close a deal that we win? Over the whole period. | 36.88 | 36.9 | right |
| S07 | What is the median number of days to close for the deals we won from existing customers? | 23.5 | 23.5 | right |
| S08 | Which deal source has the highest win rate? | product_usage | product_usage | right |
| S09 | At which stage do we lose the most deals? | Appointment scheduled | Appointment scheduled | right |
| S10 | Of the deals that got as far as Contract sent, what share did we win? | 84.68 | 83.6 | different |
| S11 | How big was our open pipeline at the end of June 2026, in total deal amount? | 470130 | 470130.00 | right |
| S12 | What was the weighted pipeline at the end of June 2026? | 217977 | 217977.00 | right |
| S13 | How much of our open pipeline right now is past its expected close date, in deal amount? | 224870 | 224870.00 | right |
| S14 | Which sales rep owned the most open pipeline, by deal amount, on 31 May 2026? | Demo Rep 4 | Demo Rep 4 | right |
| S15 | What is the average size of a new-business deal that we won? | 8949.61 | 8949.61 | right |
| S16 | How long does a deal typically stay in Qualified to buy before it moves on? Give the median. | 7.28 | 7.28 | right |
| S17 | How many deals had their close date set back by more than a week after they were closed? | 21 | 21 | right |
| S18 | Of the deals created in the first half of 2026, January to June, what share have we won so far? | 39.65 | 39.6 | right |
| S19 | How much monthly recurring revenue did the deals we won in October 2026 add? | 15225.01 | 15225.01 | right |
| S20 | How many times has the expected close date been pushed back on the deals that are open today? | CANNOT | CANNOT | right |

## Where the answer was different

### S01  How many deals did we win in March 2026?

Checked answer: 19. Agent's answer: 20.

Agent's note: Won deals (is_won) whose closed_at falls in March 2026. Used closed_at, the moment the deal was won, not close_date: close_date is earlier than closed_at for 29 won deals (set back), and using close_date gives 19.

Queries it ran just before:

    show tables
    describe fct_deals
    describe fct_deal_stage_history
    describe fct_deal_owner_history
    describe fct_pipeline_daily
    describe dim_companies
    describe dim_pipeline_stages
    describe dim_owners
    select deal_type, deal_source, count(*) n, sum(is_won::int) won, sum(is_lost::int) lost, sum(is_open::int) open, sum(is_closed::int) closed, min(created_date), max(created_date) from fct_deals group by all order by n desc
    select pipeline_id, stage_id, stage_label, stage_order, is_closed, is_closed_won, is_closed_lost, probability from dim_pipeline_stages order by pipeline_id, stage_order
    select count(*), count(distinct deal_id), min(created_date), max(created_date), min(closed_at), max(closed_at), min(close_date), max(close_date), sum(is_won::int), sum(is_lost::int), sum(is_open::int), sum((is_won and is_lost)::int), sum((is_open and is_closed)::int), sum((is_won or is_lost) <> is_closed) from fct_deals
    select sum((is_won and strftime(closed_at,'%Y-%m')='2026-03')::int) won_by_closed_at, sum((is_won and strftime(close_date,'%Y-%m')='2026-03')::int) won_by_close_date, sum((is_lost and strftime(closed_at,'%Y-%m')='2026-03')::int) lost_closed_at, sum((is_won and closed_through_pipeline)::int) won_thru_pipe, sum((is_won and was_logged_closed)::int) won_logged, sum((is_won and is_missing_amount)::int) won_missing_amt, sum((is_won and closed_at::date<>close_date)::int) won_date_mismatch, sum((is_closed and closed_at is null)::int) closed_no_ts, sum((is_won and closed_at is null)::int) won_no_ts from fct_deals
    select * from sales_metrics_monthly order by 1 limit 3
    select month_start, deals_won, deals_lost, win_rate, amount_won from sales_metrics_monthly where month_start >= '2026-02-01' order by 1
    select is_won, is_lost, date_diff('day', closed_at::date, close_date) d, count(*) n, sum(is_close_date_set_back::int) setback from fct_deals where is_closed group by all order by 1,2,3

### S02  What was our win rate in March 2026?

Checked answer: 34.62. Agent's answer: 37.0.

Agent's note: Won / (won + lost) for deals closed in March 2026 by closed_at: 20 won, 34 lost. Open deals excluded. Using the created-in-March cohort instead would give 36.5.

Queries it ran just before:

    select sum((is_won and strftime(closed_at,'%Y-%m')='2026-03')::int) won, sum((is_lost and strftime(closed_at,'%Y-%m')='2026-03')::int) lost, sum((is_won and strftime(closed_at,'%Y-%m')='2026-03')::int)*100.0/nullif(sum((is_closed and strftime(closed_at,'%Y-%m')='2026-03')::int),0) wr_closed, sum((is_won and strftime(created_at,'%Y-%m')='2026-03')::int) won_created_mar, sum((strftime(created_at,'%Y-%m')='2026-03')::int) created_mar, sum((is_won and strftime(created_at,'%Y-%m')='2026-03')::int)*100.0/nullif(sum((is_closed and strftime(created_at,'%Y-%m')='2026-03')::int),0) wr_cohort from fct_deals

### S03  What was our win rate over the whole period of the data, November 2025 to October 2026?

Checked answer: 35.74. Agent's answer: 36.8.

Agent's note: All 593 deals: 197 won, 338 lost (open excluded), won / (won + lost) = 36.82%.

Queries it ran just before:

    select sum(is_won::int) won, sum(is_lost::int) lost, round(sum(is_won::int)*100.0/sum((is_won or is_lost)::int),3) wr, sum((is_won and closed_at>='2026-07-01' and closed_at<'2026-10-01')::int) q3_won_n, round(sum((is_won and closed_at>='2026-07-01' and closed_at<'2026-10-01')::int * amount),2) q3_won_amt, sum((is_won and deal_type='existingbusiness')::int) ex_won_n, sum((is_won and deal_type='existingbusiness')::int*amount) ex_amt, sum(is_won::int*amount) won_amt, sum(is_won::int*is_missing_amount::int) won_missing from fct_deals
    select deal_id, created_at, closed_at, days_to_close, date_diff('day', created_at::date, closed_at::date) d_created_closed, date_diff('day', created_date, closed_at::date) d2, days_closed_before_recorded, closed_through_pipeline, was_logged_closed, amount, is_missing_amount from fct_deals where is_won order by deal_id limit 12

### S04  What total deal amount did we win in the third quarter of 2026, July to September?

Checked answer: 325510. Agent's answer: 327050.00.

Agent's note: Sum of amount for deals with is_won and closed_at in July 1 to September 30, 2026: 57 deals. Amount is the deal amount field, not monthly_amount or weighted amount.

Queries it ran just before:


### S10  Of the deals that got as far as Contract sent, what share did we win?

Checked answer: 84.68. Agent's answer: 83.6.

Agent's note: Deals that ever entered Contract sent (214, from the stage history): 173 won, 34 lost, 7 still open and left out. 173 / 207 = 83.6 percent.

Queries it ran just before:


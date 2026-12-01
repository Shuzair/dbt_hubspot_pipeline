# 11-haiku-tables-only-funnel-table-a

15 of 20 right. 49 queries, 1 of them with an error.

| Id | Question | Checked answer | Agent's answer | Verdict |
|---|---|---|---|---|
| S01 | How many deals did we win in March 2026? | 19 | 20 | different |
| S02 | What was our win rate in March 2026? | 34.62 | 34.6 | right |
| S03 | What was our win rate over the whole period of the data, November 2025 to October 2026? | 35.74 | 35.7 | right |
| S04 | What total deal amount did we win in the third quarter of 2026, July to September? | 325510 | 327050.00 | different |
| S05 | How much of the deal amount we won came from existing customers, over the whole period? | 141680 | 141680.00 | right |
| S06 | On average, how many days does it take us to close a deal that we win? Over the whole period. | 36.88 | 39.19 | different |
| S07 | What is the median number of days to close for the deals we won from existing customers? | 23.5 | 24.36 | different |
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

Agent's note: Count of fct_deals rows with is_won = true and closed_at in March 2026 (includes 2 deals logged closed-won outside the pipeline, was_logged_closed). sales_metrics_monthly shows 19 for March; I could not reproduce that count from the deal rows, so I used the deal rows.

Queries it ran just before:

    show tables
    select table_name, column_name, data_type from information_schema.columns where table_name in ('fct_deals','dim_pipeline_stages','dim_owners','dim_companies','fct_deal_stage_history','fct_deal_owner_history') order by table_name, ordinal_position
    select table_name, column_name, data_type from information_schema.columns where table_name in ('sales_funnel','sales_funnel_by_deal','sales_metrics_monthly','fct_pipeline_daily') order by table_name, ordinal_position
    select is_closed, is_won, is_lost, is_open, counts_in_win_rate, was_logged_closed, closed_through_pipeline, count(*) n, sum(amount) amt, min(created_at) mn, max(created_at) mx from fct_deals group by all order by all
    select count(*) n, min(created_at), max(created_at), min(closed_at), max(closed_at), sum(case when amount is null then 1 else 0 end) null_amt, sum(case when is_missing_amount then 1 else 0 end) miss from fct_deals
    select * from sales_metrics_monthly order by month_start
    select date_trunc('month', closed_at) m, is_won, closed_through_pipeline, count(*) n, sum(amount) amt from fct_deals where is_closed group by all order by all
    select count(*) won_mar, sum(amount) amt from fct_deals where is_won and closed_at >= '2026-03-01' and closed_at < '2026-04-01'
    select count(*) n, sum(case when is_won then 1 else 0 end) won, sum(case when is_won and counts_in_win_rate then 1 else 0 end) won_c, sum(case when is_lost and counts_in_win_rate then 1 else 0 end) lost_c from fct_deals where closed_at >= '2026-03-01' and closed_at < '2026-04-01'
    select deal_id, deal_name, stage_label, deal_type, deal_source, amount, monthly_amount, created_at, closed_at, close_date, days_to_close, closed_through_pipeline, counts_in_win_rate, was_logged_closed, owner_id from fct_deals where is_won and closed_at >= '2026-02-25' and closed_at < '2026-04-05' order by closed_at
    select count(*), count(distinct deal_id) from fct_deals

### S04  What total deal amount did we win in the third quarter of 2026, July to September?

Checked answer: 325510. Agent's answer: 327050.00.

Agent's note: Sum of amount for deals with is_won = true and closed_at in Jul 1 to Sep 30 2026: 57 deals. Includes logged-closed wins, if any, in that quarter.

Queries it ran just before:


### S06  On average, how many days does it take us to close a deal that we win? Over the whole period.

Checked answer: 36.88. Agent's answer: 39.19.

Agent's note: Mean of closed_at minus created_at in days, for the 188 won deals that went through the pipeline. The 9 logged-closed wins are excluded: they have closed_at equal to created_at and no days_to_close, so they would count as zero days. Alternative using the days_to_close field (close_date minus created date) gives 36.88; I used the actual timestamps because close_date is set back on 21 deals.

Queries it ran just before:


### S07  What is the median number of days to close for the deals we won from existing customers?

Checked answer: 23.5. Agent's answer: 24.36.

Agent's note: Median of closed_at minus created_at in days, for won existing-business deals that went through the pipeline (42 deals). Logged-closed wins excluded, as in S06. Using the days_to_close field instead gives 23.5.

Queries it ran just before:


### S10  Of the deals that got as far as Contract sent, what share did we win?

Checked answer: 84.68. Agent's answer: 83.6.

Agent's note: Deals that have a Contract sent entry in fct_deal_stage_history and counts_in_win_rate = true: 207 deals, of which 173 won (83.57 percent). I used stage history, not sales_funnel: sales_funnel counts all 188 wins as having reached Contract sent, which assumes every winner passed through every stage. Deals with a logged-closed win are not in the rate.

Queries it ran just before:


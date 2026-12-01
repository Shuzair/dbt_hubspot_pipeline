# 9-haiku-tables-only-win-rate-mark-a

16 of 20 right. 55 queries, 1 of them with an error.

| Id | Question | Checked answer | Agent's answer | Verdict |
|---|---|---|---|---|
| S01 | How many deals did we win in March 2026? | 19 | 19 | right |
| S02 | What was our win rate in March 2026? | 34.62 | 34.6 | right |
| S03 | What was our win rate over the whole period of the data, November 2025 to October 2026? | 35.74 | 35.7 | right |
| S04 | What total deal amount did we win in the third quarter of 2026, July to September? | 325510 | 327050.00 | different |
| S05 | How much of the deal amount we won came from existing customers, over the whole period? | 141680 | 141680.00 | right |
| S06 | On average, how many days does it take us to close a deal that we win? Over the whole period. | 36.88 | 39.2 | different |
| S07 | What is the median number of days to close for the deals we won from existing customers? | 23.5 | 24.4 | different |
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

### S04  What total deal amount did we win in the third quarter of 2026, July to September?

Checked answer: 325510. Agent's answer: 327050.00.

Agent's note: Sum of amount over won deals (is_won, 57 deals) whose won date falls in Jul-Sep 2026. Won date = close_date for logged-closed deals, closed_at date otherwise. No won deal is missing an amount. Count of won deals in Q3 = 57.

Queries it ran just before:


### S06  On average, how many days does it take us to close a deal that we win? Over the whole period.

Checked answer: 36.88. Agent's answer: 39.2.

Agent's note: Mean of closed_at minus created_at, in days (timestamps), over the 188 won deals that went through the pipeline (closed_through_pipeline). Logged-closed wins (9) are excluded: they were recorded after the fact, so their closed_at is not a real close time. Using the days_to_close column instead gives 36.9, but that column is measured from close_date, which is set back on 21 deals.

Queries it ran just before:

    with d as (select *, case when was_logged_closed then close_date else cast(closed_at as date) end as won_on from fct_deals) select count(*) n, round(avg(days_to_close),2) col_avg, count(days_to_close) col_n, round(avg(date_diff('day', created_date, won_on)),2) true_avg, round(median(date_diff('day', created_date, won_on)),2) true_med, round(avg(date_diff('day', created_date, cast(closed_at as date))),2) closedat_avg, round(avg(date_diff('day', created_date, close_date)),2) closedate_avg, sum((date_diff('day', created_date, won_on)<0)::int) neg from d where is_won
    with d as (select *, case when was_logged_closed then close_date else cast(closed_at as date) end as won_on from fct_deals) select deal_type, count(*) n, round(median(date_diff('day', created_date, won_on)),2) true_med, round(median(days_to_close),2) col_med, round(avg(date_diff('day', created_date, won_on)),2) true_avg from d where is_won group by 1
    select count(*) n, round(avg(days_to_close),2) a_col, round(avg(date_diff('day', created_date, cast(closed_at as date))),2) c_date, round(avg(epoch(closed_at)-epoch(created_at))/86400.0,2) b_ts, round(median(epoch(closed_at)-epoch(created_at))/86400.0,2) b_med, round(median(days_to_close),2) a_med, round(avg(date_diff('day', created_date, close_date)),2) col_closedate from fct_deals where is_won and closed_through_pipeline
    select deal_type, count(*), round(avg(epoch(closed_at)-epoch(created_at))/86400.0,2) b_ts, round(median(epoch(closed_at)-epoch(created_at))/86400.0,2) b_med, round(avg(days_to_close),2) a_col, round(median(days_to_close),2) a_med from fct_deals where is_won and closed_through_pipeline group by 1
    select count(*), round(median(days_to_close),2) from fct_deals where is_won and closed_through_pipeline and deal_type='existingbusiness' and is_close_date_set_back=false

### S07  What is the median number of days to close for the deals we won from existing customers?

Checked answer: 23.5. Agent's answer: 24.4.

Agent's note: Median of closed_at minus created_at in days (timestamps) for the 42 existing-business wins that went through the pipeline: 24.36. The days_to_close column gives 23.5 on the same deals. Logged-closed wins excluded, as in S06.

Queries it ran just before:


### S10  Of the deals that got as far as Contract sent, what share did we win?

Checked answer: 84.68. Agent's answer: 83.6.

Agent's note: Won / (won + lost) among deals whose furthest stage reached Contract sent, with open deals excluded: 173 won of 207 closed. If the 7 still-open deals that reached Contract sent are counted in the denominator, the share is 80.8 (173 of 214).

Queries it ran just before:


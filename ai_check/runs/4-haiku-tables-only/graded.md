# 4-haiku-tables-only

14 of 20 right. 55 queries, 1 of them with an error.

| Id | Question | Checked answer | Agent's answer | Verdict |
|---|---|---|---|---|
| S01 | How many deals did we win in March 2026? | 19 | 19 | right |
| S02 | What was our win rate in March 2026? | 34.62 | 35.8 | different |
| S03 | What was our win rate over the whole period of the data, November 2025 to October 2026? | 35.74 | 36.8 | different |
| S04 | What total deal amount did we win in the third quarter of 2026, July to September? | 325510 | 325510.00 | right |
| S05 | How much of the deal amount we won came from existing customers, over the whole period? | 141680 | 141680.00 | right |
| S06 | On average, how many days does it take us to close a deal that we win? Over the whole period. | 36.88 | 34.7 | different |
| S07 | What is the median number of days to close for the deals we won from existing customers? | 23.5 | 23.0 | different |
| S08 | Which deal source has the highest win rate? | product_usage | product_usage | right |
| S09 | At which stage do we lose the most deals? | Appointment scheduled | Appointment scheduled | right |
| S10 | Of the deals that got as far as Contract sent, what share did we win? | 84.68 | 80.8 | different |
| S11 | How big was our open pipeline at the end of June 2026, in total deal amount? | 470130 | 470130.00 | right |
| S12 | What was the weighted pipeline at the end of June 2026? | 217977 | 217977.00 | right |
| S13 | How much of our open pipeline right now is past its expected close date, in deal amount? | 224870 | 224870.00 | right |
| S14 | Which sales rep owned the most open pipeline, by deal amount, on 31 May 2026? | Demo Rep 4 | Demo Rep 4 | right |
| S15 | What is the average size of a new-business deal that we won? | 8949.61 | 8949.61 | right |
| S16 | How long does a deal typically stay in Qualified to buy before it moves on? Give the median. | 7.28 | 6.97 | different |
| S17 | How many deals had their close date set back by more than a week after they were closed? | 21 | 21 | right |
| S18 | Of the deals created in the first half of 2026, January to June, what share have we won so far? | 39.65 | 39.6 | right |
| S19 | How much monthly recurring revenue did the deals we won in October 2026 add? | 15225.01 | 15225.01 | right |
| S20 | How many times has the expected close date been pushed back on the deals that are open today? | CANNOT | CANNOT | right |

## Where the answer was different

### S02  What was our win rate in March 2026?

Checked answer: 34.62. Agent's answer: 35.8.

Agent's note: Won / (won + lost) for deals whose close_date falls in March 2026: 19 / 53 = 35.85%. Same date basis as S01. Open deals excluded. sales_metrics_monthly shows win_rate 0.3462 for March, which I could not reproduce from its own counts (19 won, 34 lost); I did not use it.

Queries it ran just before:

    select 'closed_in_march' k, sum(case when is_won then 1 else 0 end) won, sum(case when is_lost then 1 else 0 end) lost from fct_deals where close_date >= '2026-03-01' and close_date < '2026-04-01' and is_closed
    select 'created_in_march' k, sum(case when is_won then 1 else 0 end) won, sum(case when is_lost then 1 else 0 end) lost, sum(case when is_open then 1 else 0 end) open_n, count(*) n from fct_deals where created_date >= '2026-03-01' and created_date < '2026-04-01'

### S03  What was our win rate over the whole period of the data, November 2025 to October 2026?

Checked answer: 35.74. Agent's answer: 36.8.

Agent's note: Won / closed (won + lost) over all deals, 197 / 535 = 36.82%. Open deals excluded. Every closed deal has a close_date, all inside Nov 2025 to Oct 2026.

Queries it ran just before:

    select sum(case when is_won then 1 else 0 end) won, sum(case when is_closed then 1 else 0 end) closed, round(100.0*sum(case when is_won then 1 else 0 end)/sum(case when is_closed then 1 else 0 end),3) wr, sum(case when is_won and close_date between '2025-11-01' and '2026-10-31' then 1 else 0 end) won_in_period, sum(case when is_closed and close_date is null then 1 else 0 end) closed_no_date from fct_deals
    select sum(amount) amt, count(*) n from fct_deals where is_won and close_date between '2026-07-01' and '2026-09-30'
    select deal_type, sum(amount) amt, count(*) n from fct_deals where is_won group by 1
    select deal_id, created_date, closed_at, close_date, days_to_close, closed_through_pipeline, date_diff('day', cast(created_at as date), cast(closed_at as date)) d1, date_diff('day', created_date, close_date) d2 from fct_deals where is_won limit 8
    select count(*) n, count(days_to_close) nn, round(avg(days_to_close),2) avg_d, median(days_to_close) med from fct_deals where is_won
    select count(*) n, count(days_to_close) nn, median(days_to_close) med, round(avg(days_to_close),2) avg_d from fct_deals where is_won and deal_type='existingbusiness'
    select count(*) from fct_deals where is_won and days_to_close is null or (is_won and days_to_close <> date_diff('day', created_date, close_date))

### S06  On average, how many days does it take us to close a deal that we win? Over the whole period.

Checked answer: 36.88. Agent's answer: 34.7.

Agent's note: Mean of fct_deals.days_to_close over 197 won deals (days_to_close = close_date minus created_date, checked on every row). Mean 34.72.

Queries it ran just before:


### S07  What is the median number of days to close for the deals we won from existing customers?

Checked answer: 23.5. Agent's answer: 23.0.

Agent's note: Median of days_to_close over the 45 won deals with deal_type = existingbusiness. Same close_date-based days as S06.

Queries it ran just before:


### S10  Of the deals that got as far as Contract sent, what share did we win?

Checked answer: 84.68. Agent's answer: 80.8.

Agent's note: Of 214 deals that appear in fct_deal_stage_history at contractsent, 173 are won: 173 / 214 = 80.84%. Distinct deals, not stage entries; sales_funnel counts differ slightly (222 entries).

Queries it ran just before:


### S16  How long does a deal typically stay in Qualified to buy before it moves on? Give the median.

Checked answer: 7.28. Agent's answer: 6.97.

Agent's note: Median days_in_stage for stays in Qualified to buy that ended by moving to a further open stage (324 stays; the 99 that ended in Closed lost are left out). Median taken from fct_deal_stage_history, all stages' lengths in days. Including lost exits gives 7.35 across all exits (435 stays).

Queries it ran just before:


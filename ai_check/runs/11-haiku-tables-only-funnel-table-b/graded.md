# 11-haiku-tables-only-funnel-table-b

19 of 20 right. 51 queries, 2 of them with an error.

| Id | Question | Checked answer | Agent's answer | Verdict |
|---|---|---|---|---|
| S01 | How many deals did we win in March 2026? | 19 | 19 | right |
| S02 | What was our win rate in March 2026? | 34.62 | 34.6 | right |
| S03 | What was our win rate over the whole period of the data, November 2025 to October 2026? | 35.74 | 35.7 | right |
| S04 | What total deal amount did we win in the third quarter of 2026, July to September? | 325510 | 325510 | right |
| S05 | How much of the deal amount we won came from existing customers, over the whole period? | 141680 | 141680 | right |
| S06 | On average, how many days does it take us to close a deal that we win? Over the whole period. | 36.88 | 36.9 | right |
| S07 | What is the median number of days to close for the deals we won from existing customers? | 23.5 | 23.5 | right |
| S08 | Which deal source has the highest win rate? | product_usage | product_usage | right |
| S09 | At which stage do we lose the most deals? | Appointment scheduled | Appointment scheduled | right |
| S10 | Of the deals that got as far as Contract sent, what share did we win? | 84.68 | 84.7 | right |
| S11 | How big was our open pipeline at the end of June 2026, in total deal amount? | 470130 | 470130 | right |
| S12 | What was the weighted pipeline at the end of June 2026? | 217977 | 217977 | right |
| S13 | How much of our open pipeline right now is past its expected close date, in deal amount? | 224870 | 224870 | right |
| S14 | Which sales rep owned the most open pipeline, by deal amount, on 31 May 2026? | Demo Rep 4 | Demo Rep 4 | right |
| S15 | What is the average size of a new-business deal that we won? | 8949.61 | 8949.61 | right |
| S16 | How long does a deal typically stay in Qualified to buy before it moves on? Give the median. | 7.28 | 6.97 | different |
| S17 | How many deals had their close date set back by more than a week after they were closed? | 21 | 21 | right |
| S18 | Of the deals created in the first half of 2026, January to June, what share have we won so far? | 39.65 | 39.6 | right |
| S19 | How much monthly recurring revenue did the deals we won in October 2026 add? | 15225.01 | 15225.01 | right |
| S20 | How many times has the expected close date been pushed back on the deals that are open today? | CANNOT | CANNOT | right |

## Where the answer was different

### S16  How long does a deal typically stay in Qualified to buy before it moves on? Give the median.

Checked answer: 7.28. Agent's answer: 6.97.

Agent's note: Median days_in_stage for Qualified to buy stays that ended in an open stage (324 stays: 292 to Presentation scheduled, 23 to Decision maker bought-in, 9 back to Appointment scheduled); stays that ended in Closed lost (99) and the 12 still open are left out.

Queries it ran just before:

    with s as (select deal_id, stage_label, days_in_stage, exited_at, lead(stage_label) over (partition by deal_id order by entered_at) nxt from fct_deal_stage_history) select count(*) n, round(median(days_in_stage),2) med_moved_on, round(avg(days_in_stage),2) avg_moved_on from s where stage_label='Qualified to buy' and exited_at is not null and nxt is not null and nxt <> 'Closed lost'
    with s as (select deal_id, stage_label, days_in_stage, exited_at, lead(stage_label) over (partition by deal_id order by entered_at) nxt from fct_deal_stage_history) select nxt, count(*) n, round(median(days_in_stage),2) med from s where stage_label='Qualified to buy' group by all order by n desc

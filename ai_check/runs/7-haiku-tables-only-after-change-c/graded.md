# 7-haiku-tables-only-after-change-c

17 of 20 right. 65 queries, 2 of them with an error.

| Id | Question | Checked answer | Agent's answer | Verdict |
|---|---|---|---|---|
| S01 | How many deals did we win in March 2026? | 19 | 19 | right |
| S02 | What was our win rate in March 2026? | 34.62 | 35.8 | different |
| S03 | What was our win rate over the whole period of the data, November 2025 to October 2026? | 35.74 | 36.8 | different |
| S04 | What total deal amount did we win in the third quarter of 2026, July to September? | 325510 | 325510.00 | right |
| S05 | How much of the deal amount we won came from existing customers, over the whole period? | 141680 | 141680.00 | right |
| S06 | On average, how many days does it take us to close a deal that we win? Over the whole period. | 36.88 | 36.9 | right |
| S07 | What is the median number of days to close for the deals we won from existing customers? | 23.5 | 23.5 | right |
| S08 | Which deal source has the highest win rate? | product_usage | product_usage | right |
| S09 | At which stage do we lose the most deals? | Appointment scheduled | Appointment scheduled | right |
| S10 | Of the deals that got as far as Contract sent, what share did we win? | 84.68 | 84.7 | right |
| S11 | How big was our open pipeline at the end of June 2026, in total deal amount? | 470130 | 470130.00 | right |
| S12 | What was the weighted pipeline at the end of June 2026? | 217977 | 217977.00 | right |
| S13 | How much of our open pipeline right now is past its expected close date, in deal amount? | 224870 | 224870.00 | right |
| S14 | Which sales rep owned the most open pipeline, by deal amount, on 31 May 2026? | Demo Rep 4 | Demo Rep 4 | right |
| S15 | What is the average size of a new-business deal that we won? | 8949.61 | 8949.61 | right |
| S16 | How long does a deal typically stay in Qualified to buy before it moves on? Give the median. | 7.28 | 7.28 | right |
| S17 | How many deals had their close date set back by more than a week after they were closed? | 21 | 27 | different |
| S18 | Of the deals created in the first half of 2026, January to June, what share have we won so far? | 39.65 | 39.6 | right |
| S19 | How much monthly recurring revenue did the deals we won in October 2026 add? | 15225.01 | 15225.01 | right |
| S20 | How many times has the expected close date been pushed back on the deals that are open today? | CANNOT | CANNOT | right |

## Where the answer was different

### S02  What was our win rate in March 2026?

Checked answer: 34.62. Agent's answer: 35.8.

Agent's note: March 2026 by close_date: 19 won / (19 won + 34 lost) = 35.8%. Note: the company's sales_metrics_monthly win_rate for March shows 34.6 because it counts only deals closed through the pipeline (one won deal was logged closed directly and is left out there). I counted all closed deals.

Queries it ran just before:

    select round(100.0*sum(is_won::int)/sum((is_won or is_lost)::int),1) wr_all, sum((is_won and closed_through_pipeline=false)::int) won_logged, round(100.0*sum((is_won and closed_through_pipeline)::int)/sum(((is_won or is_lost) and closed_through_pipeline)::int),1) wr_pipeline_only from fct_deals where close_date >= date '2026-03-01' and close_date < date '2026-04-01'

### S03  What was our win rate over the whole period of the data, November 2025 to October 2026?

Checked answer: 35.74. Agent's answer: 36.8.

Agent's note: All closed deals in the data: 197 won / (197 won + 338 lost) = 36.8%. Counted on the whole table, which runs from Nov 2025 to Oct 2026. The 58 open deals are excluded.

Queries it ran just before:

    select round(100.0*sum(is_won::int)/sum((is_won or is_lost)::int),1) wr, sum(is_won::int) w, sum(is_lost::int) l from fct_deals

### S17  How many deals had their close date set back by more than a week after they were closed?

Checked answer: 21. Agent's answer: 27.

Agent's note: Deals whose close_date was recorded more than 7 days before the moment they were closed (days_closed_before_recorded > 7): 27. The company's is_close_date_set_back flag gives 21, because it leaves out 6 deals that were logged closed by hand (their close date was entered earlier than the close, some before the deal was created). I took the literal wording and counted those 6 too.

Queries it ran just before:

    select is_close_date_set_back flag, count(*) n, sum((days_closed_before_recorded > 7)::int) gt7, sum((days_closed_before_recorded > 0)::int) gt0, sum((days_closed_before_recorded >= 7)::int) ge7, min(days_closed_before_recorded), max(days_closed_before_recorded) from fct_deals group by 1
    select count(*) from fct_deals where days_closed_before_recorded > 7
    select deal_id, close_date, closed_at, days_closed_before_recorded, is_close_date_set_back, is_won, is_lost from fct_deals where is_close_date_set_back and days_closed_before_recorded between 1 and 9 order by days_closed_before_recorded limit 6
    select deal_id, created_date, close_date, closed_at, expected_close_date, days_closed_before_recorded d, is_close_date_set_back flag, is_won, is_lost, closed_through_pipeline, was_logged_closed from fct_deals where days_closed_before_recorded > 7 and not is_close_date_set_back

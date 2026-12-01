# 4-haiku-tables-only-b

15 of 20 right. 55 queries, 0 of them with an error.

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
| S16 | How long does a deal typically stay in Qualified to buy before it moves on? Give the median. | 7.28 | 7.28 | right |
| S17 | How many deals had their close date set back by more than a week after they were closed? | 21 | 21 | right |
| S18 | Of the deals created in the first half of 2026, January to June, what share have we won so far? | 39.65 | 39.6 | right |
| S19 | How much monthly recurring revenue did the deals we won in October 2026 add? | 15225.01 | 15225.01 | right |
| S20 | How many times has the expected close date been pushed back on the deals that are open today? | CANNOT | CANNOT | right |

## Where the answer was different

### S02  What was our win rate in March 2026?

Checked answer: 34.62. Agent's answer: 35.8.

Agent's note: March 2026 by close_date: 19 won / (19 won + 34 lost) = 35.8%. Open deals excluded. sales_metrics_monthly win_rate column shows 34.6 for this month but its formula does not reproduce from the deal rows (other months also differ), so I used the deal rows.

Queries it ran just before:

    select date_trunc('month',close_date) m, sum(is_won::int) w, sum(is_lost::int) l, round(100.0*sum(is_won::int)/nullif(sum((is_won or is_lost)::int),0),2) wr from fct_deals where is_closed group by 1 order by 1
    select date_trunc('month',closed_at) m, sum(is_won::int) w, sum(is_lost::int) l from fct_deals where is_closed group by 1 order by 1
    select round(100.0*sum(is_won::int)/sum((is_won or is_lost)::int),2) wr_all, sum(is_won::int) w, sum((is_won or is_lost)::int) closed_n from fct_deals
    select round(100.0*sum(is_won::int)/sum((is_won or is_lost)::int),3) wr_mar from fct_deals where date_trunc('month',close_date)='2026-03-01'

### S03  What was our win rate over the whole period of the data, November 2025 to October 2026?

Checked answer: 35.74. Agent's answer: 36.8.

Agent's note: All deals in the data: 197 won / (197 won + 338 lost) = 36.8%. 58 open deals excluded from the denominator.

Queries it ran just before:


### S06  On average, how many days does it take us to close a deal that we win? Over the whole period.

Checked answer: 36.88. Agent's answer: 34.7.

Agent's note: Mean days_to_close over 197 won deals = 34.72 (days_to_close equals close_date minus created_date for every won deal). Whole period.

Queries it ran just before:


### S07  What is the median number of days to close for the deals we won from existing customers?

Checked answer: 23.5. Agent's answer: 23.0.

Agent's note: Median days_to_close over the 45 won deals with deal_type = existingbusiness = 23.0. Same days_to_close definition as S06.

Queries it ran just before:


### S10  Of the deals that got as far as Contract sent, what share did we win?

Checked answer: 84.68. Agent's answer: 80.8.

Agent's note: Deals that entered Contract sent (stage history, stage_order 4): 214. Won among them: 173 (24 of the 197 wins jumped past Contract sent in the history and are not counted). Literal denominator, so 7 still-open deals stay in it. Excluding open deals would give 173/207 = 83.6. The sales_funnel table gives 84.7 with its own counting, not used.

Queries it ran just before:


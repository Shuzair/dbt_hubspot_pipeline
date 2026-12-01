# 7-haiku-tables-only-after-change-b

17 of 20 right. 45 queries, 0 of them with an error.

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

Agent's note: Won / (won + lost) for deals closed in March 2026 by close_date: 19 won, 34 lost, 53 closed. Open deals excluded. The monthly table's win_rate column (34.6) does not match this and was not used.

Queries it ran just before:


### S03  What was our win rate over the whole period of the data, November 2025 to October 2026?

Checked answer: 35.74. Agent's answer: 36.8.

Agent's note: Won / (won + lost) over all closed deals, close dates Nov 2025 to Oct 2026: 197 won, 338 lost, 535 closed. The 58 open deals are excluded.

Queries it ran just before:


### S10  Of the deals that got as far as Contract sent, what share did we win?

Checked answer: 84.68. Agent's answer: 80.8.

Agent's note: Deals that entered Contract sent (stage history): 214. Won 173, lost 34, still open 7. Share = 173 / 214. Open deals count as not won. Excluding the 7 open deals gives 83.6 (173 / 207).

Queries it ran just before:


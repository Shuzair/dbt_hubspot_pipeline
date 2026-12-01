# hubspot_pipeline in plain words

The README is the short version, for a reader who already knows sales data and dbt. This guide
explains the same project from the start: the sales words, the data, every table, every number
and every check. All figures come from the demo data, which is made up.

## 1. What the project does

A sales team keeps its deals in HubSpot. HubSpot holds two kinds of information:

- each deal **as it is today**: its stage, amount, owner and close date;
- a **log** of every time a deal's stage, amount or owner was changed.

Neither answers a sales team's questions as it is. The project combines the two into tables
that do.

| Question | Table that answers it |
|---|---|
| How many deals did we win, and how often do we win? | `fct_deals`, `sales_metrics_monthly` |
| How long does it take to close a deal? | `fct_deals`, `sales_metrics_monthly` |
| How long do deals sit in each stage? | `fct_deal_stage_history` |
| At which stage do we lose deals? | `sales_funnel` |
| Which deals got as far as a stage? | `sales_funnel_by_deal` |
| How much was open on a given day, and how much of it is likely to come in? | `fct_pipeline_daily` |
| Who owned a deal at a given time? | `fct_deal_owner_history` |

## 2. The words

| Word | Meaning |
|---|---|
| Deal | One possible sale to one customer. |
| Pipeline | The fixed list of steps a deal goes through. Also used for "all open deals", as in "the pipeline is worth 500,000". |
| Stage | One step of the pipeline. A deal is in exactly one stage at a time. |
| Open, closed | A deal is open while it is being worked on. It is closed once it is won or lost. |
| Win probability | A percentage set on each stage: how likely a deal in that stage is to be won. It is a setting in HubSpot, not something measured. |
| Owner | The sales rep responsible for the deal. |
| Amount | What the deal is worth. In the demo: the first year of the subscription. |
| Create date | When the deal was entered in HubSpot. |
| Close date | One field with two meanings. On an open deal it is the day the rep expects to close. On a closed deal it is the day it closed. |
| New business, existing business | A deal with a new customer, or more business with a customer the company already has. The second is also called expansion. |
| Deal source | How the deal started. A custom field invented for this demo. |
| Win rate | Of the deals that closed, the share that were won. |
| Days to close | Days from create date to close date. Also called the sales cycle. HubSpot's report on its average is called deal velocity. |
| Funnel | A count of how many deals got as far as each stage. It shows where deals drop out. |
| Stage conversion | Of the deals that reached a stage, the share that went further. |
| Open pipeline | The total amount of all open deals on a given day. |
| Weighted pipeline | The same total, with each amount multiplied by the win probability of its stage. A rough guess of what will really come in. |

The demo uses HubSpot's default pipeline:

| Stage | Win probability | Number in the code (`stage_order`) |
|---|---|---|
| Appointment scheduled | 20% | 0 |
| Qualified to buy | 40% | 1 |
| Presentation scheduled | 60% | 2 |
| Decision maker bought-in | 80% | 3 |
| Contract sent | 90% | 4 |
| Closed won | 100% | 5 |
| Closed lost | 0% | 6 |

## 3. The pretend company

- It sells email software to creators. Most customers sign up on their own. A sales team works
  with the large creators, who want a call, a quote and help moving over.
- The data covers one year: 3 November 2025 to 31 October 2026, 363 days.
- The data is as a loader would have left it at midnight on 1 November 2026. So "today" in this
  guide means that moment, and the last full day is 31 October.
- The team: four reps and a sales manager at the start. Rep 3 leaves on 29 May 2026 and their
  open deals are shared out on 1 June. Rep 5 joins on 15 June.
- About 10 new deals arrive a week at the start of the year and 13 at the end.
- A new customer has between 20,000 and 800,000 subscribers.
- The price list is made up: 60 a month, plus 3.2 for every 1,000 subscribers. A creator with
  100,000 subscribers pays 380 a month, so the deal amount is about 4,560 for the year.
- A deal with an existing customer is worth 20% to 50% of that customer's yearly price.

The four ways a deal starts:

| Deal source | Meaning | Deals in the demo |
|---|---|---|
| `inbound_demo_request` | the creator asked for a call | 215 |
| `product_usage` | an existing account grew large enough to be handed to sales | 167 |
| `outbound` | a rep reached out first | 131 |
| `migration_request` | the creator asked for help moving from another tool | 80 |

### What is real and what is made up

| Taken from | What |
|---|---|
| HubSpot's documentation | The seven stages and their win probabilities. How the close date behaves. The definitions of days to close and weighted amount. |
| Fivetran's documentation (Fivetran is a common loader for HubSpot) | The names of the raw tables and their columns. |
| Made up | Everything else: how many deals, how often they are won, how long they take, the prices, the people, the companies, and how often each kind of mess happens. |

HubSpot's close date rules matter later, so here they are:

- When a deal is moved into Closed won or Closed lost, HubSpot sets the close date to that day.
- When a closed deal is opened again, the close date is left as it was.
- When a deal is created without a close date, HubSpot fills in the last day of the month.
- The close date can be changed by hand afterwards.

## 4. What arrives from HubSpot

Nine raw tables. In the demo they are CSV files in `seeds/`, written by
`scripts/make_demo_data.py`.

| Raw table | One row for each | What it holds |
|---|---|---|
| `hubspot_deal` | deal | the deal as it is today |
| `hubspot_deal_stage` | time a deal's stage was written | the stage log |
| `hubspot_deal_property_history` | time a deal's amount or owner was written | the amount and owner log |
| `hubspot_deal_pipeline_stage` | stage | name, order, win probability, open or closed |
| `hubspot_deal_pipeline` | pipeline | its name (the demo has one) |
| `hubspot_owner` | rep | name, and whether they still work there |
| `hubspot_company` | company | name and number of subscribers |
| `hubspot_deal_company` | link between a deal and a company | a deal can have more than one |
| `hubspot_association_type` | kind of link | which link is the "Primary" one |

Sizes in the demo: 605 deals, 2,477 stage rows, 1,287 amount and owner rows, 528 companies,
653 links between deals and companies.

The point to remember: **the deal table only knows today. The two logs know the past.** Almost
all the work in the project is turning the logs into something that can be counted.

## 5. One deal, start to finish

Deal 41000118 is used as the example in the rest of this guide. It is an expansion deal with an
existing customer, owned by Rep 3.

What the deal table says today: won, amount 6,020, close date 2 March 2026.

What the logs say: the amount started at 7,070 and was cut to 6,020 on 17 February. And the
stage was written 8 times:

| Stay | Stage | Entered | Days there | What happened |
|---|---|---|---|---|
| 1 | Appointment scheduled | 20 Jan | 2.7 | deal created |
| 2 | Qualified to buy | 23 Jan | 10.0 | |
| 3 | Presentation scheduled | 2 Feb | 4.2 | |
| 4 | Decision maker bought-in | 6 Feb | 10.9 | |
| 5 | Contract sent | 17 Feb | 2.0 | amount cut the same day |
| 6 | Presentation scheduled | 19 Feb | 4.9 | **moved back** two stages |
| 7 | Contract sent | 24 Feb | 6.3 | **skipped** Decision maker bought-in |
| 8 | Closed won | 2 Mar | | still there |

From create date to close date is 41 days.

## 6. How the data is worked on

Three steps. Each step is a folder under `models/`.

### Step 1: tidy (`models/staging`, 7 tables)

One tidy copy of each raw table. Columns get readable names, and dates and numbers get their
proper type. Nothing is counted or combined yet. A few small rules are set here, once:

| Table | Rule set here |
|---|---|
| `stg_hubspot__deals` | A deal whose name starts with "test " is marked as a test deal. A missing deal source becomes "unknown". |
| `stg_hubspot__pipeline_stages` | A closed stage with 100% win probability is "won". A closed stage with less is "lost". |
| `stg_hubspot__deal_property_history` | A value that was cleared arrives as empty text. It is turned into a proper empty value. |
| `stg_hubspot__deal_companies` | The link labelled "Primary" is marked as the deal's main company. |
| `stg_hubspot__deal_stages`, `stg_hubspot__owners`, `stg_hubspot__companies` | Names and types only. |

### Step 2: work out the periods (`models/intermediate`, 5 tables)

| Table | What it does |
|---|---|
| `int_hubspot__valid_deals` | Removes deleted deals and test deals. 605 deals become 593. Every later table starts from this one, so the rule cannot be applied differently in two places. |
| `int_hubspot__deal_stage_periods` | Turns the stage log into **stays**: one row for each time a deal sat in a stage, with a start and an end. |
| `int_hubspot__deal_property_periods` | Does the same for amount and owner: one row for each period with one value. |
| `int_hubspot__days` | A plain list of the 363 days. |
| `int_hubspot__data_as_of` | One row saying when the data was loaded and which day was the last full one. |

How a log becomes stays, in three moves:

1. **Drop repeats.** If a row writes the stage the deal is already in, it is ignored. An
   automation does this now and then (25 such rows in the demo).
2. **Find the end.** A stay ends at the moment the next one starts. The last stay has no end:
   the deal is still there.
3. **Label the move.** Each stay is compared with the one before it:
   - from a closed stage back to an open one: **reopened**;
   - from an open stage to an earlier open stage: **moved back**;
   - from one open stage forward over one or more open stages: **skipped**, with a count of
     how many. A move into Closed won or Closed lost is never counted as a skip.

The table in section 5 is the result for the example deal. Presentation scheduled appears
twice. Because each visit is its own row, both are kept and neither is counted double.

Amount and owner work the same way, with one extra case: a value that is cleared. The time
without a value is kept as its own period, so the next value is not mistaken for the first.

For the example deal: amount 7,070 from 20 January to 17 February, 6,020 since. One owner the
whole time.

### Step 3: the tables people read (`models/marts`, 10 tables)

Each table says what one row stands for. Counting from the wrong table counts things twice, so
this matters more than anything else in the project.

| Table | One row for each | Rows | In short |
|---|---|---|---|
| `fct_deals` | deal | 593 | the deal today, plus a summary of its history |
| `fct_deal_stage_history` | stay of a deal in a stage | 2,405 | when it entered, when it left, how many days |
| `fct_deal_owner_history` | period of a deal with one owner | 620 | who had the deal when |
| `fct_pipeline_daily` | day and deal that was open at the end of that day | 17,152 | the pipeline as it was on every day |
| `sales_metrics_monthly` | month | 12 | the numbers for the monthly review |
| `sales_funnel` | deal source and open stage | 20 | where deals drop out |
| `sales_funnel_by_deal` | deal and stage the deal got as far as | 1,736 | the funnel before it is counted: the deals behind each number |
| `dim_owners` | rep | 6 | name, still active or not |
| `dim_companies` | company | 528 | name, subscribers, size band |
| `dim_pipeline_stages` | stage | 7 | name, order, win probability |

#### `fct_deals`

Today's values come from the deal table. The history columns come from the stays and periods
of step 2. The columns that are worked out:

| Column | Meaning | Example deal |
|---|---|---|
| `close_date` | HubSpot's close date, filled only when the deal is closed | 2 Mar 2026 |
| `expected_close_date` | the same field, filled only when the deal is open | empty |
| `closed_at` | the moment the move into the closed stage was recorded, from the stage log | 2 Mar 2026, 21:34 |
| `days_to_close` | create date to close date. Filled for lost deals as well as won ones. Empty for a deal typed in after it had closed. | 41 |
| `monthly_amount` | amount divided by 12 | 501.67 |
| `first_amount`, `amount_changes` | the first amount written, and how often it changed after that | 7,070 and 1 |
| `first_owner_id`, `owner_changes` | the first owner, and how often the deal changed hands | Rep 3 and 0 |
| `weighted_amount` | for an open deal: amount times the win probability of its stage | empty (closed) |
| `stage_stays` | number of stays | 8 |
| `furthest_open_stage_order` | the furthest open stage the deal was ever in. The funnel is built on this. | 4 |
| `stages_skipped`, `backward_moves`, `times_reopened` | counts of each kind of move | 1, 1, 0 |
| `was_logged_closed` | the very first row in the stage log is a closed stage: the deal was typed in after it had closed | no |
| `closed_through_pipeline` | closed, and not typed in after the fact. Only these deals count towards win rate, days to close and the funnel. | yes |
| `counts_in_win_rate` | the deal counts in the win rate. These are the same deals as the line above, under the name of the number they are for, so that the table itself says which deals the win rate counts. | yes |
| `days_closed_before_recorded` | how many days the close date lies before the day the close was recorded. 0 when nobody touched the date. | 0 |
| `is_close_date_set_back` | the deal went through the pipeline and that gap is more than 7 days: somebody moved the date by hand | no |
| `is_overdue` | open, and the expected close date is on or before the last day of data | no |
| `is_missing_amount` | no amount on the deal | no |

#### `fct_pipeline_daily`

The deal table shows the pipeline as it is today. This table shows it as it was on each past
day. For every day it lists the deals that were in an open stage **at the end of that day**,
with the stage, amount and owner they had at that moment.

The table is built again from the logs on every run. A deal that is deleted or marked as a
test later is taken out of the past days too, because those deals are removed before anything
else is built.

For the example deal:

- 41 rows, from 20 January to 1 March.
- The amount is 7,070 until 16 February and 6,020 from 17 February.
- The weighted amount climbs from 1,414 (20% of 7,070) to 5,656 (80% of 7,070). From
  17 February, in Contract sent, it is 5,418 (90% of 6,020): a later stage, but a lower
  amount. It drops to 3,612 for the five days back in Presentation scheduled.
- No row for 2 March. By the end of that day the deal was closed.

One warning: a deal appears once per day. Adding up amounts across several days counts the
same deal many times. Always look at one day, or group by day.

#### `sales_metrics_monthly`

One row per month. Each number is put into a month by a different date:

| Number | Put into the month of |
|---|---|
| Deals created, amount created | the create date |
| Deals won and lost, amount won, win rate, days to close | the close date |
| Open deals, open amount, weighted amount | the month's last day, read from `fct_pipeline_daily` |

The example deal is one of the 44 deals created in January and one of the 19 won in March.

#### `sales_funnel`

One row per deal source and open stage. For each it counts, among closed deals that went
through the pipeline: how many reached the stage, how many went further, how many were lost
there. Section 9 shows the result.

#### `sales_funnel_by_deal`

The same funnel, deal by deal: one row for each deal and each stage the deal got as far as.
The funnel table counts these same deals, and a check fails if the two ever disagree. So any
number in the funnel can be turned back into its list of deals.

| Column | What it says | Example deal |
|---|---|---|
| `was_in_stage` | yes if the deal was really in the stage. No if it jumped over the stage and still counts for it. | yes on all five rows |
| `moved_on` | the deal went further: it was in a later stage, or it was won | yes on all five |
| `was_lost_here` | the deal was lost, and this stage was the furthest it got | no on all five |
| `is_won` | the deal was won | yes |

The example deal has five rows, one for each stage. It skipped Decision maker bought-in on
its second way forward, but it had been in that stage before, so `was_in_stage` is yes there.

90 of the 1,736 rows have `was_in_stage` no. They belong to 86 deals. 15 of the 90 are at
Contract sent: deals that were won without ever being in that stage.

This is not the same count as the 82 deals that jumped over a stage (`stages_skipped` on the
deal). That number looks at moves from one open stage to another, on every deal. Of those 82,
3 are still open and so not in the funnel, and 5 were in the stage they jumped at another
time. And 15 won deals went from Decision maker bought-in straight to Closed won: that is not
counted as a jump, but the funnel counts them at Contract sent. 3 of the 15 had also jumped
an open stage and are already among the 82, which leaves 12 more. 82 - 3 - 5 + 12 = 86.

## 7. The numbers, and why each is counted this way

Every one of these could be counted another way. This is what the project does and why.

**Win rate**
- Rule: deals won, divided by deals won plus deals lost. Open deals are not in it.
- In the table: every deal carries `counts_in_win_rate`, yes or no. The win rate is the won
  deals among the yes rows, divided by all the yes rows.
- What it was before: the same deals were marked only as having gone through the pipeline.
  That says what happened to a deal, not which number it is left out of. The AI check found
  this (section 10).
- Month: the month of the close date.
- Why: it can be read as soon as the month ends. The other common way, wins divided by deals
  created in the month, cannot be read until every one of those deals has closed.
- In the demo: 35.7% (188 of 526).

**Deals typed in after they closed**
- Rule: they count in deals won and amount won. They are left out of win rate, days to close
  and the funnel.
- In the table: `counts_in_win_rate` is no for them, and `days_to_close` is empty.
- Why: the sale is real, so the money counts. But nobody types in a deal they lost. All 9 such
  deals in the demo are wins. Counted in, they lift the win rate to 36.8% without anyone
  having sold better.

**The month a deal belongs to**
- Rule: the month of HubSpot's close date.
- Why: it is the date people see on the deal, so totals can be checked by eye against HubSpot.
- The cost: the date can be edited. 21 deals had their close date moved more than 7 days
  before the day they were closed, and 12 of them land in an earlier month because of it.
  `closed_at` holds the other date, so both views are possible.

**Days to close**
- Rule: create date to close date. The numbers shown are for won deals only. The median is
  shown beside the average, because a few very slow deals pull the average up.
- In the table: `days_to_close` on the deal is filled for lost deals too. They average 27.0
  days, so the number for won deals needs the won deals picked out (`is_won`).
- Why: it is how HubSpot describes its own "Days to close".
- Typed-in deals: the column is empty for them. Their create date is the day they were typed
  in, so the difference would be zero or negative (-19 to 0 days on the 9 in the demo), and
  that is not a length of time.
- What it was before: the column held that number, and only the monthly table left those
  deals out. An average over the won deals in the column gave 34.7 days against 36.9 in the
  monthly table. Now both give 36.9. The AI check found this (section 10).
- In the demo: median 34, average 36.9.

**Stage conversion and the funnel**
- Rule: a deal "reached" a stage if it was in that stage or a later one, or was won.
- Why: 82 deals jump over an open stage, and 15 are won straight from Decision maker
  bought-in without being in Contract sent. If only deals that were really in a stage were
  counted, a deal would vanish at the stage it skipped and reappear after it.
- In the table: `sales_funnel_by_deal` has one row for each deal and stage counted this way.
  Where the deal jumped over the stage, `was_in_stage` is no.
- Only closed deals are counted. An open deal has not finished, and counting it would make
  every later stage look worse than it is.

**Pipeline on a past day**
- Rule: rebuilt from the logs, with the stage, amount and owner of that day.
- Why: 63 deals changed amount and 27 changed owner. With today's values, last quarter's
  pipeline would change every time somebody edits a deal.

**Weighted pipeline**
- Rule: amount times the win probability of the deal's stage.
- Why: the stage is known for every past day. HubSpot's own weighted amount uses a
  probability stored on the deal, which can be edited by hand. Where it has been, HubSpot's
  number will differ from this one.

**A deal that was reopened**
- Rule: it counts as what it is now. A deal lost in March and won in June is a June win and
  no longer a March loss.
- Why: won plus lost plus open always equals all deals, and the numbers match what HubSpot
  shows today.
- The cost: a past month can change. 17 deals in the demo were reopened.
  `fct_deal_stage_history` keeps every close, so the other view can be built from it.

**Monthly recurring revenue won**
- Rule: amount divided by 12.
- Why: in the demo every deal is a one-year subscription. On real data this depends on what
  the team puts in the amount field and has to be agreed with them.

**Average deal size**
- Rule: the average amount of won deals that have an amount. A won deal without one is left
  out, not counted as zero.

## 8. The mess in the data, and what is done about it

CRM data is typed in by people and changed by automations. The demo has the usual problems on
purpose.

| What happens | In the demo | What the project does |
|---|---|---|
| The same stage is written twice in a row | 25 extra rows | ignores the repeat |
| A deal jumps over a stage | 82 deals between two open stages; 15 deals won straight from Decision maker bought-in | counts the jumps between open stages; the funnel counts "reached", not "was in", which covers both |
| A deal falls back to an earlier stage | 22 deals | one row per stay, so time in a stage is not lost or doubled |
| A lost deal is opened again | 17 deals | counts the reopening; the deal counts as what it is now |
| A deal is typed in after it closed | 9 deals | flags it; leaves it out of win rate, days to close and the funnel |
| The close date is set back by hand | 21 deals | flags it and keeps both dates |
| An open deal's close date has passed | 25 of 58 open deals | flags it as overdue |
| An amount or an owner is cleared | not in the demo | keeps the time without a value as its own period |
| The amount changes | 63 deals | amount periods; each past day shows the amount of that day |
| The amount is missing | 14 deals | flags it; a won deal without an amount raises a warning (none in the demo) |
| The owner changes, or leaves the company | 27 deals | owner periods; an open deal owned by someone who left raises a warning (none in the demo) |
| A deal has two companies | 48 deals | uses only the primary one, and checks there is exactly one |
| The lost reason is empty | 76 of 338 lost deals | keeps it empty; does not guess |
| Deleted deals and test deals | 8 and 4 | removed once, in step 2 |

## 9. What the demo year shows

These are results of made-up data. They show what the tables can answer, not how any real
company sells.

**The whole year**

| | |
|---|---|
| Deals | 593 |
| Won, lost, still open | 197, 338, 58 |
| Win rate | 35.7% (188 of 526 that went through the pipeline) |
| Amount won | 1,502,020 |
| Monthly recurring revenue won | 125,168 |
| Won deal size | average 7,624, median 4,570, smallest 470, largest 30,420 |
| Days to close, won deals | median 34, average 36.9 |
| Open pipeline on the last day | 502,790, or 283,694 weighted |

**New and existing customers**

In this table and the next, won and lost count only deals that went through the pipeline, so
the win rate can be checked from the row. Amount won and average won deal also include the 9
typed-in deals (6 with new customers, 3 with existing ones).

| | Deals | Won | Lost | Win rate | Amount won | Average won deal | Median days to close |
|---|---|---|---|---|---|---|---|
| New business | 516 | 146 | 312 | 31.9% | 1,360,340 | 8,950 | 38 |
| Existing business | 77 | 42 | 26 | 61.8% | 141,680 | 3,148 | 23.5 |

Existing customers buy smaller deals, faster and more often.

**By how the deal started**

| Deal source | Deals | Won | Lost | Win rate | Amount won | Median days to close |
|---|---|---|---|---|---|---|
| `inbound_demo_request` | 215 | 59 | 130 | 31.2% | 434,710 | 39 |
| `product_usage` | 167 | 83 | 68 | 55.0% | 634,890 | 30 |
| `outbound` | 131 | 21 | 94 | 18.3% | 218,180 | 42 |
| `migration_request` | 80 | 25 | 46 | 35.2% | 214,240 | 34 |

**By month**

| Month | Created | Won | Lost | Win rate | Amount won | Median days to close | Open amount at month end |
|---|---|---|---|---|---|---|---|
| Nov 2025 | 58 | 4 | 16 | 15.8% | 32,660 | 5 | 343,800 |
| Dec 2025 | 35 | 14 | 21 | 40.0% | 93,490 | 31 | 282,330 |
| Jan 2026 | 44 | 13 | 27 | 30.8% | 67,820 | 42 | 358,620 |
| Feb 2026 | 52 | 10 | 30 | 23.1% | 111,530 | 42 | 476,540 |
| Mar 2026 | 52 | 19 | 34 | 34.6% | 189,890 | 36.5 | 497,590 |
| Apr 2026 | 44 | 17 | 29 | 37.0% | 141,640 | 38 | 455,400 |
| May 2026 | 39 | 24 | 27 | 44.9% | 190,290 | 27.5 | 425,140 |
| Jun 2026 | 54 | 18 | 18 | 48.6% | 166,490 | 37 | 470,130 |
| Jul 2026 | 61 | 23 | 33 | 40.0% | 138,800 | 27.5 | 464,890 |
| Aug 2026 | 42 | 21 | 36 | 36.8% | 98,290 | 35 | 413,370 |
| Sep 2026 | 57 | 12 | 30 | 26.8% | 88,420 | 40 | 579,080 |
| Oct 2026 | 55 | 22 | 37 | 37.3% | 182,700 | 31 | 502,790 |

Two things to know when reading it:

- The win rate is not always won divided by won plus lost from the same row. March shows 19
  won and 34 lost, but the win rate is 18 of 52, because one of the 19 was typed in.
- The first month is thin. The story starts with an empty pipeline, so only fast deals had
  closed by the end of November. That is why its days to close is 5.

**The funnel, all sources together**

| Stage | Reached | Went further | Lost here | Share that went further |
|---|---|---|---|---|
| Appointment scheduled | 526 | 407 | 119 | 77.4% |
| Qualified to buy | 407 | 313 | 94 | 76.9% |
| Presentation scheduled | 313 | 268 | 45 | 85.6% |
| Decision maker bought-in | 268 | 222 | 46 | 82.8% |
| Contract sent | 222 | 188 | 34 | 84.7% |

Most deals are lost in the first two stages. Of 526 deals, 188 are won.

**Time in each stage** (finished stays in open stages, from `fct_deal_stage_history`)

| Stage | Finished stays | Median days |
|---|---|---|
| Appointment scheduled | 582 | 5.2 |
| Qualified to buy | 423 | 7.3 |
| Presentation scheduled | 318 | 9.0 |
| Decision maker bought-in | 259 | 9.9 |
| Contract sent | 213 | 6.8 |

**Open pipeline on the last day, by stage**

| Stage | Open deals | Amount | Weighted amount |
|---|---|---|---|
| Appointment scheduled | 14 | 121,220 | 24,244 |
| Qualified to buy | 12 | 63,380 | 25,352 |
| Presentation scheduled | 18 | 143,400 | 86,040 |
| Decision maker bought-in | 7 | 92,530 | 74,024 |
| Contract sent | 7 | 82,260 | 74,034 |
| Total | 58 | 502,790 | 283,694 |

Of the 58 open deals, 25 are overdue and 4 have no amount yet.

**Why deals were lost**

| Reason | Lost deals |
|---|---|
| Price | 85 |
| (left empty) | 76 |
| Chose a competitor | 67 |
| No decision | 62 |
| Missing feature | 33 |
| Timing | 15 |

## 10. How the numbers are checked

Three checks, each of a different kind.

**1. Tests inside the project (75).** They run every time the tables are built.

- Most are simple: an id appears once, a required field is filled, a value is one of the
  allowed ones, every deal's owner exists in the owner table.
- Fourteen were written for this project and check that the tables agree with each other:

| Check | What it says |
|---|---|
| Stage matches history | the stage on a deal is the stage its history ends in |
| One current stay | every deal is in exactly one stage now |
| Stays have a length | a stay ends after it starts |
| Monthly totals match deals | the monthly table adds up to the deal table |
| Funnel matches monthly totals | the funnel and the monthly table give the same overall win rate |
| Monthly win rate counts the marked deals | the win rate in the monthly table counts exactly the deals that the deal table marks with `counts_in_win_rate` |
| Latest pipeline day matches open deals | the last day rebuilt from the logs shows the same deals, stage, owner and amount as the deal table |
| Funnel adds up | every deal that reached a stage went further or was lost there, and no stage has more deals than the one before |
| Funnel counts the rows by deal | for every deal source and stage, the funnel's numbers are the rows of `sales_funnel_by_deal` added up |
| One primary company | every deal has exactly one |
| Days to close only through the pipeline | the number is filled for every deal that closed through the pipeline, and empty for every other deal |
| Three warnings | a won deal without an amount; an open deal whose owner has left; a deal that went through the pipeline with a close date before its create date |

Four of these compare numbers that come from one rule: Monthly win rate counts the marked
deals, Funnel adds up, Funnel counts the rows by deal, and Days to close only through the
pipeline. They cannot show that the rule is right. They are there for the day one side is
changed and the other is not.

- Two are small worked examples: a few rows typed in by hand, and the rows the project must
  make of them. They cover what the demo data does not contain: a deal with every kind of
  stage move at once, and an amount that is cleared and filled in again.

**2. A second calculation from outside (`scripts/check_demo.py`).** Because the data is made
up, the right answers are known. The script works out 60 numbers again in plain Python,
straight from the story, and compares them with the tables. All 60 agree.

**3. What neither can tell.** Both checks follow the same definitions as the tables. They
catch a table that does not do what its definition says. They cannot say whether a definition
is the right one. That is a decision for the people who use the numbers, which is why
section 7 exists.

### Five mistakes a review found

Before the project was called finished it was read by a second reviewer, who also queried the
tables. Five things were wrong although every test passed:

| Mistake | Effect | Fix |
|---|---|---|
| The "close date set back" flag also caught typed-in deals | 27 flagged, should be 21 | the flag now needs a deal that went through the pipeline |
| The overdue flag missed deals due exactly on the last day of data | 12 flagged, should be 25 | "before the last day" became "on or before" |
| The win rate counted typed-in deals, which are always wins | 36.8% instead of 35.7% | they are left out, and a new test ties the monthly table to the funnel |
| A cleared amount or owner was dropped from the history | none in the demo, but wrong on real data | the empty period is kept; a worked example now covers it |
| The average won amount divided by all won deals, with or without an amount | too low whenever a won deal has no amount | only deals with an amount are averaged |

### One more check: can an AI agent use the tables?

The last check hands the tables to an AI agent that knows nothing about this project and asks
it 20 everyday questions, such as "What was our win rate in March 2026?". Its answers are
compared with answers worked out beforehand, by two different routes wherever the tables hold
an answer. The full account is in `ai_check/RESULTS.md`.

| What the agent was given | Right, of 20 |
|---|---|
| The tables and their descriptions | 20, in seven runs on two models |
| The tables without the descriptions | the larger model 20; the smaller one 14, 15 and 13 |
| The same, after `days_to_close` was changed | the smaller model 15, 17 and 17 |
| The same, after `counts_in_win_rate` was added | the smaller model 16, 20 and 19 |
| The same, after `sales_funnel_by_deal` was added | the smaller model 15, 19 and 19 |
| Only what arrives from HubSpot (section 4) | the larger model 11 and 10 |

Seven things came out of it.

- **The descriptions matter most to the weaker model.** Without them it counted the typed-in
  deals in the win rate in all six runs made before `counts_in_win_rate` existed: 36.8%
  instead of 35.7% for the whole year in all six, and 35.8% instead of 34.6% for March in
  five. The sixth put deals in the month the close was recorded and got 37.0% for March. The
  table of monthly numbers already held the right rate for March. In one run the agent wrote
  that it could not reproduce that rate from the table's own counts, and set it aside.
- **On the raw data the agent's work was sound, apart from one slip, and it still answered
  differently.** It rebuilt the past pipeline from the logs without help. But it put a deal in
  the month its close was recorded, counted typed-in deals, and measured days to close its own
  way. Each is a reasonable choice, and each is the other side of a choice in section 7.
- **It repeated three of the five mistakes above.** Typed-in deals in the win rate, typed-in
  deals flagged as "close date set back" (27 instead of 21), and, in one run, the deals due on
  the last day missed (12 instead of 25).
- **One wrong answer was the table's fault, and the table was changed.** Without the
  descriptions the smaller model got both questions about days to close wrong in all three
  runs. In two of them it averaged the column over the won deals, and the column then held a
  number for the typed-in deals (34.7 days instead of 36.9). In the third it measured to the
  moment the close was recorded (37.4 days). The column is now empty for the typed-in deals.
  In the next three runs both questions came out right every time.
- **The win rate needed a column with the right name.** In those three runs the win rate was
  still different every time. The deal table said which deals went through the pipeline, and
  the monthly table held the right rate. Nothing on the deal itself said that the win rate
  counts only those deals. Now `counts_in_win_rate` says it. In the six runs since, the win
  rate came out right every time, and each agent wrote that it had used the column.
- **A column cannot decide for the reader.** In two runs the agent saw the 36.9 days that
  `days_to_close` gives, and chose to measure to the moment the close was recorded instead
  (39.2 days). So the days-to-close questions came out right in seven of the nine runs since
  that column was changed, not in all of them.
- **A table for the funnel changed nothing.** One question asks what share of the deals that
  got as far as Contract sent were won. The funnel says 188 of 222 (84.7%), because a won deal
  counts for a stage it jumped over. The agents mostly said 173 of 207 (83.6%): only the deals
  that were in the stage. So `sales_funnel_by_deal` was added, the funnel with one row per
  deal and stage. In three more runs the answer was different in two, the same as before. Two
  of the three agents never read a row of the new table. One of them wrote that the funnel
  "assumes every winner passed through every stage", and counted its own way. That is the other side
  of the stage conversion choice in section 7. The table is still useful, because it shows the
  deals behind each funnel number. It did not make an agent count the funnel's way. A column
  on the deal row might have, as it did for the win rate. That was not tried.

The totals went from 14, 15 and 13 to 15, 17 and 17, then 16, 20 and 19, then 15, 19 and 19.
Other answers moved from run to run with nothing changed behind them, so the questions are
the evidence, not the totals.

With the descriptions no answer was wrong, so nothing had to be fixed for them. The check
still led to changes: 30 columns that had no description got one, three table descriptions
were made more exact, `days_to_close` was changed, and `counts_in_win_rate` and
`sales_funnel_by_deal` were added.

## 11. Limits

- The data is made up. The project has never run against a real HubSpot account, where field
  names, stages and habits differ.
- One pipeline and one currency.
- Deals, their history, owners and companies only. No contacts, products, meetings or emails.
- The history of the close date is not used. So there is no count of how often a deal's
  expected close date was pushed out.
- Time in a stage is in calendar days, not working days.
- Days and months are cut in UTC. A HubSpot account set to another time zone can place a deal
  that closed near midnight in a different day or month.
- Won and lost are read from the win probability of the stage (100% and 0%). That is how
  HubSpot's default pipeline is set up. A pipeline set up differently needs another rule.
- Every table is rebuilt from scratch on each run. That is fine for a few thousand rows.
  `fct_pipeline_daily` grows by one row per open deal per day and would be the first to need
  a smarter build.
- On a real warehouse at least three things change. The CSV files become the loader's
  tables. The SQL was written for one database (DuckDB) and has run nowhere else, so the list
  of days, the median and a few other functions have to be checked. And the check on the last
  pipeline day assumes the data is loaded at midnight, as it is in the demo.

## 12. Where everything is

| Path | What is there |
|---|---|
| `README.md` | the short version |
| `scripts/make_demo_data.py` | writes the made-up data. Every assumption is a named value at the top. |
| `seeds/` | the made-up data, 9 CSV files |
| `models/staging/` | step 1, 7 tables |
| `models/intermediate/` | step 2, 5 tables |
| `models/marts/` | step 3, 10 tables |
| `models/*/_hubspot__*.yml` | the description of every table and column, and the simple tests |
| `tests/` | the fourteen checks written for this project |
| `scripts/check_demo.py` | the second calculation |
| `ai_check/` | the 20 questions with their checked answers, the words and the query tool given to the agent, every run that was kept, the counts behind the different answers (`why.sql`), and `RESULTS.md` |
| `scripts/ai_check.py` | checks the answers and the descriptions, prepares a folder for an agent, grades its answers, and scores the kept runs again |

To build everything and run the checks, follow "Run it" in the README. To look at a table
afterwards:

```
dbt show --select fct_deals --limit 10 --profiles-dir .
```

## 13. Sources

- HubSpot, "Set up and customize your deal pipelines and deal stages":
  https://knowledge.hubspot.com/object-settings/set-up-and-customize-your-deal-pipelines-and-deal-stages
- HubSpot, "HubSpot's default deal properties":
  https://knowledge.hubspot.com/properties/hubspots-default-deal-properties
- HubSpot, "Create sales reports with the sales reports analytics tool":
  https://knowledge.hubspot.com/reports/create-sales-reports-with-the-sales-reports-analytics-tool
- Fivetran, HubSpot connector schema:
  https://fivetran.com/docs/connectors/applications/hubspot/connector-schema
- Fivetran, dbt_hubspot package: https://github.com/fivetran/dbt_hubspot

# hubspot_pipeline

A dbt project that turns HubSpot deal data into the tables a sales team reviews: the open
pipeline day by day, win rate, deal size, days to close, time spent in each stage, and the
funnel from first call to signed contract.

It runs on made-up data out of the box. No HubSpot account is needed, and nothing in this
repository came from a real one.

## Run it

Python and about a minute. It was built on Python 3.12, and a fresh install was also run on 3.14.

```
python -m venv .venv
.venv\Scripts\activate            (macOS and Linux: source .venv/bin/activate)
pip install -r requirements.txt
dbt build --profiles-dir .
python scripts/check_demo.py
```

`dbt build` loads the demo data into a local DuckDB file, builds 22 models and runs 75 tests
on them. `check_demo.py` then compares 60 numbers in the built tables with the story the data
was made from.

## The demo story

A pretend company sells email software to creators. Most customers sign up on their own. A
team of five reps and a manager works with the larger creators, who want a call, a quote and
help moving over. The data covers one year of that team's deals, 3 November 2025 to
31 October 2026, as a HubSpot loader would have left it in a warehouse the next morning.

| | |
|---|---|
| Deals | 593, after 8 deleted deals and 4 test deals are taken out |
| Won, lost, still open | 197, 338, 58 |
| Win rate | 35.7% of the closed deals that went through the pipeline (188 of 526) |
| Amount won | 1,502,020, of which 141,680 from existing customers |
| Days to close, won deals | median 34, average 36.9 |
| Open pipeline on the last day | 502,790, or 283,694 weighted by stage |

### What is taken from HubSpot and what is made up

Taken from HubSpot's published documentation, read on 30 November 2026:

- The seven stages of the default sales pipeline and the win probability of each
  (20%, 40%, 60%, 80%, 90%, 100%, 0%).
- How the close date behaves: HubSpot sets it to the current day when a deal moves into a
  closed stage, leaves it alone when a closed deal is opened again, and fills an empty one
  with the last day of the month.
- The definitions of days to close and of the weighted amount.

Taken from the published schema of Fivetran's HubSpot connector and the column lists of its
dbt package: the names of the raw tables and their columns (`deal`, `deal_stage`,
`deal_property_history`, `deal_pipeline`, `deal_pipeline_stage`, `owner`, `company`,
`deal_company`), cut down to the columns the models use.

Made up, and set at the top of `scripts/make_demo_data.py`: how many deals arrive each week,
how often each kind of deal is won, how long a deal stays in a stage, the price list, the
people, the companies, and how often each kind of mess happens. `deal_source` and
`subscriber_count` are custom properties invented for this demo. No company's real figures
are behind any of it.

## The tables

| Table | One row per | Use it for |
|---|---|---|
| `fct_deals` | deal | anything counted per deal: wins, win rate, deal size, days to close |
| `fct_deal_stage_history` | deal and stay in a stage | time in stage, and how deals move between stages |
| `fct_deal_owner_history` | deal and period with one owner | who owned a deal at a given time |
| `fct_pipeline_daily` | day and deal open at the end of that day | the size of the pipeline over time |
| `sales_metrics_monthly` | month | the monthly review numbers |
| `sales_funnel` | deal source and stage | where deals drop out |
| `sales_funnel_by_deal` | deal and stage the deal got as far as | which deals are behind a count in the funnel |
| `dim_owners`, `dim_companies`, `dim_pipeline_stages` | owner, company, stage | names and attributes to group by |

`fct_deals` shows each deal as it is now. `fct_pipeline_daily` is the opposite: it shows the
pipeline as it was, with the stage, amount and owner each open deal had at the end of each
day, taken from HubSpot's history. Both are rebuilt in full on every run, so a past day is
not frozen: a deal that is deleted or marked as a test later is taken out of the past days
too. The two summary tables are built from the facts and hold no logic that is not in them.
`sales_funnel_by_deal` is the funnel before it is counted: the same deals, one row for each
deal and stage.

Underneath, `models/staging` renames and types the raw columns, one model per raw table, and
`models/intermediate` does the two pieces of real work: turning the stage history into stays
(`int_hubspot__deal_stage_periods`) and turning the amount and owner history into periods
(`int_hubspot__deal_property_periods`).

## Definitions, and the choice behind each

Each of these numbers can be defined in more than one reasonable way. This is what the
project does, what it could have done, and why.

| Number | Definition used | Another reasonable one | Why this one |
|---|---|---|---|
| Win rate | Deals won divided by deals won plus lost, with a deal placed in the month of its close date. Only the deals marked `counts_in_win_rate` on `fct_deals` are counted. | Deals won divided by deals created in the month. | It can be read as soon as the month ends. The second cannot be read until every deal created that month has closed. `sales_funnel` gives the view by where deals drop out. |
| A deal typed in after it closed | It counts in deals won and in the amount won. It is left out of win rate, days to close and the funnel. The deal row says so: `counts_in_win_rate` is false for it and `days_to_close` is empty. | Count it everywhere, as HubSpot's own totals do. | The sale is real, so the revenue counts. But nobody types in a deal they lost: all 9 such deals in the demo are wins. Counted in, they lift the win rate from 35.7% to 36.8% without anyone having sold better. |
| Month of a closed deal | HubSpot's close date. | The moment the deal was moved into the closed stage (`closed_at`). | The close date is what people see on the deal, so totals can be checked by eye against HubSpot. But it can be edited: 21 deals in the demo had their close date moved more than 7 days before the day they were closed, and 12 of them land in an earlier month because of it. Both dates are on `fct_deals`, with the flag `is_close_date_set_back`. |
| Days to close | Create date to close date, which is how HubSpot describes its own "Days to close". The numbers shown are for won deals only, median beside the average. The column `days_to_close` is filled for lost deals too, and is empty for a deal typed in after it had closed. | First stage entered to the moment the close was recorded. Or: keep the number for typed-in deals too, and leave them out only where an average is taken. | It follows HubSpot's description of the number on the deal. A deal typed in after it had closed has no selling time to measure: its create date is the day it was typed in, so the difference is zero or negative (-19 to 0 days on the 9 such deals in the demo). The first version kept that number in the column and left those deals out in the monthly table only. An average over the won deals in the column then gave 34.7 days against 36.9 in the monthly table, so the column is now empty for them and the two agree. The lost deals in the column average 27.0 days, so the number for won deals needs `is_won`. |
| Stage conversion | Of the closed deals that reached a stage, the share that went further. A deal reached a stage if it was in that stage or a later one, or was won. `sales_funnel_by_deal` has one row for each deal and stage counted this way. Where the deal was never in the stage, `was_in_stage` is false: 90 of its 1,736 rows. | Count only the deals that were actually in the stage. | 82 deals in the demo jump over an open stage, and 15 are won straight from Decision maker bought-in without ever being in Contract sent. Counted the second way they vanish at the stage they skipped and reappear after it, and the funnel gets wider further down. |
| Deals in the funnel | Closed deals only. | All deals. | An open deal has not finished. Counting it makes every later stage look worse than it is. |
| Pipeline on a past day | Rebuilt from HubSpot's history: the stage, amount and owner each open deal had at the end of that day. | Today's amount and owner on every past day. | 63 deals changed amount and 27 changed owner. With today's values, last quarter's pipeline would change every time a deal is edited. |
| Weighted pipeline | Amount times the win probability of the deal's stage. | HubSpot's own weighted amount, which uses the probability stored on the deal. | The stage is known for every past day. The probability on a deal can be edited by hand in HubSpot, and where it has been, HubSpot's number will differ from this one. |
| A deal that was reopened | It counts as what it is now. A deal lost in March and won in June is a June win and no longer a March loss. | Count every close as it happened. | Won plus lost plus open always equals all deals, and the numbers match what HubSpot shows today. The cost is that a past month can change: 17 deals in the demo were reopened. `fct_deal_stage_history` keeps every close, so the other view can be built from it. |
| Monthly recurring revenue won | Amount divided by 12. | A separate recurring revenue property on the deal. | In the demo every deal is a one-year subscription and the amount is the first year. On real data this depends on what the team puts in the amount field, and has to be agreed with them. |

## The mess in the data, and where it is handled

CRM data is typed in by people and changed by automations. The demo has the usual problems
on purpose.

| What happens | In the demo | Where it is handled |
|---|---|---|
| The same stage is written twice in a row | 25 extra rows | dropped in `int_hubspot__deal_stage_periods` |
| A deal jumps over a stage | 82 deals between two open stages; 15 deals won straight from Decision maker bought-in | `stages_skipped` counts the jumps between open stages only; the funnel counts "reached", not "was in", which covers both |
| A deal falls back to an earlier stage | 22 deals | one row per stay, so time in a stage is not lost or doubled; `backward_moves` |
| A lost deal is opened again | 17 deals | `times_reopened`; the deal counts as what it is now |
| A deal is typed in after it closed | 9 deals | `was_logged_closed`; left out of win rate (`counts_in_win_rate`), days to close and the funnel |
| The close date is set back by hand | 21 deals | `is_close_date_set_back`, `days_closed_before_recorded` |
| An open deal's close date has passed | 25 of 58 open deals | `is_overdue` |
| An amount or an owner is cleared | not in the demo | the time without a value is its own period; covered by a unit test |
| The amount changes | 63 deals | amount periods; the daily pipeline uses the amount of the day |
| The amount is missing | 14 deals | `is_missing_amount`; a won deal without one raises a warning |
| The owner changes, or leaves the company | 27 deals | owner periods; an open deal with an owner who has left raises a warning |
| A deal has two companies | 48 deals | only the primary company is joined, and a test checks there is exactly one |
| The lost reason is empty | 76 of 338 lost deals | kept empty, not guessed |
| Deleted deals and test deals | 8 and 4 | taken out once, in `int_hubspot__valid_deals` |

## Tests

`dbt build` runs 75 tests. Most are the usual ones on keys and allowed values. Fourteen are
written for this project and check that the tables agree with each other:

- the stage on a deal is the stage its history ends in;
- every deal is in exactly one stage now;
- a stay in a stage ends after it starts;
- the monthly table adds up to the deal table;
- the funnel and the monthly table give the same overall win rate;
- the win rate in the monthly table counts exactly the deals that the deal table marks with
  `counts_in_win_rate`;
- the last day of the daily pipeline, rebuilt from history, lists the same deals with the same
  stage, owner and amount as the open deals in HubSpot's current values;
- every deal that reached a stage either went further or was lost there, and no stage has
  more deals than the one before it;
- for every deal source and stage, the funnel's numbers are the rows of `sales_funnel_by_deal`
  added up;
- every deal has exactly one primary company;
- days to close is filled for every deal that closed through the pipeline and for no other;
- three warnings: a won deal without an amount, an open deal whose owner has left, and a deal
  that went through the pipeline with a close date before its create date.

Four of these compare numbers that come from one rule: the two funnel rules, the funnel
against its rows by deal, days to close against the pipeline flag, and the monthly win rate
against the mark on the deal. They cannot show that the rule is right. They are there for the
day one side is changed and the other is not.

Two are unit tests: a few rows typed in by hand, and the rows the model must make of them.
They cover what the demo data does not contain. One is a deal whose stage is written twice,
which jumps over a stage, falls back, is lost and is opened again. The other is an amount that
is cleared and filled in again.

`scripts/check_demo.py` is a second check from outside dbt. Because the data is made up, the
right answers are known. The script works them out again in plain Python, straight from the
story, and compares 60 numbers with the dbt tables: deals won and lost per month, the open
pipeline on three days, the funnel, and how many deals were reopened, moved back, skipped a
stage or had their close date set back. It follows the same definitions as the models, so it
catches a model that does not do what its definition says. It cannot say whether a definition
is the right one.

## The AI check

One more check asks whether an AI agent can answer a sales team's questions from these tables
with nobody from the data team to ask. An agent that knows nothing about the project gets the
tables, their documentation and a tool that runs queries, and answers 20 questions such as
"What was our win rate in March 2026?". Each answer is compared with a checked one. Where the
tables hold an answer, two different queries must both reach it.

| What the agent got | Model | Right, of 20 |
|---|---|---|
| the tables and their documentation | a larger and a smaller one | 20 in all seven runs |
| the tables without the documentation | the larger | 20 |
| the tables without the documentation | the smaller | 14, 15 and 13 |
| the same, after one column was changed | the smaller | 15, 17 and 17 |
| the same, after one column was added | the smaller | 16, 20 and 19 |
| the same, after one table was added | the smaller | 15, 19 and 19 |
| the source tables only | the larger | 11 and 10 |

Nearly every different answer was a different definition: a deal placed in the month its close
was recorded, or deals typed in after they closed counted in the win rate. Most of them are
choices in "Definitions, and the choice behind each" above, with the agent on the other side.

Two of them were then written into the deal table itself. Without the documentation the
smaller model got both questions about days to close wrong in all three runs. In two of them
it averaged `days_to_close` over the won deals. The column then held a number for the deals
typed in after they closed, and only the documentation said to leave them out. In the third
it measured to the moment the close was recorded and did not use the column. The column is
now empty for those deals, and in the next three runs both questions came out right. The win
rate was still different in all three: the table said which deals went through the pipeline,
but not that the win rate counts only those.
So `fct_deals` got the column `counts_in_win_rate`, and in the six runs since, both win rate
questions came out right every time.

A column shows how the team counts. It does not make the reader count that way. In two of the
nine runs since `days_to_close` was changed, the agent saw the 36.9 days the column gives and
chose to measure to the moment the close was recorded instead.

A third change did not move the answers. One question asks what share of the deals that got
as far as Contract sent were won. The funnel counts a won deal for every stage, also for one
it jumped over: 188 of 222. Without the documentation the smaller model mostly counted only
the deals that had been in the stage: 173 won of 207 closed. So the funnel was written out
deal by deal, in `sales_funnel_by_deal`. In three more runs the answer was different in two,
as in the two rounds before. One agent never named the new table. One listed its columns and
went back to the stage history, because the funnel "assumes every winner passed through every
stage". One took the funnel's count, as one agent had in each of the two rounds before. With
the documentation the agent used the new table. Whether the same rule would be picked up as a
column on the deal row was not tested.

Other answers moved from run to run with nothing changed behind them, so the totals in the
table say less than the single questions do.

`ai_check/RESULTS.md` has every run, what went wrong in each, what was changed, and the limits
of the test.

## Limits

- The data is made up. The models have never run against a real HubSpot account, where
  property names, stages and habits differ.
- One pipeline and one currency.
- Deals, their history, owners and companies only. No contacts, line items, meetings or emails.
- The history of the close date is not modelled, so there is no count of how often a deal's
  expected close date was pushed.
- Time in a stage is in calendar days, not working days.
- Days and months are cut in UTC. A HubSpot account set to another time zone can place a deal
  that closed near midnight in a different day or month.
- The weighted pipeline and the won and lost flags rely on the win probability of each stage
  (100% for won, 0% for lost), which is how HubSpot's default pipeline is set up.
- Every table is rebuilt in full on each run. That is right for a few thousand rows.
  `fct_pipeline_daily` grows by one row per open deal per day and would be the first to need
  an incremental build.
- Reading the first months: the story starts with an empty pipeline, so the first month shows
  few closed deals and a short time to close. Only fast deals had closed by then.

## On a real warehouse

At least three things change.

- The seeds become dbt sources, and only the staging models refer to them.
- The SQL was written for DuckDB and has run nowhere else. `int_hubspot__days` lists the days
  with `generate_series` and `unnest`, `sales_metrics_monthly` uses `median`, `fct_deals` uses
  `bool_or`, and an interval is written as `interval 1 day`. Each has to be checked on
  another warehouse.
- One test assumes the load runs at midnight, as it does in the demo. It compares the last
  full day of the daily pipeline with HubSpot's current values, and the two are the same
  moment only then. With a load at another time of day, a deal that changed after midnight
  would fail it.

## Sources

- HubSpot, "Set up and customize your deal pipelines and deal stages":
  https://knowledge.hubspot.com/object-settings/set-up-and-customize-your-deal-pipelines-and-deal-stages
- HubSpot, "HubSpot's default deal properties":
  https://knowledge.hubspot.com/properties/hubspots-default-deal-properties
- HubSpot, "Create sales reports with the sales reports analytics tool":
  https://knowledge.hubspot.com/reports/create-sales-reports-with-the-sales-reports-analytics-tool
- Fivetran, HubSpot connector schema:
  https://fivetran.com/docs/connectors/applications/hubspot/connector-schema
- Fivetran, dbt_hubspot package: https://github.com/fivetran/dbt_hubspot

Built and tested with dbt-core 1.12.7, dbt-duckdb 1.11.1 and DuckDB 2.0.1, on Windows and on Linux.

An independent project: not made by HubSpot or Fivetran, not affiliated with them and not
endorsed by them.

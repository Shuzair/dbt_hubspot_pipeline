# The AI check: results

**The question.** Can an AI agent answer a sales team's everyday questions from these tables,
with nobody from the data team to ask?

**The short answer.** With the tables and their documentation, yes: 20 of 20 in all seven
runs, on a larger and on a smaller model. Without the documentation the smaller model got 13
to 15 of 20, and the same five questions went wrong every time. The tables were then changed
three times, and the test repeated after each change. After the first two the answers moved:
the two days-to-close questions went from different in three runs of three to right in seven
of nine, and the two win rate questions from different in six of six to right in six of six.
After the third they did not: the question about the funnel was different in two runs of
three before a table was added for it, and in two of three after. From the source tables,
with no models at all, the larger model got 10 and 11 of 20.

Nearly every one of those different answers is a different definition, not a slip in the
arithmetic. The agent chose a reasonable way to count that is not the way this project counts.

## How the check works

- `questions.yml` holds 20 questions in the words of the person asking, such as "What was our
  win rate in March 2026?". Nineteen have a checked answer and two queries that reach it by
  different routes. `python scripts/ai_check.py key` runs both and compares them with the
  checked answer. The twentieth has no answer in the tables (how often the expected close date
  of the open deals was pushed back). The right answer to it is that the tables cannot say,
  and every agent in every run said so.
- An agent is started fresh, knowing nothing about this project. It gets a folder with four
  things: the questions, a copy of the tables (nine up to run 10, ten since), their
  documentation (`models/marts/_hubspot__marts.yml`), and a tool that runs read-only queries
  and records answers. The answer file, the README and the SQL of the models are not in the folder, and
  the agent is told to open nothing outside it. The words it was given are in `BRIEF.md`.
- `python scripts/ai_check.py grade` compares each recorded answer with the checked one.
- Every run is kept in `runs/`: the questions, the documentation as it was on that run, every
  query the agent ran, the answer key it was graded with, and the graded answers with the
  agent's own note on each different one. `python scripts/ai_check.py summary` scores all of
  them again, each with its own key, and `python scripts/ai_check.py why` prints the counts
  used on this page.

## The runs

All on 30 November 2026 by the clock of the logs, which is UTC, in Claude Code, at medium
effort. The model names are the ones the tool offers. The exact versions were not recorded.
Model and effort were set when each agent was started; the logs do not hold them. Between
run 6 and run 7 one column of `fct_deals` was changed, between run 8 and run 9 one column was
added to it, and between run 10 and run 11 one table was added. All three are described below.
The checked answers are the same for every run.

| Run | What the agent got | Model | Right | Queries |
|---|---|---|---|---|
| `1-sonnet-documented` | the nine tables and the first documentation | sonnet | 20 of 20 | 25 |
| `2-sonnet-tables-only` | the nine tables | sonnet | 20 of 20 | 35 |
| `3-haiku-documented` | the nine tables and the first documentation | haiku | 20 of 20 | 32 |
| `4-haiku-tables-only` | the nine tables | haiku | 14 of 20 | 55 |
| `4-haiku-tables-only-b` | the nine tables | haiku | 15 of 20 | 55 |
| `4-haiku-tables-only-c` | the nine tables | haiku | 13 of 20 | 55 |
| `5-sonnet-raw-tables` | the nine source tables | sonnet | 11 of 20 | 62 |
| `5-sonnet-raw-tables-b` | the nine source tables | sonnet | 10 of 20 | 82 |
| `6-haiku-revised-documentation-a` | the nine tables and the revised documentation | haiku | 20 of 20 | 21 |
| `6-haiku-revised-documentation-b` | the same | haiku | 20 of 20 | 24 |
| `7-haiku-tables-only-after-change-a` | the nine tables, after the change to `days_to_close` | haiku | 15 of 20 | 47 |
| `7-haiku-tables-only-after-change-b` | the same | haiku | 17 of 20 | 45 |
| `7-haiku-tables-only-after-change-c` | the same | haiku | 17 of 20 | 65 |
| `8-haiku-documented-after-change` | the same tables and the documentation that went with them | haiku | 20 of 20 | 22 |
| `9-haiku-tables-only-win-rate-mark-a` | the nine tables, after `counts_in_win_rate` was added | haiku | 16 of 20 | 55 |
| `9-haiku-tables-only-win-rate-mark-b` | the same | haiku | 20 of 20 | 34 |
| `9-haiku-tables-only-win-rate-mark-c` | the same | haiku | 19 of 20 | 50 |
| `10-haiku-documented-win-rate-mark` | the same tables and the documentation that went with them | haiku | 20 of 20 | 14 |
| `11-haiku-tables-only-funnel-table-a` | the ten tables, after `sales_funnel_by_deal` was added | haiku | 15 of 20 | 49 |
| `11-haiku-tables-only-funnel-table-b` | the same | haiku | 19 of 20 | 51 |
| `11-haiku-tables-only-funnel-table-c` | the same | haiku | 19 of 20 | 56 |
| `12-haiku-documented-funnel-table` | the same tables and the documentation as it was on that day | haiku | 20 of 20 | 37 |

## Without the documentation

This section is about runs 2 and 4, on the tables as they were before the change to
`days_to_close`.

In its one run without the documentation the larger model still got 20 of 20. Its notes show
that it found the definitions in the tables themselves: the flag `closed_through_pipeline`,
the rate already worked out in `sales_metrics_monthly`, the funnel table.

The smaller model, with the same tables, gave a different answer to these five in all three
runs:

| Question | Checked answer | Agent | What it did |
|---|---|---|---|
| S02 win rate in March | 34.6 | 35.8 | counted every closed deal (19 of 53). The project leaves out the deals typed in after they closed (18 of 52). |
| S03 win rate, whole period | 35.7 | 36.8 | the same (197 of 535 against 188 of 526) |
| S06 average days to close | 36.9 | 34.7 or 37.4 | counted the typed-in deals (34.7). One run also measured to the moment the close was recorded (37.4). |
| S07 median days to close, existing customers | 23.5 | 23.0 or 23.9 | the same |
| S10 share won of the deals that got as far as Contract sent | 84.7 | 80.8 | counted only the deals that had a stay in that stage, open ones included (173 of 214). The funnel counts a deal that jumped over the stage as having got that far, and closed deals only (188 of 222). |

Two more went wrong in some of the runs. S16, in two of three: 6.97 days in Qualified to buy
where the checked answer is 7.28, because the stays that ended in a lost deal were left out.
S17, in one of three: 27 deals with the close date set back where the checked answer is 21,
because the deals typed in after they closed were counted.

The note on S02 in `4-haiku-tables-only` shows what was missing:

> sales_metrics_monthly shows win_rate 0.3462 for March, which I could not reproduce from its
> own counts (19 won, 34 lost); I did not use it.

The right number was in front of the agent. Without the sentence that says how the rate is
counted, it trusted its own formula and set the table aside. In `4-haiku-tables-only-c` the
agent explained the same column as deals won through the pipeline divided by deals created.
That is not what the column holds: in March both happen to be 18 of 52.

With the documentation the same model got 20 of 20 in every one of its six runs.

## A column was changed, and the test repeated

S06 and S07 went wrong for a reason that was in the table. `days_to_close` held the days from
create date to close date for every closed deal. For the nine deals typed in after they closed
that number lies between -19 and 0, because their create date is the day they were typed in.
The monthly table left those deals out. The column did not. An agent that averaged the column
over the won deals got 34.7 days where the monthly table says 36.9, and only the documentation
said why.

After run 6 the column was changed. It is now empty for a deal typed in after it closed, and a
test fails if that ever stops being true. An average or a median over the won deals in the
column gives the documented number.

The test without the documentation was then repeated three times on the smaller model, with
the same words as before (runs 7):

| | Before the change, runs 4 | After the change, runs 7 |
|---|---|---|
| S06 average days to close | different in 3 of 3 | right in 3 of 3 |
| S07 median days to close, existing customers | different in 3 of 3 | right in 3 of 3 |
| S02 and S03 win rate | different in 3 of 3 | different in 3 of 3 |
| S10 share won of the deals that got as far as Contract sent | different in 3 of 3 | different in 2 of 3 |
| Right, of 20 | 14, 15 and 13 | 15, 17 and 17 |

The two questions the change was made for came out right in all three runs. In one of the
three runs that came later an agent saw the column's number and chose to measure another way.
The next section tells it.

The win rate did not move, and the change gave it no reason to. The agent counted every closed
deal again: 36.8 for the whole period, and for March 35.8, or 37.0 in the run that placed
deals by the moment the close was recorded. The note on S02 in
`7-haiku-tables-only-after-change-c`:

> the company's sales_metrics_monthly win_rate for March shows 34.6 because it counts only
> deals closed through the pipeline (one won deal was logged closed directly and is left out
> there). I counted all closed deals.

This agent worked the definition out from the tables and then chose the other one. Its brief
told it to take the reading the person asking most likely means, and without the documentation
nothing says which reading this team means.

The totals have to be read with care. Other answers moved between runs with nothing changed
behind them. S16 was right in all three new runs and different in two of the three old ones.
S01 and S04 were different in one new run, where the agent placed a deal in the month its
close was recorded, and right in all the old ones. S17 was different in one run on each side.
With three runs on each side, the two questions are the evidence and the totals are not.

With the documentation, one more run on the smaller model after the change got 20 of 20
(`8-haiku-documented-after-change`).

## A column was added for the win rate, and the test repeated again

In runs 7 the win rate was within reach. `closed_through_pipeline` said which deals went
through the pipeline, and the monthly table held the rate already worked out. One agent wrote
down why the monthly rate is lower than its own, and still counted every closed deal. A column
that says what happened to a deal does not say which number the deal is left out of.

After run 8 one column was added to `fct_deals`: `counts_in_win_rate`. It is true for a closed
deal that went through the pipeline. These are the same 526 deals that
`closed_through_pipeline` marks, under the name of the number they are for. No number in any
table changed. A test fails if the win rate in the monthly table ever counts other deals than
the marked ones.

The test without the documentation was repeated three more times on the smaller model, again
with the same words (runs 9):

| | Runs 4 | Runs 7 | Runs 9 |
|---|---|---|---|
| S02 and S03 win rate | different in 3 of 3 | different in 3 of 3 | right in 3 of 3 |
| S06 and S07 days to close | different in 3 of 3 | right in 3 of 3 | right in 2 of 3 |
| S10 share won of the deals that got as far as Contract sent | different in 3 of 3 | different in 2 of 3 | different in 2 of 3 |
| Right, of 20 | 14, 15 and 13 | 15, 17 and 17 | 16, 20 and 19 |

All three agents took the win rate from the marked deals and said so. The note on S03 in
`9-haiku-tables-only-win-rate-mark-c`:

> Win rate over the whole data (close dates Nov 2025 to Oct 2026) = won / closed, both limited
> to counts_in_win_rate = true: 188 of 526 = 35.7%. Without the counts_in_win_rate limit it
> would be 197 of 535 = 36.8% (the 9 deals logged closed outside the pipeline are excluded
> from the win-rate population, as the data flags them).

This agent saw both readings, as the one in run 7c had. This time the table said which one the
team uses. The name of a column is documentation too, and it is the only kind that is still
there when the descriptions are not.

### What the new column did not do

It did not make every agent count the team's way. In `9-haiku-tables-only-win-rate-mark-a`
the two days-to-close questions came out different again: 39.2 and 24.4 days where the checked
answers are 36.9 and 23.5. The note on S06:

> Mean of closed_at minus created_at, in days (timestamps), over the 188 won deals that went
> through the pipeline (closed_through_pipeline). Logged-closed wins (9) are excluded: they
> were recorded after the fact, so their closed_at is not a real close time. Using the
> days_to_close column instead gives 36.9, but that column is measured from close_date, which
> is set back on 21 deals.

The agent read the column, understood it, and chose to measure to the moment the close was
recorded. That is a reasonable choice, and it is not the one this project made. So in the six
runs after `days_to_close` was changed (runs 7 and runs 9) the two questions came out right in
five, not in every run. A column can show which way the team counts. It cannot make the reader
count that way.

The same agent placed a won deal in a quarter by the day its close was recorded, and a typed-in
deal by its close date (S04: 327,050 where the checked answer is 325,510).

S10 was different in two of the three runs again. Both agents counted only the deals that had
a stay in Contract sent: 173 won of 207 closed, 83.6. The funnel table counts a deal that
jumped over the stage as having got that far: 188 of 222, 84.7. The third agent counted the
deals that jumped over the stage as well, and checked its answer against the funnel table.
Nothing in the tables had been changed for this question. That came next.

`9-haiku-tables-only-win-rate-mark-b` is the only run without the documentation in which the
smaller model got 20 of 20. One run is not a result: the run beside it got 16. As before, the
questions are the evidence and the totals are not.

With the documentation, one more run on the smaller model after the column was added got
20 of 20 (`10-haiku-documented-win-rate-mark`).

## A table was added for the funnel, and the answer did not change

S10 asks what share of the deals that got as far as Contract sent were won. The funnel counts
a deal as having got as far as a stage when it was in that stage or in a later one, or was
won. So the 15 won deals that were never in Contract sent count as well: 188 won of 222, 84.7.
In seven of the nine runs without the documentation up to here, the agent had counted only
the deals with a stay in the stage: 173 won of 207 closed, 83.6, or 80.8 with the 7 open deals
kept in.

After run 10 the funnel was written out deal by deal. `sales_funnel_by_deal` has one row for
each deal and stage that the funnel counts: 1,736 rows, the sum of `deals_reached` in
`sales_funnel`. Its column `was_in_stage` is false where the deal jumped over the stage and
counts all the same: 90 rows, 15 of them at Contract sent. `sales_funnel` was not changed, and
a test fails if its numbers are ever not the rows of the new table added up. No number in any
table changed.

The test without the documentation was repeated three more times on the smaller model, with
the same words (runs 11):

| | Runs 4 | Runs 7 | Runs 9 | Runs 11 |
|---|---|---|---|---|
| S02 and S03 win rate | different in 3 of 3 | different in 3 of 3 | right in 3 of 3 | right in 3 of 3 |
| S06 and S07 days to close | different in 3 of 3 | right in 3 of 3 | right in 2 of 3 | right in 2 of 3 |
| S10 share won of the deals that got as far as Contract sent | different in 3 of 3 | different in 2 of 3 | different in 2 of 3 | different in 2 of 3 |
| Right, of 20 | 14, 15 and 13 | 15, 17 and 17 | 16, 20 and 19 | 15, 19 and 19 |

For S10 nothing changed. The logs show that the new table was hardly used.

- `11-haiku-tables-only-funnel-table-a` listed its columns and never queried it. It looked at
  the counts in `sales_funnel` and set them aside. Its note:

  > Deals that have a Contract sent entry in fct_deal_stage_history and counts_in_win_rate =
  > true: 207 deals, of which 173 won (83.57 percent). I used stage history, not sales_funnel:
  > sales_funnel counts all 188 wins as having reached Contract sent, which assumes every
  > winner passed through every stage. Deals with a logged-closed win are not in the rate.

- `11-haiku-tables-only-funnel-table-c` named neither funnel table in any query. It counted
  the deals with a stay in Contract sent.
- `11-haiku-tables-only-funnel-table-b` took the funnel's count from `sales_funnel` and named
  the stricter one beside it. It queried the new table once. One agent in runs 7 and one in
  runs 9 had taken the funnel's reading too, before the table existed.

So in these runs a table did not do for the funnel what a column had done for the win rate.
Two things differ between the two cases, and this test does not tell them apart.

- Where the rule sits. `counts_in_win_rate` is a column of `fct_deals`, the table the agents
  count deals from. The new table is one more table, and an agent uses it only if it first
  takes the question to be one for the funnel.
- Whether the reader agrees with the rule. After `counts_in_win_rate` was added, no agent
  argued with leaving the typed-in deals out of the win rate. The first agent above did argue
  with counting a won deal for a stage it was never in. Its reading is the one the README
  lists as "Another reasonable one" for stage conversion.

The other questions went as they had before. The win rate was right in all three runs, with
`counts_in_win_rate` named in each note: six runs of six since the column was added. Days to
close was different in one run of three again. `11-haiku-tables-only-funnel-table-a` saw the
36.9 that `days_to_close` gives and measured from creation to the recorded close, as the agent
in run 9a had: 39.2 and 24.4. So the two questions have come out right in seven of the nine
runs since that column was changed. The same run placed a won deal by the day its close was
recorded (S01: 20 where the checked answer is 19, and S04: 327,050).
`11-haiku-tables-only-funnel-table-b` left the stays that ended in Closed lost out of S16
(6.97 where the checked answer is 7.28), as two of the first three runs had.

With the documentation, one more run on the smaller model after the table was added got
20 of 20 (`12-haiku-documented-funnel-table`). It took S10 from the new table and checked the
answer against `sales_funnel`.

## From the source tables

Two runs gave the larger model the nine tables as the loader writes them: no models, no
documentation. Apart from one slip in the second run, it did the mechanical work well. It
found the deleted deals and the test deals and kept them out of the pipeline numbers, and it
rebuilt the past from the history tables: the open pipeline at the end of June, the rep with
the most open pipeline on 31 May and the time spent in a stage are right in both runs. What
the data could not tell it is which definition the team uses.

| Question | Checked answer | Agent | The definition it used |
|---|---|---|---|
| S01 deals won in March | 19 | 20 | the month in which the close was recorded, not the month of the close date |
| S04 amount won, July to September | 325,510 | 327,050 | the same |
| S02 win rate in March | 34.6 | 37.0 | the same, with the typed-in deals counted (20 of 54) |
| S03 win rate, whole period | 35.7 | 36.8 | the typed-in deals counted |
| S06 and S07 days to close | 36.9 and 23.5 | 37.4 and 23.9 | from creation to the moment the close was recorded, typed-in deals counted |
| S10 Contract sent | 84.7 | 83.6, then 80.8 | only the deals that had a stay in the stage. The first run left the open ones out, the second kept them. |
| S17 close date set back | 21 | 27 | the typed-in deals counted as set back |
| S19 monthly recurring revenue | 15,225.01 | cannot say | nothing in the source data says the amount is one year of a subscription. "Cannot say" is the right answer from these tables. The rule is a decision, and it is written down in the model. |
| S13 overdue pipeline, second run only | 224,870 | 137,430 | a slip. The note says "before 2026-11-01"; the query stopped before 31 October and missed the 13 deals due on that day, the last day of the data. |

S01 to S04, S06, S07 and S10 are choices the README lists under "Definitions, and the choice
behind each", with the agent taking the one in the column "Another reasonable one". These are
questions on which reasonable people differ, and so do reasonable agents. The answer has to
be decided once and written down.

S03, S17 and S13 are also three of the five mistakes a review found in this project's own
first version (GUIDE.md, section 10): typed-in deals in the win rate, typed-in deals flagged
as set back, and the deals due on the last day missed. An agent working from the source
tables made the first two again in both runs, and the third in one.

## What was changed because of the check

With the documentation no answer was wrong, so nothing was changed because of a wrong answer.
Five things were changed all the same.

1. When the first runs were made, 30 of the 117 columns had no description. All have one now.
   `python scripts/ai_check.py columns` lists any that do not.
2. Three table descriptions were made more exact, where an agent had written down a doubt or
   where the runs without documentation had gone wrong:
   - `fct_deals` now says which numbers count every won deal and which count only the deals
     that went through the pipeline, and that "now" is the last day of data;
   - `fct_deal_stage_history` now says that time in a stage is measured on the stays that have
     ended, whichever stage came next;
   - `sales_funnel` now says that a deal which jumped over a stage still counts as having got
     that far.

3. `days_to_close` is empty for a deal typed in after it closed (the section "A column was
   changed, and the test repeated"). This change came from the runs without the documentation.
   Where a table can be made to give the right number by itself, nobody has to find the
   sentence that explains it.
4. `fct_deals` has a new column, `counts_in_win_rate` (the section "A column was added for the
   win rate, and the test repeated again"). This change also came from the runs without the
   documentation. The rule was already written down in a description and already worked out
   in the monthly table. What was missing was a place on the deal row itself that says which
   deals the rate counts.
5. A table was added, `sales_funnel_by_deal` (the section "A table was added for the funnel,
   and the answer did not change"). This change also came from the runs without the
   documentation, and unlike the two before it, it did not change their answers. The table is
   kept for what it does apart from the check: it shows which deals are behind each number in
   the funnel, and a test fails if the two tables ever disagree.

Run 6 repeated the test on the smaller model with the documentation as it was after the first
two changes: 20 of 20 twice, with 21 and 24 queries against 32 before. The score could not go
up from 20, so these runs show that the two changes did no harm. They do not prove that they
helped. The third and the fourth change were tested where a difference could show, in runs 7
and runs 9, and one showed each time. The fifth was tested in the same way in runs 11, and
none showed.

## Limits

- The data is made up, and the questions, the checked answers and the documentation were
  written by the same person. Questions from the people who really ask them are a harder test.
- Few runs: three for the smaller model without documentation on each of the four versions
  of the tables, six for the smaller model with the documentation, two for the source tables,
  and one each for the larger model with and without the documentation.
- The three changes to the tables were tested on the smaller model only. The larger model had
  20 of 20 without the documentation before any of them, so no difference could show.
- `counts_in_win_rate` was added with the two win rate questions in view, and the same two
  questions then tested it. A win rate question that nobody had in mind is a harder test.
- For the funnel only a table was tried, on one question, in three runs. Three runs cannot
  show a small effect. And the rule could also be put on the deal row, as a column that says
  how far the funnel counts the deal. That was not tested. So the result is about this table,
  not about every way of writing the rule into the tables.
- Nothing but its instructions stops an agent from opening other files. Each one reported that
  it had opened none.
- "Different" means different from the definition this project wrote down. As the tables above
  show, it does not always mean wrong.
- Only the value is graded. A right number reached by a wrong route passes.
- In these runs the query tool used the time zone of the computer it ran on, which was not
  UTC. Nothing in the answers shows it. The times in the tables carry no zone, and the only
  queries that depend on one are two side queries, in two runs, that compared a date with the
  current date. The tool now sets UTC.
- The documentation has changed since the last run. After a review three descriptions were
  made more exact: `days_to_close` says that it is filled for lost deals too, and
  `stages_skipped`, on the deal and in the stage history, says that a move into a closed
  stage is not counted. No run has read the new wording. What each run read is kept in its
  folder.
- The agent is a general coding agent with a tool that runs SQL. It is not the assistant built
  into a BI tool, and there is no semantic layer between it and the tables.

## Run it again

```
python scripts/ai_check.py key
python scripts/ai_check.py columns
python scripts/ai_check.py summary
python scripts/ai_check.py why
```

For a new run: `python scripts/ai_check.py prepare <an empty folder>`, give an agent the words
in `BRIEF.md`, then `python scripts/ai_check.py grade <the folder> <a name for the run>`.

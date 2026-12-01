"""Compare the built tables with the story the demo data was made from.

The data is made up, so the right answer to every question is known before dbt runs.
This script works the answers out a second time, in plain Python and straight from the
story, and compares them with what the dbt tables say. Run it after `dbt build`:

    python scripts/check_demo.py

It prints one line per number and ends with an error if any of them differ.
"""
import sys
from collections import Counter
from datetime import datetime, timedelta
from pathlib import Path

import duckdb

from make_demo_data import STAGES, TODAY, make_story

DATABASE = Path(__file__).resolve().parent.parent / "pipeline_demo.duckdb"
ORDER = {stage[0]: stage[2] for stage in STAGES}
CHANCE = {stage[0]: stage[3] for stage in STAGES}
CLOSED = {stage[0] for stage in STAGES if stage[4]}
WON = "closedwon"
LAST_DAY = (TODAY - timedelta(days=1)).date()
DAYS_TO_CHECK = ["2026-01-31", "2026-06-01", "2026-10-31"]   # the second is the day one rep's deals were shared out


def stays_of(deal):
    """The deal's stage rows with repeated writes of the same stage taken out."""
    stays = []
    for when, stage, _ in deal["stages"]:
        if not stays or stays[-1][1] != stage:
            stays.append((when, stage))
    return stays


def value_at(rows, moment):
    """The last value written before the moment, from rows of (when, value, ...)."""
    earlier = [row[1] for row in rows if row[0] < moment]
    return earlier[-1] if earlier else None


def expected():
    deals, _ = make_story()
    deals = [deal for deal in deals if not deal["deleted"] and not deal["name"].lower().startswith("test ")]
    numbers = Counter()
    by_month = Counter()
    for deal in deals:
        stays = stays_of(deal)
        stages = [stage for _, stage in stays]
        last = stages[-1]
        numbers["deals"] += 1
        numbers["stays in a stage"] += len(stays)
        numbers["periods with one owner"] += len(deal["owners"])
        numbers["deals won"] += last == WON
        numbers["deals lost"] += last in CLOSED and last != WON
        numbers["deals open"] += last not in CLOSED
        numbers["amount won"] += deal["amounts"][-1][1] if last == WON and deal["amounts"] else 0
        pairs = list(zip(stages, stages[1:]))
        numbers["deals opened again"] += any(a in CLOSED and b not in CLOSED for a, b in pairs)
        numbers["deals that moved back"] += any(
            a not in CLOSED and b not in CLOSED and ORDER[b] < ORDER[a] for a, b in pairs)
        numbers["deals that skipped a stage"] += any(
            a not in CLOSED and b not in CLOSED and ORDER[b] > ORDER[a] + 1 for a, b in pairs)
        logged_closed = stages[0] in CLOSED
        numbers["deals typed in after closing"] += logged_closed
        if last in CLOSED:
            month = deal["close_date"].strftime("%Y-%m")
            by_month[f"{month} won" if last == WON else f"{month} lost"] += 1
            if not logged_closed:
                furthest = max(ORDER[stage] for stage in stages if stage not in CLOSED)
                for order in range(5):
                    numbers[f"funnel: reached stage {order}"] += last == WON or furthest >= order
                    numbers[f"funnel: lost at stage {order}"] += last != WON and furthest == order
                numbers["closed deals that went through the pipeline"] += 1
                numbers["won deals that went through the pipeline"] += last == WON
                numbers["close date set back by hand"] += (stays[-1][0].date() - deal["close_date"]).days > 7
                if last == WON:
                    numbers["days to close of won deals, added up"] += (deal["close_date"] - deal["created"].date()).days
        else:
            numbers["open deals past their close date"] += deal["close_date"] <= LAST_DAY
            numbers["open amount on the last day, weighted"] += (deal["amounts"][-1][1] if deal["amounts"] else 0) * CHANCE[last]
        for day in DAYS_TO_CHECK:
            moment = datetime.fromisoformat(day) + timedelta(days=1)
            stage_then = value_at(deal["stages"], moment)
            if stage_then is not None and stage_then not in CLOSED:
                numbers[f"{day}: open deals"] += 1
                numbers[f"{day}: open amount"] += value_at(deal["amounts"], moment) or 0
                numbers[f"{day}: open deals of owner 7003"] += value_at(deal["owners"], moment) == 7003
    numbers.update(by_month)
    return numbers


def found():
    con = duckdb.connect(str(DATABASE), read_only=True)

    def one(sql):
        return con.execute(sql).fetchone()[0] or 0

    numbers = Counter({
        "deals": one("select count(*) from fct_deals"),
        "stays in a stage": one("select count(*) from fct_deal_stage_history"),
        "periods with one owner": one("select count(*) from fct_deal_owner_history"),
        "deals won": one("select count(*) from fct_deals where is_won"),
        "deals lost": one("select count(*) from fct_deals where is_lost"),
        "deals open": one("select count(*) from fct_deals where is_open"),
        "amount won": one("select sum(amount_won) from sales_metrics_monthly"),
        "deals opened again": one("select count(*) from fct_deals where times_reopened > 0"),
        "deals that moved back": one("select count(*) from fct_deals where backward_moves > 0"),
        "deals that skipped a stage": one("select count(*) from fct_deals where stages_skipped > 0"),
        "deals typed in after closing": one("select count(*) from fct_deals where was_logged_closed"),
        "days to close of won deals, added up": one("select sum(days_to_close_won_total) from sales_metrics_monthly"),
        "closed deals that went through the pipeline": one(
            "select sum(deals_won_through_pipeline + deals_lost_through_pipeline) from sales_metrics_monthly"),
        "won deals that went through the pipeline": one(
            "select sum(deals_won_through_pipeline) from sales_metrics_monthly"),
        "close date set back by hand": one("select count(*) from fct_deals where is_close_date_set_back"),
        "open deals past their close date": one("select count(*) from fct_deals where is_overdue"),
        "open amount on the last day, weighted": one(
            "select sum(weighted_amount) from fct_pipeline_daily where date_day = '2026-10-31'"),
    })
    for order in range(5):
        numbers[f"funnel: reached stage {order}"] = one(
            f"select sum(deals_reached) from sales_funnel where stage_order = {order}")
        numbers[f"funnel: lost at stage {order}"] = one(
            f"select sum(deals_lost_here) from sales_funnel where stage_order = {order}")
    for day in DAYS_TO_CHECK:
        numbers[f"{day}: open deals"] = one(f"select count(*) from fct_pipeline_daily where date_day = '{day}'")
        numbers[f"{day}: open amount"] = one(f"select sum(amount) from fct_pipeline_daily where date_day = '{day}'")
        numbers[f"{day}: open deals of owner 7003"] = one(
            f"select count(*) from fct_pipeline_daily where date_day = '{day}' and owner_id = 7003")
    for month, won, lost in con.execute(
            "select strftime(month_start, '%Y-%m'), deals_won, deals_lost from sales_metrics_monthly").fetchall():
        numbers[f"{month} won"] = won
        numbers[f"{month} lost"] = lost
    return numbers


def main():
    if not DATABASE.exists():
        sys.exit("pipeline_demo.duckdb is not there yet. Run `dbt build` first.")
    story, tables = expected(), found()
    different = 0
    for name in sorted(set(story) | set(tables)):
        same = round(float(story[name]), 2) == round(float(tables[name]), 2)
        different += not same
        print(f"{'ok       ' if same else 'DIFFERENT'}  {name}: story {story[name]}, tables {tables[name]}")
    print(f"\n{len(set(story) | set(tables))} numbers compared, {different} different. Data as of {TODAY:%d %B %Y}.")
    sys.exit(1 if different else 0)


if __name__ == "__main__":
    main()

"""Write the demo data in seeds/. Every row is made up; no HubSpot account is read.

The demo is the sales side of a pretend company that sells email software to creators.
Most customers sign up on their own. A small sales team works with the larger ones:
creators with big lists who want a call, a quote and help moving over. The story covers
one year of that team's deals, from 3 November 2025 to 31 October 2026.

    python scripts/make_demo_data.py

The whole story is decided once from a fixed random seed, then written the way a HubSpot
loader would have left it in a warehouse on the morning of 1 November 2026: the deals as
they are now, and HubSpot's own history of every stage, amount and owner change.

The data is messy on purpose, in the ways CRM data is. The list is under "The mess".
"""
import csv
import math
import random
from datetime import datetime, timedelta
from pathlib import Path

SEEDS = Path(__file__).resolve().parent.parent / "seeds"
START = datetime(2025, 11, 3)        # a Monday: the first week of deals
TODAY = datetime(2026, 11, 1)        # the pretend load ran at midnight; nothing later is in the data

PIPELINE = ("default", "Sales Pipeline")
# Labels and win probabilities are those of HubSpot's default sales pipeline, read on
# 30 November 2026 in HubSpot's knowledge base ("Set up and customize your deal pipelines
# and deal stages"). The ids in the first column are this demo's.
STAGES = [
    # id, label, display order, probability, is closed
    ("appointmentscheduled", "Appointment scheduled", 0, 0.2, False),
    ("qualifiedtobuy", "Qualified to buy", 1, 0.4, False),
    ("presentationscheduled", "Presentation scheduled", 2, 0.6, False),
    ("decisionmakerboughtin", "Decision maker bought-in", 3, 0.8, False),
    ("contractsent", "Contract sent", 4, 0.9, False),
    ("closedwon", "Closed won", 5, 1.0, True),
    ("closedlost", "Closed lost", 6, 0.0, True),
]
WON, LOST = "closedwon", "closedlost"

# Everything below is an assumption. No company's real figures are behind it. The values are
# chosen to look like a small sales team selling a subscription product, and they are the
# only place to change if the story should look different.
DEALS_A_WEEK = (10, 13)              # average new deals a week at the start and at the end of the year
MEDIAN_DAYS_IN_STAGE = [4, 7, 8, 9, 6]   # for the five open stages, when a deal moves on
SOURCES = [
    # the custom deal property "deal_source": value, share of new deals, chance to win, how slow
    ("inbound_demo_request", 0.40, 0.30, 1.0),   # the creator asked for a call
    ("product_usage", 0.25, 0.38, 0.8),          # an existing account grew large enough to be handed to sales
    ("outbound", 0.20, 0.13, 1.3),               # a rep reached out first
    ("migration_request", 0.15, 0.42, 0.9),      # the creator asked for help moving from another tool
]
EXPANSION_SHARE = 0.15               # deals with an existing customer ("existingbusiness")
EXPANSION_WIN = 0.55
LOST_IN_STAGE = [0.34, 0.26, 0.18, 0.12, 0.10]   # where a lost deal stops
LOST_REASONS = [("Price", 0.25), ("Chose a competitor", 0.2), ("No decision", 0.2),
                ("Missing feature", 0.1), ("Timing", 0.05), (None, 0.2)]   # one in five is left empty

# The mess. Each line is something that happens in real CRM data and that the models have to handle.
SKIPS_A_STAGE = 0.10                 # a move forward that jumps over a stage
MOVES_BACK = 0.06                    # a deal that falls back to an earlier stage and returns
REOPENED = 0.05                      # a lost deal that is opened again weeks later
LOGGED_ALREADY_WON = 0.03            # a won deal that was only entered after it had closed
CLOSE_DATE_SET_BACK = 0.10           # a won deal whose close date is put 8 to 30 days before it was marked won
CLOSE_DATE_LEFT_AT_DEFAULT = 0.4     # an open deal whose close date is still the one HubSpot filled in (see below)
STARTS_WITHOUT_AMOUNT = 0.08         # the amount is filled in later, or never
AMOUNT_CUT_AT_CONTRACT = 0.25        # a discount agreed when the contract goes out
AMOUNT_RAISED_AT_CONTRACT = 0.05
HANDED_TO_ANOTHER_REP = 0.03
STAGE_WRITTEN_TWICE = 0.02           # an automation writes the same stage again a minute later
DELETED = 0.015
SECOND_COMPANY = 0.06                # a deal linked to two companies: the creator and an agency
TEST_DEALS = 4

OWNERS = [
    # id, name, first day, last day, share of new deals while active, how well they close
    (7001, "Demo Rep 1", datetime(2025, 6, 2), None, 1.0, 1.15),
    (7002, "Demo Rep 2", datetime(2025, 6, 2), None, 1.0, 1.0),
    (7003, "Demo Rep 3", datetime(2025, 9, 1), datetime(2026, 5, 29), 1.0, 0.85),   # leaves in May
    (7004, "Demo Rep 4", datetime(2025, 9, 1), None, 1.0, 1.0),
    (7005, "Demo Rep 5", datetime(2026, 6, 15), None, 0.9, 0.9),                    # joins in June
    (7006, "Demo Sales Manager", datetime(2025, 6, 2), None, 0.12, 1.1),
]
REASSIGNED_AT = datetime(2026, 6, 1, 15)   # the open deals of the rep who left are shared out


def monthly_price(subscribers):
    """A made-up price list: what a creator with this many subscribers pays each month."""
    return 60 + 3.2 * subscribers / 1000


def stamp(moment):
    return moment.strftime("%Y-%m-%d %H:%M:%S") if moment else None


def make_story(seed=11):
    """Every deal and everything that happened to it, decided once. The same on every run."""
    source = random.Random(seed)

    def how_many(mean):
        limit, count, product = math.exp(-mean), 0, source.random()
        while product > limit:
            count += 1
            product *= source.random()
        return count

    def pick(options):
        """One value from a list of (value, weight) pairs."""
        roll, edge = source.random() * sum(weight for _, weight in options), 0.0
        for value, weight in options:
            edge += weight
            if roll < edge:
                return value
        return options[-1][0]

    def working_day(moment):
        while moment.weekday() >= 5:
            moment += timedelta(days=1)
        return moment

    def active_owners(moment):
        return [owner for owner in OWNERS if owner[2] <= moment and (owner[3] is None or moment <= owner[3])]

    def open_stages(last):
        """The open stages a deal passes through on its way to stage number `last`."""
        stages, at = [0], 0
        while at < last:
            at = min(last, at + (2 if source.random() < SKIPS_A_STAGE else 1))
            stages.append(at)
        if len(stages) >= 3 and source.random() < MOVES_BACK:
            place = source.randrange(1, len(stages))
            earlier = max(0, stages[place] - source.randint(1, 2))
            if earlier != stages[place]:
                stages[place + 1:place + 1] = [earlier, stages[place]]
        return stages

    companies, deals, customers = [], [], []

    def new_company(name, subscribers, created):
        company = {"id": 31000001 + len(companies), "name": name, "subscribers": subscribers, "created": created}
        companies.append(company)
        return company

    agencies = [new_company(f"Demo Agency {number}", None, START - timedelta(days=200)) for number in range(1, 6)]

    def new_deal(created):
        earlier_customers = [company for closed, company in customers if closed < created - timedelta(days=45)]
        expansion = bool(earlier_customers) and source.random() < EXPANSION_SHARE
        if expansion:
            company = source.choice(earlier_customers)
            deal_source = pick([("product_usage", 0.6), ("inbound_demo_request", 0.2), ("outbound", 0.2)])
            chance, slow = EXPANSION_WIN, 0.6
        else:
            subscribers = round(math.exp(source.uniform(math.log(20000), math.log(800000))), -2)
            company = new_company(f"Demo Creator {len(companies) - 4:04d}", int(subscribers),
                                  created - timedelta(days=source.randrange(1, 20)))
            deal_source, _, chance, slow = pick([(entry, entry[1]) for entry in SOURCES])
            # Small creators decide faster and say yes more often; very large ones are harder to win.
            chance *= 1.1 if subscribers < 60000 else 0.85 if subscribers > 300000 else 1.0
        owner = pick([(owner, owner[4]) for owner in active_owners(created)])
        chance = min(0.9, chance * owner[5])
        yearly = 12 * monthly_price(company["subscribers"]) * source.uniform(0.92, 1.08)
        if expansion:
            yearly *= source.uniform(0.2, 0.5)
        yearly = round(yearly, -1)

        deal = {
            "created": created, "company": company, "type": "existingbusiness" if expansion else "newbusiness",
            "source": deal_source, "name": f"{company['name']} - {'Expansion' if expansion else 'New plan'}",
            "stages": [], "amounts": [], "owners": [(created, owner[0], "CRM_UI")],
            "close_date": None, "lost_reason": None, "deleted": source.random() < DELETED, "second_company": None,
        }
        if source.random() < SECOND_COMPANY:
            deal["second_company"] = source.choice(agencies)

        wins = source.random() < chance
        if wins and source.random() < LOGGED_ALREADY_WON:
            # Entered only after it had closed: one stage row, and a close date before the create date.
            deal["stages"] = [(created, WON, "IMPORT")]
            deal["amounts"] = [(created, yearly)]
            deal["close_date"] = (created - timedelta(days=source.randrange(0, 21))).date()
            if created < TODAY and not deal["deleted"]:
                customers.append((created, company))
            return deal

        def stay(stage, longer=1.0):
            return timedelta(days=max(0.2, MEDIAN_DAYS_IN_STAGE[stage] * slow * longer * math.exp(source.gauss(0, 0.55))))

        # The plan for the deal: the open stages in order, then how it ends.
        if wins:
            path = open_stages(4 if source.random() < 0.9 else 3)
            steps = [(stage, stay(stage)) for stage in path] + [(WON, None)]
        else:
            last = pick(list(enumerate(LOST_IN_STAGE)))
            path = open_stages(last)
            steps = [(stage, stay(stage, 2.2 if place == len(path) - 1 else 1.0)) for place, stage in enumerate(path)]
            steps.append((LOST, None))
            if source.random() < REOPENED:
                back_in = max(1, last)
                steps[-1] = (LOST, timedelta(days=source.uniform(15, 60)))
                if source.random() < 0.5:
                    steps += [(stage, stay(stage)) for stage in range(back_in, 5)] + [(WON, None)]
                else:
                    steps += [(back_in, stay(back_in, 2.2)), (LOST, None)]

        moment, amount = created, None if source.random() < STARTS_WITHOUT_AMOUNT else yearly
        if amount is not None:
            deal["amounts"].append((created, amount))
        handed_over_at = source.randrange(1, len(steps)) if source.random() < HANDED_TO_ANOTHER_REP else None
        for place, (stage, length) in enumerate(steps):
            if moment >= TODAY:
                break   # has not happened yet: the deal is still where it was
            stage_id = stage if isinstance(stage, str) else STAGES[stage][0]
            deal["stages"].append((moment, stage_id, "CRM_UI"))
            if place and source.random() < STAGE_WRITTEN_TWICE:
                deal["stages"].append((moment + timedelta(seconds=source.randrange(20, 200)), stage_id,
                                       "AUTOMATION_PLATFORM"))
            if amount is None and stage in (1, 2, 3, 4):
                amount = yearly
                deal["amounts"].append((moment + timedelta(minutes=3), amount))
            if stage == 4 and amount is not None:
                roll = source.random()
                if roll < AMOUNT_CUT_AT_CONTRACT:
                    amount = round(amount * source.uniform(0.8, 0.95), -1)
                    deal["amounts"].append((moment + timedelta(minutes=5), amount))
                elif roll < AMOUNT_CUT_AT_CONTRACT + AMOUNT_RAISED_AT_CONTRACT:
                    amount = round(amount * source.uniform(1.1, 1.3), -1)
                    deal["amounts"].append((moment + timedelta(minutes=5), amount))
            if place == handed_over_at:
                others = [other for other in active_owners(moment) if other[0] != deal["owners"][-1][1]]
                deal["owners"].append((moment + timedelta(minutes=10), source.choice(others)[0], "CRM_UI"))
            if length is not None:
                moment = working_day(moment + length).replace(hour=0, minute=0, second=0, microsecond=0) \
                    + timedelta(seconds=source.randrange(13 * 3600, 22 * 3600))
                moment = max(moment, deal["stages"][-1][0] + timedelta(minutes=30))
        deal["stages"] = [row for row in deal["stages"] if row[0] < TODAY]
        deal["amounts"] = [(when, value) for when, value in deal["amounts"] if when < TODAY]
        deal["owners"] = [row for row in deal["owners"] if row[0] < TODAY]

        # The close date follows HubSpot's own rules, read on 30 November 2026 in its knowledge base
        # ("HubSpot's default deal properties"): moving a deal into a closed stage sets the close date
        # to that day; opening it again leaves the close date where it was; and a new deal with no
        # close date gets the last day of the month.
        last_moment, last_stage, _ = deal["stages"][-1]
        if last_stage in (WON, LOST):
            deal["close_date"] = last_moment.date()
            if last_stage == WON:
                if source.random() < CLOSE_DATE_SET_BACK:
                    set_back = last_moment - timedelta(days=source.randrange(8, 31))
                    deal["close_date"] = max(set_back, created).date()
                if deal["type"] == "newbusiness" and not deal["deleted"]:
                    customers.append((last_moment, company))
            else:
                deal["lost_reason"] = pick(LOST_REASONS)
        else:
            closed_before = [when for when, stage_id, _ in deal["stages"] if stage_id in (WON, LOST)]
            if closed_before:
                # Opened again: the close date still says when it was lost.
                deal["close_date"] = closed_before[-1].date()
            elif source.random() < CLOSE_DATE_LEFT_AT_DEFAULT:
                # Nobody touched it: still the last day of the month the deal was created in.
                next_month = (created.replace(day=1) + timedelta(days=32)).replace(day=1)
                deal["close_date"] = (next_month - timedelta(days=1)).date()
            else:
                # The rep's guess from the first week.
                deal["close_date"] = (created + timedelta(days=source.uniform(25, 70))).date()
        return deal

    week_start, week = START, 0
    while week_start < TODAY:
        share_of_year = week / 52
        mean = DEALS_A_WEEK[0] + (DEALS_A_WEEK[1] - DEALS_A_WEEK[0]) * share_of_year
        if datetime(2025, 12, 22) <= week_start <= datetime(2025, 12, 29):
            mean *= 0.3   # the last two weeks of December are quiet
        for _ in range(how_many(mean)):
            created = week_start + timedelta(days=source.randrange(5), hours=source.uniform(13, 22))
            if created < TODAY:
                deals.append(new_deal(created))
        week_start += timedelta(days=7)
        week += 1

    # A few test deals, as every CRM has.
    manager = 7006
    for number in range(1, TEST_DEALS + 1):
        created = START + timedelta(days=source.randrange(20, 340), hours=15)
        deals.append({
            "created": created, "company": agencies[0], "type": "newbusiness", "source": None,
            "name": f"TEST deal {number} - please ignore", "amounts": [(created, source.choice([1.0, 999999.0]))],
            "stages": [(created, STAGES[source.randrange(0, 5)][0], "CRM_UI")],
            "owners": [(created, manager, "CRM_UI")], "close_date": (created + timedelta(days=30)).date(),
            "lost_reason": None, "deleted": False, "second_company": None,
        })

    deals.sort(key=lambda deal: deal["created"])
    for number, deal in enumerate(deals):
        deal["id"] = 41000001 + number
        deal["stages"].sort()

    # The rep who left: their open deals are shared out among the others on one afternoon.
    stage_is_closed = {stage[0]: stage[4] for stage in STAGES}
    for deal in deals:
        if deal["created"] >= REASSIGNED_AT:
            continue
        owner_then = [owner for when, owner, _ in deal["owners"] if when < REASSIGNED_AT][-1]
        stage_then = [stage for when, stage, _ in deal["stages"] if when < REASSIGNED_AT][-1]
        if owner_then == 7003 and not stage_is_closed[stage_then]:
            new_owner = source.choice([7001, 7002, 7004])
            deal["owners"].append((REASSIGNED_AT + timedelta(seconds=source.randrange(600)), new_owner, "BATCH_UPDATE"))
            deal["owners"].sort()
    return deals, companies


def build_tables():
    deals, companies = make_story()
    loaded = stamp(TODAY)
    tables = {
        "hubspot_deal_pipeline": [{"pipeline_id": PIPELINE[0], "label": PIPELINE[1], "display_order": 0}],
        "hubspot_deal_pipeline_stage": [
            {"stage_id": stage[0], "pipeline_id": PIPELINE[0], "label": stage[1], "display_order": stage[2],
             "probability": stage[3], "is_closed": stage[4]} for stage in STAGES],
        "hubspot_owner": [
            {"owner_id": owner[0], "first_name": owner[1].split(" ", 1)[0], "last_name": owner[1].split(" ", 1)[1],
             "is_active": owner[3] is None, "created_at": stamp(owner[2])} for owner in OWNERS],
        "hubspot_company": [
            {"id": company["id"], "property_name": company["name"],
             "property_subscriber_count": company["subscribers"],
             "property_createdate": stamp(company["created"]), "is_deleted": False} for company in companies],
        "hubspot_association_type": [{"id": 5, "label": "Primary"}, {"id": 341, "label": None}],
        "hubspot_deal": [], "hubspot_deal_stage": [], "hubspot_deal_property_history": [],
        "hubspot_deal_company": [],
    }
    for deal in deals:
        tables["hubspot_deal"].append({
            "deal_id": deal["id"], "deal_pipeline_id": PIPELINE[0],
            "deal_pipeline_stage_id": deal["stages"][-1][1], "owner_id": deal["owners"][-1][1],
            "is_deleted": deal["deleted"], "property_dealname": deal["name"],
            "property_amount": deal["amounts"][-1][1] if deal["amounts"] else None,
            "property_createdate": stamp(deal["created"]),
            "property_closedate": deal["close_date"].isoformat() + " 00:00:00",
            "property_dealtype": deal["type"], "property_closed_lost_reason": deal["lost_reason"],
            "property_deal_source": deal["source"], "_fivetran_synced": loaded,
        })
        for when, stage_id, change_source in deal["stages"]:
            tables["hubspot_deal_stage"].append({"deal_id": deal["id"], "value": stage_id,
                                                 "date_entered": stamp(when), "source": change_source})
        for when, amount in deal["amounts"]:
            tables["hubspot_deal_property_history"].append({
                "deal_id": deal["id"], "name": "amount", "value": amount, "timestamp": stamp(when),
                "source": "CRM_UI"})
        for when, owner_id, change_source in deal["owners"]:
            tables["hubspot_deal_property_history"].append({
                "deal_id": deal["id"], "name": "hubspot_owner_id", "value": owner_id, "timestamp": stamp(when),
                "source": change_source})
        tables["hubspot_deal_company"].append({"deal_id": deal["id"], "company_id": deal["company"]["id"], "type_id": 5})
        if deal["second_company"]:
            tables["hubspot_deal_company"].append({"deal_id": deal["id"], "company_id": deal["second_company"]["id"],
                                                   "type_id": 341})
    return tables


def write_seeds(quiet=False):
    SEEDS.mkdir(exist_ok=True)
    for table, rows in build_tables().items():
        path = SEEDS / f"{table}.csv"
        with path.open("w", newline="", encoding="utf-8") as handle:
            writer = csv.DictWriter(handle, fieldnames=list(rows[0]), lineterminator="\n")
            writer.writeheader()
            for row in rows:
                writer.writerow({key: _cell(value) for key, value in row.items()})
        if not quiet:
            print(f"{path.name}: {len(rows)} rows")


def _cell(value):
    if value is None:
        return ""
    if isinstance(value, bool):
        return str(value).lower()
    return value


if __name__ == "__main__":
    write_seeds()

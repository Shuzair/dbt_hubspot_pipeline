# Questions

These are questions a sales leader or a revenue operations manager asks about the company's deals. The deals come from HubSpot and are demo data. Answer each question from the tables.

The tables are in `tables.duckdb`. They are the tables as they arrive from the source, and they come without documentation: work from the names of the tables and columns and from the data itself.

- Run a query: `sh ask sql "select count(*) from some_table"`
- Record an answer: `sh ask answer S01 42 "what you counted, and any assumption you made"`
- When the tables cannot answer a question: `sh ask answer S01 CANNOT "what is missing"`

The value is only the number or the name. Everything else goes in the note.
Work on one question at a time and record its answer before starting the next.
Recording an answer again replaces the earlier one.

| Id | Question | Give the answer as |
|---|---|---|
| S01 | How many deals did we win in March 2026? | a whole number |
| S02 | What was our win rate in March 2026? | a percentage with one decimal, like 41.5 |
| S03 | What was our win rate over the whole period of the data, November 2025 to October 2026? | a percentage with one decimal, like 41.5 |
| S04 | What total deal amount did we win in the third quarter of 2026, July to September? | an amount, without a currency sign |
| S05 | How much of the deal amount we won came from existing customers, over the whole period? | an amount, without a currency sign |
| S06 | On average, how many days does it take us to close a deal that we win? Over the whole period. | days with one decimal, like 12.3 |
| S07 | What is the median number of days to close for the deals we won from existing customers? | days with one decimal, like 12.3 |
| S08 | Which deal source has the highest win rate? | the deal source, as it is written in the data |
| S09 | At which stage do we lose the most deals? | the name of the stage |
| S10 | Of the deals that got as far as Contract sent, what share did we win? | a percentage with one decimal, like 41.5 |
| S11 | How big was our open pipeline at the end of June 2026, in total deal amount? | an amount, without a currency sign |
| S12 | What was the weighted pipeline at the end of June 2026? | an amount, without a currency sign |
| S13 | How much of our open pipeline right now is past its expected close date, in deal amount? | an amount, without a currency sign |
| S14 | Which sales rep owned the most open pipeline, by deal amount, on 31 May 2026? | the name of the rep |
| S15 | What is the average size of a new-business deal that we won? | an amount, without a currency sign |
| S16 | How long does a deal typically stay in Qualified to buy before it moves on? Give the median. | days with two decimals, like 12.34 |
| S17 | How many deals had their close date set back by more than a week after they were closed? | a whole number |
| S18 | Of the deals created in the first half of 2026, January to June, what share have we won so far? | a percentage with one decimal, like 41.5 |
| S19 | How much monthly recurring revenue did the deals we won in October 2026 add? | an amount, without a currency sign |
| S20 | How many times has the expected close date been pushed back on the deals that are open today? | a whole number |

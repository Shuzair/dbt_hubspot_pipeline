-- Days to close is filled for exactly the deals that closed through the pipeline.
-- An open deal has not closed yet. A deal typed in after it had closed has a create date
-- that is the day it was typed in, so it has no days to close either. If the column were
-- filled for those deals, a plain average over it would come out too low.
-- The column and the flag are written from one rule in fct_deals. So this fails when the
-- two are changed apart, or when a deal that closed through the pipeline has no close date.

select
    deal_id,
    is_closed,
    was_logged_closed,
    days_to_close
from {{ ref('fct_deals') }}
where (closed_through_pipeline and days_to_close is null)
   or (not closed_through_pipeline and days_to_close is not null)

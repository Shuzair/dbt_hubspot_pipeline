-- The deals every number is built on: not deleted, and not a test deal.
-- The rule lives here once, so no mart can apply it differently.

select *
from {{ ref('stg_hubspot__deals') }}
where not is_deleted
  and not is_test

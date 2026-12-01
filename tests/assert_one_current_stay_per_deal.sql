-- Every deal is in exactly one stage now.

select
    deal_id,
    sum(case when is_current then 1 else 0 end) as current_stays
from {{ ref('fct_deal_stage_history') }}
group by deal_id
having sum(case when is_current then 1 else 0 end) <> 1

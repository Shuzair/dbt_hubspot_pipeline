-- One row per company.

select
    company_id,
    company_name,
    subscriber_count,
    case
        when subscriber_count is null   then 'not known'
        when subscriber_count < 50000   then 'under 50k'
        when subscriber_count < 200000  then '50k to 200k'
        else '200k and over'
    end as subscriber_band,
    created_at
from {{ ref('stg_hubspot__companies') }}
where not is_deleted

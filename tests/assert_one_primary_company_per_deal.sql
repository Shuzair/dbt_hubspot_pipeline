-- A deal has one primary company. With two, the deal table would have to pick one
-- without anyone knowing; with none, the deal has no company at all.

select
    deals.deal_id,
    count(companies.company_id) as primary_companies
from {{ ref('int_hubspot__valid_deals') }} as deals
left join {{ ref('stg_hubspot__deal_companies') }} as companies
    on companies.deal_id = deals.deal_id
   and companies.is_primary
group by deals.deal_id
having count(companies.company_id) <> 1

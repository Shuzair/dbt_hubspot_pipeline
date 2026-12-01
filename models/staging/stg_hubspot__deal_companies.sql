-- One row per link between a deal and a company. A deal can be linked to several
-- companies, so joining this table to deals as it is would count some deals twice.
-- is_primary marks the one company HubSpot treats as the deal's main company.

select
    links.deal_id,
    links.company_id,
    coalesce(types.label = 'Primary', false) as is_primary
from {{ ref('hubspot_deal_company') }} as links
left join {{ ref('hubspot_association_type') }} as types
    on types.id = links.type_id

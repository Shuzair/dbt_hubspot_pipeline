-- One row per deal per period with one owner.

select
    periods.deal_id,
    cast(periods.property_value as bigint)  as owner_id,
    cast(periods.previous_value as bigint)  as previous_owner_id,
    periods.valid_from,
    periods.valid_to,
    periods.valid_to is null                as is_current,
    periods.is_first_value                  as is_first_owner
from {{ ref('int_hubspot__deal_property_periods') }} as periods
inner join {{ ref('int_hubspot__valid_deals') }} as deals
    on deals.deal_id = periods.deal_id
where periods.property_name = 'hubspot_owner_id'

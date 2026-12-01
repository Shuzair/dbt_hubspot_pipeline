-- One row per deal, per property, per period in which the property held one value.
-- Used for the two properties whose past matters: the amount and the owner.
-- Same method as the stage stays: drop a write that changes nothing, then end each
-- period where the next one starts.
--
-- A value that was cleared is a change too. It gets its own period with an empty value,
-- so a deal whose amount was removed does not keep its old amount.

with writes as (

    select
        deal_id,
        property_name,
        property_value,
        changed_at,
        lag(property_value) over (partition by deal_id, property_name order by changed_at) as previous_value,
        row_number() over (partition by deal_id, property_name order by changed_at)         as write_number
    from {{ ref('stg_hubspot__deal_property_history') }}

),

changes as (

    select *
    from writes
    where write_number = 1
       or previous_value <> property_value
       or (previous_value is null and property_value is not null)
       or (previous_value is not null and property_value is null)

)

select
    deal_id,
    property_name,
    property_value,
    previous_value,
    write_number = 1 as is_first_value,
    changed_at       as valid_from,
    lead(changed_at) over (partition by deal_id, property_name order by changed_at) as valid_to
from changes

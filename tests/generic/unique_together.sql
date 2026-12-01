-- Fails when two rows share the same values in the listed columns.
-- Used for tables whose key is more than one column.

{% test unique_together(model, columns) %}

select
    {{ columns | join(', ') }},
    count(*) as rows_found
from {{ model }}
group by {{ columns | join(', ') }}
having count(*) > 1

{% endtest %}

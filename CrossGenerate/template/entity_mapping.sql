{#-
    Generates a Fabric SQL database view that implements a mapping (the ETL logic).
    Scope   : Mapping - run for all mappings of the ExampleDwh data model.
    Output  : {{ mapping.id }}.sql in CrossGenerate/target/entity_mappings
    - The view is named dwh.src_<target_entity_id> and is read by the load procedure.
    - A target attribute whose expression contains an aggregate function (COUNT, SUM, ...) is an
      aggregate column. When a mapping has one, all other columns are added to the GROUP BY.
-#}
{%- set aggregateFunctions = ["COUNT(", "COUNT_BIG(", "SUM(", "AVG(", "MIN(", "MAX(", "STRING_AGG("] -%}
{%- set columns = [] -%}
{%- set groupBy = [] -%}
{%- set aggregates = [] -%}
{%- for attr in mapping.target.mappings -%}
    {#- Custom expressions are emitted in order; otherwise the first (only) source attribute is used. -#}
    {%- set expression -%}
        {%- if attr.expressions | length -%}
            {%- for expr in attr.expressions -%}{{ expr.expression | replace("{{","") | replace("}}","") }}{%- endfor -%}
        {%- else -%}
            {{ attr.sources[0].value.$refText }}
        {%- endif -%}
    {%- endset -%}
    {%- set normalized = expression | upper | replace(" ", "") -%}
    {%- set hits = [] -%}
    {%- for fn in aggregateFunctions -%}
        {%- if fn in normalized -%}{%- set ignore = hits.push(fn) -%}{%- endif -%}
    {%- endfor -%}
    {%- if hits | length -%}
        {%- set ignore = aggregates.push(attr.attribute.value.id) -%}
    {%- else -%}
        {%- set ignore = groupBy.push(expression) -%}
    {%- endif -%}
    {%- set ignore = columns.push(expression + " AS " + attr.attribute.value.id) -%}
{%- endfor -%}
CREATE OR ALTER VIEW dwh.src_{{ mapping.target.entity.id }} AS
SELECT
{%- for column in columns %}
    {{ column }}{% if not loop.last %},{% endif %}
{%- endfor %}
{#- Build the FROM / JOIN clauses (aliased by source.id). #}
{%- for source in mapping.sources %}
{{ source.join | replace("-"," ") | upper }} SourceVault.{{ source.entity.id }} AS {{ source.id }}
    {%- for condition in source.conditions %}
    {% if loop.first %}ON{% else %}AND{% endif %} {{ condition.expression.left.$refText }} {{ condition.expression.op }} {{ condition.expression.right.$refText }}
    {%- endfor %}
{%- endfor %}
{%- if aggregates | length and groupBy | length %}
GROUP BY
    {%- for expression in groupBy %}
    {{ expression }}{% if not loop.last %},{% endif %}
    {%- endfor %}
{%- endif %};
GO

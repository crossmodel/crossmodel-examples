{#-
    Generates a Fabric SQL database CREATE TABLE for a DWH entity in the dwh schema.
    Scope   : Logical Entity - run for the ExampleDwh data model.
    Output  : {{ entity.name }}.sql in CrossGenerate/target/dwh_entities
    The table is dropped and recreated, so the script can be re-run after a model change.
    The dwh tables are fully reloaded by the load procedures, so no data is lost.
-#}
{%- from "sql_types.njk" import sqlType -%}
{%- set keyIds = [] -%}
{%- for identifier in entity.identifiers -%}
    {%- if identifier.primary -%}
        {%- for attr in identifier.attributes -%}{%- set ignore = keyIds.push(attr.id) -%}{%- endfor -%}
    {%- endif -%}
{%- endfor -%}
DROP TABLE IF EXISTS dwh.{{ entity.id }};
GO

CREATE TABLE dwh.{{ entity.id }} (
{%- for attr in entity.attributes %}
    {{ attr.id }} {{ sqlType(attr, attr.id in keyIds) }}
    {%- if attr.mandatory or attr.id in keyIds %} NOT NULL{% endif -%}
    {%- if not loop.last or keyIds | length %},{% endif -%}
{%- endfor %}
{%- if keyIds | length %}
    CONSTRAINT pk_{{ entity.id }} PRIMARY KEY ({{ keyIds | join(", ") }})
{%- endif %}
);
GO

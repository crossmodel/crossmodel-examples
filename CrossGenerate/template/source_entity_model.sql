{#-
    Generates a Fabric SQL database CREATE TABLE for a source entity in the SourceVault schema.
    Scope   : Logical Entity - run once per source data model (JuiceERP, PreciseFinance), never for ExampleDwh.
    Output  : {{ entity.name }}.sql in CrossGenerate/target/source_entities
    The table is dropped and recreated, so the script can be re-run after a model change.
    SourceVault is fully reloaded by the pipeline, so no data is lost.
-#}
{%- from "sql_types.njk" import sqlType -%}
{%- set keyIds = [] -%}
{%- for identifier in entity.identifiers -%}
    {%- if identifier.primary -%}
        {%- for attr in identifier.attributes -%}{%- set ignore = keyIds.push(attr.id) -%}{%- endfor -%}
    {%- endif -%}
{%- endfor -%}
DROP TABLE IF EXISTS SourceVault.{{ entity.id }};
GO

CREATE TABLE SourceVault.{{ entity.id }} (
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

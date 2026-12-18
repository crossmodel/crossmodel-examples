{#-
    Generates a Fabric SQL database stored procedure that loads a DWH table from its mapping view
    (dwh.src_<target_entity_id>, produced by entity_mapping.sql).
    Scope   : Mapping - run for all mappings of the ExampleDwh data model.
    Output  : {{ mapping.id }}.sql in CrossGenerate/target/load_procedures
    The procedure does a full reload (truncate + insert) in one transaction, so it can be re-run.
    It is called by the dwh_load_<entity> activity of the generated pipeline.
-#}
CREATE OR ALTER PROCEDURE dwh.load_{{ mapping.target.entity.id }}
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRANSACTION;

    TRUNCATE TABLE dwh.{{ mapping.target.entity.id }};

    INSERT INTO dwh.{{ mapping.target.entity.id }} (
    {%- for attr in mapping.target.mappings %}
        {{ attr.attribute.value.id }}{%- if not loop.last %},{% endif %}
    {%- endfor %}
    )
    SELECT
    {%- for attr in mapping.target.mappings %}
        {{ attr.attribute.value.id }}{%- if not loop.last %},{% endif %}
    {%- endfor %}
    FROM dwh.src_{{ mapping.target.entity.id }};

    COMMIT TRANSACTION;
END
GO

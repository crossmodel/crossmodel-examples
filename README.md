<br/>
<div align="center">
   <img src="./docs/img/crossmodel-logo.svg" alt="CrossModel Logo" style="width: 400px;" />
   <h3>CrossModel Example repository</h3>
</div>

This repository contains ready-made [CrossModel](https://www.crossmodel.io/) workspaces and templates.
Each example lives on its own branch: a complete workspace you can open in CrossModel, or read to see how a feature is used.

## What is CrossModel?

CrossModel is a hosted data modeling platform: you design technology-agnostic logical data models and data flows in the browser, and generate deterministic code (staging tables, warehouse views, documentation, dbt, Snowflake, Fabric, …) from them with reusable templates. There is nothing to install — you work in the cloud at [app.crossmodel.cloud](https://app.crossmodel.cloud), and your model files live in Git, which is why this repository of examples works the way it does.

## Getting started

1. **Create a free account** at [app.crossmodel.cloud](https://app.crossmodel.cloud) — no installation, no credit card required. Follow the [Getting Started guide](https://help.crossmodel.io/getting-started/) to set up your first workspace.
2. **Open an example**: CrossModel has no command line — use the helper on the welcome page (**Help → Welcome** if you closed it). In **Tutorials & Examples**, choose *examples* in the first dropdown, work through the remaining dropdowns to the example you want, and press **Clone**. CrossModel clones the branch into your workspace for you. See [Cloning an example](https://help.crossmodel.io/examples/) in the Knowledge Base for the dropdown-to-branch mapping.

Every example branch contains a README that explains what the branch shows and how to use it. The [Knowledge Base](https://help.crossmodel.io/) covers the user interface, tutorials and each of these examples.

## The BrightGreen workspace

Most examples build on the same fictional company, **BrightGreen**: three source systems
(JuiceERP, OptimalERP, PreciseFinance) feeding a data warehouse layer, plus mappings between them.
The [`BrightGreen`](../../tree/BrightGreen) branch holds the base workspace; the tutorial
branches start from it and the example branches extend it.

## Index of branches

### Modeling and mapping examples

These are the finished workspaces from the tutorials, written up on their own terms: what the model contains, what it demonstrates, and what is worth looking at. Read them to understand a technique without working through the steps.

| Branch | What it shows | Result of |
|:-------|:--------------|:----------|
| `examples/data-modeling/fundamentals` | Entities, identifiers and relationships in a hand-built model | [Datamodeling Fundamentals](https://www.crossmodel.io/knowledgebase/tutorials/datamodeling-fundamentals/) |
| `examples/data-modeling/conceptual` | A conceptual tier, and how a logical entity records which concept it realizes | [Conceptual Modeling](https://www.crossmodel.io/knowledgebase/tutorials/conceptual-modeling/) |
| `examples/ai-assistants/use` | What the AI assistants produce from a SQL schema and its documentation | [Use the AI Assistants](https://www.crossmodel.io/knowledgebase/tutorials/use-the-ai-assistants/) |
| `examples/mapping/fundamentals` | Attribute-level lineage in its simplest form | [Mapping Fundamentals](https://www.crossmodel.io/knowledgebase/tutorials/mapping-fundamentals/) |
| `examples/mapping/with-expression` | How transformation logic is recorded without losing lineage | [Add Expressions to a Mapping](https://www.crossmodel.io/knowledgebase/tutorials/add-expressions-to-a-mapping/) |
| `examples/mapping/with-multiple-sources` | Joins, dependencies and conditions across systems | [Creating a Mapping with Multiple Sources](https://www.crossmodel.io/knowledgebase/tutorials/creating-a-mapping-with-multiple-sources/) |

The `tutorials/mapping/with-expression` and `tutorials/mapping/with-multiple-sources` branches hold the *starting state* of those two tutorials, if you want to do the steps yourself instead of reading the result.

### Code generation examples

These examples all use CrossGenerate to turn the BrightGreen models into working output. They differ in what they produce.

| Branch | What it generates | Generated from |
|:-------|:------------------|:---------------|
| `examples/code-generation/staging/nunjucks` | `CREATE TABLE` DDL for a staging layer — the smallest example, one template, readable output ([write-up](https://www.crossmodel.io/knowledgebase/examples/generating-staging-tables/)) | Entities |
| `examples/code-generation/staging/handlebars` | The same, with Handlebars | Entities |
| `examples/code-generation/dwh/nunjucks` | `CREATE OR REPLACE VIEW` statements that implement your mappings | Mappings |
| `examples/code-generation/dwh/handlebars` | The same, with Handlebars | Mappings |
| `examples/code-generation/documentation/nunjucks` | Markdown documentation of a whole data model | Data models |
| `examples/code-generation/documentation/handlebars` | The same, with Handlebars | Data models |
| `examples/code-generation/dbt/nunjucks` | A complete [dbt](https://www.getdbt.com/) project you can run on [DuckDB](https://duckdb.org/) | Entities and mappings |
| `examples/code-generation/snowflake` | [Snowflake](https://www.snowflake.com/) tables, transformations and load procedures | Entities and mappings |
| `examples/code-generation/llm-wiki/nunjucks` | An [LLM Wiki](https://en.wikipedia.org/wiki/LLM): markdown pages an AI agent reads to learn what the data means | Data models |

Several examples exist in both a Handlebars and a Nunjucks variant; the generated output is the same, only the template language differs. Nunjucks has the richer feature set and is used by the larger examples; Handlebars is simpler. See [Code Generation](https://help.crossmodel.io/tutorials/code-generation/) for the difference.

## More information

- [Examples overview](https://www.crossmodel.io/knowledgebase/examples/) in the knowledge base
- [Code Generation tutorial](https://help.crossmodel.io/tutorials/code-generation/) for how CrossGenerate templates work
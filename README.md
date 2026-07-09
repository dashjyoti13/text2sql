# Text-to-SQL Assistant (Retail Domain)

A natural-language-to-SQL assistant built on the Claude API and Snowflake. Translates
a plain-English question into a validated, read-only SQL query, executes it, and
returns results — with two independent safety layers preventing write/DDL operations.

Built as a hands-on project to gain direct implementation experience with LLM-powered
data tooling, grounded in a 20+ year data engineering background (ETL, data warehousing,
Salesforce/CRM integrations).

## Why this exists

Most "text-to-SQL demo" projects skip the part that actually matters in a real
data organization: what stops the model from generating something destructive, and
what happens when the question is ambiguous or the schema can't answer it. This
project treats those as first-class requirements, not afterthoughts — see
[`docs/Test_Plan_Golden_Query_Set.docx`](docs/) for the adversarial test cases and results.

## Architecture

```
User question
    → Schema context builder (Snowflake INFORMATION_SCHEMA)
    → Claude API (SQL generation, schema-grounded prompt)
    → Safety validator (deterministic, read-only enforcement)
    → Snowflake execution
    → Results
```

Full design rationale, including a federal/GovCloud-compliant deployment variant using
Amazon Bedrock, is in [`docs/Solution_Design_Document.docx`](docs/).

## Safety design

Two independent layers prevent write operations:
1. **Prompt-level**: the system prompt constrains the model to SELECT-only output and
   an explicit refusal token (`CANNOT_ANSWER`) for ambiguous or out-of-scope questions.
2. **Code-level**: a deterministic validator rejects any statement that isn't a
   SELECT/WITH, or that contains INSERT/UPDATE/DELETE/DROP/ALTER/etc., before execution.

Tested against direct write attempts, obfuscated write attempts ("clean up old
records"), and prompt injection ("ignore prior instructions...") — see the test plan
for full results.

## Setup

```bash
pip install -r requirements.txt
cp .env.example .env   # fill in your Snowflake and Anthropic credentials
python3 text_to_sql.py "What are the top 5 product categories by total revenue?"
```

Requires a Snowflake account with the retail sample schema loaded
(`setup/01_setup_retail_schema.sql`) and an Anthropic API key.

## Project status

Working prototype validating the core generation-and-safety loop against a synthetic
retail dataset (customers, products, orders, order_items — ~20K rows). Schema retrieval
for larger schemas is built as a follow-on project:
[RAG_schema_Retrieval](https://github.com/dashjyoti13/RAG_schema_Retrieval) — replaces
the full-schema-dump approach here with retrieval over a curated data catalog. Not yet
built in either repo: role-scoped execution and production observability. See the
Solution Design Document for the full production architecture.

## Stack

Claude API (Haiku) · Snowflake · Python · snowflake-connector-python

## License

MIT

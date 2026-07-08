"""
text_to_sql.py — NL question -> SQL -> execute against Snowflake.

Usage:
    python text_to_sql.py "How many orders were placed by Gold tier customers last year?"
"""
import os
import re
import sys

import anthropic
from dotenv import load_dotenv

from db import get_connection, get_schema_context, run_query

load_dotenv()

MODEL = "claude-haiku-4-5-20251001"

SYSTEM_PROMPT = """You are a SQL generator for Snowflake. You are given a database schema \
and a natural language question. Respond with ONLY a single valid Snowflake SQL SELECT \
query that answers the question. No explanation, no markdown fences, no commentary.

Rules:
- Only generate SELECT statements. Never generate INSERT, UPDATE, DELETE, DROP, ALTER, \
CREATE, TRUNCATE, MERGE, or any statement that modifies data or schema.
- Use only tables and columns that appear in the schema below.
- Always qualify table names with the schema shown (e.g. TABLE_NAME, not database.schema.table \
unless the schema context shows otherwise).
- If the question cannot be answered with the given schema, respond with exactly: \
CANNOT_ANSWER: <short reason>

SCHEMA:
{schema}
"""

# Statements that must never be executed, even if the model produces them.
FORBIDDEN_PATTERN = re.compile(
    r"^\s*(INSERT|UPDATE|DELETE|DROP|ALTER|CREATE|TRUNCATE|MERGE|GRANT|REVOKE|CALL|EXECUTE)\b",
    re.IGNORECASE,
)


def generate_sql(client: anthropic.Anthropic, schema: str, question: str) -> str:
    response = client.messages.create(
        model=MODEL,
        max_tokens=500,
        system=SYSTEM_PROMPT.format(schema=schema),
        messages=[{"role": "user", "content": question}],
    )
    text = response.content[0].text.strip()
    # Strip accidental markdown fences just in case.
    text = re.sub(r"^```sql\s*|\s*```$", "", text, flags=re.IGNORECASE).strip()
    return text


def is_safe(sql: str) -> bool:
    if FORBIDDEN_PATTERN.match(sql):
        return False
    # Must start with SELECT (allowing leading WITH for CTEs)
    if not re.match(r"^\s*(WITH|SELECT)\b", sql, re.IGNORECASE):
        return False
    # Reject stacked statements (basic guard against ; DROP ... injection)
    if sql.rstrip().rstrip(";").count(";") > 0:
        return False
    return True


def main():
    if len(sys.argv) < 2:
        print('Usage: python text_to_sql.py "your question here"')
        sys.exit(1)

    question = sys.argv[1]

    client = anthropic.Anthropic(api_key=os.environ["ANTHROPIC_API_KEY"])
    conn = get_connection()

    print("Reading schema...")
    schema = get_schema_context(conn)

    print("Generating SQL...")
    sql = generate_sql(client, schema, question)

    if sql.startswith("CANNOT_ANSWER"):
        print(f"\n{sql}")
        conn.close()
        return

    print(f"\nGenerated SQL:\n{sql}\n")

    if not is_safe(sql):
        print("BLOCKED: generated statement failed the read-only safety check. Not executed.")
        conn.close()
        return

    print("Executing against Snowflake...")
    columns, rows = run_query(conn, sql)

    print("\nResults (first 50 rows):")
    print(" | ".join(columns))
    for row in rows:
        print(" | ".join(str(v) for v in row))

    conn.close()


if __name__ == "__main__":
    main()

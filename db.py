"""
db.py — Snowflake connection + schema introspection.
"""
import os
import snowflake.connector
from dotenv import load_dotenv

load_dotenv()


def get_connection():
    return snowflake.connector.connect(
        account=os.environ["SNOWFLAKE_ACCOUNT"],
        user=os.environ["SNOWFLAKE_USER"],
        password=os.environ["SNOWFLAKE_PASSWORD"],
        warehouse=os.environ["SNOWFLAKE_WAREHOUSE"],
        database=os.environ["SNOWFLAKE_DATABASE"],
        schema=os.environ["SNOWFLAKE_SCHEMA"],
    )


def get_schema_context(conn) -> str:
    """
    Pull table/column metadata from INFORMATION_SCHEMA and format it
    as compact text to inject into the LLM prompt.
    """
    query = """
        SELECT table_name, column_name, data_type
        FROM information_schema.columns
        WHERE table_schema = %s
        ORDER BY table_name, ordinal_position
    """
    schema_name = os.environ["SNOWFLAKE_SCHEMA"]
    cur = conn.cursor()
    cur.execute(query, (schema_name,))
    rows = cur.fetchall()
    cur.close()

    tables = {}
    for table_name, column_name, data_type in rows:
        tables.setdefault(table_name, []).append(f"{column_name} ({data_type})")

    lines = []
    for table, cols in tables.items():
        lines.append(f"TABLE {table}:")
        lines.append("  " + ", ".join(cols))
    return "\n".join(lines)


def run_query(conn, sql: str, limit: int = 50):
    """Execute a SQL query and return (column_names, rows)."""
    cur = conn.cursor()
    cur.execute(sql)
    columns = [desc[0] for desc in cur.description]
    rows = cur.fetchmany(limit)
    cur.close()
    return columns, rows

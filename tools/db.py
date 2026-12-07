#!/usr/bin/env python3
"""Run a SQL file against the Supabase dev project.

Usage:
    set SUPABASE_DB_PASSWORD=...   (Windows) / export ... (bash)
    python tools/db.py supabase/migrations/XXXX_name.sql

Connection uses the transaction pooler. The password is never stored.
"""
import os
import sys

import psycopg2

HOST = "aws-0-eu-west-1.pooler.supabase.com"
PORT = 6543
USER = "postgres.clmrgubicedylcdreqpc"
DB = "postgres"


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 1
    password = os.environ.get("SUPABASE_DB_PASSWORD")
    if not password:
        pw_file = os.path.expanduser("~/.omran_db_password")
        if os.path.exists(pw_file):
            password = open(pw_file, encoding="utf-8").read().strip()
    if not password:
        print("Set SUPABASE_DB_PASSWORD or create ~/.omran_db_password.")
        return 1
    sql = open(sys.argv[1], encoding="utf-8").read()
    conn = psycopg2.connect(
        host=HOST, port=PORT, user=USER, password=password,
        dbname=DB, sslmode="require", connect_timeout=15,
    )
    conn.autocommit = True
    try:
        with conn.cursor() as cur:
            cur.execute(sql)
        print(f"applied {sys.argv[1]}")
    finally:
        conn.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())

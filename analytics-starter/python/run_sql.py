"""Run every .sql file in a folder and save each result as a CSV.

Usage: python run_sql.py <database> <sql_folder> <output_folder>
Add a new report = drop a new .sql file in the sql/ folder. That's it.
"""
import csv
import sqlite3
import sys
from pathlib import Path

db_path, sql_dir, out_dir = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])

if not Path(db_path).exists():
    sys.exit(f"[ERROR] Database not found: {db_path}  (run ./toolkit.sh setup)")

conn = sqlite3.connect(db_path)
failed = 0

for sql_file in sorted(sql_dir.glob("*.sql")):
    query = sql_file.read_text()
    try:
        cursor = conn.execute(query)
        headers = [col[0] for col in cursor.description]  # column names
        rows = cursor.fetchall()
    except sqlite3.Error as err:
        # Don't crash everything for one bad query - report it and keep going
        print(f"[ERROR] {sql_file.name}: {err}")
        failed += 1
        continue

    out_file = out_dir / f"{sql_file.stem}.csv"
    with open(out_file, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(headers)
        writer.writerows(rows)
    print(f"[OK] {sql_file.name} -> {out_file.name} ({len(rows)} rows)")

conn.close()
if failed:
    sys.exit(f"[ERROR] {failed} query file(s) failed - see messages above")

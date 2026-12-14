"""Build a practice SQLite database with 30 days of fake sales data."""
import random
import sqlite3
import sys
from datetime import date, timedelta

db_path = sys.argv[1] if len(sys.argv) > 1 else "sample_sales.db"

products = {"Phone Case": 19.99, "Charger": 24.99, "Earbuds": 49.99,
            "Screen Protector": 9.99, "Smartwatch": 199.99, "Tablet": 329.99}
regions = ["MA", "NH", "CT", "RI"]

random.seed(42)  # same "random" data every time, so results are repeatable
conn = sqlite3.connect(db_path)
conn.execute("DROP TABLE IF EXISTS sales")
conn.execute("""
    CREATE TABLE sales (
        order_id   INTEGER PRIMARY KEY,
        order_date TEXT,
        region     TEXT,
        product    TEXT,
        quantity   INTEGER,
        price      REAL
    )
""")

start = date.today() - timedelta(days=30)
rows = []
for i in range(500):
    product = random.choice(list(products))
    rows.append((
        (start + timedelta(days=random.randint(0, 29))).isoformat(),
        random.choice(regions),
        product,
        random.randint(1, 4),
        products[product],
    ))

conn.executemany(
    "INSERT INTO sales (order_date, region, product, quantity, price) VALUES (?,?,?,?,?)",
    rows,
)
conn.commit()
conn.close()
print(f"Created {db_path} with {len(rows)} sales rows.")

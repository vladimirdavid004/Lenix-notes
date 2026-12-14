"""Read the CSVs made by the SQL step and write a plain-text business summary."""
import sys
from datetime import datetime
from pathlib import Path

import pandas as pd

out_dir = Path(sys.argv[1])

# --- Load the query results ---
try:
    regions = pd.read_csv(out_dir / "01_sales_by_region.csv")
    products = pd.read_csv(out_dir / "02_top_products.csv")
    daily = pd.read_csv(out_dir / "03_daily_revenue.csv")
except FileNotFoundError as err:
    sys.exit(f"[ERROR] Missing CSV: {err.filename}  (run ./toolkit.sh sql first)")

# --- Calculate the numbers a manager cares about ---
total_revenue = regions["revenue"].sum()
total_orders = regions["orders"].sum()
avg_order_value = total_revenue / total_orders

regions["share_pct"] = (regions["revenue"] / total_revenue * 100).round(1)

# Compare the last 7 days to the 7 days before that
last_7 = daily["revenue"].tail(7).sum()
prev_7 = daily["revenue"].iloc[-14:-7].sum()
week_change = (last_7 - prev_7) / prev_7 * 100 if prev_7 else 0

best_day = daily.loc[daily["revenue"].idxmax()]

# --- Write the report ---
lines = [
    f"SALES REPORT - {datetime.now():%A, %B %d %Y}",
    "=" * 45,
    f"Total revenue:       ${total_revenue:,.2f}",
    f"Total orders:        {total_orders:,}",
    f"Avg order value:     ${avg_order_value:,.2f}",
    f"Last 7 days vs prior 7: {week_change:+.1f}%",
    f"Best day:            {best_day['order_date']} (${best_day['revenue']:,.2f})",
    "",
    "REVENUE BY REGION",
    regions.to_string(index=False),
    "",
    "TOP 5 PRODUCTS",
    products.to_string(index=False),
]
report = "\n".join(lines)

(out_dir / "report.txt").write_text(report)
print(report)
print("\n[OK] Saved output/report.txt")

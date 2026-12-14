# Analytics Starter Toolkit (Linux)

A beginner kit that automates the daily analyst loop:

```
SQL queries  ->  CSV files  ->  Python analysis  ->  report.txt  ->  email
                                                      (all on a schedule)
```

## Folder layout

```
analytics-starter/
├── toolkit.sh            <- the main script (menu + commands)
├── config.env.example    <- copy to config.env, add your email settings
├── sql/                  <- your SQL queries (each .sql = one CSV)
├── python/
│   ├── make_sample_db.py <- builds a practice database
│   ├── run_sql.py        <- SQL automation
│   ├── analyze.py        <- Python automation (pandas)
│   └── send_email.py     <- email automation
├── output/               <- CSVs + report.txt land here
└── logs/                 <- one log file per day
```

## Quick start

```bash
cd analytics-starter
chmod +x toolkit.sh       # let Linux run the script
./toolkit.sh setup        # one time: Python env, pandas, sample database
./toolkit.sh all          # SQL -> analysis -> email (DRY_RUN on by default)
```

When the dry run looks right, open `config.env`, fill in your Gmail
App Password, set `DRY_RUN=0`, and run `./toolkit.sh email`.

Then automate it: `./toolkit.sh schedule` (weekdays at 8am).

## Commands

| Command | What it does |
|---|---|
| `./toolkit.sh` | Shows a numbered menu |
| `setup` | Creates `.venv`, installs pandas, makes `config.env` and sample DB |
| `sql` | Runs every `sql/*.sql` file, saves `output/<name>.csv` |
| `analyze` | Reads the CSVs, writes `output/report.txt` |
| `email` | Emails report.txt with CSVs attached |
| `all` | sql + analyze + email; stops at the first failure |
| `schedule` | Adds a cron job for weekdays 8am |
| `doctor` | 10-point troubleshooting check |

## Making it yours

- **New report:** drop a file like `sql/04_my_query.sql` into `sql/`. It runs automatically next time.
- **Your own data:** point `DB_PATH` in `config.env` at your own SQLite file.
- **Different schedule:** the `schedule` section uses cron's format
  `minute hour day month weekday`. Examples: `30 7 * * *` = every day 7:30am,
  `0 9 * * 1` = Mondays 9am.

---

## Basic troubleshooting process

Always go in this order. Most problems are solved by step 1 or 2.

**1. Run the doctor.** `./toolkit.sh doctor` checks Python, packages, settings,
database, SQL files, permissions, internet and recent errors, and tells you the fix.

**2. Read the log.** `cat logs/toolkit_$(date +%F).log` or just the errors:
`grep ERROR logs/*.log`. The line before the error usually tells you why.

**3. Run one step at a time.** Instead of `all`, run `sql`, then `analyze`,
then `email`. Whichever one breaks is where the problem lives.

**4. Test the piece by itself.** e.g. paste the failing query into a SQLite tool,
or run `.venv/bin/python python/analyze.py output` directly.

**5. Search the exact error message** (in quotes) online.

### Common errors

| You see | Meaning | Fix |
|---|---|---|
| `Permission denied` | script isn't executable | `chmod +x toolkit.sh` |
| `command not found` | tool not installed or typo | `sudo apt install <tool>` / check spelling |
| `No such file or directory` | wrong path, or you're in the wrong folder | `pwd` and `ls` to see where you are |
| `ModuleNotFoundError: pandas` | package missing | `./toolkit.sh setup` |
| `no such table` / `no such column` | SQL name typo or wrong DB | check `DB_PATH`, check spelling |
| `syntax error near ...` (SQL) | missing comma, quote or keyword | look right before the word it names |
| `Login failed` (email) | normal password used | use a Gmail App Password |
| `can't reach the email server` | network or wrong host/port | check Wi-Fi, `SMTP_HOST`, `SMTP_PORT=587` |
| cron job never runs | cron has a tiny environment | check `logs/cron.log`, use full paths |

### Handy Linux commands for analysts

```bash
pwd                      # where am I?
ls -lh output/           # list files with sizes
head -n 5 output/01_sales_by_region.csv   # first 5 lines of a CSV
wc -l output/*.csv       # count rows in each CSV
grep -i "error" logs/*.log                 # search logs
tail -f logs/cron.log    # watch a log live (Ctrl+C to stop)
crontab -l               # see scheduled jobs
df -h                    # disk space
```

## Safety notes

- `config.env` holds a password: it's set to owner-only (`chmod 600`). Never commit it
  to GitHub; add `config.env` to `.gitignore`.
- Keep `DRY_RUN=1` while you're changing things so you don't spam anyone.

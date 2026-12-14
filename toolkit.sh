#!/usr/bin/env bash
# =============================================================================
#  Analytics Starter Toolkit  (beginner-friendly)
#  One script that automates:  SQL queries -> Python analysis -> email report
#  plus scheduling (cron) and a "doctor" that troubleshoots your setup.
#
#  How to use:
#     ./toolkit.sh            -> shows a menu
#     ./toolkit.sh setup      -> first-time setup (run this once)
#     ./toolkit.sh sql        -> run every .sql file in sql/ and save CSVs
#     ./toolkit.sh analyze    -> run Python analysis on those CSVs
#     ./toolkit.sh email      -> email the report (uses config.env)
#     ./toolkit.sh all        -> sql + analyze + email, in that order
#     ./toolkit.sh schedule   -> run "all" automatically every weekday at 8am
#     ./toolkit.sh doctor     -> check what's broken and how to fix it
# =============================================================================

# --- Safety settings --------------------------------------------------------
# -e : stop the script if any command fails
# -u : stop if we use a variable that was never set (catches typos)
# -o pipefail : if any part of a "a | b" pipe fails, count it as a failure
set -Eeuo pipefail   # -E: lets the error trap below work inside functions too

# --- Where things live ------------------------------------------------------
# PROJECT_DIR = the folder this script sits in, no matter where you run it from
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SQL_DIR="$PROJECT_DIR/sql"
PY_DIR="$PROJECT_DIR/python"
OUTPUT_DIR="$PROJECT_DIR/output"
LOG_DIR="$PROJECT_DIR/logs"
VENV_DIR="$PROJECT_DIR/.venv"
CONFIG_FILE="$PROJECT_DIR/config.env"
LOG_FILE="$LOG_DIR/toolkit_$(date +%Y-%m-%d).log"

mkdir -p "$OUTPUT_DIR" "$LOG_DIR"
cd "$PROJECT_DIR"   # so relative paths in config.env always work, even from cron

# --- Helper: print a message AND save it to today's log file ----------------
log() {
    local level="$1"; shift
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] [$level] $*"
    echo "$msg" | tee -a "$LOG_FILE"
}

# --- Helper: pick the right Python (the project's own one if it exists) -----
python_cmd() {
    if [[ -x "$VENV_DIR/bin/python" ]]; then
        echo "$VENV_DIR/bin/python"
    else
        echo "python3"
    fi
}

# --- Helper: load settings from config.env (database path, email, etc.) ----
load_config() {
    if [[ ! -f "$CONFIG_FILE" ]]; then
        log ERROR "config.env not found. Run: cp config.env.example config.env  (then edit it)"
        exit 1
    fi
    # "set -a" exports every variable in the file so Python can read them too
    set -a
    # shellcheck disable=SC1090
    source "$CONFIG_FILE"
    set +a
}

# =============================================================================
#  1) SETUP  - run once
# =============================================================================
cmd_setup() {
    log INFO "Starting first-time setup..."

    # Step 1: make a private Python environment so packages don't clash
    if [[ ! -d "$VENV_DIR" ]]; then
        log INFO "Creating Python virtual environment in .venv/"
        python3 -m venv "$VENV_DIR"
    fi

    # Step 2: install the Python packages this project needs
    log INFO "Installing Python packages (pandas)..."
    "$VENV_DIR/bin/pip" install --quiet --upgrade pip
    "$VENV_DIR/bin/pip" install --quiet pandas

    # Step 3: create your settings file from the example, if missing
    if [[ ! -f "$CONFIG_FILE" ]]; then
        cp "$PROJECT_DIR/config.env.example" "$CONFIG_FILE"
        chmod 600 "$CONFIG_FILE"   # only YOU can read it (it holds a password)
        log INFO "Created config.env - open it and fill in your email settings."
    fi

    # Step 4: build a practice database with fake sales data
    load_config
    "$(python_cmd)" "$PY_DIR/make_sample_db.py" "$DB_PATH"

    log INFO "Setup done. Try: ./toolkit.sh all"
}

# =============================================================================
#  2) SQL AUTOMATION - run every .sql file, save each result as a CSV
# =============================================================================
cmd_sql() {
    load_config
    log INFO "Running SQL files from $SQL_DIR against $DB_PATH"
    "$(python_cmd)" "$PY_DIR/run_sql.py" "$DB_PATH" "$SQL_DIR" "$OUTPUT_DIR" 2>&1 | tee -a "$LOG_FILE"
}

# =============================================================================
#  3) PYTHON AUTOMATION - analyze the CSVs and write a text report
# =============================================================================
cmd_analyze() {
    load_config
    log INFO "Running Python analysis..."
    "$(python_cmd)" "$PY_DIR/analyze.py" "$OUTPUT_DIR" 2>&1 | tee -a "$LOG_FILE"
}

# =============================================================================
#  4) EMAIL AUTOMATION - send the report with the CSVs attached
# =============================================================================
cmd_email() {
    load_config
    log INFO "Sending email report to $EMAIL_TO ..."
    "$(python_cmd)" "$PY_DIR/send_email.py" "$OUTPUT_DIR" 2>&1 | tee -a "$LOG_FILE"
}

# =============================================================================
#  5) RUN EVERYTHING in order. If one step fails, the rest don't run.
# =============================================================================
cmd_all() {
    log INFO "===== Full pipeline started ====="
    cmd_sql
    cmd_analyze
    cmd_email
    log INFO "===== Full pipeline finished OK ====="
}

# =============================================================================
#  6) SCHEDULE with cron - weekdays at 8:00am
# =============================================================================
cmd_schedule() {
    local job="0 8 * * 1-5 cd \"$PROJECT_DIR\" && ./toolkit.sh all >> \"$LOG_DIR/cron.log\" 2>&1"
    # Read the current cron list, drop any old copy of our job, add the new one
    ( crontab -l 2>/dev/null | grep -v "toolkit.sh all" || true; echo "$job" ) | crontab -
    log INFO "Scheduled. Check it with: crontab -l"
    log INFO "To remove it later: crontab -e  (then delete the toolkit.sh line)"
}

# =============================================================================
#  7) DOCTOR - basic troubleshooting checklist
# =============================================================================
cmd_doctor() {
    local problems=0
    ok()   { echo "  [OK]   $*"; }
    bad()  { echo "  [FIX]  $*"; problems=$((problems+1)); }

    echo "Checking your setup..."
    echo

    echo "1. Python"
    if command -v python3 >/dev/null; then ok "python3 found: $(python3 --version)"
    else bad "python3 missing -> sudo apt install python3 python3-venv"; fi

    echo "2. Virtual environment"
    if [[ -x "$VENV_DIR/bin/python" ]]; then ok ".venv exists"
    else bad ".venv missing -> ./toolkit.sh setup"; fi

    echo "3. pandas package"
    if "$(python_cmd)" -c "import pandas" 2>/dev/null; then ok "pandas installed"
    else bad "pandas missing -> ./toolkit.sh setup  (or: .venv/bin/pip install pandas)"; fi

    echo "4. Settings file"
    if [[ -f "$CONFIG_FILE" ]]; then
        ok "config.env exists"
        set -a; source "$CONFIG_FILE"; set +a
        if [[ "${SMTP_PASSWORD:-}" == "your-app-password-here" || -z "${SMTP_PASSWORD:-}" ]]; then
            bad "SMTP_PASSWORD not set in config.env (use a Gmail App Password, not your normal password)"
        else ok "SMTP_PASSWORD is filled in"; fi
    else bad "config.env missing -> cp config.env.example config.env"; fi

    echo "5. Database"
    if [[ -n "${DB_PATH:-}" && -f "$DB_PATH" ]]; then ok "database found: $DB_PATH"
    else bad "database not found -> check DB_PATH in config.env, or run ./toolkit.sh setup"; fi

    echo "6. SQL files"
    local n; n=$(find "$SQL_DIR" -name '*.sql' | wc -l)
    if (( n > 0 )); then ok "$n .sql file(s) in sql/"
    else bad "no .sql files in sql/ -> add one, e.g. sql/03_my_query.sql"; fi

    echo "7. Script permissions"
    if [[ -x "$PROJECT_DIR/toolkit.sh" ]]; then ok "toolkit.sh is executable"
    else bad "not executable -> chmod +x toolkit.sh"; fi

    echo "8. Internet / email server"
    if [[ -n "${SMTP_HOST:-}" ]] && timeout 5 bash -c "</dev/tcp/$SMTP_HOST/${SMTP_PORT:-587}" 2>/dev/null; then
        ok "can reach $SMTP_HOST:${SMTP_PORT:-587}"
    else bad "can't reach the email server -> check Wi-Fi, SMTP_HOST, SMTP_PORT"; fi

    echo "9. Disk space"
    local free; free=$(df -h "$PROJECT_DIR" | awk 'NR==2 {print $4}')
    ok "free space here: $free"

    echo "10. Last errors in today's log"
    if [[ -f "$LOG_FILE" ]] && grep -q "ERROR" "$LOG_FILE"; then
        bad "errors found - most recent:"; grep "ERROR" "$LOG_FILE" | tail -n 3 | sed 's/^/         /'
    else ok "no errors logged today"; fi

    echo
    if (( problems == 0 )); then echo "All good!"; else echo "$problems thing(s) to fix above."; fi
}

# =============================================================================
#  MENU - shown when you run ./toolkit.sh with nothing after it
# =============================================================================
show_menu() {
    echo "=============================="
    echo "   Analytics Starter Toolkit"
    echo "=============================="
    echo " 1) Setup (first time only)"
    echo " 2) Run SQL queries"
    echo " 3) Run Python analysis"
    echo " 4) Send email report"
    echo " 5) Run everything (2+3+4)"
    echo " 6) Schedule daily run (cron)"
    echo " 7) Troubleshoot (doctor)"
    echo " q) Quit"
    read -rp "Pick one: " choice
    case "$choice" in
        1) cmd_setup ;;   2) cmd_sql ;;      3) cmd_analyze ;;
        4) cmd_email ;;   5) cmd_all ;;      6) cmd_schedule ;;
        7) cmd_doctor ;;  q|Q) exit 0 ;;
        *) echo "Not an option." ;;
    esac
}

# --- If anything fails, say WHERE it failed so you know what to look at ----
trap 'log ERROR "Failed on line $LINENO. Run ./toolkit.sh doctor or check $LOG_FILE"' ERR

# --- Read the word after ./toolkit.sh and run the matching section ----------
case "${1:-menu}" in
    setup)    cmd_setup ;;
    sql)      cmd_sql ;;
    analyze)  cmd_analyze ;;
    email)    cmd_email ;;
    all)      cmd_all ;;
    schedule) cmd_schedule ;;
    doctor)   cmd_doctor ;;
    menu)     show_menu ;;
    *) echo "Unknown command: $1"; echo "Use: setup | sql | analyze | email | all | schedule | doctor"; exit 1 ;;
esac

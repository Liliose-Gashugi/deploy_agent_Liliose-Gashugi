#!/usr/bin/env bash

set -u

# 1. PROJECT NAME
read -rp "Enter a name/tag for this project: " INPUT
PROJECT="attendance_tracker_${INPUT}"
ARCHIVE="${PROJECT}_archive.tar.gz"

# 2. SIGNAL TRAP (armed before anything is created)
cleanup_on_interrupt() {
    echo ""
    echo "[!] Interrupt caught (Ctrl+C). Rolling back..."
    if [ -d "$PROJECT" ]; then
        tar -czf "$ARCHIVE" "$PROJECT"
        echo "[+] Saved current state to: $ARCHIVE"
        rm -rf "$PROJECT"
        echo "[+] Deleted incomplete directory: $PROJECT"
    else
        echo "[i] Nothing was created yet — nothing to clean up."
    fi
    exit 1
}
trap cleanup_on_interrupt SIGINT

# 3. DIRECTORY ARCHITECTURE
echo "[*] Building directory structure for '$PROJECT'..."
mkdir -p "$PROJECT/Helpers" "$PROJECT/reports"

# 4. GENERATE THE FILES
cat > "$PROJECT/attendance_checker.py" <<'PYEOF'
import csv
import json
import os
from datetime import datetime

def run_attendance_check():
    # 1. Load Config
    with open('Helpers/config.json', 'r') as f:
        config = json.load(f)

    # 2. Archive old reports.log if it exists
    if os.path.exists('reports/reports.log'):
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        os.rename('reports/reports.log', f'reports/reports_{timestamp}.log.archive')

    # 3. Process Data
    with open('Helpers/assets.csv', mode='r') as f, open('reports/reports.log', 'w') as log:
        reader = csv.DictReader(f)
        total_sessions = config['total_sessions']

        log.write(f"--- Attendance Report Run: {datetime.now()} ---\n")

        for row in reader:
            name = row['Names']
            email = row['Email']
            attended = int(row['Attendance Count'])

            attendance_pct = (attended / total_sessions) * 100

            message = ""
            if attendance_pct < config['thresholds']['failure']:
                message = f"URGENT: {name}, your attendance is {attendance_pct:.1f}%. You will fail this class."
            elif attendance_pct < config['thresholds']['warning']:
                message = f"WARNING: {name}, your attendance is {attendance_pct:.1f}%. Please be careful."

            if message:
                if config['run_mode'] == "live":
                    log.write(f"[{datetime.now()}] ALERT SENT TO {email}: {message}\n")
                    print(f"Logged alert for {name}")
                else:
                    print(f"[DRY RUN] Email to {email}: {message}")

if __name__ == "__main__":
    run_attendance_check()
PYEOF

cat > "$PROJECT/Helpers/assets.csv" <<'CSVEOF'
Email,Names,Attendance Count,Absence Count
alice@example.com,Alice Johnson,14,1
bob@example.com,Bob Smith,7,8
charlie@example.com,Charlie Davis,4,11
diana@example.com,Diana Prince,15,0
CSVEOF

cat > "$PROJECT/Helpers/config.json" <<'JSONEOF'
{
    "thresholds": {
        "warning": 75,
        "failure": 50
    },
    "run_mode": "live",
    "total_sessions": 15
}
JSONEOF

: > "$PROJECT/reports/reports.log"
echo "[+] Files generated."

# 5. DYNAMIC CONFIGURATION (read + sed)
read -rp "Do you want to update the attendance thresholds? (y/n): " ANSWER
if [[ "$ANSWER" =~ ^[Yy] ]]; then
    read -rp "  Warning threshold [default 75]: " WARN
    read -rp "  Failure threshold [default 50]: " FAIL
    WARN=${WARN:-75}
    FAIL=${FAIL:-50}
    sed -i "s/\"warning\": [0-9]*/\"warning\": ${WARN}/" "$PROJECT/Helpers/config.json"
    sed -i "s/\"failure\": [0-9]*/\"failure\": ${FAIL}/" "$PROJECT/Helpers/config.json"
    echo "[+] config.json updated -> warning=${WARN}, failure=${FAIL}"
else
    echo "[i] Keeping default thresholds (warning=75, failure=50)."
fi

# 6. ENVIRONMENT VALIDATION (health check)
echo "[*] Running health check..."
if python3 --version >/dev/null 2>&1; then
    echo "[+] python3 found: $(python3 --version)"
else
    echo "[!] WARNING: python3 is NOT installed. The tracker won't run without it."
fi

ALL_OK=true
for path in \
    "$PROJECT/attendance_checker.py" \
    "$PROJECT/Helpers/assets.csv" \
    "$PROJECT/Helpers/config.json" \
    "$PROJECT/reports/reports.log"
do
    if [ ! -e "$path" ]; then
        echo "[!] MISSING: $path"
        ALL_OK=false
    fi
done
$ALL_OK && echo "[+] Directory structure verified."

echo ""
echo "============================================================"
echo " Done. Project ready at: ./$PROJECT"
echo " Run it with:  cd $PROJECT && python3 attendance_checker.py"
echo "============================================================"

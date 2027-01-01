""" Runs the whole pipeline. From this folder: python run_pipe.py

For each batch, in date order:
    1. Check the CSV files are there, and load them into the source database
    2. Check the source data
    3. Load the dimensions, then the facts
    4. Check the warehouse

The pipeline stops at the first failure. The warehouse is loaded and checked as a copy, which
replaces the real one only if every check passes, so a failed run never changes it.

Batches older than the warehouse are skipped, so it is safe to run this again at any time.
Use --batch 1 or --batch 2 to run only one of them. Every run is logged in logs/.
"""

import argparse
import csv
import os
import shutil
import subprocess
import sys
import duckdb
from datetime import date, datetime
from pathlib import Path

WAREHOUSE = "asb_olap.duckdb"
WAREHOUSE_BUILD = "asb_olap_build.duckdb"
LOG_PATH = "logs"

# Batch number: (folder, extract date)
BATCHES = {
    1: ("data", "2016-05-31")
    ,2: ("data/batch_2", "2016-06-01")
}

def log(message: str):
    """Show a message, and add it to this run's log file."""
    line = f"{datetime.now():%Y-%m-%d %H:%M:%S}  {message}"
    print(line, flush=True)
    with open(log_file, "a", encoding="utf-8") as f:
        f.write(line + "\n")

def run_script(*args: str):
    """Run one script from src/, log what it prints, and stop the pipeline if it fails."""
    log(f"RUN  {' '.join(args)}")
    result = subprocess.run(
        [sys.executable, *args]
        ,stdout=subprocess.PIPE
        ,stderr=subprocess.STDOUT
        ,text=True
        ,encoding="utf-8"
        ,env={**os.environ, "TQDM_DISABLE": "1", "PYTHONIOENCODING": "utf-8"}
    )
    for line in result.stdout.splitlines():
        log(f"     {line}")
    if result.returncode != 0:
        raise RuntimeError(f"{args[0]} failed")

def last_extract_date() -> date | None:
    """Return the date of the last extract in the warehouse, or None if there is no warehouse."""
    if not Path(WAREHOUSE).exists():
        return None
    with duckdb.connect(WAREHOUSE, read_only=True) as conn:
        return conn.execute("SELECT MAX(extract_date) FROM load_history").fetchone()[0]

def prepare_files(batch: int):
    """Download the Kaggle files, or create the second batch, if they are not there yet."""
    if not any(Path(BATCHES[1][0]).glob("*.csv")):
        run_script("src/00_download_csv.py")
    if batch == 2 and not any(Path(BATCHES[2][0]).glob("*.csv")):
        run_script("src/00_make_batch_2.py")

def run_batch(batch: int):
    folder, extract_date = BATCHES[batch]
    last_date = last_extract_date()
    if last_date and date.fromisoformat(extract_date) < last_date:
        log(f"SKIP batch {batch}: dated {extract_date}, and the warehouse already has {last_date}")
        return

    log(f"START batch {batch}, dated {extract_date}")
    prepare_files(batch)
    run_script("src/01_ingest_csv.py", "--folder", folder, "--extract-date", extract_date)
    run_script("src/03_check_quality.py", "oltp")

    # Work on a copy of the warehouse
    Path(WAREHOUSE_BUILD).unlink(missing_ok=True)
    Path(f"{WAREHOUSE_BUILD}.wal").unlink(missing_ok=True)
    if Path(WAREHOUSE).exists():
        shutil.copy2(WAREHOUSE, WAREHOUSE_BUILD)
    run_script("src/02_ingest_olap.py", "--warehouse", WAREHOUSE_BUILD)
    run_script("src/03_check_quality.py", "olap", "--warehouse", WAREHOUSE_BUILD)
    Path(WAREHOUSE_BUILD).replace(WAREHOUSE)
    log(f"DONE batch {batch}")

if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--batch", type=int, choices=BATCHES, help="run only this batch")
    args = parser.parse_args()

    started = datetime.now()
    Path(LOG_PATH).mkdir(exist_ok=True)
    log_file = f"{LOG_PATH}/run_{started:%Y%m%d_%H%M%S}.log"

    status, error = "SUCCESS", ""
    try:
        for batch in [args.batch] if args.batch else BATCHES:
            run_batch(batch)
    except Exception as e:
        status, error = "FAILED", str(e)

    seconds = round((datetime.now() - started).total_seconds())
    log(f"{status} in {seconds} seconds. {error}".strip())

    # One line per run, as a history of results
    history = Path(f"{LOG_PATH}/runs.csv")
    is_new = not history.exists()
    with open(history, "a", encoding="utf-8", newline="") as f:
        writer = csv.writer(f)
        if is_new:
            writer.writerow(["started", "seconds", "status", "error", "log_file"])
        writer.writerow([f"{started:%Y-%m-%d %H:%M:%S}", seconds, status, error, log_file])

    sys.exit(0 if status == "SUCCESS" else 1)

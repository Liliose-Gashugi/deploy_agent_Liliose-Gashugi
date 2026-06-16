# Project Factory — Attendance Tracker Bootstrapper

`setup_project.sh` builds a complete Student Attendance Tracker workspace from scratch:
it creates the folders, writes every source file, lets you reconfigure the thresholds,
and cleans up after itself if you cancel mid-run.

## How to run
    chmod +x setup_project.sh
    ./setup_project.sh

You will be prompted for a project name (becomes `attendance_tracker_<input>`), and
whether to update the Warning (default 75) and Failure (default 50) thresholds, which
are written into config.json using `sed`.

Then run the tracker:
    cd attendance_tracker_<input>
    python3 attendance_checker.py

## How to trigger the archive feature
While the script is running (e.g. at the threshold prompt), press Ctrl+C. The script
catches SIGINT, bundles the directory into `attendance_tracker_<input>_archive.tar.gz`,
and deletes the incomplete directory.

## Requirements
Bash, python3 (to run the tracker), and standard tools: mkdir, sed, tar.

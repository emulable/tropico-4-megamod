#!/bin/bash
# Ten game tests in three windows (ten test scripts). Only when launching the game is allowed: the
# file NO-LAUNCHES keeps run-test.ps1 from starting the game.
#   bash tools/waiting-tests.sh
cd "$(dirname "$0")/.."
[ -f NO-LAUNCHES ] && { echo "NO-LAUNCHES is there: nothing started."; exit 1; }
export T4_QUIET=1 T4_MUTE=1 T4_QUIET_SIZE="${T4_QUIET_SIZE:-1920x1080}" BATCH_WIDTH=460
export BATCH_SHOW='TEST\|CRASH\|TIMEOUT\|FAILED\|attempt to\|rror:'
BATCH_TIMEOUT=1750 bash tools/savetest.sh one-window
BATCH_TIMEOUT=400 bash tools/savetest.sh citizens-diary people-save2:nopeople
python -I tools/lognoise.py

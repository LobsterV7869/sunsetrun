#!/bin/bash
set -e
cd /home/omar/Documents/Codex/2026-12-20/ma/work
cp -r ../outputs/SunsetRun/* full/
sed -i '/if check: print("Ready/a\	if check:test_drive()' full/game.gd
cat logic >> full/game.gd
timeout 45 godot --headless --path full -- test > logic.log 2>&1

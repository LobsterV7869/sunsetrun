#!/bin/bash
set -e
cd /home/omar/Documents/Codex/2026-12-20/ma/work
cp -r ../outputs/SunsetRun/* full/
mkdir -p full/.godot
echo 'list=[]' > full/.godot/global_script_class_cache.cfg
sed -i '/if check: print("Ready/a\	if check:test_drive()' full/game.gd
cat harness >> full/game.gd
python3 pack.py full test.pck
timeout 75 ./test.x86_64 --audio-driver Dummy "$@" -- test > qa.log 2>&1

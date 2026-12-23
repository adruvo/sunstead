#!/bin/sh
# Smoke run of an exported Linux build (docs/testing.md, "Smoke run of the builds"):
# starts it with -- --smoke, which opens the first island and quits. Passes when the exit
# code is 0, the log says SMOKE OK, the user folder is the player's (not the dev one)
# and no script error was printed.
#   sh ci/linux_smoke.sh <executable> headless|rendered
set -u
exe="$1"
mode="$2"
log="smoke_$(basename "$exe")_$mode.log"
chmod +x "$exe"
if [ "$mode" = "headless" ]; then
  "$exe" --headless -- --smoke > "$log" 2>&1
  code=$?
else
  xvfb-run -a -s "-screen 0 1280x800x24" "$exe" --rendering-driver vulkan \
    --audio-driver Dummy --resolution 1280x800 -- --smoke > "$log" 2>&1
  code=$?
fi
cat "$log"
if [ "$code" -ne 0 ]; then
  echo "Smoke run failed with exit code $code"
  exit 1
fi
grep -q "SMOKE OK" "$log" || { echo "No SMOKE OK line"; exit 1; }
grep -q "user folder .*/Sunstead$" "$log" || { echo "Not the player's user folder"; exit 1; }
if grep -q "SCRIPT ERROR" "$log"; then
  echo "Script errors during the smoke run"
  exit 1
fi
echo "Smoke run passed: $exe ($mode)"

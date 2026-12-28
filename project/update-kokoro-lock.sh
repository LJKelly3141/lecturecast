#!/bin/sh
# Move Kokoro's packages to their newest allowed versions, and keep the new lock
# only if Kokoro still voices text. Limits (such as torch<2.16) are at the top of
# inst/python/lecturecast_kokoro.py. Needs uv, FFmpeg and the internet.
# Run from anywhere: sh project/update-kokoro-lock.sh
set -eu
cd "$(dirname "$0")/.."
runner=inst/python/lecturecast_kokoro.py
lock=$runner.lock
old=$(mktemp)
cp "$lock" "$old"
restore() { cp "$old" "$lock"; rm -f "$old"; echo "The old lock was put back." >&2; exit 1; }
trap restore INT TERM
uv lock --script "$runner" --upgrade || restore
Rscript -e 'r <- as.data.frame(devtools::test(filter = "^kokoro$", stop_on_failure = TRUE)); if (any(r$skipped)) stop("Some Kokoro tests were skipped, so the new lock is not proved.")' || restore
rm -f "$old"
echo "New lock kept. Changes:"
git diff --stat -- "$lock"

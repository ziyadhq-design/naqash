#!/usr/bin/env bash
# One discussion round with Codex, always read-only, always with an explicit model.
#   codex_round.sh new    <MODEL> <INPUT> <FINAL>
#   codex_round.sh resume <MODEL> <INPUT> <FINAL> <THREAD_ID>
# Prints thread_id, Codex's reply, and an `image:` line per newly generated image
# (copied next to FINAL). Exit codes: 0 ok, 2 usage, 124 timeout, else failure.
# macOS has no `timeout` command, so the limit is enforced here. It is 590 s so the
# error can still be printed before the 600 s cap of Claude Code's Bash tool.
set -u

LIMIT="${NAQASH_TIMEOUT:-590}"
mode="${1:-}"; model="${2:-}"; input="${3:-}"; final="${4:-}"; thread="${5:-}"

usage() { echo "usage: $0 new|resume MODEL INPUT FINAL [THREAD_ID]" >&2; exit 2; }
[ -n "$model" ] && [ -n "$final" ] || usage
[ -s "$input" ] || { echo "ERROR: input file missing or empty: $input" >&2; exit 2; }
case "$mode" in
  new) ;;
  resume) [ -n "$thread" ] || usage ;;
  *) usage ;;
esac

dir="$(cd "$(dirname "$final")" && pwd)" || exit 2
final="$dir/$(basename "$final")"
input="$(cd "$(dirname "$input")" && pwd)/$(basename "$input")"
img_root="${CODEX_HOME:-$HOME/.codex}/generated_images"
events="$final.events.jsonl"; errlog="$final.stderr.log"
rm -f "$final"           # a stale reply must never pass for a new one
cd "$dir" || exit 2      # keep Codex out of the user's project

before=""                # images this thread already had, so resume reports only new ones
[ "$mode" = resume ] && before="$(ls "$img_root/$thread" 2>/dev/null)"

run_path="$PATH"
if [ "${NAQASH_STRIP_WINDOWSAPPS:-0}" = 1 ]; then
  run_path="$(printf '%s' "$PATH" | tr ':' '\n' | grep -vi 'WindowsApps' | paste -sd: -)"
fi

if [ "$mode" = new ]; then
  PATH="$run_path" codex exec -m "$model" -s read-only --skip-git-repo-check \
    --json -o "$final" - < "$input" > "$events" 2> "$errlog" &
else
  # -s belongs before `resume`; `codex exec resume` itself rejects it.
  PATH="$run_path" codex exec -s read-only resume "$thread" --json -o "$final" \
    -m "$model" --skip-git-repo-check - < "$input" > "$events" 2> "$errlog" &
fi
pid=$!
trap 'kill -TERM "$pid" 2>/dev/null; exit 130' INT TERM HUP

start=$SECONDS; timed_out=0
while kill -0 "$pid" 2>/dev/null; do
  if [ $((SECONDS - start)) -ge "$LIMIT" ]; then
    timed_out=1
    kill -TERM "$pid" 2>/dev/null; sleep 3; kill -KILL "$pid" 2>/dev/null
    break
  fi
  sleep 1
done
wait "$pid" 2>/dev/null; status=$?

got="$(grep -o '"thread_id":"[^"]*"' "$events" | head -n 1 | cut -d'"' -f4)"

fail() {
  echo "ERROR: $1" >&2
  grep -E '"type":"(error|turn\.failed)"' "$events" | tail -n 3 >&2
  tail -n 15 "$errlog" >&2
  if grep -qi '0xC0070005' "$events" "$errlog"; then
    echo "HINT: 0xC0070005 found; retry with NAQASH_STRIP_WINDOWSAPPS=1" >&2
  fi
  exit "$2"
}

[ "$timed_out" = 1 ] && fail "timed out after ${LIMIT}s" 124
[ "$status" -eq 0 ] || fail "codex exited with status $status" "$status"
[ -n "$got" ] || fail "no thread_id in codex output" 1
if [ "$mode" = resume ] && [ "$got" != "$thread" ]; then
  fail "resumed a different session ($got instead of $thread)" 1
fi

images="$(ls "$img_root/$got" 2>/dev/null | grep -Ei '\.(png|jpe?g|webp)$' | grep -vxF -e "$before" -e '')"
[ -s "$final" ] || [ -n "$images" ] || fail "codex returned no final message" 1

if grep -qi '0xC0070005' "$events" "$errlog"; then
  echo "WARNING: 0xC0070005 found; retry with NAQASH_STRIP_WINDOWSAPPS=1" >&2
fi
echo "thread_id: $got"
echo "model: $model"
echo "seconds: $((SECONDS - start))"
echo "--- codex reply ---"
[ -f "$final" ] && cat "$final"
echo
n=0
printf '%s\n' "$images" | while IFS= read -r f; do
  [ -n "$f" ] || continue
  n=$((n + 1)); out="${final%.*}-img$n.${f##*.}"
  cp "$img_root/$got/$f" "$out" && echo "image: $out"
done
exit 0

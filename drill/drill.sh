#!/usr/bin/env bash
# Practice outage: break the site in two ways and time how long the message takes to arrive.
# Takes about ten minutes. Needs Docker. Never run it on a server that has real visitors.
set -euo pipefail
cd "$(dirname "$0")/../stack"
export DRILL=1 HTTP_PORT="${HTTP_PORT:-8088}" HTTPS_PORT="${HTTPS_PORT:-8448}" GRAFANA_PASSWORD="${GRAFANA_PASSWORD:-practice-only}"
OUT="${OUT:-../drill/last-run.md}"; dc() { docker compose -p starter-drill "$@"; }
visit() { while :; do curl -s -o /dev/null -m 5 "http://127.0.0.1:$HTTP_PORT/" || true; sleep 0.2; done; }
inside() { dc exec -T app node -e "$1"; }
messages() { dc exec -T notify node -e 'fetch("http://127.0.0.1:9000/messages").then(r=>r.json()).then(m=>m.forEach(x=>console.log([x.name,x.status,x.text].join("\t"))))'; }
await() { # await <alert> <firing|resolved> <limit in seconds>: prints how long it took
  local from=$SECONDS; until messages | cut -f1,2 | grep -x "$1	$2" >/dev/null; do (( SECONDS - from > $3 )) && { echo "No '$2' message for $1 after $3 s" >&2; exit 1; }; sleep 1; done; echo $(( SECONDS - from ))
}
visitor=""; finish() { [ -n "$visitor" ] && kill "$visitor" 2>/dev/null; [ "${KEEP:-0}" = 1 ] || dc down -v >/dev/null 2>&1; }; trap finish EXIT

echo "Starting the containers"; dc down -v >/dev/null 2>&1; dc up -d --wait --quiet-pull
visit & visitor=$!
echo "Two quiet minutes. Nothing should be reported."; sleep 120
[ -z "$(messages)" ] || { echo "It reported a problem when there was none:" >&2; messages >&2; exit 1; }

echo "1. The app stops"; dc stop -t 2 app >/dev/null; a=$(await SiteDown firing 180); echo "   message after $a s"
dc start app >/dev/null; b=$(await SiteDown resolved 240); echo "   'fixed' after $b s"
others=$(messages | awk -F'\t' '$2=="firing" && $1!="SiteDown"' | wc -l)

echo "2. One visit in four ends in an error, but the site still opens"
inside 'fetch("http://127.0.0.1:8080/drill/errors",{method:"POST"}).then(r=>process.exit(r.ok?0:1))'; c=$(await ManyErrors firing 300); echo "   message after $c s"
inside 'fetch("http://127.0.0.1:8080/drill/off",{method:"POST"}).then(r=>process.exit(r.ok?0:1))'; d=$(await ManyErrors resolved 360); echo "   'fixed' after $d s"

{ echo "# Last practice outage"; echo; echo "$(date -u +%Y-%m-%d), $(docker version --format 'Docker {{.Server.Version}}')"; echo
  echo "| What I broke | Time until the message | Time until \"fixed\" |"; echo "|---|---|---|"
  echo "| The app stopped | $a s | $b s |"; echo "| One visit in four ended in an error | $c s | $d s |"; echo
  echo "False alarms in the two quiet minutes: 0. Extra messages during the first outage: $others."; echo; echo "Messages as they arrived:"; echo; messages | cut -f3 | sed 's/^/- /'; } > "$OUT"
cat "$OUT"

#!/usr/bin/env bash
# E2E test of skills/babysit-pr/scripts/pr-wait against real forges.
#
# Needs: gh and glab logged in, and two PRIVATE scratch repos (default names below).
#   GL_REPO  gitlab.com project  (default hadi.farnoud/pr-wait-e2e)
#   GH_REPO  github.com repo     (default hadifarnoud/pr-wait-e2e)
# Optional: PRWAIT (script path), WORK (scratch dir), ONLY (e.g. "S1 S9"),
#   GIT_NAME / GIT_EMAIL (commit identity), CLEANUP=0 (leave MRs/PRs open).
# Output: $WORK/results.md (table), $WORK/<id>.out|.err (raw pr-wait output).
# Exit: 0 when every scenario passed or was skipped, 1 otherwise.
#
# Phases: 1 = scenarios that must not move main (parallel); 2 = scenarios that
# need main to move (S3 DIRTY, S7 BEHIND); 3 = GitHub required checks (needs
# branch protection, which private repos on a free plan may not allow).
# Everything uses plain `run:` steps and shell CI jobs: no third-party actions.
set -uo pipefail

PRWAIT=${PRWAIT:-$(cd "$(dirname "$0")/../.." && pwd)/skills/babysit-pr/scripts/pr-wait}
GL_REPO=${GL_REPO:-hadi.farnoud/pr-wait-e2e}
GH_REPO=${GH_REPO:-hadifarnoud/pr-wait-e2e}
WORK=${WORK:-$(mktemp -d /tmp/pr-wait-e2e.XXXXXX)}
GIT_NAME=${GIT_NAME:-Hadi Farnoud}
GIT_EMAIL=${GIT_EMAIL:-hadi.farnoud@gmail.com}
ONLY=${ONLY:-}
CLEANUP=${CLEANUP:-1}
RUN=$(date +%m%d%H%M%S)
GL_URL=https://gitlab.com/$GL_REPO.git
GH_URL=https://github.com/$GH_REPO.git
GLP=$(python3 -c 'import urllib.parse,sys;print(urllib.parse.quote(sys.argv[1],safe=""))' "$GL_REPO")
mkdir -p "$WORK/res"
echo "work dir: $WORK  run id: $RUN" >&2

g() { git -c user.name="$GIT_NAME" -c user.email="$GIT_EMAIL" "$@"; }
want() { [ -z "$ONLY" ] || [[ " $ONLY " == *" $1 "* ]]; }
jget() { python3 -c 'import json,sys;print(json.load(sys.stdin)[sys.argv[1]])' "$1"; }

# --- git helpers (each scenario runs in a subshell with its own clone) ---
clone_branch() { # id url branch
  rm -rf "$WORK/$1"; git clone -q "$2" "$WORK/$1" 2>/dev/null && cd "$WORK/$1" && git checkout -q -b "$3" origin/main
}
commit_push() { # msg
  git add -A && g commit -qm "$1" && git push -q origin HEAD 2>&1 | { grep -v '^remote:' || true; }
}
gl_mr() { # branch title -> iid
  glab api -X POST "projects/$GLP/merge_requests" -f source_branch="$1" -f target_branch=main -f title="$2" | jget iid
}
gh_pr() { # branch title -> number
  gh pr create -R "$GH_REPO" --head "$1" --base main --title "$2" --body "pr-wait e2e" | grep -Eo '[0-9]+$'
}

# --- watch + grade ---
W_CODE=0; W_ELAPSED=0
watch() { # id timeout pr-wait-args...
  local id=$1 t=$2 s; shift 2; s=$(date +%s)
  timeout "$t" python3 "$PRWAIT" "$@" --interval 5 >"$WORK/$id.out" 2>"$WORK/$id.err"
  W_CODE=$?; W_ELAPSED=$(( $(date +%s) - s ))
}
# grade id expected want(0|nz|124) must-match-regex forbid-regex min-seconds
grade() {
  local id=$1 expected=$2 wantc=$3 re=${4:-} forbid=${5:-} min=${6:-0} ok=0 out="$WORK/$1.out" key
  case $wantc in
    0) [ "$W_CODE" = 0 ] && ok=1 ;;
    nz) [ "$W_CODE" != 0 ] && [ "$W_CODE" != 124 ] && ok=1 ;;
    124) [ "$W_CODE" = 124 ] && ok=1 ;;
  esac
  [ -n "$re" ] && ! grep -Eq "$re" "$out" && ok=0
  [ -n "$forbid" ] && grep -Eq "$forbid" "$out" && ok=0
  [ "$W_ELAPSED" -lt "$min" ] && ok=0
  if [ -n "$re" ] && grep -Eq "$re" "$out"; then key=$(grep -E "$re" "$out" | head -1); else key=$(tail -1 "$out"); fi
  [ "$W_CODE" = 124 ] && key="(still waiting at timeout) $key"
  printf '%s\t%s\texit %s after %ss: %s\t%s\n' "$id" "$expected" "$W_CODE" "$W_ELAPSED" "${key:-(no output)}" "$([ $ok = 1 ] && echo PASS || echo FAIL)" >"$WORK/res/$id.tsv"
}
skip() { printf '%s\t%s\t%s\tSKIP\n' "$1" "$2" "$3" >"$WORK/res/$1.tsv"; }
nopr() { rm -f "$HOME/.local/state/pr-wait/${GL_REPO//\//__}__$1".* "$HOME/.local/state/pr-wait/${GH_REPO//\//__}__$1".*; }

# --- setup: make sure both repos have a main branch ---
ensure_main() { # url
  local d; d=$(mktemp -d "$WORK/init.XXXX")
  git clone -q "$1" "$d" 2>/dev/null
  if ! git -C "$d" rev-parse -q --verify origin/main >/dev/null; then
    (cd "$d" && git checkout -q -b main && echo "# pr-wait e2e scratch" >README.md && g add -A && g commit -qm init && git push -q origin main)
  fi
}
ensure_main "$GL_URL"; ensure_main "$GH_URL"
# ff merge method makes "branch behind main" observable as need_rebase.
glab api -X PUT "projects/$GLP" -f merge_method=ff >/dev/null

###### GitLab scenarios ######
s1() { # failing job
  clone_branch S1 "$GL_URL" s1-$RUN && printf 'lint:\n  image: alpine:3.20\n  script: [echo ok]\nunit-tests:\n  image: alpine:3.20\n  script: [exit 1]\n' >.gitlab-ci.yml && commit_push s1
  local n; n=$(gl_mr s1-$RUN "S1 failing job"); watch S1 420 "$n" --repo "$GL_REPO" --forge gitlab
  grade S1 "exit!=0, failing job unit-tests listed" nz 'failed jobs: unit-tests'
}
s2() { # no .gitlab-ci.yml: green after the 120s grace
  clone_branch S2 "$GL_URL" s2-$RUN && echo s2 >s2-$RUN.txt && commit_push s2
  local n; n=$(gl_mr s2-$RUN "S2 no CI"); watch S2 300 "$n" --repo "$GL_REPO" --forge gitlab
  grade S2 "exit 0 after >=115s (no pipeline = no CI), says 'no pipeline'" 0 'green on.*no pipeline' '' 115
}
s4() { # stale pipeline
  clone_branch S4 "$GL_URL" s4-$RUN && printf 'quick:\n  image: alpine:3.20\n  script: [echo ok]\n' >.gitlab-ci.yml && commit_push s4a
  local n; n=$(gl_mr s4-$RUN "S4 stale pipeline")
  watch S4a 420 "$n" --repo "$GL_REPO" --forge gitlab
  grade S4a "precondition: first pipeline goes green" 0 'green on'
  printf 'slow:\n  image: alpine:3.20\n  script: [sleep 90]\n' >.gitlab-ci.yml && commit_push s4b
  local sha; sha=$(git rev-parse --short=7 HEAD)
  watch S4 480 "$n" --repo "$GL_REPO" --forge gitlab
  grade S4 "not green from old pipeline: exit 0 only on new head $sha after >=85s" 0 "green on $sha" '' 85
}
s5() { # blocking manual job
  clone_branch S5 "$GL_URL" s5-$RUN && printf 'stages: [build, deploy]\nbuild:\n  stage: build\n  image: alpine:3.20\n  script: [echo ok]\ndeploy:\n  stage: deploy\n  when: manual\n  allow_failure: false\n  image: alpine:3.20\n  script: [echo deploy]\n' >.gitlab-ci.yml && commit_push s5
  local n; n=$(gl_mr s5-$RUN "S5 blocking manual"); watch S5 100 "$n" --repo "$GL_REPO" --forge gitlab
  grade S5 "never green: still waiting at timeout (124)" 124 '' 'green on'
}
s6() { # green pipeline + unresolved thread
  clone_branch S6 "$GL_URL" s6-$RUN && printf 'quick:\n  image: alpine:3.20\n  script: [echo ok]\n' >.gitlab-ci.yml && commit_push s6
  local n; n=$(gl_mr s6-$RUN "S6 unresolved thread")
  glab api -X POST "projects/$GLP/merge_requests/$n/discussions" -f body="please fix this" >/dev/null
  watch S6 420 "$n" --repo "$GL_REPO" --forge gitlab
  grade S6 "exit!=0 once pipeline green: blocked by 1 unresolved threads" nz 'blocked by 1 unresolved'
}
s8() { # happy path
  clone_branch S8 "$GL_URL" s8-$RUN && printf 'quick:\n  image: alpine:3.20\n  script: [echo ok]\n' >.gitlab-ci.yml && commit_push s8
  local n; n=$(gl_mr s8-$RUN "S8 happy path"); watch S8 420 "$n" --repo "$GL_REPO" --forge gitlab
  grade S8 "exit 0, green line" 0 'green on' 'failed|blocked'
}

###### GitHub scenarios ######
gh_branch_wf() { # id branch jobs-yaml
  clone_branch "$1" "$GH_URL" "$2" || return 1
  mkdir -p .github/workflows
  printf 'name: ci\non: pull_request\njobs:\n%b' "$3" >.github/workflows/ci.yml
  commit_push "$1"
}
s9() { # failing check
  gh_branch_wf S9 s9-$RUN '  fail-job:\n    runs-on: ubuntu-latest\n    steps:\n      - run: exit 1\n  ok-job:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo ok\n'
  local n; n=$(gh_pr s9-$RUN "S9 failing check"); watch S9 300 "$n" --repo "$GH_REPO" --forge github
  grade S9 "exit!=0, check fail-job named (no crash)" nz 'check failed: fail-job' 'Traceback|NameError'
}
s10() { # happy path
  gh_branch_wf S10 s10-$RUN '  ok-job:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo ok\n'
  local n; n=$(gh_pr s10-$RUN "S10 happy path"); watch S10 300 "$n" --repo "$GH_REPO" --forge github
  grade S10 "exit 0, green line" 0 'green on' 'Traceback'
}
s11() { # required checks via branch protection
  local body='{"required_status_checks":{"strict":false,"contexts":["required-job"]},"enforce_admins":false,"required_pull_request_reviews":null,"restrictions":null}'
  local err
  if ! err=$(echo "$body" | gh api -X PUT "repos/$GH_REPO/branches/main/protection" --input - 2>&1 >/dev/null); then
    skip S11 "required check gates (needs branch protection)" "skipped: branch protection unavailable: $(echo "$err" | head -1)"; return
  fi
  gh_branch_wf S11 s11-$RUN '  required-job:\n    runs-on: ubuntu-latest\n    steps:\n      - run: sleep 25\n  optional-fail:\n    runs-on: ubuntu-latest\n    steps:\n      - run: exit 1\n'
  local n; n=$(gh_pr s11-$RUN "S11 required checks"); watch S11 300 "$n" --repo "$GH_REPO" --forge github
  gh api -X DELETE "repos/$GH_REPO/branches/main/protection" >/dev/null 2>&1
  grade S11 "exit 0 only after required-job passes; optional-fail does not gate (required 1/1 green)" 0 'required 1/1 green' '' 20
}

###### Phase 2: main moves ######
phase2() {
  local d=$WORK/main2 f=conflict-$RUN.txt
  rm -rf "$d"; git clone -q "$GL_URL" "$d"
  (cd "$d" && echo base >"$f" && g add -A && g commit -qm "base $f" && git push -q origin main)
  local n3='' n7=''
  if want S3; then
    clone_branch S3 "$GL_URL" s3-$RUN && echo theirs >"$f" && commit_push s3 && n3=$(gl_mr s3-$RUN "S3 conflict")
  fi
  if want S7; then
    clone_branch S7 "$GL_URL" s7-$RUN && echo s7 >s7-$RUN.txt && commit_push s7 && n7=$(gl_mr s7-$RUN "S7 behind")
  fi
  (cd "$d" && echo ours >"$f" && g add -A && g commit -qm "move main: conflicting change" && git push -q origin main)
  sleep 15
  if want S3; then
    ( watch S3 120 "$n3" --repo "$GL_REPO" --forge gitlab
      grade S3 "exit!=0, merge state DIRTY" nz 'DIRTY' ) &
  fi
  if want S7; then
    ( watch S7 300 "$n7" --repo "$GL_REPO" --forge gitlab
      grade S7 "exit!=0 after 120s no-CI grace, merge state BEHIND (ff merge method)" nz 'BEHIND' ) &
  fi
  wait
}

###### Run ######
for s in s1 s2 s4 s5 s6 s8 s9 s10; do want "${s^^}" && { "$s" & }; done
wait
want S11 && s11
{ want S3 || want S7; } && phase2

###### Report ######
{
  echo "| scenario | expected | actual | result |"; echo "|---|---|---|---|"
  for f in $(ls "$WORK"/res/*.tsv | sort -V); do awk -F'\t' '{printf "| %s | %s | %s | %s |\n",$1,$2,$3,$4}' "$f"; done
} >"$WORK/results.md"
cat "$WORK/results.md"

if [ "$CLEANUP" = 1 ]; then
  for n in $(glab api "projects/$GLP/merge_requests?state=opened&per_page=100" 2>/dev/null | python3 -c 'import json,sys;print(*[m["iid"] for m in json.load(sys.stdin)])'); do
    glab api -X PUT "projects/$GLP/merge_requests/$n" -f state_event=close >/dev/null 2>&1
  done
  for n in $(gh pr list -R "$GH_REPO" --state open --json number --jq '.[].number'); do gh pr close "$n" -R "$GH_REPO" >/dev/null 2>&1; done
fi
! grep -q '| FAIL |' "$WORK/results.md"

# pr-wait E2E results

Run 2026-11-27 against private scratch repos https://gitlab.com/hadi.farnoud/pr-wait-e2e and https://github.com/hadifarnoud/pr-wait-e2e.
Repeat with `tests/e2e/pr-wait-e2e.sh` (env: GL_REPO, GH_REPO, ONLY, WORK). Raw output per scenario lands in `$WORK/<id>.out`.
GitLab project uses merge method `ff` so BEHIND is observable (S7). Shared runners worked.
S4a is the S4 precondition (old pipeline green before the slow push).
S2 and S7 wait out the 120s no-pipeline grace. S5 is "still waiting" (timeout 124), not green.

| scenario | expected | actual | result |
|---|---|---|---|
| S1 | exit!=0, failing job unit-tests listed | exit 1 after 22s: #13 check failed: pipeline https://gitlab.com/hadi.farnoud/pr-wait-e2e/-/pipelines/3124519775 (failed jobs: unit-tests) | PASS |
| S2 | exit 0 after >=115s (no pipeline = no CI), says 'no pipeline' | exit 0 after 141s: #16 green on e144d1c: 1 pass; no pipeline, so no CI; 0 unresolved threads; merge state MERGEABLE; 0 commits behind main | PASS |
| S3 | exit!=0, merge state DIRTY | exit 1 after 5s: #17 merge state is DIRTY: the branch conflicts with main, rebase it | PASS |
| S4 | not green from old pipeline: exit 0 only on new head f41c99d after >=85s | exit 0 after 111s: #11 green on f41c99d: 1 pass; 0 unresolved threads; merge state MERGEABLE; 0 commits behind main | PASS |
| S4a | precondition: first pipeline goes green | exit 0 after 23s: #11 green on 57dbada: 1 pass; 0 unresolved threads; merge state MERGEABLE; 0 commits behind main | PASS |
| S5 | never green: still waiting at timeout (124) | exit 124 after 100s: (still waiting at timeout)  | PASS |
| S6 | exit!=0 once pipeline green: blocked by 1 unresolved threads | exit 1 after 22s: #14 blocked by 1 unresolved threads on 436dcff: https://gitlab.com/hadi.farnoud/pr-wait-e2e/-/merge_requests/14#note_4342101913 | PASS |
| S7 | exit!=0 after 120s no-CI grace, merge state BEHIND (ff merge method) | exit 1 after 138s: #18 merge state is BEHIND: update the branch from main before merging | PASS |
| S8 | exit 0, green line | exit 0 after 31s: #12 green on 855ca74: 1 pass; 0 unresolved threads; merge state MERGEABLE; 0 commits behind main | PASS |
| S9 | exit!=0, check fail-job named (no crash) | exit 1 after 13s: #3 check failed: fail-job https://github.com/hadifarnoud/pr-wait-e2e/actions/runs/46043204292/job/140655863082 | PASS |
| S10 | exit 0, green line | exit 0 after 19s: #4 green on f79ba0f: 3 pass; 0 unresolved threads; merge state CLEAN; 0 commits behind main | PASS |
| S11 | required check gates (needs branch protection) | skipped: branch protection unavailable: gh: Upgrade to GitHub Pro or make this repository public to enable this feature. (HTTP 403) | SKIP |

## Notes
- S11 skipped: GitHub private repo on a free plan rejects branch protection and rulesets (HTTP 403). Required-check gating stays untested live.
- Self-hosted GitLab not tested (none available).
- Change made to pr-wait: green line on GitLab now says "no pipeline, so no CI" when green came from the no-pipeline grace (S2 expected that text).
- S10 "3 pass" includes two Socket Security checks from the account's GitHub app, not CI jobs from the workflow.

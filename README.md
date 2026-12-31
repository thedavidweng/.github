# .github

Shared GitHub Actions workflows for thedavidweng's repositories.

## CI lanes

| Event | What runs |
| --- | --- |
| Pull request | The fast lane. The full lane too, when a file that matches `full-paths` changed. Nothing, when only documentation or comments changed. List documentation and workflow files that a test reads in `code-paths`. |
| Push to `main` | Nothing for a merged pull request. The fast lane for a direct push. |
| Schedule, manual run | Both lanes. A scheduled run stops early when the last one passed on the same commit. |

`changes` makes the decision. `full-run-report` opens a `ready-for-agent` issue when a scheduled run fails and closes it when a later one passes. Copy [templates/ci-lanes.yml](templates/ci-lanes.yml).

`go-cache` keeps Go test results between runs, so a pull request tests only the packages it affects.

Test the decision with `bash changes/test.sh`. It needs [difftastic](https://difftastic.wilfred.me.uk).

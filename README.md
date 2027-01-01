# .github

Shared GitHub Actions workflows for thedavidweng's repositories.

## CI lanes

| Event | What runs |
| --- | --- |
| Pull request | The fast lane. The full lane too, when a file that matches `full-paths` changed. Nothing, when only documentation or comments changed. List documentation and workflow files that a test reads in `code-paths`. |
| Push to `main` | Nothing for a merged pull request that was up to date with `main` and passed, because the same files were already tested. Otherwise the same as a pull request. |
| Schedule, manual run | Both lanes. A scheduled run stops early when the last one passed on the same commit. |

`changes` makes the decision. `full-run-report` opens a `ready-for-agent` issue when a scheduled run fails and closes it when a later one passes. Copy [templates/ci-lanes.yml](templates/ci-lanes.yml).

Require `CI Gate` in branch protection. It fails when any job fails, and it reports on every pull request, which a skipped matrix job does not.

The `repair` job lets a free model propose a fix after a failed scheduled run in a public repository. See [free-agent-action](https://github.com/thedavidweng/free-agent-action).

`go-cache` keeps Go test results between runs, so `go test ./...` runs only the packages a pull request affects. Go never reuses results when `-count=1` is set or no package is named.

Test the decision with `bash changes/test.sh`. It needs [difftastic](https://difftastic.wilfred.me.uk).

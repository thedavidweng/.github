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

`repair.yml` runs after a failed scheduled run in a public repository. A free [OpenCode](https://opencode.ai/docs/console/models) model reads the failed logs, looks for the cause and tests a fix. The model's job has a read-only token and no secrets. A second job pushes the patch to `fix/full-run-<run id>`, starts a full run there and comments on the issue. It starts no run when the CI workflow uses secrets or `id-token: write`, because nobody has reviewed the code yet. A person reviews the change and opens the pull request. No new attempt starts while such a branch exists.

Free models change without notice. Use one that the OpenCode privacy list does not mark as training on your data.

`go-cache` keeps Go test results between runs, so `go test ./...` runs only the packages a pull request affects. Go never reuses results when `-count=1` is set or no package is named.

Test the decision with `bash changes/test.sh`. It needs [difftastic](https://difftastic.wilfred.me.uk).

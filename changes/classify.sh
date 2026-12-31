#!/usr/bin/env bash
# Print `code` and `full` for the diff between two commits.
#   code=false  only documentation, repository metadata or comments changed
#   full=true   a file that matches $FULL_PATHS changed
# Usage: classify.sh <base> <head>
set -euo pipefail

base=$1 head=$2
docs='^[^/]+\.md$|^docs/.*\.(md|png|jpe?g|gif|svg|webp)$|(^|/)(LICENSE|NOTICE|AGENTS\.md)$|^\.editorconfig$|^\.github/([^/]+$|ISSUE_TEMPLATE/)'
[ -z "${DOCS_PATHS:-}" ] || docs+="|$DOCS_PATHS"
full="${FULL_PATHS:-}"
code="${CODE_PATHS:-}"
own_workflow=${WORKFLOW_REF:-}
own_workflow=${own_workflow%@*}
own_workflow=.github/workflows/${own_workflow##*/}

# Languages where difftastic separates comments from code.
source='\.(go|py|rs|swift|c|h|cc|cpp|hpp|m|mm|cs|js|jsx|mjs|cjs|ts|tsx|mts|cts)$'
# Comments that a compiler, linter or test runner reads.
directive='//(go:|export |line )|\+build|nolint|^.\s*//[/!]|swift-tools-version|@ts-|@jsx|@vitest|@jest|eslint|oxlint|biome-|prettier-ignore|istanbul|v8 ignore|webpack|@vite|type:|noqa|pragma|pylint|ruff:|mypy:|/// script|coding[:=]|clang-format|NOLINT|sourceMappingURL|^.#!'

only_comments() {
  local file=$1 dir executed
  [[ $file =~ $source ]] || return 1
  [ -z "$(git diff --summary "$base" "$head" -- "$file")" ] || return 1 # A mode change.
  # Files where a comment is C code, expected output or a documentation test.
  case "$file" in
    *_test.go) executed='"C"|[Oo]utput:' ;;
    *.go) executed='"C"' ;;
    *.rs) executed='```|~~~|//[/!]     |/\*[*!]' ;;
    *) executed='' ;;
  esac
  # Not `grep -q`: it can stop the pipe early, and pipefail would hide the match.
  [ -z "$executed" ] || ! { git show "$base:$file" && git show "$head:$file"; } | grep -E "$executed" >/dev/null || return 1
  ! git diff --unified=0 "$base" "$head" -- "$file" | grep -E '^[-+]' | grep -vE '^(\+\+\+|---) ' | grep -E "$directive" >/dev/null || return 1
  dir=$(mktemp -d)
  git show "$base:$file" >"$dir/old.${file##*.}"
  git show "$head:$file" >"$dir/new.${file##*.}"
  "${DIFFT:-difft}" --ignore-comments --check-only --exit-code "$dir/old.${file##*.}" "$dir/new.${file##*.}" >/dev/null 2>&1
}

is_code=false is_full=false
while IFS=$'\t' read -r status file; do
  if [ "$file" = "$own_workflow" ]; then
    is_code=true is_full=true
    echo "full: $file" >&2
  elif [ "$is_full" = true ]; then
    break
  elif [ "$status" = M ] && only_comments "$file"; then
    echo "comments only: $file" >&2
  elif [ -n "$full" ] && [[ $file =~ $full ]]; then
    is_code=true is_full=true
    echo "full: $file" >&2
  elif [ -n "$code" ] && [[ $file =~ $code ]]; then
    is_code=true
    echo "code: $file" >&2
  elif [[ $file == .github/workflows/* || $file =~ $docs ]]; then
    echo "docs or metadata: $file" >&2
  else
    is_code=true
    echo "code: $file" >&2
  fi
done < <(git -c core.quotePath=false diff --name-status --no-renames "$base" "$head")

echo "code=$is_code"
echo "full=$is_full"

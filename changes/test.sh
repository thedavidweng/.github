#!/usr/bin/env bash
# Checks classify.sh against a throwaway repository. Needs difft on PATH or in $DIFFT.
set -euo pipefail
classify=$(cd "$(dirname "$0")" && pwd)/classify.sh
cd "$(mktemp -d)"
git init -q
git config user.name test
git config user.email test@example.com
mkdir -p docs pkg .github/workflows
printf 'package a\n\n// old\nfunc F() int { return 1 }\n' >a.go
cp a.go a_windows.go
printf 'package a\n\n/*\nint x;\n*/\nimport "C"\n' >c.go
printf 'package a\n\nimport (\n\t/*\n\tint x;\n\t*/\n\t"C"\n)\n' >grouped.go
printf 'package a\n\nfunc ExampleF() {\n\t// Unordered output:\n\t// 1\n}\n' >a_test.go
printf 'fn f() {} // old\n' >a.rs
# shellcheck disable=SC2016 # The backticks are a Markdown fence.
printf '/// ```\n/// assert!(true);\n/// ```\nfn g() {} // old\n' >doc.rs
printf 'x = 1  # old\n' >a.py
echo a | tee docs/a.md docs/a.json docs/cli.md pkg/data.md go.sum .github/workflows/ci.yml .github/workflows/other.yml >/dev/null
git add . && git commit -qm base
base=$(git rev-parse HEAD)

expect() {
  local want=$1 name=$2 got
  git add . && git commit -qm "$name"
  got=$(FULL_PATHS='(^|/)go\.sum$|_windows\.go$' CODE_PATHS='^docs/cli\.md$' WORKFLOW_REF='o/r/.github/workflows/ci.yml@refs/heads/main' bash "$classify" "$base" HEAD 2>/dev/null | cut -d= -f2 | paste -sd' ' -)
  git reset -q --hard "$base"
  [ "$got" = "$want" ] || { echo "FAIL $name: want '$want', got '$got'"; exit 1; }
}

sed -i.bak 's/old/new/' a.go a.rs a.py && rm ./*.bak; expect "false false" "comments in three languages"
echo b >docs/a.md; echo b >.github/workflows/other.yml; expect "false false" "docs and another workflow"
sed -i.bak 's/return 1/return 2/' a.go && rm ./*.bak; expect "true false" "code"
printf '//go:build linux\n\n%s\n' "$(cat a.go)" >a.go; expect "true false" "build constraint"
sed -i.bak 's/int x/int y/' c.go && rm ./*.bak; expect "true false" "cgo preamble"
sed -i.bak 's/int x/int y/' grouped.go && rm ./*.bak; expect "true false" "cgo preamble in a group"
sed -i.bak 's,// 1,// 2,' a_test.go && rm ./*.bak; expect "true false" "expected output"
sed -i.bak 's/old/new/' doc.rs && rm ./*.bak; expect "true false" "rust file with a documentation test"
sed -i.bak 's/old/new/' a.py && rm ./*.bak; chmod +x a.py; expect "true false" "mode change"
printf '/// doc\nfn f() {} // old\n' >a.rs; expect "true false" "rust doc comment"
echo b >docs/cli.md; expect "true false" "documentation that a test reads"
echo b >docs/a.json; expect "true false" "data under docs"
echo b >pkg/data.md; expect "true false" "markdown outside docs"
git rm -q a.py; expect "true false" "deleted source"
sed -i.bak 's/old/new/' a_windows.go && rm ./*.bak; expect "false false" "comment in a full path"
sed -i.bak 's/return 1/return 2/' a_windows.go && rm ./*.bak; expect "true true" "code in a full path"
echo b >go.sum; expect "true true" "full path"
echo b >.github/workflows/ci.yml; expect "true true" "own workflow"
echo ok

#!/usr/bin/env bash
# Apply the patch to the pinned public upstream, compile the whole app, run the patch's own tests
# under coverage of the files it changes, then the ratchet (goal: 70 % each).
# Needs: node 24, git, network access to github.com and the npm registry (read only).
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
work=${1:-$(mktemp -d)}
patch="$repo/session-desktop-fullscreen-screen-share.patch"
base=3bfb0f1c3c4779bcb420b94b7f92a855571cc97d

git init -q "$work"
cd "$work"
git fetch -q --depth 1 https://github.com/session-foundation/session-desktop.git "$base"
git checkout -q FETCH_HEAD
git submodule update -q --init --recursive --depth 1
git apply "$patch"

# No install scripts: the native modules take far longer to build than these tests do to run,
# so launching the app and the peer-call checks stay manual (README.md, "Try the feature").
npx --yes pnpm@10.28.1 install --frozen-lockfile --ignore-scripts --reporter=append-only
# the one install script the tests need: their helpers require("electron"), which wants its binary
node node_modules/electron/install.js
npx --yes pnpm@10.28.1 run build:protobuf
npx tsc --sourceMap --inlineSources
npx babel dist --out-dir app --extensions .js --source-maps true
npx tsx ./build/copySource.ts
npx tsx ./build/copyTests.ts

include=()
tests=()
while IFS= read -r f; do
  js="app/${f%.ts*}.js"
  case "$f" in
    *.d.ts) ;;
    ts/test/*_test.ts) tests+=("$js") ;;
    *) include+=("--include=$js" "--include=$f") ;;
  esac
done < <(sed -n 's|^+++ b/||p' "$patch")

IS_UNIT_TEST=1 npx --yes c8@10 --all "${include[@]}" --reporter=text --reporter=json-summary --report-dir=coverage \
  npx mocha --no-config --exit --timeout 10000 --require "$repo/ci/without-native.js" --require jsdom-global/register \
  --require app/ts/test/test-utils/setup.js "${tests[@]}"
node "$repo/ci/ratchet.mjs" coverage/coverage-summary.json "$repo/ci/coverage-baseline.json"

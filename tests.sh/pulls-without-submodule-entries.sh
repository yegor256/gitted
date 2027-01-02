#!/bin/bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Yegor Bugayenko
# SPDX-License-Identifier: MIT

set -ex -o pipefail

tmp=$(pwd)
base=$(realpath "$(dirname "$0")/..")

rm -rf origin
git init origin --initial-branch=master
cd origin || exit 1
git config user.email "origin@example.com"
git config user.name "Origin"
touch first
git add first
git commit --no-verify -m initial
cd .. || exit 1

for kind in missing empty unrelated; do
    rm -rf "${kind}"
    git clone "file://${tmp}/origin" "${kind}"
    (
        cd "${kind}" || exit 1
        mkdir -p .git/modules/removed
        case "${kind}" in
            empty) touch .gitmodules ;;
            unrelated) printf '# No submodules\n[other]\n    value = true\n' > .gitmodules ;;
        esac
    )
done

cd origin || exit 1
touch second
git add second
git commit --no-verify -m update
expected=$(git rev-parse HEAD)
cd .. || exit 1

failed=0
for kind in missing empty unrelated; do
    if ! (
        cd "${kind}" || exit 1
        env GITTED_TESTING=true GIT_ALLOW_PROTOCOL=file "${base}/scripts/pull" 2>&1 | tee "${tmp}/${kind}.log" &&
            [ "$(git rev-parse HEAD)" = "${expected}" ] &&
            [ -f second ] &&
            ! grep -q 'Updating .* submodule' "${tmp}/${kind}.log"
    ); then
        echo "pull failed to update the ${kind} .gitmodules repository"
        failed=$((failed + 1))
    fi
done
[ "${failed}" -eq 0 ]

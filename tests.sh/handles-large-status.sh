#!/bin/bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Yegor Bugayenko
# SPDX-License-Identifier: MIT

set -ex -o pipefail

tmp=$(pwd)
base=$(realpath "$(dirname "$0")/..")
rm -rf origin seed local-commit local-push gpg
(umask 077 && mkdir gpg)
chmod 700 gpg
export GNUPGHOME="${tmp}/gpg"
git init --bare origin --initial-branch=master
git clone "file://${tmp}/origin" seed
cd seed || exit 1
git config user.email "test@example.com"
git config user.name "Test"
git commit --allow-empty --no-verify -m initial
git push origin master
cd .. || exit 1
for operation in commit push; do
    git clone "file://${tmp}/origin" "local-${operation}"
    (
        cd "local-${operation}" || exit 1
        git config user.email "test@example.com"
        git config user.name "Test"
        printf -v suffix '%0100d' 0
        for i in {1..1600}; do
            touch "file-${i}-${suffix}"
        done
    )
done
failed=0
for operation in commit push; do
    if ! (
        cd "local-${operation}" || exit 1
        env -u OPENAI_API_KEY GITTED_TESTING=true GIT_ALLOW_PROTOCOL=file "${base}/scripts/${operation}" "large local status" &&
            [ "$(git rev-list --count HEAD)" -eq 2 ] &&
            [ -z "$(git status --porcelain)" ]
    ); then
        echo "large status ${operation} failed"
        failed=$((failed + 1))
    fi
done
if [ "$(git --git-dir=origin rev-list --count master)" -ne 2 ]; then
    echo "large status did not reach the local origin"
    failed=$((failed + 1))
fi
[ "${failed}" -eq 0 ]

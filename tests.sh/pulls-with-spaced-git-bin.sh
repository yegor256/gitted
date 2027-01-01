#!/bin/bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Yegor Bugayenko
# SPDX-License-Identifier: MIT

set -ex -o pipefail

base=$(realpath "$(dirname "$0")/..")
tmp=$(pwd)
export GIT_ALLOW_PROTOCOL=file

rm -rf origin source checkout 'Git Tools'
mkdir -p 'Git Tools'
printf '#!/bin/bash\nexec git "$@"\n' > 'Git Tools/git'
chmod +x 'Git Tools/git'
gitbin="${tmp}/Git Tools/git"

git init --bare origin --initial-branch=master
git clone "file://${tmp}/origin" source
(cd source && git -c user.email=test@example.com -c user.name=Test commit --allow-empty -m initial && git push origin master)
git clone "file://${tmp}/origin" checkout
(cd source && echo updated > new.txt && git add new.txt && git -c user.email=test@example.com -c user.name=Test commit -m updated && git push origin master)

cd checkout
printf 'untracked\n' > local.txt
env GITTED_TESTING=true GIT_BIN="${gitbin}" "${base}/scripts/pull"
grep -qx updated new.txt
test "$(git diff --cached --name-only)" = local.txt
env GITTED_TESTING=true GIT_BIN="${gitbin}" "${base}/scripts/branch" 42
test "$(git branch --show-current)" = 42
git ls-remote --exit-code origin refs/heads/42
git config user.email test@example.com
git config user.name Test
printf 'added\n' > new-local.txt
env -u OPENAI_API_KEY GITTED_TESTING=true GIT_BIN="${gitbin}" "${base}/scripts/commit" 'spaced binary'
test "$(git show HEAD:new-local.txt)" = added

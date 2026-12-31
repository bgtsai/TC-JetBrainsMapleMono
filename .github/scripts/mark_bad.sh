#!/usr/bin/env bash
# 上游這份字型有問題：記下它的指紋、解除鎖定。之後同一份直接跳過，等上游換檔才會再試。
# 用法：mark_bad.sh <release|commit> <指紋> <原因>
set -u
line=$1 fp=$2 why=$3
mkdir -p .state
printf '%s\n%s 發現：%s\n' "$fp" "$(TZ=Asia/Taipei date +'%Y.%m.%d %H:%M')" "$why" > ".state/bad_${line}.txt"
git rm -q -f --ignore-unmatch ".state/in_progress_${line}.txt"
[ "$line" = commit ] && git rm -q -f --ignore-unmatch .state/in_progress_pre_asset.txt
git config user.name "github-actions[bot]"
git config user.email "github-actions[bot]@users.noreply.github.com"
git add ".state/bad_${line}.txt"
git commit -q -m "上游這份有問題，之後跳過（${line}）：${fp}" || exit 1
for i in 1 2 3 4 5; do
  git pull --rebase origin main -q && git push -q origin HEAD:main && exit 0
  echo "推送衝突，重試中（第 $i 次）..."
  sleep $((RANDOM % 5 + 1))
done
echo "::error::記錄有問題的版本失敗（推送 5 次）"; exit 1

#!/usr/bin/env bash
# 這次執行裡，某條線（release 或 commit）有沒有「字型檢查沒過」；有就印出原因（16 個組合通常一樣，印一個就好）。
# 印不出東西＝不是字型的問題（網路、逾時），要照舊保留鎖定、下次重試。
# 用法：font_wrong.sh <release|commit>，需要 GH_TOKEN，以及 actions: read、checks: read。
set -u
repo=$GITHUB_REPOSITORY
ids=$(gh api "repos/$repo/actions/runs/$GITHUB_RUN_ID/jobs?per_page=100" \
  | jq -r --arg l "$1" '.jobs[]? | select((.name | startswith("try-" + $l) or startswith("convert-" + $l)) and .conclusion == "failure") | .id')
for id in $ids; do
  m=$(gh api "repos/$repo/check-runs/$id/annotations" | jq -r '[.[] | select(.message | startswith("字型檢查沒過")) | .message][0] // empty')
  [ -n "$m" ] && { echo "$m"; exit 0; }
done
exit 0

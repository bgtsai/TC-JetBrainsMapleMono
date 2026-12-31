#!/usr/bin/env bash
# 印出上游某次發布的指紋：tag|16 個 zip 的 ETag 摘要|最晚的 Last-Modified。任何一個查不到就什麼都不印、結束碼 1。
# 用法：upstream_fp.sh pre　或　upstream_fp.sh 1.2304.79
# 一定要 16 個一起看：上游是分批上傳的（2026-12-31 從 11:24 傳到 12:56，XX-XX-XX-XX 不是最後一個），
# 只看一個，會把還沒傳完的一批記成壞的，之後其他檔換好了也不知道。
# 用 HEAD 請求下載網址，不走 API，不吃額度。
set -u
tag=$1; tags=""; newest=0
for a in NF XX; do for b in NR XX; do for c in NL XX; do for d in HT XX; do
  h=$(curl -sSIL --connect-timeout 10 --max-time 30 "https://github.com/${UPSTREAM_REPO}/releases/download/${tag}/JetBrainsMapleMono-$a-$b-$c-$d.zip" | tr -d '\r')
  # 跟著轉址會有好幾段標頭，取最後一段的
  e=$(echo "$h" | sed -nE 's/^etag: *//Ip' | tail -1)
  m=$(echo "$h" | sed -nE 's/^last-modified: *//Ip' | tail -1)
  [ -n "$e" ] && [ -n "$m" ] || { echo "查不到上游檔案：$tag $a-$b-$c-$d" >&2; exit 1; }
  tags="$tags$e"
  s=$(date -d "$m" +%s) || exit 1
  [ "$s" -gt "$newest" ] && newest=$s
done; done; done; done
echo "$tag|$(printf %s "$tags" | sha256sum | cut -c1-16)|$(date -u -d "@$newest" +%FT%TZ)"

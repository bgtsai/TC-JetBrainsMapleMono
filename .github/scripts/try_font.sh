#!/usr/bin/env bash
# 先試轉一個字重（XX-XX-XX-XX 的 Regular），過了才值得花 16 台機器轉全部。
# 用法：try_font.sh <上游 tag>。檢查沒過時 check_font.py 會印「::error::字型檢查沒過 …」，後面靠這句分辨是字型壞還是網路壞。
set -u
tag=$1; combo=XX-XX-XX-XX; name=JetBrainsMapleMono-Regular
for i in 1 2 3; do
  rm -rf try && mkdir try
  curl -sSfL --connect-timeout 10 --speed-limit 1024 --speed-time 60 \
    "https://github.com/${UPSTREAM_REPO}/releases/download/${tag}/JetBrainsMapleMono-${combo}.zip" -o try/source.zip \
    && unzip -q -j try/source.zip "*${name}.ttf" -d try && break
  [ "$i" -eq 3 ] && { echo "::error::試轉：下載或解壓上游字型失敗（重試 3 次）"; exit 1; }
  sleep 5
done
chmod +x converter/otfcc/otfccdump2 converter/otfcc/otfccbuild2
stage() {  # $1=輸出檔，其餘是 converto.py 的參數；參數要跟正式轉換的兩個階段一樣
  local out=$1; shift
  for i in 1 2 3; do
    rm -f "$out"
    timeout 90 python3 converter/converto.py "$@" -o "$out" -n TRY -n1 TRY -n2 TRY -n3 1.0 && return 0
    sleep 5
  done
  echo "::error::試轉：轉換失敗（重試 3 次，逾時或執行錯誤）"; exit 1
}
stage try/s1.ttf -i "try/${name}.ttf" -wk 0031 -v -sync -syncstrict
stage try/TRY_Regular.ttf -i try/s1.ttf -wk 11
for i in 1 2 3; do
  pip install -q fonttools==4.67.0 uharfbuzz==0.57.0 && break
  [ "$i" -eq 3 ] && { echo "::error::安裝檢查用的套件失敗（重試 3 次）"; exit 1; }
  sleep 5
done
python3 converter/check_font.py try/TRY_Regular.ttf

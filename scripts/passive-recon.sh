#!/usr/bin/env bash
# 被动侦察复现脚本：只做 DNS、公开文件下载、响应头与 TLS 读取，不含任何主动扫描/利用。
set -uo pipefail

TARGET="${TARGET:-https://www.shushubuyue.net}"
HOST="$(echo "$TARGET" | sed -E 's#https?://##; s#/.*##')"
UA="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36"
OUT="${OUT:-recon/raw}"

mkdir -p "$OUT/assets"

echo "== DNS: $HOST =="
nslookup "$HOST" 2>/dev/null | grep -E "Address|Aliases" | grep -v "fe80"

echo "== HTTP 响应头 =="
{
  echo "### GET $TARGET/";      curl -sS -m 15 -A "$UA" -D - -o /dev/null "$TARGET/"
  echo; echo "### GET http://$HOST/"; curl -sS -m 15 -A "$UA" -D - -o /dev/null "http://$HOST/"
} | tee "$OUT/http-headers.txt"

echo "== 首页与公开文件 =="
curl -sS -m 15 -A "$UA" -o "$OUT/index.html" "$TARGET/"
for p in robots.txt sitemap.xml; do
  curl -sS -m 15 -A "$UA" -o "$OUT/$p" "$TARGET/$p"
done

echo "== 首页引用的 JS/CSS =="
grep -oE '(src|href)="\./assets/[^"]+"' "$OUT/index.html" | cut -d'"' -f2 | while read -r a; do
  f="$OUT/assets/$(basename "$a")"
  curl -sS -m 40 -A "$UA" -o "$f" "$TARGET/${a#./}"
done

echo "== 前端接口提取 =="
node scripts/extract-endpoints.mjs "$OUT/assets/index-ioCbvXQp.js" 2>/dev/null > "$OUT/endpoints.txt"

echo "== TLS 证书 =="
echo | openssl s_client -connect "$HOST:443" -servername "$HOST" 2>/dev/null \
  | openssl x509 -noout -subject -issuer -dates -ext subjectAltName 2>/dev/null

echo "== 完成，输出在 $OUT =="

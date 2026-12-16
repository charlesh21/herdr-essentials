#!/bin/sh
# Claude Code statusLine 回報器(herdr-essentials):把這個 session 的模型與強度寫成
# 它所在 herdr-core terminal 的標籤 herdr.model / herdr.effort / herdr.model_app,
# k-agents 讀 terminals() 的 labels,在 Agents 列用不同 icon / 底色顯示。
# 也寫 context 與用量:herdr.ctx(context 用了幾 %)、herdr.usage5h / herdr.usage7d(訂閱的
# 5 小時 / 7 天用量 %)、herdr.reset5h(5 小時額度重置的 epoch 秒),k-tabs 顯示在 tab 上。
# 沒有的欄位(舊版 Claude Code、API key 沒有 rate_limits、第一句話前)寫空字串。
# 不印任何東西(不顯示狀態列)。不需要 jq;只在值變了才呼叫 hc。
# 參考 OliverRC/herdr-model-effort 的 reporters/claude-code.sh。
[ -n "$HC_TERMINAL_ID" ] || exit 0
input=$(cat | tr -d '\n')
model=$(printf '%s' "$input" | sed -n 's/.*"model" *: *{[^}]*"display_name" *: *"\([^"]*\)".*/\1/p')
effort=$(printf '%s' "$input" | sed -n 's/.*"effort" *: *{[^}]*"level" *: *"\([^"]*\)".*/\1/p')
# context_window 裡有巢狀的 current_usage 物件:先拿掉,[^}]* 才走得到 used_percentage。
ctx=$(printf '%s' "$input" | sed 's/"current_usage" *: *{[^}]*}//' | sed -n 's/.*"context_window" *: *{[^}]*"used_percentage" *: *\([0-9.]*\).*/\1/p')
u5=$(printf '%s' "$input" | sed -n 's/.*"five_hour" *: *{[^}]*"used_percentage" *: *\([0-9.]*\).*/\1/p')
u7=$(printf '%s' "$input" | sed -n 's/.*"seven_day" *: *{[^}]*"used_percentage" *: *\([0-9.]*\).*/\1/p')
r5=$(printf '%s' "$input" | sed -n 's/.*"five_hour" *: *{[^}]*"resets_at" *: *"*\([0-9TZ:.+-]*\)"*.*/\1/p')
# 整數 %,小數點後四捨五入(值變動少一點,少呼叫幾次 hc)。
pct() { [ -n "$1" ] && printf '%.0f' "$1" 2>/dev/null; }
ctx=$(pct "$ctx"); u5=$(pct "$u5"); u7=$(pct "$u7")
now="$model|$effort|$ctx|$u5|$u7|$r5"
cache="${TMPDIR:-/tmp}/herdr-statusline-$(printf '%s' "$HC_TERMINAL_ID" | tr -c 'A-Za-z0-9_-' '_')"
[ "$(cat "$cache" 2>/dev/null)" = "$now" ] && exit 0
hc label "$HC_TERMINAL_ID" "herdr.model=$model" "herdr.effort=$effort" herdr.model_app=claude-code \
  "herdr.ctx=$ctx" "herdr.usage5h=$u5" "herdr.usage7d=$u7" "herdr.reset5h=$r5" >/dev/null 2>&1 \
  && printf '%s' "$now" > "$cache"
exit 0

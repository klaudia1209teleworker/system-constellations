#!/usr/bin/env bash
# 消費端 sessionStart wrapper：可選 git pull，再呼叫上游 sync-cursor-rules.sh。
# 設計：fail open（不擋 Agent 開工）；以 JSON additional_context 回報結果。
# 環境變數見 templates/consumer-sync/README.md。
set -u

# Cursor hooks 會把 JSON 打進 stdin；此腳本不需讀內容，避免卡住。
cat >/dev/null 2>&1 || true

SOURCE="${CURSOR_RULES_SOURCE:-${HOME}/Projects/cursor-rules}"
PROJECT_ROOT="$(pwd)"
SYNC_SH="${SOURCE}/scripts/sync-cursor-rules.sh"
LOG_DIR="${PROJECT_ROOT}/.cursor/hooks"
LOG_FILE="${LOG_DIR}/last-sync-cursor-rules.log"
PULL_NOTE="git pull: skipped (CURSOR_RULES_GIT_PULL not set to 1)"
SYNC_NOTE=""
STATUS="ok"

mkdir -p "$LOG_DIR"
{
  echo "=== $(date '+%Y-%m-%d %H:%M:%S %z') ==="
  echo "source=$SOURCE"
  echo "project=$PROJECT_ROOT"
} >"$LOG_FILE" 2>&1 || true

json_escape() {
  # 最小 JSON 字串跳脫（無 jq 依賴）
  local s=${1-}
  s=${s//\\/\\\\}
  s=${s//\"/\\\"}
  s=${s//$'\n'/\\n}
  s=${s//$'\r'/\\r}
  s=${s//$'\t'/\\t}
  printf '%s' "$s"
}

if [[ ! -x "$SYNC_SH" ]] && [[ -f "$SYNC_SH" ]]; then
  # 檔案存在但未 +x 時仍可用 bash 呼叫
  :
fi

if [[ ! -f "$SYNC_SH" ]]; then
  STATUS="error"
  SYNC_NOTE="上游腳本不存在: $SYNC_SH。請確認 CURSOR_RULES_SOURCE 或 clone ~/Projects/cursor-rules。"
  echo "$SYNC_NOTE" >>"$LOG_FILE" 2>&1 || true
else
  # 預設不 pull；僅當 CURSOR_RULES_GIT_PULL=1
  if [[ "${CURSOR_RULES_GIT_PULL:-0}" == "1" ]]; then
    if [[ -d "$SOURCE/.git" ]]; then
      if git -C "$SOURCE" pull --ff-only >>"$LOG_FILE" 2>&1; then
        PULL_NOTE="git pull --ff-only: ok"
      else
        PULL_NOTE="git pull --ff-only: failed (continued without blocking)"
        STATUS="warn"
      fi
    else
      PULL_NOTE="git pull: skipped (source is not a git repo)"
      STATUS="warn"
    fi
  fi

  if bash "$SYNC_SH" --source "$SOURCE" "$PROJECT_ROOT" >>"$LOG_FILE" 2>&1; then
    SYNC_NOTE="sync-cursor-rules.sh: ok → $PROJECT_ROOT"
  else
    SYNC_NOTE="sync-cursor-rules.sh: failed (see .cursor/hooks/last-sync-cursor-rules.log)"
    STATUS="error"
  fi
fi

CONTEXT=$(cat <<EOF
[cursor-rules sync on sessionStart]
status: ${STATUS}
${PULL_NOTE}
${SYNC_NOTE}
source: ${SOURCE}
不同步: AGENTS.md / CLAUDE.md / .cursor/agents/ / rules/project/；不覆寫 hooks.json；ci.mdc 預設保留。
若專案有 stub／專案版 handoff：請跑 Sync 後檢查清單（scripts/SYNC-CURSOR-RULES.md）。
Hosted Cloud Agent 不會跑此 hook；請依 project kickoff 規則手動或自覺執行 sync。
EOF
)

ESCAPED=$(json_escape "$CONTEXT")
printf '{"additional_context":"%s"}\n' "$ESCAPED"
exit 0

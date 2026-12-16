# 開工前 Cursor Rules 同步（已安裝）

依上游 `klaudia1209teleworker/cursor_rule` → `templates/consumer-sync/`（2026-12-02）。

## 已安裝路徑

| 路徑 | 說明 |
|------|------|
| `.cursor/hooks/sync-cursor-rules-on-start.sh` | sessionStart wrapper（+x） |
| `.cursor/hooks.json` | 由 fragment 新建（先前無 hooks） |
| `.cursor/rules/project/000-sync-cursor-rules-on-start.mdc` | Soft kickoff（sync 不覆寫 project/） |
| `package.json` → `sync:cursor-rules` | 手動別名 |

## 預設行為

- `CURSOR_RULES_SOURCE`＝`$HOME/Projects/cursor-rules`
- `CURSOR_RULES_GIT_PULL` **關閉**（未設為 1）
- 不覆寫：`AGENTS.md`、`.cursor/agents/`、`rules/project/`、既有 `claude-design/ci.mdc`、本專案 `hooks.json`

## 驗證

```bash
# hook（fail-open，輸出 additional_context JSON）
echo '{}' | .cursor/hooks/sync-cursor-rules-on-start.sh
# 或
npm run sync:cursor-rules
# 看 log
cat .cursor/hooks/last-sync-cursor-rules.log
```

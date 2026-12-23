#!/usr/bin/env bash
# Cập nhật bản agent AICDS ĐÃ CÀI trên máy chủ (vd: NeonMon Hub) tại đúng chỗ đang chạy.
# Không đụng danh sách site, mật khẩu, cấu hình Hub hay connector khác. Có sao lưu để quay lại.
#   bash update-server.sh <file agent .zip hoặc URL https>     # cập nhật
#   bash update-server.sh --check                              # chỉ xem, không sửa
set -euo pipefail

PLUGIN="ai-content-draft-studio"
ROOTS="${AICDS_SEARCH_ROOTS:-$HOME /home /opt /srv /app /usr/local /var/lib /data}"
SRC="${1:-}"
[[ -n "$SRC" ]] || { echo "Cách dùng: bash update-server.sh <file.zip | https://...> hoặc --check" >&2; exit 2; }
command -v node >/dev/null || { echo "❌ Không thấy node trên máy chủ." >&2; exit 1; }

version_of() { sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$1/.codex-plugin/plugin.json" 2>/dev/null | head -1; }

found=()
while IFS= read -r f; do
  d="$(cd "$(dirname "$f")/.." && pwd -P)"
  [[ -f "$d/.codex-plugin/plugin.json" && -f "$d/server/client.mjs" ]] || continue
  [[ " ${found[*]-} " == *" $d "* ]] || found+=("$d")
done < <(for r in $ROOTS; do [[ -d "$r" ]] && find "$r" -xdev -path "*/$PLUGIN/server/index.mjs" -not -path '*/aicds-backup/*' 2>/dev/null || true; done)

echo "Bản AICDS tìm thấy (tài khoản $(id -un)):"
for d in ${found[@]+"${found[@]}"}; do
  w="ghi được"; [[ -w "$d" && -w "$d/server" ]] || w="KHÔNG có quyền ghi"
  echo "  $d · v$(version_of "$d") · $w"
done
[[ ${#found[@]} -gt 0 ]] || { echo "  (không có) → Chưa sửa gì. Gửi lại kết quả này." ; exit 1; }
[[ "$SRC" == "--check" ]] && exit 0

for d in "${found[@]}"; do
  [[ -w "$d" && -w "$d/server" && -w "$(dirname "$d")" ]] || { echo "❌ Không ghi được $d. Chưa sửa gì." >&2; exit 1; }
done

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
if [[ "$SRC" == https://* ]]; then curl -fsSL "$SRC" -o "$tmp/agent.zip"; else cp "$SRC" "$tmp/agent.zip"; fi
if command -v unzip >/dev/null; then unzip -q "$tmp/agent.zip" -d "$tmp/x"; else python3 -m zipfile -e "$tmp/agent.zip" "$tmp/x"; fi
new="$tmp/x/$PLUGIN-agent/plugins/$PLUGIN"
[[ -f "$new/server/index.mjs" ]] || { echo "❌ File zip không phải gói agent AICDS. Chưa sửa gì." >&2; exit 1; }
for f in "$new"/server/*.mjs "$new"/bin/*.mjs; do node --check "$f"; done
ver="$(version_of "$new")"

backup="$HOME/aicds-backup/$(date +%Y%m%d-%H%M%S)"; mkdir -p "$backup"
i=0
for d in "${found[@]}"; do
  i=$((i + 1)); cp -a "$d" "$backup/$i"; printf '%s\t%s\n' "$i" "$d" >> "$backup/paths.tsv"
done
# Skill Claude Code của các tài khoản mà người chạy script ghi được (chạy bằng sudo thì gồm cả tài khoản của Hub).
skills=()
for h in "$HOME" ${AICDS_SKILL_HOMES:-/home/*}; do
  k="$h/.claude/skills/aicds-seo-writer"
  [[ -d "$k" && ! -L "$k" && -w "$k" && -w "$(dirname "$k")" && " ${skills[*]-} " != *" $k "* ]] && skills+=("$k")
done
i=0
for k in ${skills[@]+"${skills[@]}"}; do i=$((i + 1)); cp -a "$k" "$backup/skill-$i"; printf 'skill-%s\t%s\n' "$i" "$k" >> "$backup/paths.tsv"; done

# Giữ nguyên chủ sở hữu và quyền của bản cũ, để Hub vẫn đọc được khi chạy bằng sudo.
put() { # nguồn, đích
  rm -rf "$2.new"; cp -R "$1" "$2.new"
  if [[ "$(id -u)" == 0 && -e "$2" ]]; then chown -R "$(stat -c '%u:%g' "$2")" "$2.new"; fi
  if [[ -e "$2" ]]; then find "$2.new" -type d -exec chmod "$(stat -c %a "$2")" {} +; fi
  chmod -R u+rwX,go+rX "$2.new"
  rm -rf "${2:?}"; mv "$2.new" "$2"
}

for d in "${found[@]}"; do
  for part in server bin skills .codex-plugin; do
    put "$new/$part" "$d/$part"
  done
  echo "✅ $d → v$(version_of "$d")"
done
for k in ${skills[@]+"${skills[@]}"}; do put "$new/skills/aicds-seo-writer" "$k"; echo "✅ Skill $k → v$ver"; done

# Hỏi thẳng MCP vừa cập nhật xem có công cụ mới chưa (không gọi tới website nào).
for d in "${found[@]}"; do
  out="$( (printf '%s\n' '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"check","version":"1"}}}' '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}'; sleep 2) | node "$d/server/index.mjs" 2>/dev/null || true)"
  if grep -q aicds_check_topic <<<"$out"; then echo "✅ MCP chạy, đã có công cụ kiểm tra trùng chủ đề"; else echo "⚠️  MCP ở $d chưa trả lời đúng. Bản cũ nằm ở $backup"; fi
done
echo "Sao lưu bản cũ: $backup"
zips="$(for r in $ROOTS; do [[ -d "$r" ]] && find "$r" -xdev -name "$PLUGIN-agent*.zip" 2>/dev/null || true; done | sort -u)"
[[ -z "$zips" ]] || { echo "ℹ️  Hub có thể cài lại từ các file zip này khi bấm “Cài / cập nhật agent”:"; echo "$zips" | sed 's/^/   /'; }

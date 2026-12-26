#!/usr/bin/env bash
# 把弱口令字典打成可发布的制品：`wist-weak-passwords-<version>.tar.gz`
#
# 包布局（与其它 wist 制品同一约定：顶层一层同名目录）：
#   wist-weak-passwords-<version>/
#     weak-passwords.txt
#     manifest.json
#
# 用法：
#   ./scripts/package.sh                 # 版本取自 version.txt
#   ./scripts/package.sh --version 0.1.0
#   ./scripts/package.sh --out dist
#   ./scripts/package.sh --dry-run       # 只打印会做什么，不落盘
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${ROOT}/dist"
VERSION=""
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="${2:-}"; shift 2 ;;
    --out) OUT="${2:-}"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) sed -n '2,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "未知参数：$1（--help 看用法）" >&2; exit 2 ;;
  esac
done

[[ -f "${ROOT}/weak-passwords.txt" ]] || { echo "缺少 weak-passwords.txt" >&2; exit 2; }
if [[ -z "${VERSION}" && -f "${ROOT}/version.txt" ]]; then
  VERSION="$(tr -d '[:space:]' < "${ROOT}/version.txt")"
fi
[[ -n "${VERSION}" ]] || { echo "版本为空：version.txt 缺失或为空，用 --version 指定" >&2; exit 2; }

PACKAGE="wist-weak-passwords-${VERSION}"
TARBALL="${OUT}/${PACKAGE}.tar.gz"

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d' ' -f1
  else
    shasum -a 256 "$1" | cut -d' ' -f1
  fi
}

if [[ "${DRY_RUN}" -eq 1 ]]; then
  echo "[dry-run] 不去写盘。会做的事："
  echo "  版本      ${VERSION}"
  echo "  顶层目录  ${PACKAGE}/"
  echo "  内容      weak-passwords.txt + manifest.json"
  echo "  产物      ${TARBALL}"
  echo "            ${TARBALL}.sha256"
  exit 0
fi

STAGE="$(mktemp -d)"
trap 'rm -rf "${STAGE}"' EXIT
DEST="${STAGE}/${PACKAGE}"
mkdir -p "${DEST}"
cp "${ROOT}/weak-passwords.txt" "${DEST}/weak-passwords.txt"

python3 - "${DEST}" "${VERSION}" <<'PY'
import hashlib, json, pathlib, sys
from datetime import datetime, timezone

dest = pathlib.Path(sys.argv[1])
version = sys.argv[2]
data = (dest / "weak-passwords.txt").read_bytes()
entries = 0
seen = set()
for line in data.decode("utf-8").splitlines():
    line = line.strip()
    if line and not line.startswith("#") and line not in seen:
        seen.add(line)
        entries += 1
manifest = {
    "name": "wist-weak-passwords",
    "version": version,
    "created_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "entries": entries,
    "files": {"weak-passwords.txt": hashlib.sha256(data).hexdigest()},
    "source": {
        "name": "SecLists",
        "component": "Passwords/Common-Credentials/xato-net-10-million-passwords-10000.txt",
        "commit": "c205c36a445bff37f8e58a9ec829105cd4975c58",
        "url": "https://github.com/danielmiessler/SecLists/blob/c205c36a445bff37f8e58a9ec829105cd4975c58/Passwords/Common-Credentials/xato-net-10-million-passwords-10000.txt",
        "license": "MIT",
    },
}
(dest / "manifest.json").write_text(
    json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
)
print(f"  manifest.json  entries={entries} sha256={manifest['files']['weak-passwords.txt']}")
PY

mkdir -p "${OUT}"
rm -f "${TARBALL}" "${TARBALL}.sha256"
tar -czf "${TARBALL}" -C "${STAGE}" "${PACKAGE}"
SHA="$(sha256_of "${TARBALL}")"
printf '%s  %s\n' "${SHA}" "$(basename "${TARBALL}")" > "${TARBALL}.sha256"
echo "已打包 → ${TARBALL}"
echo "  顶层目录  ${PACKAGE}/"
echo "  条目数    $(tar -tzf "${TARBALL}" | wc -l | tr -d ' ')"
echo "  摘要      $(cat "${TARBALL}.sha256")"

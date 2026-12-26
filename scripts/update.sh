#!/usr/bin/env bash
# 从 SecLists 重新生成 weak-passwords.txt：固定 commit，校验上游文件 sha256。
#
# 来源：SecLists（MIT）Passwords/Common-Credentials/xato-net-10-million-passwords-10000.txt
# 它是 xato-net 1,000 万条唯一口令里**按出现频率从高到低**取前 10,000 条，
# 因此条目序号就是“常见弱口令第 N 名”（报告里的脱敏提示用这个排名）。
#
# 用法：
#   ./scripts/update.sh          # 下载 → 校验 sha256 → 覆盖 weak-passwords.txt
#   ./scripts/update.sh --check  # 只校验本地 weak-passwords.txt 是否就是固定版本
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UPSTREAM_PATH="Passwords/Common-Credentials/xato-net-10-million-passwords-10000.txt"
COMMIT="c205c36a445bff37f8e58a9ec829105cd4975c58"
EXPECTED_SHA="c63d5e4ccc31344d662583cc39ca4bd5bd20517ff1d24501f0c4e0c22d9b722a"
DEST="${ROOT}/weak-passwords.txt"

MODE="update"
case "${1:-}" in
  "" ) ;;
  --check) MODE="check" ;;
  -h|--help) sed -n '2,14p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) echo "未知参数：$1（--help 看用法）" >&2; exit 2 ;;
esac

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d' ' -f1
  else
    shasum -a 256 "$1" | cut -d' ' -f1
  fi
}

if [[ "${MODE}" == "check" ]]; then
  [[ -f "${DEST}" ]] || { echo "缺少 weak-passwords.txt" >&2; exit 2; }
  ACTUAL="$(sha256_of "${DEST}")"
  if [[ "${ACTUAL}" == "${EXPECTED_SHA}" ]]; then
    echo "OK  weak-passwords.txt 与 SecLists@${COMMIT:0:12} 一致（sha256=${ACTUAL}）"
    exit 0
  fi
  echo "不一致：实际 ${ACTUAL}，期望 ${EXPECTED_SHA}" >&2
  echo "运行 ./scripts/update.sh 重新生成" >&2
  exit 1
fi

# 多个下载通道：raw.githubusercontent.com 在国内常被 DNS 拦截，因此允许镜像兜底；
# 无论走哪条通道，最终都按固定 commit 的 sha256 校验，内容不同就拒绝。
URLS=(
  "https://raw.githubusercontent.com/danielmiessler/SecLists/${COMMIT}/${UPSTREAM_PATH}"
  "https://cdn.jsdelivr.net/gh/danielmiessler/SecLists@${COMMIT}/${UPSTREAM_PATH}"
  "https://gh-proxy.com/https://raw.githubusercontent.com/danielmiessler/SecLists/${COMMIT}/${UPSTREAM_PATH}"
)

TMP="$(mktemp)"
trap 'rm -f "${TMP}"' EXIT
DOWNLOADED=0
for URL in "${URLS[@]}"; do
  echo "尝试下载：${URL}"
  if curl -fsSL --connect-timeout 10 --max-time 90 "${URL}" -o "${TMP}"; then
    ACTUAL="$(sha256_of "${TMP}")"
    if [[ "${ACTUAL}" == "${EXPECTED_SHA}" ]]; then
      DOWNLOADED=1
      break
    fi
    echo "  sha256 不符（实际 ${ACTUAL}），换下一个通道" >&2
  else
    echo "  下载失败，换下一个通道" >&2
  fi
done
[[ "${DOWNLOADED}" -eq 1 ]] || {
  echo "所有通道都失败：无法取得固定 commit ${COMMIT} 的字典" >&2
  exit 1
}

cp "${TMP}" "${DEST}"
echo "已更新 weak-passwords.txt（$(wc -l < "${DEST}" | tr -d ' ') 行）"
echo "  source  SecLists ${UPSTREAM_PATH}"
echo "  commit  ${COMMIT}"
echo "  sha256  ${EXPECTED_SHA}"
echo "  license MIT"

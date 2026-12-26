#!/usr/bin/env bash
# 校验打包产物：顶层目录名、manifest 字段、有效条目数、字典 sha256 与 package 内一致。
#
# 用法：./scripts/verify-package.sh dist/wist-weak-passwords-0.1.0.tar.gz 0.1.0
set -euo pipefail

TARBALL="${1:-}"
VERSION="${2:-}"
[[ -f "${TARBALL}" ]] || { echo "找不到打包产物：${TARBALL:-<空>}" >&2; exit 2; }
[[ -n "${VERSION}" ]] || { echo "缺少期望版本号" >&2; exit 2; }

python3 - "${TARBALL}" "${VERSION}" <<'PY'
import hashlib
import json
import pathlib
import sys
import tarfile

tarball = pathlib.Path(sys.argv[1])
version = sys.argv[2]
prefix = f"wist-weak-passwords-{version}/"
expected_manifest = prefix + "manifest.json"
expected_dict = prefix + "weak-passwords.txt"

with tarfile.open(tarball, "r:gz") as tf:
    members = {member.name: member for member in tf.getmembers() if member.isfile()}
    missing = [name for name in (expected_manifest, expected_dict) if name not in members]
    if missing:
        raise SystemExit(f"产物缺少条目：{missing}")
    manifest = json.loads(tf.extractfile(members[expected_manifest]).read())
    data = tf.extractfile(members[expected_dict]).read()

actual_sha = hashlib.sha256(data).hexdigest()
entries = 0
seen = set()
for line in data.decode("utf-8").splitlines():
    line = line.strip()
    if line and not line.startswith("#") and line not in seen:
        seen.add(line)
        entries += 1

checks = [
    ("name", manifest.get("name"), "wist-weak-passwords"),
    ("version", manifest.get("version"), version),
    ("entries", manifest.get("entries"), entries),
    ("files.weak-passwords.txt", manifest.get("files", {}).get("weak-passwords.txt"), actual_sha),
    ("source.name", manifest.get("source", {}).get("name"), "SecLists"),
    ("source.license", manifest.get("source", {}).get("license"), "MIT"),
]
errors = [f"{key}: 实际 {actual!r}，期望 {want!r}" for key, actual, want in checks if actual != want]
if errors:
    raise SystemExit("产物校验失败：\n  " + "\n  ".join(errors))

print(f"OK  {tarball.name} version={version} entries={entries} sha256={actual_sha}")
PY

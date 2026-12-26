# 更新日志

本文件记录 `wist-weak-passwords` 的所有重要变更。格式遵循 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，
版本号遵循[语义化版本](https://semver.org/lang/zh-CN/)。

## [Unreleased]

### 新增

- CI / Release 工作流（校验固定字典、打包并上传 GitHub Release）与 `scripts/verify-package.sh`；
- MIT `LICENSE`（含 SecLists 字典来源与许可声明）。

### 变更

- 字典换成成熟来源：SecLists（MIT）`Passwords/Common-Credentials/xato-net-10-million-passwords-10000.txt`
  （固定 commit `c205c36a`），上游 10,000 行（有效条目 9,999 条）按出现频率从高到低排列；`scripts/update.sh`
  负责重新生成并校验 sha256，`manifest.json` 记录 `source`（commit / 组件 / 许可）。

## [0.1.0] - 2026-12-26

### 新增

- 首个版本：`weak-passwords.txt` 常见弱口令字典（一行一条、`#` 注释忽略）；
- `scripts/package.sh`：产出 `wist-weak-passwords-<版本>.tar.gz`（含 `manifest.json` 逐文件 sha256）
  与 `.sha256`；
- 与 `wist-knowledge` 解耦：字典作为独立制品从中心发布，经 `push-weak-password-dictionary`
  下发到网关，agentd `weak-passwords` 调查按 sha256 拉取。

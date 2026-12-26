# wist-weak-passwords

wist 的**独立弱口令字典库**（制品：`wist-weak-passwords-<版本>.tar.gz`）。

与 `wist-knowledge` 分开：字典有自己的发布节奏与归属，不随采集目录/模板一起发版。
经中心 `wist-weak-passwords` 组件发布，由 `push-weak-password-dictionary` 计划下发到网关；
agentd 的 `weak-passwords` 调查启动时向网关拉取（`weak-password-dictionary:poll`），
只在本机与 `/etc/shadow` 哈希比对。

## 文件

| 文件 | 作用 |
| --- | --- |
| `weak-passwords.txt` | 字典正文：每行一个候选口令；按文件顺序比对（靠前的更常见） |
| `manifest.json`（包内生成） | 包自描述：`name` / `version` / `entries` / `files{weak-passwords.txt: sha256}` / `source` |
| `scripts/update.sh` | 从固定 commit 的 SecLists 重新生成字典并校验 sha256（`--check` 只校验不写） |
| `scripts/verify-package.sh` | 校验打包产物：顶层目录、manifest 字段、有效条目数、字典 sha256 |

字典的身份 = 文件字节的 sha256；报告与下发都按它判新旧，不另设内容版本键。
制品自身的 `version`（包名与 `manifest.json`）随 `:poll` 响应和报告
`weak-passwords.dictionary` 行透传。

## 来源与许可

字典正文是 [SecLists](https://github.com/danielmiessler/SecLists)（MIT License）的
`Passwords/Common-Credentials/xato-net-10-million-passwords-10000.txt`，
取 xato-net 1,000 万条唯一口令中**按出现频率从高到低**前 10,000 条
（上游文件含 1 个空行，有效条目 9,999 条），所以条目序号即“常见弱口令第 N 名”。

- 固定 commit：`c205c36a445bff37f8e58a9ec829105cd4975c58`
- 上游文件 sha256：`c63d5e4ccc31344d662583cc39ca4bd5bd20517ff1d24501f0c4e0c22d9b722a`
- 更新：`./scripts/update.sh`（多通道下载，最终按上面 sha256 校验）

> 字典正文保持与上游字节一致（不加头注释），便于用 sha256 直接核对来源。

## 打包

```sh
./scripts/package.sh                # 版本取自 version.txt → dist/wist-weak-passwords-<版本>.tar.gz
./scripts/package.sh --dry-run      # 只打印会做什么，不落盘
```

产物：`dist/wist-weak-passwords-<版本>.tar.gz` 与同名 `.sha256`；顶层一层
`wist-weak-passwords-<版本>/`（中心按目录名/文件名识别组件与版本）。

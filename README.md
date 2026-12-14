# Maven Cleaner

适用于 Windows 的 Maven 本地仓库清理脚本。把一个 BAT 文件放进仓库根目录，就能双击清理下载状态标记、传输临时文件和仓库元数据。也可以先预览，再决定是否清理。

## 快速开始

1. 下载 [`mavencleaner.bat`](./mavencleaner.bat)，放到 Maven 本地仓库根目录，例如 `D:\repo`。如果你的仓库使用默认位置，通常是 `%USERPROFILE%\.m2\repository`。
2. 可以在 CMD 中先预览。命令里的路径换成 BAT 的实际位置。

   ```bat
   "D:\repo\mavencleaner.bat" --preview
   ```

3. 确认清单后，关闭正在使用该仓库的 Maven 构建，再双击 BAT 或传入 `--clean`。在资源管理器双击时结果窗口会等待按键。在 CMD 或 PowerShell 中运行时，结果输出后直接返回。

脚本需要 Windows 自带的 CMD 和 Robocopy。下面的示例假设 CMD 已进入 BAT 所在目录。在 PowerShell 中请用 `.\` 前缀，例如 `.\mavencleaner.bat --preview`。

## 调用示例

| 用途 | 命令 |
| --- | --- |
| 查看帮助 | `mavencleaner.bat --help` |
| 列出待清理文件和分类数量 | `mavencleaner.bat --preview` |
| 执行清理 | `mavencleaner.bat --clean` |
| 只清理下载状态标记 | `mavencleaner.bat --retry-only` |
| 预览指定远程仓库的元数据 | `mavencleaner.bat --preview --repo-id company-nexus` |
| 清理并追加默认日志 | `mavencleaner.bat --clean --log` |
| 预览并把日志写到相对路径 | `mavencleaner.bat --preview --log ".\logs\preview.log"` |
| 预览并把日志写到绝对路径 | `mavencleaner.bat --preview --log "D:\logs\preview.log"` |
| 用短选项预览后直接返回 | `mavencleaner.bat -p -n` |
| 用快捷方式打开帮助并等待按键 | `mavencleaner.bat -h --pause` |

`company-nexus` 是示例仓库 ID。用 `--repo-id` 清理时，范围是该 ID 对应的元数据和校验文件。

## 清理范围

默认从 BAT 所在目录递归扫描这些文件。扫描会跳过目录联接和目录符号链接。

- `*.lastUpdated`
- `aether-*-in-progress`
- `_remote.repositories` 和 `_maven.repositories`
- `resolver-status.properties`
- `maven-metadata-nexus.xml` 及其 `.md5`、`.sha1`、`.sha256`、`.sha512` 校验文件

日常遇到依赖下载失败，可以先用 `--retry-only --preview` 核对下载状态标记。完整模式也会删除仓库来源记录，适合需要重置这些记录的场景。预览和清理都会按文件类型汇总。删除失败会列出完整路径，脚本继续处理其余文件并返回退出码 `0`。

## 日志

传入 `--log` 后，日志以 UTF-8 追加。省略文件参数时写到 BAT 旁的 `mavencleaner.log`。相对路径以命令启动时所在的目录为准，支持 `.\` 和 `..\`。脚本会尝试创建缺失的父目录。

日志记录运行时间、操作模式、清理范围、仓库路径、分类汇总和遇到的错误。写入失败会在控制台显示。

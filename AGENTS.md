# 仓库说明

**当前维护方针（D-092，2026-11-03）：恢复接收功能需求与维护者开发，恢复公开直播回放维护。用户可以提交功能请求，不要求先提供PR；采纳、设计、实现和发布仍按验证结果推进。先读 [维护方针](MAINTENANCE.md)。此前D-088冻结及D-089至D-091的本轮限定限制已由本次直接指令覆盖；历史记录保留。**

纯粹直播（Pure Live）4.x：在 3.x（`v3.2.11`）的代码上重构的第三方直播聚合应用。4.0.0（Android）已发布。

**文档入口：[docs/README.md](docs/README.md)。** 进度看 [docs/STATUS.md](docs/STATUS.md)，做法看 [docs/PROCESS.md](docs/PROCESS.md)，决定看 [docs/DECISIONS.md](docs/DECISIONS.md)。全部任务登记在 [docs/tasks.toml](docs/tasks.toml)，分成 20 组（字母 A～Z，界面设计 A 排第一）。

## 接到一个任务时

1. 在 [docs/STATUS.md](docs/STATUS.md) 或 [docs/TASKS.md](docs/TASKS.md) 找到任务编号（例如 `A07.13`），读它文件夹里的 `brief.md`（任务书）、`README.md`（设计或说明）、`record.md`（记录）。
2. 读 [docs/PROCESS.md](docs/PROCESS.md)：分阶段做（第 5 节）、新功能（第 6 节）、合并审查（第 8 节）、规则汇总（第 14 节）。
3. 读规范：[docs/specs/ENGINEERING.md](docs/specs/ENGINEERING.md)，界面任务再读 [docs/specs/UI.md](docs/specs/UI.md)。
4. 在自己的分支上做（`ai/<任务编号>` 或本机工作区），提交信息以 `[<任务编号>]` 开头；不推 master。
5. 做不完时按 PROCESS 第 5.2 节停下：提交、在 `record.md` 写“停在哪”、更新登记表。

## 目录

- `apps/pure_live`：应用（Android、Windows、电视模式；Linux 工程还没生成，见 X02.1）。
- `packages/`：`live_core`（平台）、`live_net`（网络）、`live_danmaku`（弹幕）、`live_media`、`live_player`（播放）、`live_record`（录制）、`live_store`（存储和迁移）、`live_ui`（设计系统）、`live_iptv`、`live_cast`、`live_vod`。分层和依赖方向见 [docs/specs/ENGINEERING.md](docs/specs/ENGINEERING.md) 第 4 节。
- `tools/gate/`：门禁；`tools/docs/`：文档生成和检查；`tools/ui/`：清点和效果图工具；`tools/check_latest/`：工具链检查；`tools/ffmpeg_kit/`：录制用的 FFmpeg 包；`tools/timeshift/`：时间炸弹检查；`tools/brotli/`：Brotli 测试向量生成；`tools/live_cli/`：平台巡检；`tools/device/`：真机点按和截图（带前台检查）；`tools/coverage/`：测试覆盖率。
- `assets/version.json`、`assets/releases.json`：已安装的 3.x 从 master 读取检查更新，只在发布时修改，不能删。

## 必须遵守

- 3.x 是功能和操作习惯的基线；先找根因再改；各处一致（同一个功能各布局是同一个组件）。
- 用户看得到的文字一律中文（`apps/pure_live/assets/translations/zh.json` 和 `en.json` 都加，按键名排序，4 空格缩进）；代码、注释、提交信息用英文。
- 推送前 `bash tools/gate/gate.sh --all` 必须通过（日志里有 `gate: passed`）；不强推；版本号只在发布时改。
- 只在本机构建；签名文件和密钥不进 git；不把真实 Cookie、账号、客户端地址写进仓库。
- 不碰用户的 3.x 安装和数据（手机上的 `com.mystyle.purelive`、Windows 上 `D:\Soft` 下的安装）；测试包是 `com.mystyle.purelive.v4dev`。
- 测试里的定时器至少 1 秒；测试不访问真实平台。
- 改了任务状态就改 [docs/tasks.toml](docs/tasks.toml) 并运行 `python3 tools/docs/docs.py`。

---

## 本仓库信息
- 默认分支：`master`；候选包名：`com.mystyle.purelive.candidate`；签名证书 SHA-256：`2e2c85fa3dbd8bf576733936ac3070b49a32ed75215bb0ce3c6fb68a7b1a6768`
- 构建工作流：`Candidate Android (merge follows)`、`Candidate Windows (merge follows)` 等
- 当前稳定版：`v2026.11.30`（Android）、`v2026.11.19`（Windows）
- 与前面旧说明冲突时以本节为准：允许并优先使用 GitHub Actions 云端构建；提交信息、PR、Release、Actions 标题用中文；不碰手机上 3.x 正式版的数据。

# AI 协作与发布规则（用户 2026-12-24 定稿，优先级最高）

本文件面向所有会修改本仓库的 AI（WorkBuddy、Codex、Claude、Cursor、Copilot 等）。动手前先读完；与仓库里其他说明冲突时，以本节为准。

## 1. 语言与标题
- 所有给人看的文字一律用简体中文：commit 首行、PR 标题与说明、Release 标题与正文、Actions 的 `name` 与 `run-name`、构建摘要、附件说明。
- 不允许英文标题、英文模板、未替换的占位符（例如 `$VERSION`）。
- 代码、注释、日志可以保持英文；文件名用英文 + 数字 + 连字符，避免中文路径。
- 提交信息格式：`类型: 中文一句话`（如 `fix: 修复评论回复楼主判断`）。

## 2. 构建与发布（先验证，后发布）
- 构建工作流只把安装包上传到 Actions artifact，**禁止构建成功就自动创建或更新 Release**。
- 只有用户明确说“这次实机验证合格”后，才运行「发布已验收的构建到 Release」工作流（或由用户确认后手动发布），填写已验证的 Actions 运行网址里的数字和中文说明。
- Release 只保留每个修改阶段的稳定最终版；中间试验版、诊断版、失败版不发 Release（留在 Actions 或清理）。
- Tag 格式：`vYYYY.MM.DD`；同一天第二个用 `-2`、`-3`。标题格式：`vYYYY.MM.DD · 中文一句话`。
- Release 正文固定包含：本次改动 / 下载哪个 / 安装说明（含覆盖安装与回退）/ 验证信息（来源构建、APK SHA-256、签名证书 SHA-256、与上一版对比链接）。
- 稳定版 Release 一律 `prerelease=false`，并把最新稳定版设为 latest；不要删除用户确认保留的阶段稳定版。

## 3. 安卓覆盖安装
- 同一仓库的所有安卓构建必须保持：同一包名（applicationId）、同一签名证书、同一固定 versionCode 与固定 versionName。
- 签名密钥只能从 Actions Secrets / 缓存恢复；禁止自动生成新密钥，禁止回退到 debug 签名；取不到密钥就让构建失败。
- 构建后必须用 apksigner 校验证书 SHA-256 与记录一致。
- 构建标识（日期、构建号、commit）只放 APK 文件名、Release 标题和说明，不要写进 versionCode。
- 未经用户明确要求，不要改包名、签名或版本号策略。

## 4. 分支与 PR
- 不要留下无用途的旧分支。一个任务用短分支（`feat/xxx`、`fix/xxx`）或按用户要求直接在默认分支小步提交；完成后必须合并并删除临时分支。
- 清理任何分支、删除任何 Release 或标签之前，先用中文说明它是干什么的，等用户确认后再删。
- 默认分支保持可构建、可发布；不要把实验提交堆在默认分支。
- PR 说明用中文三段：改了什么 / 为什么 / 怎么验证。

## 5. Actions 规范
- workflow 的 `name` 用中文；顶层加 `run-name`（含中文备注 + 构建编号）；`workflow_dispatch` 的 inputs 写中文说明。
- 步骤名、构建摘要用中文；artifact 名带固定版本和构建号，避免同名。
- 最终下载统一走 Release；Actions artifact 只用于实机验证，不能当作长期下载入口。

## 6. 上游与本地资源
- 未经用户明确要求，不要自动同步或合并上游，也不要 push 到上游仓库。
- 遵守本地磁盘红线：不要 clone 整个仓库、不要下载大文件或大依赖到本地；读文件走 GitHub API，构建全部在 GitHub Actions 云端完成。
- 不要把 token、密码、keystore 写进仓库、日志或回复。

## 7. 不确定就问
- 有任何不确定，先向用户求证；一次只问一个问题；不要猜。

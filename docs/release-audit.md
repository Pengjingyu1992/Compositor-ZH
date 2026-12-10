# 发布审查 / Release review

## 1.4.8 build 40.65 / 2026-12-10

- 发布标签：`v1.4.8-zh.12`。从独立暂存的公开基线叠加本机 macOS 变更并重建；没有纳入本机 Windows 目录的删除状态，也不改写既有历史。
- 审查当前候选源码、签名应用、解压包和新增图片。检查常见凭据、私钥、硬编码私人目录、意外的本机生成文件和 PNG 文字／EXIF 元数据。原图、作品、偏好、近期文件、恢复副本、缓存、临时目录和测试日志不随发布。
- README 图标来自实际应用包；启动页及深浅工作区使用同版已安装应用截图，只使用单独制作的公开虚构示例。截图没有截入其他应用、系统桌面或私人资料。
- 此次只打包 macOS Apple Silicon。系统最低要求 macOS 26；包体为临时签名，未作 Apple Developer ID 公证。独立复核版本、架构、ZIP、SHA-256 和严格签名。先前本机渲染检查不等同本次全量 Xcode／实体外设验收。保留上游及第三方署名。

This macOS-only release stages verified macOS changes onto the public baseline, with current application screenshots rendered from a purpose-made demo. Existing Windows code, packages, and upstream credits are retained. No private sample files, local configurations, recovery data or logs are included.

## 1.4.8 build 40.41 / 2026-10-25

- 发布标签：`v1.4.8-zh.9`。工作区、工具参数栏、导航与预览改用 AppKit 原生语义颜色；CPU／GPU 画布周围颜色一致。作品像素、sRGB 显示／编辑管线、PNG 原图保留、拖放及文件格式保持原有语义。本次只发布 macOS 包。
- 完整候选 Git 树 523 个文件（含既有的 73 个 Windows 文件）与已安装应用 12 个文件已扫描：常见凭据、私钥、凭据网址、硬编码凭据和个人主目录路径均无命中；额外个人文本检查无候选。一个邮箱候选来自依赖锁文件中的第三方公开元数据。仓库 PNG 未发现文本、EXIF 或时间戳附加块。技术注释、许可及原作者致谢保留。
- 本机可达的 2,462 个历史文件对象使用同组凭据／私人路径规则扫描，0 命中；浅克隆之外的远端历史未覆盖。保留既有提交及已获接受的作者信息，不改写历史；待上传的两个功能／验收提交均使用 GitHub noreply 邮箱。
- 个人照片、作品、截图、恢复项目、偏好、客户端配置和密钥、系统 ICC／字体文件、构建日志、临时包与备份不进入发行树。本机 Windows 文件删除状态不提交，原有 Windows 源码及发行包保留。
- 既有定向验收见 [原生外观说明](native-appearance-color.md)：主题／滤镜 38 项、编辑器 78 项、快捷键 900 项通过；互传 79 项通过，1 项独立 CLI 窗口激活断言因系统拒绝激活而跳过。安装版 Delete／撤销经过窗口操作验证。本轮不重跑功能测试或完整 Xcode 套件，云端打包与完整测试结果分开报告。
- 发布时核验源码与标签逐文件一致、ZIP 路径与完整性、版本／arm64 架构、严格代码签名及 SHA-256；云端从标签重建后重新下载正式附件核验。应用要求 macOS 26+、Apple Silicon，临时签名、未经 Apple Developer ID 公证；下载应用无需编译或安装开发工具。`.comp` 继续支持 v1–17，原始 PNG 资源使用 v17，旧版不能读取。

This release publishes macOS 1.4.8 (40.41) as `v1.4.8-zh.9`, using native semantic colors for editor chrome and matching CPU/GPU canvas surrounds without retinting artwork. The complete candidate source tree, installed bundle and locally reachable historical blobs had no matches for the checked credential/private-path rules. The sole email candidate is public dependency metadata. Personal inputs, recovery data, client credentials, system ICC/fonts, raw logs and backups are excluded. Existing history and upstream credits remain intact. Prior targeted and installed-window evidence is referenced rather than rerun; package checks and full-suite CI remain separate. Source, archive, signing, version and downloaded-asset checks accompany publication. Windows sources and releases remain unchanged.

## 1.4.8 build 40.40 / 2026-10-22

- 发布标签：`v1.4.8-zh.8`。新增 PNG 原图互传，修复画布越过窗口边界时的复制拖放，以及接收图层后立即 Delete／撤销；本次只更新 macOS 发行包。
- 完整候选 Git 树 522 个文件（含仓库原有的 73 个 Windows 文件）与已安装应用 12 个文件已扫描：常见凭据、私钥、凭据网址与个人主目录路径均为 0 命中。设备名称候选为公开画布预设；一个邮箱候选是依赖锁文件中的第三方公开联系信息。未发现硬编码凭据或个人文本；仓库 PNG 未发现文本、EXIF 或时间戳附加块。
- 对本机可达的 2,455 个历史文件对象使用同组凭据／私人路径规则检查，0 命中。本地仓库有浅边界，不声明扫描全部远端历史；既有署名、许可和已获接受的历史邮箱保留，不改写历史。待发布的四个功能／验收提交均使用 GitHub noreply 邮箱。
- 个人照片、截图、作品、恢复副本、偏好、客户端配置及密钥、运行日志和本机构建／备份目录均不进入发行树。Windows 在本机的删除状态不提交；Windows 源码及既有发行包保留。
- 既有功能验收见 [PNG 互传验收](image-interchange-validation.md)：最终互传定向检查 80 项，以及较广的 78 项编辑器检查和 900 项快捷键检查通过；最终安装版的两方向真实鼠标拖放与接收 Delete／Undo 已获用户确认。上述是此前验收记录，本轮发布不重跑功能测试或完整 Xcode 套件，也不将隐私／打包校验当作全套测试通过。
- `.comp` 新增 v17 保存原始 PNG，继续读取 v1–16。原图字节保留不代表增加 16 位或宽色域编辑；效果、多层或像素修改仍受现有 8 位渲染管线约束。旧版不能读取 v17，互换项目须使用副本或导出图像。
- 发布时核验 ZIP 路径与完整性、源码逐文件匹配标签、版本／架构、严格签名及 SHA-256；上传后的正式附件另行下载复核。应用要求 macOS 26+、Apple Silicon，使用临时签名，未经 Apple Developer ID 公证。中英文下载、安装、格式兼容说明及原作者致谢保留。

This release publishes macOS 1.4.8 (40.40) as `v1.4.8-zh.8`, adding original-PNG interchange and fixing canvas copy-drags plus immediate Delete/Undo on receipt. The candidate source tree and installed bundle had no matches for the checked credential or private-home-path patterns. Reviewed device names are public canvas presets, and the email candidate belongs to a dependency's public metadata. Locally reachable history was checked with the same rules; no history is rewritten. Personal inputs, projects, recovery data, client credentials and raw logs are excluded. Existing targeted and real-mouse acceptance results are referenced rather than rerun. Source/archive, signing and downloaded-asset verification are separate from full unit-test coverage. Windows sources and releases remain unchanged.

## 1.4.8 build 40.37 / 2026-10-20

- 发布标签：`v1.4.8-zh.7`。包含紧凑工作区、系统／亮／暗外观、实时文档 MCP、滤镜预览取消、按需缩小图缓存，以及工具栏间距、对齐和分割线调整；保留 40.28 的分层 16 位 PSD 导入修复。
- 当前 macOS 源码和已安装应用的常见凭据、私钥、凭据网址与私人主目录路径扫描为 456 个文件、0 命中；额外文本检查未发现本机用户名、个人姓名、邮箱或手机号候选。最终发行树和解压包另行复核。
- 对本地已下载历史中的 2,348 个可达文件对象执行同组凭据／私人路径检查，0 命中。本地克隆仍包含浅边界，因此不声明覆盖所有远端历史。保留既有作者与贡献者署名、许可及已获用户接受的旧提交邮箱；新提交使用 GitHub noreply 身份，不改写历史。
- 个人照片、参考照片原稿、截图、项目、恢复副本、客户端配置与凭据、偏好设置、原始性能记录和构建日志均不进入提交或发行包。公开的合成测试、源代码及文档保留。Windows 目录的本机删除不提交，已有 Windows 源码与发行包保留。
- 已重新构建应用及内置 CLI；265 个冻结应用／构建输入保持一致。候选源码归档 517 个文件逐一匹配 Git 树，解压应用 12 个文件完成隐私检查，两份 ZIP 的完整性、版本／架构、SHA-256 与应用严格签名均通过；未发现图片私人附加元数据。安装包要求 macOS 26+、Apple Silicon，采用临时签名，未经 Apple Developer ID 公证。
- 本地化源码检查：1,553 个候选键，缺失、未译和未解析的运行时表达式均为 0。既有定向验收分批记录在 `macos-40.29-validation.md` 至 `macos-40.36-validation.md`；本次不重新运行本机功能测试或完整 Xcode 套件。上一源码提交的 CLT CI 通过，Xcode 单测作业失败；不能据本轮隐私与打包检查声称全套测试通过。新提交的 CI 单独报告。
- 发布候选 40.36 的云端逐文件编译发现 `MCPSettingsView.swift` 缺少 `UniformTypeIdentifiers` 导入；40.37 补齐该导入，修正源码在 Xcode 中构建的兼容性。40.36 发行退回草稿，旧标签和提交保留，不移动已发布标签。
- 随后的云端构建确认应用模块通过编译；实时 MCP 测试文件另补 `@testable import Compositor`，修复仅测试目标的模块可见性。测试声明与断言未新增或改写；应用源代码和已构建 40.37 包的输入保持一致。
- 中英文 README、安装与连接说明已更新；感谢 Robbie Tilton / Compositor 和 Terry Jia / Pentrado，保留原有 MIT 许可及其他贡献者致谢。

This release publishes macOS 1.4.8 (40.37) as `v1.4.8-zh.7`. Current-source and installed-bundle credential/private-path scans found no matches. The reachable history available in this shallow clone was checked separately; existing contributor metadata is retained and no history rewrite is performed. Personal inputs, client credentials, projects, recovery data and raw local logs are excluded. Packaging checks do not imply that the full Xcode suite passed. Windows sources and packages remain unchanged. Bilingual installation, connection instructions and upstream credits are included.

## 1.4.8 build 40.24 / 2026-10-14

- 发布标签为 `v1.4.8-zh.4`，包含动画 GIF、像素 EPS 和紧凑毛玻璃新建画布界面。发布流程从标签重建应用，并打包相同标签的完整源码与 SHA-256 校验文件。Windows 安装包不随此 macOS 发行更新。
- 当前受版本管理的源码及已安装的 40.24 应用共扫描 482 个文件，常见凭证、私钥、凭证网址和个人绝对路径规则命中为 0。额外检查未发现本机用户名、个人姓名或邮箱的文本记录；图像压缩数据里的短字符串误报已复核。仓库图像没有文本、EXIF 或时间戳附加块；参考图中的 `cICP` / `iDOT` 是图像格式信息。第三方依赖的公开联系邮箱和原作者许可证保留。
- 本次上传范围不含个人照片、基准测试素材/输出、恢复副本、日志、偏好设置或本地构建目录。既有提交历史及邮箱不改写，遵循此前已确认的处理方式；本次文档提交使用 GitHub noreply 身份。
- 本地化检查：1,454 个源码候选键，缺失、未译和未解析均为 0；1,804 项翻译格式检查，0 失败。文档差异和 `git diff --check` 通过。本次不重跑本机完整测试套件。
- 最新功能源码提交 `cc9e7e6e7e3aeec65ab86bc898e56104d2d15e60` 的 [CLT 构建、本地化及编辑命令检查](https://github.com/Pengjingyu1992/Compositor-ZH/actions/runs/38226289087)通过；Xcode 测试目标仍因 `EditableRecoveryRegressionTests.swift` 六处跨 actor 读取 `directory` 而未能编译，完整单元测试未执行。[Windows CI](https://github.com/Pengjingyu1992/Compositor-ZH/actions/runs/38226289106)构建与项目检查通过，文字保存/重开界面冒烟断言失败；不据此发布新的 Windows 安装包。
- 应用要求 macOS 26+ 和 Apple Silicon，采用临时签名、未经 Apple 公证。动画项目使用 `.comp` v16；旧版本无法打开。普通 EPS 导入使用用户独立安装并授权的 Ghostscript，不随应用分发。中英文安装说明和两份上游项目致谢随发行说明提供。

The release uses tag `v1.4.8-zh.4`. Source and installed-bundle privacy scans found no matching credential or private-home-path patterns; personal inputs, recovery files, logs and benchmarks are excluded. Existing history is retained and the new documentation commit uses a GitHub noreply identity. Localization and formatting checks passed. CLT app/command checks passed in CI; the existing Xcode test-target compilation failure and Windows text smoke-test failure remain disclosed. The macOS package is rebuilt from the tag; Windows packages are not updated by this release. Checksums, downloaded archive contents and signatures are verified separately after packaging.

### 正式附件复核 / Published asset verification

- [云端发布流程](https://github.com/Pengjingyu1992/Compositor-ZH/actions/runs/38432078419)全部通过；GitHub 最新稳定版落点已确认为 `v1.4.8-zh.4`。
- 下载正式三个附件后，全部 SHA-256 与 GitHub 资产摘要一致；两份 ZIP 与随附校验文件一致，归档完整性通过，无系统缓存或不安全路径。源码归档的 470 个文件逐一与标签提交 `b9f848fe68e25091c138469142434aa8a1efc335` 内容一致。
- 正式应用 ZIP SHA-256：`8e8421363b3d25296fd5abb4c0d446d07ea1a32551ccdf5e49c4917d78db12d1`。
- 正式源码 ZIP SHA-256：`7f45b873000bd85eea7b5ff8bfebe738ed00a91f85f671e91620b9a2f9bad3a0`。
- 解压后版本为 1.4.8（40.24），最低 macOS 26，主程序和 CLI 均为 arm64，严格签名验证通过。源码及正式应用共 482 个文件复扫，规则命中为 0。此附件验证不代表完整单元测试通过，上述 CI 限制仍然适用。

## 1.4.8 build 40.23 / 2026-10-11

### 隐私与发布材料 / Privacy and release materials

- 审查了当前完整源码树及所有将进入提交的新增文件（首次审查 455 个候选路径，加入发布流程后为 457 个），检查常见 API/GitHub/AWS 凭证、私钥、凭证网址和本机绝对路径；未发现匹配。源码里的 `/private/tmp` 仅用于通用构建暂存或合成测试输出，不含用户目录名。
- 检查了 12 个仓库图像资源；PNG 没有文本、EXIF 或时间戳附加块。安装包解压后对 12 个应用文件做凭证与个人路径扫描，未发现匹配；ZIP 完整性和严格代码签名校验通过，打包时已移除扩展属性。
- 本次发布附件只包含应用 ZIP、校验和及对应标签的源码归档；没有加入个人 `.comp` 项目、恢复副本、日志、本机截图/参考照片或临时产物。文档中原有的示例截图与应用图标已检查并保留。
- 已有公开 Git 历史中的主分支提交元数据包含作者邮箱。本次保留既有历史，不改写旧提交；发布新提交前会核对其作者身份。当前本地克隆是浅克隆，无法审查未下载的历史对象。
- 保留 Compositor、Pentrado 及其他上游贡献者的来源与许可证声明；Windows 目录没有本次改动。

### 发布核对 / Release checks

- 应用包版本为 **1.4.8（40.23）**，要求 macOS 26 或更新版本及 Apple silicon；应用为临时签名，未公证。
- 本机预打包的 SHA-256：`c1e91ac6371ee976aa440102827402a3db5ce0251ff6d6b2dce4a6d72d9a06ac`。正式发布附件由 GitHub Actions 从发行标签重新构建，具体 SHA-256 以附件 `SHA256SUMS.txt` 为准；不同构建的签名和归档字节可能不同。
- 本次没有在本机重跑测试套件；本机审查执行源码/元数据检查、ZIP 完整性和签名校验。最近一次定向验证记录见 [build 40.23 工具修复核查](macos-tool-fixes-validation.md)；完整 UI/单元测试状态以仓库 Actions 为准。
- 云端发布流程为 `.github/workflows/macos-release.yml`：仅处理 `v<版本>-zh.<修订>` 的 macOS 标签，执行现有构建/打包、本地化、源码和包体隐私扫描、解压签名及归档完整性检查，再上传应用 ZIP、精确标签源码 ZIP 和校验和。源码扫描覆盖受版本管理的文件及未忽略的新文件；命中只输出文件名和规则，不打印可能的密钥。流程使用仓库临时令牌，不新增个人 API Key，也不读取本机文件。Windows 发行流程保持独立。

### 正式附件复核 / Published asset verification

- 发行版：[v1.4.8-zh.3](https://github.com/Pengjingyu1992/Compositor-ZH/releases/tag/v1.4.8-zh.3)，源码提交 `69021ef6fde5c00cb500b7970f82bd9da44eeb9d`。
- [云端发布流程](https://github.com/Pengjingyu1992/Compositor-ZH/actions/runs/38147165963)全部通过。下载正式发布的三个附件后，三个文件均与 GitHub 的 SHA-256 摘要一致；两份 ZIP 与随附校验文件一致，归档完整性通过。源码归档的 457 个文件逐一与发行标签的 Git 文件内容一致。
- 正式应用 ZIP SHA-256：`ee180a518bcb1f1f135f13c77b48457e5e41d75d38946d571df15c3b2b488c0f`。
- 正式源码 ZIP SHA-256：`afc7065e4655f39681a9b1a0493bb178399a85327888fb27b2e5141418751b3b`。
- 解压后版本为 1.4.8（40.23），主程序与 CLI 均为 arm64，严格签名校验通过。对源码和应用共 469 个文件复扫，未发现扫描规则命中；这不构成对任意未知凭证格式的保证。
- [独立 Verify 流程](https://github.com/Pengjingyu1992/Compositor-ZH/actions/runs/38147165891)中，CLT 构建、本地化及海报检查通过；Xcode 测试构建失败：`EditableRecoveryRegressionTests.swift` 六处跨 actor 读取 `directory`，测试因此未执行。此结果不记作完整单元测试通过；失败位于测试代码，发行应用的构建与打包通过。

## 历史记录：1.4.5 build 40.10 / 2026-10-02

Date: **2026-10-02**. Version: **1.4.5**, build **40.10**, release **v1.4.5-zh.2**.

## 隐私与密钥 / Privacy and credentials

审查范围包括发布源码、注释、文档、配置、图片附带元数据、应用内文件与二进制字符串，以及本地可用的 Git 对象。扫描了常见 API Key、GitHub/Slack/AWS/Google token、私钥、凭证链接、硬编码密码、个人路径、邮箱、手机号与本机用户名，并人工复核命中和发布配置。

**发布材料未发现个人隐私、硬编码凭证或 API Key。** 图片压缩数据中的短字符串误报已复核；11 个 PNG 的可选附带元数据已移除，压缩像素流保持相同，ICNS 随之重建。

The review covered release source, comments, documentation, configuration, image metadata, bundle contents and binary strings, and locally available Git objects. It checked common credential formats, private keys, credential URLs, assigned passwords, personal paths, email addresses, phone numbers, and the local machine username, followed by manual review of findings and publishing configuration. **No personal data or embedded credentials were found in the release materials.** Pattern scanning is a review aid, not proof against every possible secret format.

- 个人运行日志、备份、恢复项目、偏好文件、截图与配色参考照片未纳入。 / Personal logs, backups, recovery projects, preferences, screenshots, and the reference photograph are excluded.
- 必要的技术注释和原作者许可保留。 / Technical comments and upstream license notices are retained.
- 原本地仓库的暂存状态及历史保留；公开仓库从干净源码快照开始。可用的原仓库为浅克隆，未声称扫描未下载的历史。 / The original local checkout, index, and history are preserved. The public repository begins with a clean snapshot; the original shallow clone's unavailable history was not scanned.
- 新提交使用 GitHub noreply 身份。 / New commits use a GitHub noreply identity.
- 更新入口改为本仓库 Releases；不打包 Sparkle，不使用原作者更新签名或开发者账号。 / Updates open this repository's releases; Sparkle and upstream update/signing configuration are not distributed.

## 本次检查 / Checks for this release

- 完整 CLT 应用编译成功，使用 macOS 26 SDK。 / Full CLT application build passed with a macOS 26 SDK.
- **1,058** 个源码候选本地化键：缺失、未译、未解析均为 **0**。 / 1,058 candidate localization keys, with zero missing, untranslated, or unresolved entries.
- **1,320** 项翻译占位符兼容检查：**0** 失败。 / 1,320 translation format-signature checks, zero failures.
- Python、zsh 脚本与 plist/pbxproj 格式检查通过。 / Script syntax and plist/project-format checks passed.
- 包内版本、应用 ID、两种语言名称、图标与两份许可证核对通过。 / Version, bundle identifier, both localized names, icon, and both licenses were verified.
- ZIP 与构建应用逐文件一致；解压后严格签名验证通过。 / ZIP contents match the built app file for file; strict signature verification passed after extraction.
- 发布附件提供 SHA-256；上传后重新下载并比较。 / Release assets include SHA-256 checksums and are downloaded again for comparison after upload.

## Xcode compatibility fixes

The initial CI run exposed string-symbol generation errors for runtime localization keys and a SwiftUI expression that exceeded the Xcode 26.6 type-checker budget. Symbol generation is disabled because localization uses stable source keys; the view chain is split into smaller opaque views without changing the UI. Nested `#require` expressions in three existing test cases are split into intermediate values for Swift Testing compatibility, preserving the same assertions. Signing is staged outside synchronized folders to keep filesystem metadata from invalidating ad hoc signatures.

## 验证边界 / Verification limits

本机只有 Command Line Tools，本次未在本机运行完整 Xcode 测试或 UI 测试。GitHub Actions 配置了 CLT 构建、本地化检查及 Xcode 单元测试，运行结果请查看仓库 Actions，不将待完成的 CI 视为通过。

Only Command Line Tools are available locally. Full local Xcode and UI tests were not run for this release. GitHub Actions is configured for the CLT build, localization checks, and Xcode unit tests; consult Actions for actual results.

此前的中英切换、正常退出与重开已验证；本次未重新执行完整人工编辑流程。PSD 已做自回读与独立读取器比对，但 Photoshop/Photopea 实际打开仍未验证。安装包为临时签名，未作 Apple Developer ID 公证。

Language switching and normal quit/reopen were verified in the preceding build. This release did not repeat the complete manual editing workflow. PSD round trips and an independent reader were checked previously; opening exports in Photoshop/Photopea remains unverified. The package is ad hoc signed, not Apple notarized.

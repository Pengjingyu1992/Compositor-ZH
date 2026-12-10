# 叠绘 Windows / Linux 0.4.0-alpha.2

本次预览以 macOS 1.4.8（40.65）的蝴蝶图标、起始页、配色与常用建档流程为参考；两平台继续共用 Vue/Electron 和 Pentrado 实现，而不是移植 macOS 原生程序。

- Windows、Linux 的启动图标、应用图标和安装包桌面图标改为同系列蝴蝶标识。Linux 保留独立的应用 ID。
- 启动页新版布局，工作区更紧凑，界面支持浅色、深色和跟随系统；外观选择在本机独立保存，不改变画布像素。
- 成功打开或保存到磁盘的项目进入「最近使用」，可选择单条或多条移除记录；30 天未使用的记录过期。清除历史不会删除项目，渲染器只看到文件名和随机 ID。
- 新建画布仍支持直接输入尺寸与互换横竖，新增屏幕、A 系列、US Letter 预设和 DPI 输入。
- Linux 使用既有原生包流程构建 AppImage、DEB 和便携 tar.gz。Windows 使用 Windows 验证流程构建 NSIS 安装包与便携 ZIP。Mac 版和已发布的旧下载继续保留。

此预览不是 macOS 的功能全量对等版。没有移植 Apple Vision 主体识别、相机 RAW 解码、ColorSync / 实体印刷色彩流程或 macOS 40.65 的 Swift 图层性能优化。桌面版仍使用单一活动项目；未移植 Mac 的多标签后台批量导出。复杂项目如不能忠实重绘仍会提示兼容性限制，而不会无声重写不支持的内容。验收与签名状态以本次安装包的检查记录为准。

## English

A shared desktop preview, based on the Mac 40.65 butterfly identity, start page, and common creation flow. It adds persisted system/light/dark appearance, a local recent-project list with selection-based removal and 30-day expiry, and screen/print canvas presets with editable DPI. History removal never deletes project files. The Windows and Linux renderer remains an independent implementation; Apple-only Vision, RAW, and ColorSync, Mac batch export/tab behavior, and Mac-specific performance changes are not part of this preview.

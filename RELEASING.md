# ClassBadge 发布

本地游戏测试通过后，更新 ClassBadge.toc 的版本及 CURSEFORGE.md 最后一节更新说明，提交后从 main 执行 `git push`。例如 V1 Beta 2 对应 v1-beta-2，V1 对应 v1。普通修复保持版本不变只检查，已公开版本不会被覆盖。首次出现的版本会发布，发布前请确认版本号。目标客户端目前固定为 Forever 1.60.1。

## CurseForge 首次配置

1. 在 https://authors.curseforge.com/#/projects/create/choose-game 选择 World of Warcraft → Addons，项目名 ClassBadge，主分类 Unit Frames，上传根目录 logo.png，使用 CURSEFORGE.md 的英文简介和描述。源码地址 https://github.com/uinz/ClassBadge 。按作者意愿选择许可证，本仓库暂未授予开源许可。
2. 在 GitHub 仓库 Settings → Secrets and variables → Actions，将数字项目 ID 保存为 **Variable** CURSEFORGE_PROJECT_ID。将 CurseForge Authors 的上传 API Token 保存为 **Secret** CURSEFORGE_TOKEN。不要提交密钥或将其写入变量。
3. 已经有 GitHub Release 时，在 Actions → ClassBadge → Run workflow 选择 main，勾选 curseforge_only，仅上传当前版本。上传前先核对作者后台没有同一版本或待审核文件。若建项目时已手动上传，则跳过此步。
4. 在运行摘要查看 CurseForge 文件 ID，到作者后台确认审核状态。上传成功与审核通过是两个步骤。若上传超时，先查后台再补发。已发布的 GitHub ZIP 必须与当前三个插件文件相符。

GitHub Actions 使用仓库内置令牌。两项 CurseForge 配置均未设置时，新版本只发布到 GitHub 并显示警告。仅设置其中一项会报错。请勿在 PR 中加入上传密钥。

# Spirit City: Lofi Sessions — Fast Pomodoro Mod

适用于 Steam 版《Spirit City: Lofi Sessions》的 Windows Mod。

## 功能

- 每日登录奖励：`5000 XP`
- 完成待办奖励：`5000 XP`
- 完成番茄钟奖励：`50000 XP`
- PomodoroV2 番茄钟：`60 倍速`
  - 现实 1 秒约等于游戏计时 1 分钟
  - 120 分钟专注时段约 2 分钟完成

## 安装

1. 在 GitHub Releases 下载并解压最新版 ZIP。
2. 完全关闭游戏。
3. 双击 `Install.bat`，允许管理员权限。
4. 从 Steam 启动游戏。

如游戏安装在非标准 Steam 库，可在 PowerShell 中运行：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\SpiritCityFastPomodoro.ps1 -Action Install -GamePath "D:\SteamLibrary\steamapps\common\Spirit City Lofi Sessions"
```

## 恢复原版

完全关闭游戏后双击 `Restore.bat`。原版备份默认保存在：

```text
%LOCALAPPDATA%\SpiritCityFastPomodoroMod\Backup-v1
```

也可以双击 `Status.bat` 查看补丁状态。

## 兼容性

当前版本针对 2026-06-24 发布的 Steam 游戏文件制作。安装器会校验原始数据；如果游戏更新或容器已被其他 Mod 修改，会拒绝安装，避免损坏游戏。

如果出现版本不支持提示，请先在 Steam 中验证游戏文件，再检查本仓库是否有新版 Release。

## 发布内容与版权

本仓库不包含完整游戏资产，也不分发 Oodle DLL。`payload` 中仅包含必须依赖用户正版游戏文件才能使用的 XOR 差分。

《Spirit City: Lofi Sessions》及其游戏资产归原权利人所有。本项目与游戏开发商、发行商及 Valve 无关联。脚本代码使用 MIT License 发布。

## 风险提示

这是非官方单机 Mod。安装前会自动备份相关容器数据，但使用任何 Mod 都存在兼容性风险。Steam 验证游戏文件也可以恢复官方文件。

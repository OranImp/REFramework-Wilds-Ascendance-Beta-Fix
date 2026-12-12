# REFramework Compatibility Fix for Monster Hunter Wilds: Ascendance Beta

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Upstream: praydog/REFramework](https://img.shields.io/badge/Upstream-praydog%2FREFramework-blue)](https://github.com/praydog/REFramework)

> **Important / 重要声明**  
> This repository provides an **unofficial, temporary compatibility patch and prebuilt release** based on [**praydog/REFramework**](https://github.com/praydog/REFramework) for **Monster Hunter Wilds: Ascendance Beta** (`v1.110.2.0`, TDB `81`).  
> 本仓库为基于 [**praydog/REFramework**](https://github.com/praydog/REFramework) 编译的**非官方临时兼容修复版本**。待官方仓库合并修复并发布新版 Nightly 后，建议直接切换回官方 [REFramework-nightly](https://github.com/praydog/REFramework-nightly)。

---

## 1. 问题说明 / Problem Fixed

在《怪物猎人：荒野》Ascendance Beta 测试版中安装官方 `REFramework`（含 `v1.5.9.1+95`、`Nightly 01438` 及截至 `2026-12-11` 的 `Nightly 01470 / dc8a6f97`）后：
- 可以进入标题界面、选择角色，但在创建大厅/进入游戏世界后移动角色时，会触发异常 **`0xC0000005`（写入访问冲突）@ `MonsterHunterWilds.exe+0x55a31c3`**（对应上游公开 Issue：[praydog/REFramework#1914](https://github.com/praydog/REFramework/issues/1914)）。

### 根本原因 / Root Cause

在 `src/mods/Hooks.cpp` 的 `Hooks::hook_update_transform()` 中，特征码扫描顺序将较短的 `EB` 跳转模式排在更精确的 `lock xadd` 模式之前：

1. 短特征码 `"31 D2 41 ? F8 E8 ? ? ? ? EB"` 在 `1.110.2.0` 中误匹配了 `RVA 0x1fc020`（一个全 EXE 有 500 处调用、实际接收 7 个参数的无关函数）。
2. `update_transform_hook` 仅转发 3 个参数，导致后续效果/矩形边界计算出现异常（`right < left`），最终在 `+0x55a31c3` 的位图填充循环中越界写穿线程栈顶并崩溃。
3. 更精确的特征码 `"31 D2 41 ? F8 E8 ? ? ? ? B8 01 00 00 00 F0"` 能够唯一命中真正的 `UpdateTransform`（`RVA 0x5309b60`）。

### 修复补丁 / Minimal Patch (`patches/hooks_updatetransform_order.patch`)

仅调整了 [Hooks.cpp](https://github.com/praydog/REFramework/blob/dc8a6f97ff939b69c6605fb3d76cbfeb9b72d0fd/src/mods/Hooks.cpp) 中两条特征码的匹配顺序（共 2 行）：

```diff
--- a/src/mods/Hooks.cpp
+++ b/src/mods/Hooks.cpp
@@ -182,8 +182,8 @@ std::optional<std::string> Hooks::hook_update_transform() {
         { "33 D2 E8 ? ? ? ? B8 01 00 00 00 F0 0F", 3 }, // RE7/RE2/RE3 update to TDB v70/newer games?
         { "0F B6 D1 48 8B CB E8 ? ? ? ? 48 8B 9B ? ? ? ?", 7 }, // RE7
         { "0F B6 D0 48 8B CB E8 ? ? ? ? 48 8B 9B ? ? ? ?", 7 }, // RE7 Demo
+        { "31 D2 41 ? F8 E8 ? ? ? ? B8 01 00 00 00 F0", 6 }, // MHS3/TDB82+ & MHWilds Ascendance Beta (lock xadd after call; must precede shorter EB pattern to avoid false match)
         { "31 D2 41 ? F8 E8 ? ? ? ? EB", 6}, // MHWILDS/TDB74+
-        { "31 D2 41 ? F8 E8 ? ? ? ? B8 01 00 00 00 F0", 6 }, // MHS3/TDB82+ (lock xadd after call)
     };
```

未修改任何游戏本体 EXE、PAK 文件、反作弊或在线认证逻辑。

---

## 2. 直接安装指南 / Direct Installation

### 适用版本
- **游戏**：*Monster Hunter Wilds: Ascendance Beta test*（Steam AppID: `3065170`, BuildID: `27268933`）
- **主程序版本**：`1.110.2.0`（TDB Version: `81`）

### 安装步骤 (中文)
1. 前往本仓库 [**Releases**](https://github.com/OranImp/REFramework-Wilds-Ascendance-Beta-Fix/releases) 页面，下载最新发布的压缩包 `REFramework-MHWilds-Ascendance-Beta-Fix-dc8a6f97.zip`。
2. **完全关闭游戏**（确保 `MonsterHunterWilds.exe` 未在运行）。
3. 如果你此前安装过旧版 REFramework，建议先清理游戏目录下的旧 `dinput8.dll`、`_storage_` 文件夹和 `re2_fw_config.txt`。
4. 将压缩包中的 **`dinput8.dll`** 解压复制到测试版游戏根目录（即 `MonsterHunterWilds.exe` 所在目录，例如 `...\SteamLibrary\steamapps\common\MonsterHunterWildsBetatest\`）。
   > 仅需复制 `dinput8.dll` 即可使用桌面端全部功能（含 REFramework 菜单、Object Explorer、SDK 与 Lua 脚本）。
5. 启动游戏，按 **`Insert`** 键即可打开/关闭 REFramework 菜单。

### Quick Install (English)
1. Download `REFramework-MHWilds-Ascendance-Beta-Fix-dc8a6f97.zip` from [**Releases**](https://github.com/OranImp/REFramework-Wilds-Ascendance-Beta-Fix/releases).
2. Close *Monster Hunter Wilds: Ascendance Beta* completely (and remove any leftover `dinput8.dll` / `_storage_` / `re2_fw_config.txt` from earlier attempts).
3. Extract **`dinput8.dll`** into your `MonsterHunterWildsBetatest\` folder (next to `MonsterHunterWilds.exe`).
4. Launch the game and press **`Insert`** to open the REFramework menu.

### 卸载方法 / Uninstall
关闭游戏后，删除测试版游戏根目录下的 `dinput8.dll` 以及 REFramework 生成的 `_storage_`、`reframework\`、`re2_fw_config.txt`、`ref_ui.ini`、`re2_framework_log*.txt`、`reframework_*.txt` 即可完全恢复原版状态。

---

## 3. 实测验证结果 / Verified Test Matrix

已在 `Monster Hunter Wilds: Ascendance Beta test` (`1.110.2.0`, BuildID `27268933`, TDB `81`) 上完成全流程实测：

| 测试项目 | 结果 | 说明 |
| :--- | :---: | :--- |
| 启动游戏 & REFramework 菜单 (`Insert`) | 通过 | 日志确认 `UpdateTransform` 准确 Hook 到 `RVA 0x5309b60` |
| 加载角色存档 & 创建单人在线大厅 | 通过 | 原 `0xC0000005 @ +0x55a31c3` 崩溃完全消除 |
| 进入集会所 & 训练场 & 自由移动 | 通过 | 无卡死、无闪退 |
| 接取并完成单人狩猎任务 | 通过 | 完整狩猎流程稳定运行（含 DLSS / DLSS-G 环境） |
| Object Explorer & SDK 只读访问 | 通过 | 可正常查看 `TDB 81`、Singletons 及装备/技能类型元数据 |
| Lua 脚本 (`reframework/autorun/`) | 通过 | 可使用仓库附带的可选只读脚本 [`scripts/mhwilds_beta_readonly_probe.lua`](scripts/mhwilds_beta_readonly_probe.lua) 验证 |
| 正常退出 & 二次冷启动稳定性 | 通过 | `TerminateScene` 干净卸载，Windows 事件日志零崩溃 |

---

## 4. 文件校验 / SHA256 Checksums

- `REFramework-MHWilds-Ascendance-Beta-Fix-dc8a6f97.zip`:  
  `B813EB12A2A169604448D1780F1E045D4B6FF407B6D52369BEC3BB90ACED05C4`
- `dinput8.dll`:  
  `9514E059A077F776855E7C906F2F89D4CBF4C2FEE71D928E24C30CB83CB45654`

---

## 5. 从源码自行编译 / Build from Source

如需自行验证并编译，可基于上游仓库按以下步骤构建（Windows x64, Visual Studio 2022 + MSVC C++23）：

```powershell
git clone --recursive https://github.com/praydog/REFramework.git
cd REFramework
git checkout dc8a6f97ff939b69c6605fb3d76cbfeb9b72d0fd
git apply path\to\patches\hooks_updatetransform_order.patch

# 如果本机未安装 .NET Framework 4.7.2 Targeting Pack，可在 cmake.toml 第 7 行移除 "CSharp"（REFramework 主目标为纯 C++/C）
cmake -S . -B build -G "Visual Studio 17 2022" -A x64 -DCMAKE_BUILD_TYPE=Release -DDEVELOPER_MODE=ON -DCMAKE_POLICY_VERSION_MINIMUM=3.5
cmake --build build --config Release --target REFramework -- /m
```

编译产物位于 `build\bin\REFramework\dinput8.dll`。

---

## 6. 上游致谢与开源协议 / Upstream Attribution & License

- **上游项目 / Upstream Project**：[**praydog/REFramework**](https://github.com/praydog/REFramework)（作者：[praydog](https://github.com/praydog) 及全体贡献者）
- **上游基线提交 / Base Commit**：[`dc8a6f97ff939b69c6605fb3d76cbfeb9b72d0fd`](https://github.com/praydog/REFramework/commit/dc8a6f97ff939b69c6605fb3d76cbfeb9b72d0fd)（包含 PR `#1912` 托管帧 GC 稳定性修复）
- **上游官方 Nightly**：[praydog/REFramework-nightly](https://github.com/praydog/REFramework-nightly)
- **相关上游 Issue**：[praydog/REFramework#1914](https://github.com/praydog/REFramework/issues/1914)
- **开源协议 / License**：本项目与上游一致，采用 **[MIT License](LICENSE)**（`Copyright (c) 2019 praydog`）。

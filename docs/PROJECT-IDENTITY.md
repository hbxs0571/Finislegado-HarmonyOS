# Finislegado-HarmonyOS（末页）· 项目身份

> 本文件回答四个问题：这叫什么、它是什么、它和阅读器工程是什么关系、许可证怎么算。
> 工作约束见 [../AGENTS.md](../AGENTS.md)，当前进度见 [STATUS.md](STATUS.md)，技术边界见 [SEAM.md](SEAM.md)。

## 一、名字

**Finislegado-HarmonyOS**，中文名**「末页」**。

> User said（2026-11-25，m04921）：「项目更名为 Finislegado-HarmonyOS 中文名 末页 修改项目文件夹名称和相关文档」
> 更名前叫 `legado-harmony-shell`（骨架阶段起的名字），已随目录一并替换；改了什么、哪些历史日志保留旧路径，见 [STATUS.md](STATUS.md) 第二十一节。

英文名三段：`Finis` / `legado` / `HarmonyOS`。`legado` 沿用上游 Android 项目与阅读器工程的命名，指明代码来源；`HarmonyOS` 指平台。`Finis` 与中文名「末页」的对应是用户 2026-11-25 的命名选择，本文不另作词源考据。

> 目录 `N:\HarmonyProjects\Finislegado-HarmonyOS` 已于 2026-11-25 由 `legado-harmony-shell` 更名而来。三处历史构建日志（`.build/npm-cache/_logs/`、`docs/t9-build.log`、`tmp/t9-build-final.log`）与 `docs/tasks/T9-REPORT.md` 里的旧路径**保留未改**——那是当时的真实输出，改了等于篡改记录（T9-REPORT 已加一行注记说明）。

## 二、它是什么

**一个只做外壳的独立工程。**

- 它不是 `legado-with-md3-harmonyos` 的分支，不是它的重构版，也不是它的升级版。
- 它不承诺「完美还原上游 Android 的 Material 3 外观」——那正是阅读器工程在做的事，而且做得不错。
- 它要做的事只有一句：**把阅读器的后端搬到一套真正用上鸿蒙特性的外壳里**。

  **「外壳」的目标形态只有一个句子能定义**：看起来就像鸿蒙官方出品的阅读器（后端用 `legado-with-md3-harmonyos`）。详见 [../AGENTS.md](../AGENTS.md) 〇节——它给出三路参照系（官方应用源码 / 华为阅读截图 / 鸿蒙系统能力）与三件必须说清的真话。

所谓「鸿蒙特性」不是换配色或换圆角，是这几件具体的事：

| 能力 | 阅读器工程现状 | 本项目目标 |
| --- | --- | --- |
| 服务卡片（`FormExtensionAbility`） | `extensionAbilities` 零命中 | 书架卡片、阅读进度卡片 |
| 分布式（跨设备） | `distributedKVStore` / `DistributedDataObject` / `deviceManager` 零命中 | 跨设备续读 |
| 一次开发多端 | `breakpoint` / `mediaquery` 零命中；`deviceTypes` 只有 `["phone","tablet"]` | 折叠屏 / 平板分栏，一套布局 |
| 实况窗 / 意图框架 | 零命中 | 阅读计时、朗读实况窗 |

这四项目前在阅读器工程里**一件都没铺底**，所以本项目不是「改改皮」，是要从零建这些能力。

## 三、与阅读器工程的关系

### 代码来源：legado-with-md3-harmonyos

- 本地路径：`N:\HarmonyProjects\legado-with-md3-harmonyos`
- 仓库：`hbxs0571/legado-with-md3-harmonyos`
- 许可证：**GPL-3.0**
- 它是什么：Android 阅读器 Legado 的鸿蒙原生移植版，ArkTS / ArkUI，基线 `6.0.0(20)`。截至 2026-11-21 仍在开发中。

本项目**复用它的后端代码**，不改它的仓库。准备阶段一行代码都不动它。

### 参照对象（只读）：上游 Android

- 本地路径：`N:\HarmonyProjects\legado-with-MD3`
- 它是 `legado-with-md3-harmonyos` 移植的来源，本项目一般不需要直接读它——阅读器工程已经把该对照的都对照完了，结论在它的 `docs/` 里。

### 关系的一句话

> 阅读器工程负责「把 Android 的功能搬过来」；本项目负责「搬过来之后，用鸿蒙的方式重新摆一遍」。

两者是**接力**，不是竞争。阅读器工程做完，本项目才有意义。

## 四、许可证

**GPL-3.0，没有选择余地。**

`legado-with-md3-harmonyos` 的 `LICENSE` 是 GNU GPL-3.0。本项目直接复用它的源码（不是「参考思路」，是复制文件），GPL-3.0 的传染性使本项目必须同样以 GPL-3.0 发布。

这意味着：

- 可以商用、可以收费，但**必须公开源码**
- 修改后的版本也必须 GPL-3.0
- 不能闭源分发

如果将来想闭源，唯一的路是**不复制任何一行阅读器工程的代码**，从零重写后端——那等于重做整个项目，与「只换外壳」的定位冲突。所以现阶段按 GPL-3.0 规划。

**关于「能不能上架应用商店收费」**：可以。GPL-3.0 不禁止商业使用、不禁止上架商店、不要求放弃自己新增部分的版权；它要求的是分发二进制时向接收者提供源码。四条合法路径、以及「为什么『后端是我写的』在法律上不改变定性」的完整论证，见 [LICENSING.md](LICENSING.md)。

**注意**：华为应用市场对 GPL 应用的具体审核口径**尚未查证**，不能假设一定过审。确认办法见 [LICENSING.md](LICENSING.md) 第六节。

## 五、名字与称呼的注意事项

- 项目目录名已于 2026-11-25 定为 `Finislegado-HarmonyOS`（旧名 `legado-harmony-shell`）；再要改名先全项目 `grep` 确认引用面。
- 文档里提到「阅读器工程」时一律指 `legado-with-md3-harmonyos`，不简称「legado」（那是指上游 Android 项目）。
- 本项目的产物**不是**「legado 的鸿蒙版」——那个称号属于阅读器工程。

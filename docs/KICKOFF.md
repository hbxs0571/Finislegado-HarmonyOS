# 项目主对话的开场简报

> 用途：把这份内容贴进一个**新对话**的第一条消息，让那个对话从正确的起点接手本项目。
> 内容以 2026-11-21 的实测为准。本文不重复文档里已有的细节，只回答「接手的人（或 AI）必须知道什么才不会走错路」。
> 更细的内容见 [PROJECT-IDENTITY.md](PROJECT-IDENTITY.md)（身份与许可）、[STATUS.md](STATUS.md)（进度与前置条件）、[SEAM.md](SEAM.md)（前后端边界）、[LICENSING.md](LICENSING.md)（闭源与上架）。

---

## 一、这个项目是什么

> **理念（一句话）**：造一个**看起来就像鸿蒙官方出品**的阅读器，后端用 `legado-with-md3-harmonyos`。参照系（官方应用源码 / 华为阅读截图 / 鸿蒙系统能力）与三件必须说清的真话见 [../AGENTS.md](../AGENTS.md) 〇节。

`Finislegado-HarmonyOS`（中文名**「末页」**）是一个**只做外壳**的独立工程。它复用 [legado-with-md3-harmonyos](../legado-with-md3-harmonyos) 的后端（数据、排版、书源、朗读），换一套真正用上鸿蒙特性的界面外壳，而不是继续在 Material 3 的皮里加功能。

一句话关系：**阅读器工程负责把 Android 的功能搬过来；本项目负责搬过来之后，用鸿蒙的方式重新摆一遍。** 两者是接力，不是竞争。

**当前状态：准备阶段。零代码、零构建、零上机、不是 git 仓库。** 只有文档。

> 上面这句是 2026-11-21 写本文时的事实，**已过时**。现在的实测状态见 [STATUS.md](STATUS.md) 第一节：28 个 `.ets` / 2,331 行、已构建通过、已上模拟器；后端仍未接入；仓库已于 2026-11-30 建立并公开（<https://github.com/hbxs0571/Finislegado-HarmonyOS>）。

## 二、绝对不能搞错的三件事

### 2.1 许可证

本项目**必然是 GPL-3.0 衍生工程，不能闭源**。

但要把两件事分开：**不能闭源 ≠ 不能上架商店收费。** GPL 不禁止商业使用、不禁止上架应用商店、不要求放弃自己新增部分的版权；它要求的是分发二进制时向接收者提供对应源码。

「后端是我自己写的」在法律上不改变定性——著作权保护具体表达而非功能，逐段翻译属于改编。阅读器工程自己已在 `NOTICE.md:5` 自认「GPL-3.0 衍生工程」，代码里还有 1,315 处上游 `.kt` 行号注释、704 处「对齐上游」、16 个文件「逐字对齐」、1 个文件「逐行移植」。

**红线**：不得写「本项目独立开发」「可闭源」「商业版不公开源码」；不得删除或弱化阅读器工程 `NOTICE.md` 里的衍生工程自认。详见 [../AGENTS.md](../AGENTS.md) 第六节。

**未查证**：华为应用市场对 GPL 应用的审核口径。在拿到明确答复前，不假设一定能上架。

### 2.2 文件写哪里

除公共文件外，一切本项目相关产出（脚本、临时数据、截图、方案、构建日志）必须落在 `N:\HarmonyProjects\Finislegado-HarmonyOS` 之内。不许写到工作区根目录、阅读器工程目录或其他任何位置。

公共文件只有四类：阅读器工程自身（读是公共的，写要守它的规矩）、上游 `legado-with-MD3`（只读）、`测试/` 与 `project-resources/`（只读引用）、平台工具链。

### 2.3 准备阶段不动阅读器工程

一行代码都不动 `legado-with-md3-harmonyos`。也不靠「改阅读器工程来配合」。边界上有障碍，先在本项目里想办法。

## 三、已经确认的结论（不要重查）

### 3.1 后端能干净地拆出来

| 结论 | 数字 |
| --- | --- |
| 后端规模 | 181 文件 / 48,101 行 |
| 界面规模 | 79 文件 / 57,732 行 |
| 后端 → 界面的反向依赖 | **只有 3 条**，全部指向 `pages/LocalReaderPaginator.ets` |
| 后端碰 ArkUI 的文件 | **只有 2 个**（`data/ReaderFontRepository.ets`、`data/StartWindowBackground.ets`） |
| `model/` 层 | 25 个文件**零 import** |
| 渲染引擎 | 只依赖 `@kit.ArkGraphics2D`，绘制入口接 `drawing.Canvas` 而非 ArkUI 的 CanvasRenderingContext2D |

`pages/LocalReaderPaginator.ets` 是 840 行、零 `@Component` 的纯逻辑分页器，只是被放错了目录。挪进 `reader/` 则反向依赖归零。

### 3.2 真正的成本不在后端

在 `entry/src/main/ets/pages/Index.ets`：**12,131 行、514 个方法（189 个 async）、475 处仓储调用**。其中相当一部分是「先读哪个仓储、失败怎么回滚、多仓储怎么排序」这类编排逻辑，物理上住在界面层、逻辑上属于中间层。

**只搬后端，新外壳还得把这 514 个方法重写一遍。**

### 3.3 鸿蒙特色能力目前是零

| 能力 | 阅读器工程现状 |
| --- | --- |
| 服务卡片 | `extensionAbilities` 命中 0 |
| 分布式 | `distributedKVStore`/`DistributedDataObject`/`deviceManager` 零命中 |
| 一次开发多端 | `breakpoint`/`mediaquery` 零命中；`deviceTypes` 只有 `["phone","tablet"]` |
| 实况窗 / 意图框架 | 零命中 |

一个能说明问题的细节：`ReaderSettingsPage` 在 `Index.ets` 里挂了**四份**（`:10046`/`:10918`/`:11316`/`:11616`），键集还不一致。这是没有响应式布局时复制粘贴硬顶出来的结果。

## 四、已定的方向

### 4.1 先做前端，不是先拆后端

User said（2026-11-21）：「我能在没有后端的情况下先做一个前端（UI）出来吗？具体的控件啊标题呀文案什么的根据上游项目的后端来。」

结论：**能，而且建议先做前端。** 理由：

- UI 只需要「数据长什么样」（`model/` 25 个纯类型文件，零依赖），不需要「数据从哪来」。
- 上游 `values/strings.xml` 有 **3,827 条文案**（英文）+ `values-zh-rCN` **3,828 条**，是现成的文案资产。
- 阅读器工程的 `string.json` **只有 4 条**，`$r('app.string')` 引用数 **0**；`pages/` 与 `components/` 里含中文的单引号字面量 **4,249 条**，其中 `Text('中文')` **637 处**。文案这件事阅读器工程基本没做，本项目可以从头做对。

### 4.2 界面骨架：先 B 后 C

User said（2026-11-21）：「我想着要不先是B后是C。」

| 选项 | 含义 |
| --- | --- |
| A | 照搬阅读器工程 49 个页面结构 |
| **B** | **只照搬上游的信息架构（有哪些页面、每页显示什么），布局自己设计** |
| **C** | **完全重新设计** |

选定路线：**先 B，再 C**。即先用 B 把信息架构立起来、布局按鸿蒙方式重做，积累经验后再向 C 演进。

### 4.3 已装的工具

`~/.dsh/skills` 里装了三个 HarmonyOS 设计 Skill（来源 [dososo/HarmonyOS-Design](https://github.com/dososo/HarmonyOS-Design)，Apache-2.0，tag `v1.0.0` / 提交 `9b83082`）：

| Skill | 什么时候用 |
| --- | --- |
| `harmonyos-design` | 从零建设计基线、实现指导、审视现有界面 |
| `review-harmonyos-design` | 严格审查：只审不改，带规则 ID 与证据 |
| `harmonyos-motion-vocabulary` | 把「松手像急刹车」翻成准确术语与 ArkUI 落点 |

它带 38 条机器可读规则（foundation 7 / motion 8 / navigation 4 / adaptation 4 / async 4 / interaction 3 / visual 3 / accessibility 3 / performance 2）。

**注意**：它不是组件库、不是华为官方规范。规则分 H1-H4 来源等级，很多数值（如按压缩放 0.97）标的是 **House Style** 而非官方标准。引用时不得把 House Style 写成官方要求。

与本项目最相关的六条规则：`HD-FOUNDATION-004`（设计匹配产品语境，不是统一滤镜）、`HD-ADAPT-002`（禁止整页等比缩放代替适配）、`HD-NAV-004`（导航形态随设备适配）、`HD-ASYNC-001`（动效不得虚假表达远端成功）、`HD-VISUAL-002`（视觉值语义分层）、`HD-FOUNDATION-006`（新项目必须建立设计基线）。

## 五、下一步该做什么

按顺序，前一项不解决不要开下一项：

### 5.1 先查证应用商店对 GPL 的审核口径

如果目标是上架收费，这一条必须先有答案。现状是**没查过**。两个办法：读华为《应用审核指南》（`developer.huawei.com/consumer/cn/doc/app/50104`），或向开发者支持提工单问「源码以 GitHub 链接形式提供是否满足要求」。

### 5.2 建立设计基线

用 `harmonyos-design` skill 的 11 项结构产出。其中「信息架构」这一项需要盘点：上游和阅读器工程有哪些页面、每页给什么信息、怎么进出。

**这是纯事实工作，不依赖后端，也不依赖布局选择。** 阅读器工程有 49 个页面文件可直接盘点。

### 5.3 做一个 HAR 跑通编译

`SEAM.md` 的所有结论都是**静态依赖分析**，没有实际编译过。第一个技术动作应该是：建 `entry/` + 根 `build-profile.json5`（基线照阅读器工程写 `6.0.0(20)`），把后端复制成 HAR 模块，跑通 `hvigorw assembleHap`。

**这一步过不了，「能拆」这个结论要重写。**

已知会撞的坑：`sourceengine` 必须作为工程内模块接入（根 `build-profile.json5` 的 `modules[].srcPath`），写成 `file:` 依赖会在打包 .abc 阶段崩（`00305010 Syntax Error`）。

### 5.4 做一个页面验证设计语言

**一个页面做出来，比 49 个页面的规划更有价值。** 建议书架（卡片、网格、分组、拖拽，最能体现差异）。

## 六、环境与工具链的坑（会反复撞）

| 现象 | 原因与对策 |
| --- | --- |
| `curl` 返回 `000`、`git clone` 报 `cannot create standard input pipe for remote-https: Permission denied` | `workspace-write` 沙箱**拦掉全部出站连接**。联网操作用 `danger-full-access` |
| 写 `~/.dsh/skills` 报 `Permission denied` | 该目录在工作区之外。同样是沙箱，需 `danger-full-access` |
| `sourceengine` 用 `file:` 依赖打包崩 | 必须作为工程内模块，走根 `build-profile.json5` 的 `modules[].srcPath` |
| `srcPath` 与 `file:` 路径对不上 | `srcPath` 相对工程根，`file:` 相对 entry 目录，两条基准不同 |
| `hvigorw` 找不到 `file:` 依赖 | 它不会自动装，要先 `ohpm install --all` |
| 整份文件 diff 变成全文件重写 | 阅读器工程里 CRLF、LF、mixed 三种并存。写文件前先 `git ls-files --eol <path>` |
| Python 的 `subprocess` 在沙箱下被拦 | 长脚本里的 git 调用不可靠，改用纯 bash + git 命令 |

## 七、汇报口径

- 始终用中文
- 每次改动说清四件事：**改了什么、为什么改、什么没改、什么没验**
- 不把「没做」写成「做了」，不把「没验」写成「已验证」
- 做不到时说明卡在哪、试过什么、证据是什么，不要用近似结果顶上
- 文档里的数字必须可复跑：给实测命令，或写明实测时间与仓库 HEAD

## 八、阅读顺序

接手时按这个顺序读：

1. [../AGENTS.md](../AGENTS.md) —— 工作约束（文件边界、汇报口径、许可证红线、已知的坑）
2. [PROJECT-IDENTITY.md](PROJECT-IDENTITY.md) —— 项目身份、与阅读器工程的关系、许可证定性
3. [STATUS.md](STATUS.md) —— 停在哪、已确认什么、下次动手前必须先解决什么
4. [SEAM.md](SEAM.md) —— 前后端边界的实测报告（含复跑命令）
5. [LICENSING.md](LICENSING.md) —— 闭源与上架的完整论证（含我自己的三处法条订正记录）

本文（`KICKOFF.md`）只是入口摘要，数字与结论都以上面五份为准。

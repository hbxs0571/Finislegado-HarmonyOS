# 文档索引

> 项目：**Finislegado-HarmonyOS（末页）**
> 用途：把「哪份文档回答什么问题」列清。自述文件（[README.md](../README.md)）只保留对外该有的东西，工程内部的进度、取证数字、任务书清单全部在这里分流。
> 最后核对：2026-11-26 19:45（Asia/Shanghai）。`docs/` 下 `.md` 实测 **38 份**，加本文件 **39 份**。

---

## 一、接手必读（按这个顺序读）

| # | 文档 | 回答什么问题 |
| --- | --- | --- |
| 1 | [../AGENTS.md](../AGENTS.md) | **理念（要造什么）+ 工作约束**：三条必须同时成立、三路参照系、文件写哪里、任务书口径、数字纪律、已知的坑、许可证红线 |
| 2 | [PROJECT-IDENTITY.md](PROJECT-IDENTITY.md) | 这叫什么（名字由来）、它是什么、和阅读器工程是什么关系、许可证怎么算 |
| 3 | [STATUS.md](STATUS.md) | 停在哪、哪些结论已确认不用重查、下次动手前必须先解决什么；二十一节历次进展 |
| 4 | [SEAM.md](SEAM.md) | 前后端边界：后端能不能干净拆出来、代价多大（含复跑命令） |
| 5 | [LICENSING.md](LICENSING.md) | 能不能闭源、能不能上架商店收费、GPL 义务怎么履行；**第十节**另讲仿制界面的法律边界（商标 / 不正当竞争 / 外观设计），含平台条款原文、华为 GUI 外观设计量级、四个判例；根目录 LICENSE 与 NOTICE 已补。**不是法律意见** |
| 6 | [KICKOFF.md](KICKOFF.md) | 新对话开场简报：可整段贴进对话第一条消息 |
| 7 | [GLOSSARY.md](GLOSSARY.md) | 术语表：项目与基准、鸿蒙与 HDS、设计与代码、流程与证据四域 26 条，含「避免怎么用错」 |

## 二、工程与构建

| 文档 | 回答什么问题 |
| --- | --- |
| [BUILD.md](BUILD.md) | 怎么编出 HAP、要设哪些环境变量、为什么构建必须 `danger-full-access`、踩过哪些坑 |
| [FRONTEND.md](FRONTEND.md) | 前端外壳做了什么（代码规模、页面清单）、每条设计决策为什么这么定、**明确没做的**、怎么跑起来 |
| [EMULATOR.md](EMULATOR.md) | 模拟器排队规则与锁、密度排查、截图与取坐标的正确做法、**先验操作真的发生**、版本与环境核对。**两把锁互不可见**，用前两边都要查 |
| [CODE-CONVENTIONS.md](CODE-CONVENTIONS.md) | 编码与写作规约（AGENTS 的可执行细则）：文件与目录、ArkTS、视觉值、构建与设备、文档写作、证据纪律、任务书、汇报 |
| [FRONTEND-SPEC.md](FRONTEND-SPEC.md) | **前端构建规范**（AGENTS 第四节末的约束，1,315 行 / 79,664 字节，依据五个一级界面 + 搜索页 + 设置页 + 阅读记录页实测）：页面骨架、垂直坐标（含滚动驱动）、玻璃材质、浮层、列表与卡片、顶栏按钮、视觉值、状态与数据、无障碍、文件与目录、验证、待办账本 12 条。**写或改界面之前必读** |
| [GAPS-VS-READER.md](GAPS-VS-READER.md) | **与阅读器工程的差距盘点**：总量对照、11 个缺失域（53 个页面无对应）、工程基建 6 项、能力层零命中、数据层三层澄清、补法顺序 |

## 三、进度与交付记录

| 文档 | 回答什么问题 |
| --- | --- |
| [STATUS.md](STATUS.md) | 全项目状态快照（见第一节）；进度数字一律以它为准 |
| [notes/T10-BOOKSHELF-IA-AUDIT.md](notes/T10-BOOKSHELF-IA-AUDIT.md) | **书架页信息架构盘点表**：A 常驻 / B 条件展开 / C 临界浮层 / D 编辑态 6 动作 / E 出口 / F 内容区五态 / G 锁定分组 / H 挂号，每条带 `文件:行号` |
| [notes/T10-DELIVERY-REPORT.md](notes/T10-DELIVERY-REPORT.md) | **T10 交付报告**：12 个文件改动、14 条静态判据（13 PASS / 1 PARTIAL）、上机 M1–M10 逐条结果、发现并修复的 3 处真实缺陷 |
| [tasks/T9-REPORT.md](tasks/T9-REPORT.md) | T9 实现报告与构建输出原文（历史日志，**路径保留更名前的旧名**，见 STATUS 第二十一节） |

## 四、取证研究（`research/`，11 份）

| 文档 | 回答什么问题 |
| --- | --- |
| [research/IA-MD3.md](research/IA-MD3.md) | **信息架构基准**：73 个路由 / 92 个 Screen / 186 个屏幕可见设置项 / 34.5 万行 Kotlin |
| [research/IA-INVENTORY.md](research/IA-INVENTORY.md) | 阅读器工程的信息架构盘点：49 个 `pages/*.ets` **不是** 49 页、没有页面栈 |
| [research/HDS-CAPABILITY.md](research/HDS-CAPABILITY.md) | **HDS（UIDesignKit）能力取证**：液态玻璃 `hdsMaterial`、悬浮底栏、顶栏材质的 API 位置、版本分布、编译与上机实测 |
| [research/HDS-OFFICIAL-DOCS.md](research/HDS-OFFICIAL-DOCS.md) | HDS 官方文档口径搬运（HdsTabs / 悬浮页签 / 沉浸光感 / BottomTabBarStyle），只搬不改，数值以官方为准 |
| [research/COPY-ASSETS.md](research/COPY-ASSETS.md) | 文案与组件资产：上游 3,827 条文案、阅读器工程中文硬编码分布 |
| [research/OFFICIAL-READER-REFERENCE.md](research/OFFICIAL-READER-REFERENCE.md) | 鸿蒙官方有没有阅读器源码（**结论：没有**）、最接近的替代资产、第三方鸿蒙阅读器 |
| [research/OFFICIAL-APPS-INVENTORY.md](research/OFFICIAL-APPS-INVENTORY.md) | 43 个官方 `applications_*` 仓库清单、9 个克隆实测、HDS 在官方应用里的使用实况 |
| [research/OFFICIAL-NOTES-STUDY.md](research/OFFICIAL-NOTES-STUDY.md) | **官方备忘录源码深读**：官方应用怎么组织界面与状态 + 要做到那种效果后端要不要大改（结论：不要） |
| [research/BACKEND-INTEGRATION-FEASIBILITY.md](research/BACKEND-INTEGRATION-FEASIBILITY.md) | 后端接入可行性（**重建版，非原文**——原文 2026-11-26 被误覆盖）：规模对比、SEAM 四条结论现状（**破了一条**）、阻碍清单、A/B/C 三方案对比 |
| [research/BACKEND-INTEGRATION-UI-KEEP.md](research/BACKEND-INTEGRATION-UI-KEEP.md) | 接后端可行性（只改自己 · 保持现有 UI）：依赖闭包 48/17,864 行、必须改的 7 件事、5 个界面变化（含 1 条真缺口）、四阶段 |
| [research/THEME-STYLE-COMPATIBILITY.md](research/THEME-STYLE-COMPATIBILITY.md) | 主题风格共存可行性：`composeEngine` 取证、三档可行性（视觉值 / 底栏材质 / 整套界面）、A/B/C 三方案 |

## 五、实现任务书（`tasks/`，12 份）

任务书是「整份粘贴给实现方即可」的提示词，不是给人读的规范文档。总索引、改写计划、推进顺序见 [tasks/README.md](tasks/README.md)。

| 文档 | 字节 / 行 | 状态 |
| --- | --- | --- |
| [tasks/README.md](tasks/README.md) | 11,517 / 109 | 任务书总索引（基准变更说明 + 任务清单 + 改写计划 + 推进顺序） |
| [tasks/T1-HDS-FLOATING-BAR.md](tasks/T1-HDS-FLOATING-BAR.md) | 24,483 / 475 | **仅存档**：已被 T9 取代 |
| [tasks/T2-NAVIGATION-STACK.md](tasks/T2-NAVIGATION-STACK.md) | 56,650 / 1,051 | MD3 基准 v2：73 路由 / 51 deep link / 22 参数 interface / 栈操作 15 组规则 |
| [tasks/T3-BOOKSHELF.md](tasks/T3-BOOKSHELF.md) | 79,259 / 1,280 | MD3 基准：书架完整规格（v1 旧基准已作废） |
| [tasks/T4-MULTI-DEVICE.md](tasks/T4-MULTI-DEVICE.md) | 12,705 / 252 | **旧基准**（阅读器工程），待补注 |
| [tasks/T5-READER-PAGE.md](tasks/T5-READER-PAGE.md) | 110,342 / 1,315 | MD3 基准 v2：正文阅读页（v1 旧基准已作废） |
| [tasks/T6-READER-SETTINGS.md](tasks/T6-READER-SETTINGS.md) | 18,959 / 321 | **旧基准**（阅读器工程 HEAD `6755e1e`），**待按 MD3 改写** |
| [tasks/T7-HOME.md](tasks/T7-HOME.md) | 82,847 / 1,250 | MD3 基准：首页双层（仪表盘 6 段 + 信息流 9 种模块），待办账本 48 项 |
| [tasks/T8-SETTINGS.md](tasks/T8-SETTINGS.md) | 93,072 / 1,609 | MD3 基准：设置域（hub 11 入口 + 186 个设置项），待办账本 61 项 |
| [tasks/T9-HDS-FIVE-TABS.md](tasks/T9-HDS-FIVE-TABS.md) | 79,161 / 1,329 | MD3 IA + HDS 能力：五个 tab 主壳，**已实现并上机** |
| [tasks/T10-LEVEL1-BOOKSHELF-MY.md](tasks/T10-LEVEL1-BOOKSHELF-MY.md) | 85,739 / 1,146 | **一级界面两页：书架 + 「我的」**，**已实现并上机** |
| [tasks/T9-REPORT.md](tasks/T9-REPORT.md) | 24,556 / — | T9 实现报告（历史日志，路径保留旧名） |

T1–T10 十份正文合计 **643,217 字节 / 10,028 行**（`wc -c -l` 实测；不含 `tasks/README.md` 与 `T9-REPORT.md`）。

## 六、参考素材

| 文档 | 回答什么问题 |
| --- | --- |
| [reference/huawei-read/INDEX.md](reference/huawei-read/INDEX.md) | 华为阅读截图的接收目录、命名规则与三层取证要求。**当前尚未收到任何截图** |

## 七、本文怎么复核

在 Git Bash 下（PowerShell 没有 `find`/`wc`）：

```bash
cd N:/HarmonyProjects/Finislegado-HarmonyOS
find docs -name "*.md" | wc -l        # 37 = 本文件 + 36 份
ls docs/research/*.md | wc -l        # 11
ls docs/notes/*.md    | wc -l        # 2
cd docs/tasks && wc -c -l *.md        # 注意：输出是「行数 字节数」，不是反过来
```

数字对不上时，**以命令输出为准**，改文档而不是改标准。本项目历史上四批错值全出在「命令写宽了」与「没跑命令就写」两件事上，见 [../AGENTS.md](../AGENTS.md) 0.7.3。

# 状态快照

> 2026-11-28 10:00 前端构建规范 [FRONTEND-SPEC.md](FRONTEND-SPEC.md) **7.5 动效节补一条硬口径**：搜索栏显隐必须补间、不许硬切。两件套 = ① `toggleSearch()` 把 `isSearch` 翻转包进 `getUIContext().animateTo({ duration: Motion.SHORT, curve: Curve.FastOutSlowIn })`，让顶栏占位高度跟着补间；② 搜索框整块挂 `TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: -8 })).animation({ duration: Motion.SHORT, curve: Curve.FastOutSlowIn })`。三条配套约束：位移只取 8vp（再大就和占位高度补间撞在一起，像被拽下来）；`if` 里的 `@Builder` 调用必须外包一层 `Column` 才能挂 `.transition`（`@Builder` 返回 `void`，链式属性编译不过）；发现页的折叠跟手位移不并进 `transition`。验收要求连拍抓到「搜索框半透明、内容还没让位」的中间帧。规范 1,286 → **1,315 行 / 79,664 字节**。代码侧同步改了四页（书架 / 发现 / 订阅 / 阅读记录），四页均已连拍验证过渡在播。
> 2026-11-27 16:45 前端构建规范 [FRONTEND-SPEC.md](FRONTEND-SPEC.md) 按**五个一级界面**（首页 / 书架 / 发现 / 订阅 / 我的）加搜索页、设置页重写：901 → **1,286 行 / 77,421 字节**，待办账本 8 → **12 条**。新增三种顶栏形态（单层 / 双层 / 折叠）、`onWillScroll` + `ScrollSource.EDGE_EFFECT` 过滤回弹、一个节点只能挂一个 `bindSheet`、`Stack` 子组件用 `.position()` 不用 `.align()`、圆弧用 `Canvas` 不用 `Shape`+`Path`；推翻原 6.3「编辑态动作按钮不加容器」（现 6 个全挂玻璃，靠 4vp 间距塞进）。同时订正行数口径：脚本原先用 `len(text.split(chr(10)))`，每个文件多算 1 行，报成 13,047；`wc -l` 真值是 **13,012**（3 个文件末尾无换行符，按文本行数是 13,015）。代码规模 33 个 / 9,952 行 → **35 个 / 13,012 行**；`docs/` 份数 39 不变。
> 2026-11-26 21:05 根目录补 [LICENSE](../LICENSE)（GPL-3.0 全文 674 行 / 35,813 字节，md5 `ba8f0a5eee8cd5fdc2639634fe55cc4b` 与阅读器工程逐字节一致）与 [NOTICE.md](../NOTICE.md)（55 行 / 4,965 字节，六节：上游链条 / 代码来源 / 资源来源 / 修改声明位置 / 无担保与商标 / 对应源码）；[LICENSING.md](LICENSING.md) 10.9 两个缺口标为已补，其中 `app_icon.svg` 经 md5 比对确认为阅读器工程同名文件（`7b4283d65fc1c6d8d31a2eb7d17e1a5e`），来源登记在阅读器 `docs/RESOURCE-LICENSES.md:40`，5 个 tab 图标确认本项目自绘。（体量口径统一用 `wc -l`：LICENSING **439 行 / 32,618 字节**、INDEX **96 行**、STATUS **1,473 行**、AGENTS **237 行**、README **158 行**）
> 2026-11-26 20:55 [LICENSING.md](LICENSING.md) **第十节 10.6 由「没查到的四件事」改为「四件事的查验结果」**：审核指南「名称/图标/内容与他人应用相似」原文（50104 第 6 条 / 1.3 / 50170 Checklist / 50120 受理权利类型 / 应用 UX 体验标准）；华为名下含「图形用户界面」的中国外观设计 **1,162 件**（Google Patents 口径）；华为阅读软著登记公开渠道未取得；四个判例（微信红包 / 珍爱网 / 全民k诗 / 新氧 vs 更美 58 万）。LICENSING 340 → **435 行 / 31,802 字节**；INDEX 摘要同步。
> 2026-11-26 20:40 [LICENSING.md](LICENSING.md) 新增**第十节「仿制界面的法律边界」**（版权之外的商标 / 不正当竞争 / 外观设计 / 混淆四个维度，含本项目逐项自查、风控清单六条、两个真实缺口），并修一处引文坏链接、在 [../AGENTS.md](../AGENTS.md) 第六节加指向；LICENSING 234 → **340 行 / 23,438 字节**。
> 2026-11-26 19:55 前端构建规范 [FRONTEND-SPEC.md](FRONTEND-SPEC.md)（901 行 / 46,927 字节）落库，加入 [INDEX.md](INDEX.md) 第二节「工程与构建」，并绑入 [../AGENTS.md](../AGENTS.md) 的必读序列与第四节末；按它零节实测订正代码规模（28 个 / 3,831 行 → **33 个 / 9,952 行**）与 `docs/` 份数（38 → **39 份**）。
> 2026-11-26 15:30 新增第二十五节（文档误覆盖事故与重建）；`docs/` 份数 37 → **38 份**（新增 BACKEND-INTEGRATION-UI-KEEP）。
> 2026-11-25 11:10 自述文件瘦身：README 里的状态明细、文档清单、取证结论分流到本节与新建的 [INDEX.md](INDEX.md)；新增第二十二节，并按实测订正应用代码规模（2,331 → **3,831 行**）与 `docs/` 份数（30 → **33 份**）。
> 2026-11-25 01:35 项目更名为 **Finislegado-HarmonyOS**（中文名「末页」），目录与 20 个文件 43 处引用一并改；新增第二十一节。
> 2026-11-25 01:20 新增第二十节（T10 一级界面两页任务书落库），并按实测订正任务书合计（九份 557,437 → 十份 643,206 字节；更名前记作 643,197，差 9 字节即 9 处旧目录名）与 `docs/` 份数（25 → 30）；同时补回 T10 被覆盖丢失的前两块。
> 2026-11-24 23:35 按实测更新第一节（28 个 `.ets` / 2,331 行、主壳 285 行）、新增第十七节（理念重写 + T9 实现落地复核）。
> 2026-11-21 建目录时记录，2026-11-21 补 2.4/2.6 两节，2026-11-21 15:35 补第六节（骨架与构建），2026-11-21 16:00 补第七节（前端外壳），2026-11-22 05:52 补第八节（模拟器排队），2026-11-22 06:05 补第九节（HDS 取证），2026-11-22 06:10 补第十节（HDS 上机补测：胶囊真的能出来），2026-11-22 07:05 补第十一节（信息架构基准改为上游 MD3），2026-11-22 07:25 补第十二节（T2 改写完成 + T7 首页任务书落库），2026-11-22 07:42 补第十三节（T3 书架按 MD3 改写完成），2026-11-22 08:10 补第十四节（T8 设置域按 MD3 改写完成），2026-11-22 10:05 补第十五节（T5 正文阅读页按 MD3 改写完成）。
> **阶段：前端外壳已跑通并上模拟器，后端未接入（按用户指示不接）。**
> 新对话接手请直接用 [KICKOFF.md](KICKOFF.md)（一份可贴进对话的简报）。读文档的顺序：先 [../AGENTS.md](../AGENTS.md) 与 [PROJECT-IDENTITY.md](PROJECT-IDENTITY.md)，再看本文，然后 [SEAM.md](SEAM.md) 与 [LICENSING.md](LICENSING.md)。

## 一、现在停在哪

**阶段：假数据前端外壳已建并上过模拟器；T9 的 HDS 五 tab 主壳已落地（双路径，见 17.4，是 2026-11-22 的既成事实）；T10 的两页（书架 + 「我的」一级界面）已实现，并在 2026-11-25 10:20–11:02 做了 v2/v3 两轮上机迭代，逐条结论已补进交付报告第五节（见 22.4 与 22.7）；后端未接入、未配签名。**

**项目名（2026-11-25 01:35 起）：`Finislegado-HarmonyOS`，中文名「末页」。** 目录已由 `legado-harmony-shell` 更名，详见第二十一节。

**本节 2026-11-28 10:05 再按实测更新**（阅读记录页落地后：38 个 `.ets` / **15,700 行**；上一版是 2026-11-27 16:45 的 35 个 / 13,012 行；再上一版是 2026-11-26 19:45 的 33 个 / 9,952 行；再上一版是 2026-11-25 11:10 的 28 个 / 3,831 行；再上一版是 2026-11-24 23:35 的 28 个 / 2,331 行；再上一版是 2026-11-22 13:57 的 27 个 / 2,037 行、主壳 98 行；更早是 2026-11-21 15:29 的「2 个 .ets / 31 行 / 未上机」）。**六次过时的原因相同：快照之后有实现落地而文档没跟。**

| 有什么 | 数量（实测） |
| --- | --- |
| 应用代码 | **38 个 `.ets` / 15,700 行**（`pages/` 9 个 11,323 行 / `components/` 11 个 1,609 行 / `mock/` 7 个 1,645 行 / `model/` 7 个 768 行 / `theme/` 2 个 212 行 / `entryability/` 1 个 108 行 / `util/` 1 个 35 行）。复跑（口径：换行符计数 = `wc -l`，排除 2 个 `*.ets.bak-*`）：`find entry/src -name '*.ets' ! -name '*.bak-*' \| wc -l` → 38；`… -exec cat {} + \| wc -l` → 15,700。**3 个文件末尾无换行符，按文本行数是 15,703**——引用时必须写明口径 |
| 九页行数 | 主壳 `Index.ets` 579 / 书架 **2,097** / 阅读记录 1,951 / 搜索 1,569 / 设置 1,520 / 首页 1,021 / 发现 940 / 我的 927 / 订阅 719（复跑：`wc -l entry/src/main/ets/pages/*.ets`，合计 11,323） |
| T9 实现 | **已落地**（文件时间 2026-11-22 15:14）：主壳双路径（`HdsTabs` + `barFloatingStyle` + 系统材质 / 原生 `Tabs` 平铺降级）+ 新增 `theme/MaterialRuntime.ets`（HDS 能力探测与降级）。HAP 同日 15:14 构建 |
| T10 实现 | **已落地**（代码 2026-11-25 08:18–10:43，HAP 10:43:35 / 479,210 字节）：书架页 862 行（顶栏 / 搜索栏 / 分组条 / 内容区五态 / 编辑浮条 / 浮层 / 11 项溢出菜单 / 8 处出口）、「我的」页 210 行（3 组 14 行 / `SymbolGlyph` / 开关 / 13 处出口）。交付报告原停在 2026-11-25 07:55，2026-11-25 11:22 由实现方补上第五节（M1–M10 逐条），见 22.4 与 22.7 |
| `entry/` 目录 | 已建，含 `module.json5` / 资源 / 入口 Ability |
| 根 `build-profile.json5` | 已建，基线 `6.0.0(20)`（`targetSdkVersion` 同值） |
| 构建 | **已跑通**，产出 `entry-default-unsigned.hap`（见 [BUILD.md](BUILD.md)）；构建必须 `danger-full-access`，四条绕法全失败，见第八节 |
| 上机 | **已做**（模拟器 API 26 / 1280×2832 / 密度 3.5），见第七节与 `docs/EMULATOR.md` |
| 签名 | **未配** |
| 后端 | **未接入**（第六节 6.3 的 HAR 步骤往后排） |
| git 仓库 | **已建并公开（2026-11-30）**：<https://github.com/hbxs0571/Finislegado-HarmonyOS>，默认分支 `main`，首个提交 `47803b7`（149 文件 / 40,007 插入行）。见第二十六节 |
| 任务书 | **十份 643,217 字节 / 10,028 行**（`docs/tasks/`，T1 仅存档、已被 T9 取代；T10 是最新一份），见第二十节与 [tasks/README.md](tasks/README.md) |
| 证据文档 | `docs/` 下合计 **39 份 `.md`**（含 [INDEX.md](INDEX.md)、[GLOSSARY.md](GLOSSARY.md)、[CODE-CONVENTIONS.md](CODE-CONVENTIONS.md)；复跑：`find docs -name *.md \| wc -l` → 39；此前写 33 是未计新增的术语表与编码规约，37→38 是新增 BACKEND-INTEGRATION-UI-KEEP，38→39 是新增 FRONTEND-SPEC） |

## 二、已确认的结论（不需要重查）

### 2.1 拆分可行性

| 结论 | 证据 |
| --- | --- |
| 后端 → 界面的反向依赖只有 **3 条** | 全部指向 `pages/LocalReaderPaginator.ets`，见 [SEAM.md](SEAM.md) 第三节 |
| `LocalReaderPaginator.ets` 是纯逻辑文件 | 840 行、`@Component` 命中 0、被放错了目录 |
| 渲染引擎与 ArkUI 已解耦 | `reader/` 只依赖 `@kit.ArkGraphics2D`，绘制入口接 `drawing.Canvas` |
| `model/` 层零 import | 25 个文件全是纯类型定义 |
| 后端碰 ArkUI 的文件只有 **2 个** | `data/ReaderFontRepository.ets`（`UIContext`）、`data/StartWindowBackground.ets`（`window`） |
| 后端规模 | 181 文件 / 48,101 行 |
| 界面规模 | 79 文件 / 57,732 行 |

### 2.2 真正的成本在哪

**不在后端 48,101 行，在 `pages/Index.ets` 的编排逻辑。**

`entry/src/main/ets/pages/Index.ets` 实测：12,131 行、514 个方法（189 个 `async`）、475 处 `Repository.` 调用。这些方法里相当一部分是「先读哪个仓储、失败怎么回滚、几个仓储之间怎么排序」，物理上住在界面层、逻辑上属于中间层。

**只搬后端，新外壳还得把这 514 个方法重写一遍。**

### 2.3 鸿蒙特色能力的现状

阅读器工程里这四项**一件都没铺底**：

| 能力 | 实测 |
| --- | --- |
| 服务卡片 | `extensionAbilities` 命中 0；`deviceTypes` 只有 `["phone","tablet"]` |
| 分布式 | `distributedKVStore` / `DistributedDataObject` / `deviceManager` 零命中 |
| 一次开发多端 | `breakpoint` / `mediaquery` / 断点系统零命中 |
| 实况窗 / 意图框架 | 零命中 |

一个能说明问题的细节：`ReaderSettingsPage` 在 `Index.ets` 里挂了**四份**（`:10046` / `:10918` / `:11316` / `:11616`），键集还不一致——`:11316` 比 `:10046` 少 11 个键，`:11616` 少 15 个。这是没有响应式布局时用复制粘贴硬顶出来的结果。

### 2.4 许可证（结论已细化，原文见 LICENSING.md）

**GPL-3.0，没有选择余地。** 复用阅读器工程源码 ⇒ 传染 ⇒ 本项目必须 GPL-3.0 发布。

但要把两件事分开看：

| 想做的事 | 能不能 |
| --- | --- |
| 闭源 | **不能** |
| 上架应用商店 | **能**（但华为审核口径未查证） |
| 收费 / 商业化 | **能** |
| 保留自己新增部分的版权 | **能** |

「后端是我写的」在法律上不改变定性——著作权保护具体表达而非功能，逐段翻译属于改编。阅读器工程自己已在 `NOTICE.md:5` 自认「GPL-3.0 衍生工程」，代码里还有 **1,315 处**上游 `.kt` 行号注释、**704 处**「对齐上游」、**16 个文件**「逐字对齐」、**1 个文件**「逐行移植」。

完整论证、四条合法路径、取证命令见 [LICENSING.md](LICENSING.md)。

### 2.5 一个反直觉的判断

**现在定边界，比「等阅读器工程完成后再拆」更省**——项目越完成，`Index.ets` 越大，拆分越贵。阅读器工程的 `docs/ARCHITECTURE.md:159` 已经立了规矩「跨页面共享的新状态一律进 `@ObservedV2` 单例 Store」，本项目可以直接继承。

### 2.6 已安装的设计规则库

2026-11-21 把 [dososo/HarmonyOS-Design](https://github.com/dososo/HarmonyOS-Design) 的三个 Skill 装进了 `~/.dsh/skills`（DSH 的全局 skills 目录，不是本仓库）。

| Skill | 职责 |
| --- | --- |
| `harmonyos-design` | 主 Skill：从零启动 / 实现指导 / 现有产品审视 |
| `review-harmonyos-design` | 严格 Reviewer：只审不改，要求带规则 ID 与证据 |
| `harmonyos-motion-vocabulary` | 把「松手像急刹车」这类模糊描述翻成准确术语与 ArkUI 落点 |

**它是什么**：38 条机器可读规则的规则库 + 3 个 Agent Skill + 评测基线，Apache-2.0，最后更新 2026-10-31，安装的是 tag `v1.0.0` / 提交 `9b83082`。

**它不是什么**：不是 ArkUI 组件库，不是华为官方设计规范，不能直接拿来跑。它的规则分级明确区分 H1/H2（官方）与 H3/H4（观察 / House Style），很多数值（如按压缩放 0.97）标的是 House Style 而非官方标准。引用时**不得**把 House Style 写成官方要求。

**规则分类**（38 条）：foundation 7 / motion 8 / navigation 4 / adaptation 4 / async 4 / interaction 3 / visual 3 / accessibility 3 / performance 2。

与本项目最相关的几条：`HD-FOUNDATION-004`（设计匹配产品语境，不是统一滤镜）、`HD-ADAPT-002`（禁止整页等比缩放代替适配）、`HD-NAV-004`（导航形态随设备适配）、`HD-ASYNC-001`（动效不得虚假表达远端成功）、`HD-VISUAL-002`（视觉值语义分层）、`HD-FOUNDATION-006`（新项目必须建立设计基线）。

安装位置在用户目录而非本仓库，因此**这份安装状态不属于本项目的产物**，重装系统或换机器会丢。需要时的重装命令：

```bash
git clone --depth 1 https://github.com/dososo/HarmonyOS-Design.git
cp -r HarmonyOS-Design/skills/harmonyos-design          ~/.dsh/skills/
cp -r HarmonyOS-Design/skills/review-harmonyos-design    ~/.dsh/skills/
cp -r HarmonyOS-Design/skills/harmonyos-motion-vocabulary ~/.dsh/skills/
```

## 三、下次动手前必须先解决什么

按顺序，前一项不解决不要开下一项：

### 3.0 先查证应用商店对 GPL 的审核口径（可与 3.1 并行）

**如果这个项目的目标是上架收费，这一条必须先有答案。**

现状：**没有查到**华为应用市场审核政策对 GPL 应用的一手规定。搜索只返回《应用审核指南》（`developer.huawei.com/consumer/cn/doc/app/50104`）与上传流程文档，没有针对开源许可证的明确条款。

这不是小事：Apple App Store 因 DRM 与附加限制条款和 GPLv3 存在公认冲突，华为 AppGallery 是否类似**不能替它下结论**。

两个确认办法：

1. 逐条读《应用审核指南》，看有无「开源许可证」「源码提供」相关条款
2. 向华为开发者支持提工单：「GPL-3.0 许可的应用能否上架，源码以 GitHub 链接形式提供是否满足要求」

**在这个问题有明确答复之前，本项目不假设「能上架」。** 详见 [LICENSING.md](LICENSING.md) 第六节。

### 3.1 先做一个 HAR，跑通编译（**这是技术上的第一件事**）

`SEAM.md` 的所有结论都是**静态依赖分析**，没有实际编译过。所以第一个动作不是写界面，是：

1. ~~新建 `entry/` + 根 `build-profile.json5`，基线照阅读器工程写 `6.0.0(20)`~~ → **已完成**（2026-11-21 15:20，见 [BUILD.md](BUILD.md)）
2. 把阅读器工程的后端（`data/` `model/` `reader/` `bookSource/` `readaloud/` `lib/`）复制过来，建成一个 HAR 模块 —— **未做**
3. 跑通 `hvigorw assembleHap` —— **骨架已跑通**（产出未签名 HAP），但**还没带后端**

**第 1 步和第 3 步的空壳部分过了；第 2 步与「带后端的 HAR」没过，所以「能拆」这个结论仍未验证。**

已知会撞的坑（阅读器工程实测，见 [../AGENTS.md](../AGENTS.md) 第五节）：`sourceengine` 必须作为工程内模块接入，`file:` 依赖会在打包 .abc 阶段崩。另外 `ohpm install --all` 这个参数**不存在**，AGENTS.md 那条要改成 `ohpm install`。

### 3.2 再定「编排层放哪」

`Index.ets` 那 514 个方法必须有个去处。三条路：

| 路 | 代价 | 什么时候选 |
| --- | --- | --- |
| 重写一遍 | 高（但新外壳本来就要重写界面逻辑） | 如果新外壳的交互和现在差别很大 |
| 先 Store 化再搬 | 中（2,000–3,000 行） | 如果新外壳交互接近现在 |
| 只搬后端、编排跟着新界面长 | 低启动成本、高风险 | 不推荐——会重演 `Index.ets` |

**这一条现在不要决定**，等 3.1 过了、看过 HAR 里到底有什么之后再定。

### 3.3 最后才谈界面

鸿蒙特色那四项（卡片 / 分布式 / 多端 / 实况窗）需要先想清楚**哪些真的要用**，不是全都做。这一条要等 3.1、3.2 有结论。

## 四、明确不做的事

- **不动阅读器工程。** 准备阶段一行代码都不改它。
- **不写实现提示词。** 等 3.1 有结论再说。
- **不重测阅读器工程已经测过的结论。** 那些在它的 `docs/` 里，直接引用。
- ~~**不建 git 仓库。** 等有代码了再说。~~ **已作废（2026-11-30）**：仓库已建并公开，见第二十六节。

## 五、怎么复核本文

本文的数字与 [SEAM.md](SEAM.md) 同源，复跑命令在 `SEAM.md` 第九节。

阅读器工程的行号会漂。引用前先确认：

```bash
cd N:/HarmonyProjects/legado-with-md3-harmonyos
wc -l entry/src/main/ets/pages/Index.ets    # 2026-11-21 15:20 实测 12,214
git log --oneline -1                         # 2026-11-21 15:20 实测 HEAD 6755e1e
```

## 六、2026-11-21 15:35 新增：骨架与构建

### 6.1 做了什么

| 项 | 结果 |
| --- | --- |
| 工程骨架 | `AppScope/` + `entry/` + 根 `build-profile.json5` + `hvigorfile.ts` + `hvigor/hvigor-config.json5`，基线 `6.0.0(20)` |
| 占位界面 | `entry/src/main/ets/pages/Index.ets`（31 行，一屏自检按钮） |
| 入口 | `entry/src/main/ets/entryability/EntryAbility.ets`（31 行，只 loadContent） |
| 构建脚本 | `scripts/build.sh`，封装 4 个必需环境变量 |
| 构建结果 | `BUILD SUCCESSFUL`，产出 `entry-default-unsigned.hap`（debug 22,711 字节 / release 16,507 字节） |
| 文档 | `docs/BUILD.md`（构建说明与踩坑）、`docs/research/IA-INVENTORY.md`（信息架构盘点）、`docs/research/COPY-ASSETS.md`（文案与组件盘点，由 teammate 产出） |

### 6.2 实测发现的、与旧文档不一致的地方

| 旧说法 | 实测（2026-11-21 15:20） |
| --- | --- |
| 后端 181 文件 / 48,101 行 | **182 文件 / 48,485 行**（`bookSource/` 从 16 变成 17） |
| 界面 79 文件 / 57,732 行 | **79 文件 / 58,219 行** |
| `pages/Index.ets` 12,131 行 / 514 方法 / 475 处 `Repository.` | **12,214 行 / 191 个 `async` / 708 处 `Repository.`** |
| 中文字面量 4,249 条、`Text('中文')` 637 处 | **5,287 条（去重 2,923）、`Text()` 659 处**（见 [COPY-ASSETS.md](research/COPY-ASSETS.md)） |
| 反向依赖 3 条全部指向 `LocalReaderPaginator.ets` | **仍然成立** |
| 后端碰 ArkUI 的文件只有 2 个 | **仍然成立** |
| 鸿蒙特性四项零命中 | **仍然成立**（`breakpoint`/`mediaquery`/`extensionAbilities`/`distributedKVStore` 全 0） |

原因：阅读器工程 HEAD 从写文档时的状态前进到了 `6755e1e`（2026-11-21 14:35）。**行数会漂，引用前先复跑。**

### 6.3 还没做的

- **HAR 模块没建**，后端一行没复制。SEAM.md 的「能拆」仍未经过编译验证。
- **商店 GPL 审核口径仍未查证**（3.0）。本次试了一轮联网检索，只返回华为官网/百科/AppCircle 等无关来源，**没拿到一手规定**，不能下结论。
- **设计基线没写**。信息架构这一项的数据在 `docs/research/IA-INVENTORY.md`，但 11 项结构产出尚未成文。

## 七、2026-11-21 16:00 新增：前端外壳（不接后端）

### 7.1 用户指示

User said（2026-11-21 15:34）：「不要接入后端，只是做个前端出来」

因此**跳过了第六节 6.3 列的「HAR 模块」这一步**——那是为了接后端做准备。
改为直接做假数据驱动的界面外壳。HAR 那件事没有取消，只是往后排。

### 7.2 做了什么

| 项 | 结果 |
| --- | --- |
| 代码规模 | **27 个 .ets / 2,037 行**（2026-11-21 15:59 实测） |
| 设计 Token | `theme/Tokens.ets`（84 行）：间距/圆角/字号/语义色/动效时长，带来源分级 |
| 视图模型 | `model/` 5 个文件，界面专用，不复用后端 245 行的 Book 实体 |
| 假数据 | `mock/` 5 个文件，全部标注虚构 |
| 组件 | `components/` 8 个 |
| 页面 | 主壳 + 五页（首页/书架/发现/订阅/我的） |
| 构建 | `BUILD SUCCESSFUL`，产出 `entry-default-unsigned.hap` |
| **上机** | **已做**。装进模拟器（API 26 / 1280×2832），五页可点击切换、可滚动、列表可切网格 |
| 截图 | `docs/screenshots/` 下 15 张（8 张前端五页 + 3 张 HDS 探针 v1/v2 + 4 张 HDS 探针 v6 四变体 + 1 张 hds-v5-v2） |
| 文档 | `docs/FRONTEND.md`（现状、设计决策、未做清单） |

### 7.3 上机验证时发现的真实缺陷（已修）

> 下表「证据」列里提到的 `shelf.jpeg` / `3-discover.jpeg` / `v5-filter.jpeg` / `v2-4-rss.jpeg` 是当时的中间截图，2026-11-21 16:00 已按「只留最终版」清理，现不在 `docs/screenshots/` 下。文字记录保留，图片不再提供。

| 缺陷 | 原因 | 证据 |
| --- | --- | --- |
| 所有封面是纯黑 | ArkUI 的 `backgroundColor` **不认 `hsl()` 字符串**，退化成透明且不报错 | 第一版截图 `docs/screenshots/shelf.jpeg` |
| 订阅页顶部「20 未读」但只有 3 条未读 | 源未读数是手写的，文章另写 | `docs/screenshots/3-discover.jpeg` 时期的截图 |
| 书架「在读 7」点进去有 9 本 | 分组 bookCount 是手写的 | `docs/screenshots/v5-filter.jpeg` |
| 订阅页时间显示「11 月 21 日」而非「1 小时前」 | mock 时间戳常量算成了 2025 年 | `docs/screenshots/v2-4-rss.jpeg` |

前三个都属同一类错误：**两个地方表达同一件事，其中一个是手写的**。
修法统一为「从真源算」，已写进 `docs/FRONTEND.md` 3.5 节。

### 7.4 没做的

| 项 | 状态 |
| --- | --- |
| 接后端 | **没做**，按用户指示 |
| 持久化 / 网络 | 没做 |
| 页面跳转 | 没做，五页并列，点书无反应 |
| 阅读页 | **没做**，九个页面里最重要的那个 |
| 响应式 | 没做，网格固定 3 列，平板/折叠屏未验证 |
| 浅色模式 | **未验证**，模拟器是深色 |
| 真机 | 没做，只在模拟器上跑过 |
| 签名 | 没做，装的是未签名 HAP（模拟器允许） |
| 无障碍实走 | 未做，只有代码层面的 `accessibilityText` 声明，没开屏幕朗读走一遍 |

### 7.5 复跑

```bash
cd N:/HarmonyProjects/Finislegado-HarmonyOS
bash scripts/build.sh    # 需 danger-full-access
```

详细说明见 [FRONTEND.md](FRONTEND.md)。


## 八、2026-11-22 05:52 新增：模拟器排队（搬自阅读器工程）

### 8.1 用户指示

User said（2026-11-22 05:45）：「把上游的模拟器规则搬过来，你也给我排队，不要随便占用模拟器」

### 8.2 做了什么

| 动作 | 结果 |
| --- | --- |
| 复制 `scripts/emu.sh` | 597 行，来自 `../legado-with-md3-harmonyos/scripts/emu.sh`，**一字未改** |
| 复制 `scripts/emu-nav.py` | 499 行，纯标准库（io/json/os/sys），无项目耦合 |
| 建 `tmp/` 与 `tmp/routes/` | 锁目录 `tmp/emulator.lock` 与录制的 UI 路径都落在这里 |
| `.gitignore` 补 `tmp/` | 上游靠 `tmp/` 被忽略，本工程原来没有这条 |
| 写 `docs/EMULATOR.md` | 276 行，照上游 221 行口径改写包名与构建脚本名 |
| 还原临时探针 | 删 `pages/Probe.ets`、`main_pages.json` 恢复只注册 `pages/Index`、`EntryAbility.ets:18` 恢复 `loadContent('pages/Index')` |

### 8.3 锁机制的行为（已实测，不是照抄文档）

2026-11-22 05:51 实测序列：

| 步骤 | 命令 | 结果 |
| --- | --- | --- |
| 查锁 | `emu.sh who` | `空闲（无锁）`，退出码 0 |
| 占锁 | `emu.sh claim --for '验证锁机制' --session test-a` | `已占锁: test-a ｜ 用途: 验证锁机制 ｜ 开始: 2026-11-22 05:51:52`，退出码 0 |
| 重复占 | `emu.sh claim --for '抢锁' --session test-b` | 退出码 **3**，stderr 打印持有者 + 「等对方 release 再来，不要抢」 |
| 他人释放 | `emu.sh release --session test-b` | 退出码 **3**，stderr「锁不属于本会话（持有者: test-a ｜ 本会话: test-b）；确信可清再加 --force」 |
| 本人释放 | `emu.sh release --session test-a` | `已释放锁`，退出码 0 |
| 无锁时点控件 | `emu.sh tap 0` / `emu.sh tap-text 书架` | 退出码 **2**，stderr 要求先 claim，**没有点下去** |
| 无锁时启停 | `emu.sh start` | 退出码 **2**，同上 |

`emu.sh status` 在设备在线时输出：
```
设备: 在线 (127.0.0.1:5555)
密度: 3.5  视口: 365x809vp
实例: Mate 90 Pro 运行中
锁: 空闲
```
密度自检正常（3.5 / 365×809vp），与上游文档记录一致。

### 8.4 一个上游文档没写的坑：两把锁互不可见

锁目录是 `$PROJECT_ROOT/tmp/emulator.lock`，`PROJECT_ROOT` = 脚本上一级目录。所以：

- 本工程的锁在 `Finislegado-HarmonyOS/tmp/emulator.lock`
- 阅读器工程的锁在 `legado-with-md3-harmonyos/tmp/emulator.lock`

**两把锁互不可见，但抢的是同一台模拟器。** 2026-11-22 05:51 实测：本工程 `emu.sh who` 报「空闲（无锁）」的同时，`../legado-with-md3-harmonyos/tmp/emulator.lock/owner` 里躺着 `session=lead-booksource-ui-impl`（since 2026-11-22 04:37:18）。

**所以排队规则是「两边都要查」，不是「查本项目 emu.sh 就够了」。** 已写进 `docs/EMULATOR.md` 第一节。

### 8.5 没做的

| 项 | 状态 |
| --- | --- |
| 改 `do_cap` 默认截图路径 | **没改**。仍默认存当前目录（`$PWD/cap-HHMMSS.jpeg`）。本工程截图约定存 `docs/screenshots/`，靠调用时显式传路径 |
| 跨项目统一锁 | **没做**。要让两把锁合并成一把，得让 `LOCK_DIR` 指向同一个绝对路径，那等于改上游脚本语义，不是「搬规则」 |
| 探针 v4 上机判读 | **没做**。隔壁持锁中（`lead-booksource-ui-impl`），按规定不抢占。探针文件已删，要重验需重写 |
| `docs/EMULATOR.md` 的逐页路标 | **没做**。本工程只有五个顶层 tab、没有页面栈，等独占模拟器走一遍再补 |

### 8.6 复跑

```bash
cd N:/HarmonyProjects/Finislegado-HarmonyOS
bash scripts/emu.sh who       # 先查锁
bash scripts/emu.sh status    # 设备/密度/实例/锁
```

## 九、2026-11-22 06:05 新增：HDS 取证（液态玻璃到底有没有）

### 9.1 起因

User said（2026-11-22 05:30 前后）：「我反正是没在你这个界面上看到一点鸿蒙特色，液态玻璃悬浮导航栏呢？背景就纯黑的，有啥好看的？你不要自己做，你的主要工作就是取证判断然后给我实现的提示词」。

于是要回答一个问题：**「液态玻璃」是我没用，还是本机没有？**

### 9.2 结论

**有，而且是华为自己的设计系统 HDS（`@kit.UIDesignKit`）。阅读器工程一处都没用（0 处 import）。**

| 能力 | 官方 API | @since | 编译（compatible 6.0.0(20)） | 上机 |
| --- | --- | --- | --- | --- |
| 液态玻璃材质 | `hdsMaterial.MaterialType.IMMERSIVE` | 6.1.0(23) | **通过**（仅 WARN） | 运行时探测返回 `[101]`，即**本机只支持 IMMERSIVE 一种** |
| 悬浮胶囊底栏 | `HdsTabs.barFloatingStyle` | 6.1.0(23) | **通过**（仅 WARN） | **已上机看到胶囊**（见第十节）：必须同时给 `barOverlap(true)` |
| 顶栏标题栏材质 | `HdsNavigation.titleBar` 的 `systemMaterialEffect` | 6.1.0(23) | **通过** | 未上机 |
| `NavDestination` 侧材质 | **不存在** | — | — | — |

**关键结论三条**：

1. **@since 6.1.0(23) 的 HDS API 在 `compatibleSdkVersion 6.0.0(20)` 下编译放行**，只有 WARN，不需要抬基线。
2. **运行时 `hdsMaterial.getSystemMaterialTypes()` 返回 `[101]`**（`MaterialType.IMMERSIVE`），这是本机支持沉浸材质的确切证据。
3. **当时肉眼没看到悬浮与材质效果**——但这是**探针漏了 `barOverlap` 导致的误判**，已于 2026-11-22 06:08 补测订正，见第十节。

### 9.3 做了什么

| 动作 | 结果 |
| --- | --- |
| 精读 SDK 里 11 个 HDS 声明文件（9,113 行） | 提取出全部组件、接口、枚举、方法签名 |
| 统计 `UIDesignKit.json` 的 946 条接口记录 | 版本分布与四个 syscap 占比 |
| 写探针 `pages/Probe.ets` 并编译 | `BUILD SUCCESSFUL in 11s 20ms`，7 条 WARN，0 ERROR |
| 上模拟器跑探针 v1/v2 | 材质探测返回 `[101]`；悬浮底栏无可见效果；点击切换正常 |
| 写 `docs/research/HDS-CAPABILITY.md`（420 行） | 全部结论、API 位置、复跑命令 |

### 9.4 已还原的东西

探针是临时的，已全部还原：删 `pages/Probe.ets`、`main_pages.json` 只留 `pages/Index`、`EntryAbility.ets:18` 改回 `loadContent('pages/Index')`。

### 9.5 没做的

| 项 | 状态 |
| --- | --- |
| `barFloatingStyle` 极端边距（100/200）上机 | **已补做**（2026-11-22 06:08，见第十节）。结论：胶囊靠 `barOverlap(true)` 而非边距 |
| `HdsNavigation.titleBar` 的 `systemMaterialEffect` 上机 | **没做** |
| `ScrollEffectType` 四档上机对比 | **没做** |
| 真机（非模拟器）验证 | **没做**。本机没有真机 |
| `HdsListItemCard` 的 `prefix/suffix` 覆盖度 | **没做** |

### 9.6 复跑

```bash
SDK='/d/Program Files/Huawei/DevEco Studio/sdk/default'
ls -la "$SDK/hms/ets/api/" | grep -i hds          # 11 个文件
wc -l "$SDK"/hms/ets/api/@hms.hds.* | tail -1      # 9113 总行数
grep -rn 'UIDesignKit\|hdsMaterial\|HdsTabs' /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets | wc -l   # 0
```

---

## 十、2026-11-22 06:10 新增：HDS 上机补测（胶囊真的能出来）

### 10.1 用户指示

User said (m01472)：「可以上机测一下，现在没有人在用模拟器」。

### 10.2 结论：上一轮说「看不出效果」是我漏测了一个变量

上一轮第九节的结论是「`barFloatingStyle` 参数生效，但肉眼没变化」。**这个结论是错的，根因是探针没给 `barOverlap`。**

探针 v6 把两个变量拆开做 2x2（截图全部 1280x2832，2026-11-22 06:08 实拍）：

| 变体 | `barOverlap` | 边距 | 上机结果 | 截图 |
| --- | --- | --- | --- | --- |
| A | `false` | 16 | 底栏贴底、全宽、无圆角、无胶囊 | `docs/screenshots/v6-a.jpeg` |
| B | `true` | 16 | **深棕色圆角胶囊出现**，贴底，左右各 16 | `docs/screenshots/v6-b.jpeg` |
| C | `false` | 100 | 底栏仍贴底、**全宽无胶囊** | `docs/screenshots/v6-c.jpeg` |
| D | `true` | 100 | **胶囊明显浮起**，左右各 100、距底 100，半透明透出下方橙色 | `docs/screenshots/v6-d.jpeg` |

两条硬结论：

1. **`barOverlap(true)` 是胶囊出现的前提。** 不给它，`barSideMargin` / `barBottomMargin` 只改底栏内部留白（A 与 C 对比：边距 16 到 100，形态不变）。
2. **`IMMERSIVE` 材质确实采样背景色。** 同一份 `systemMaterialEffect` 配置下，胶囊压在蓝色带上时呈深藏青（`docs/screenshots/hds-v5-v2.jpeg`），压在橙色带上时呈棕橙（`v6-b.jpeg` / `v6-d.jpeg`）。这是「把背景色吸上来再压暗」的行为，不是固定色遮罩。

### 10.3 做了什么

1. 按 [EMULATOR.md](EMULATOR.md) 先 `bash scripts/emu.sh claim --for "HDS 探针上机判读" --session lead-hds-probe`（码 0），收尾 `release`（码 0）。
2. 写探针 v5（3 变体）与 v6（4 变体，2x2 分离 `barOverlap` 与边距），编译 `BUILD SUCCESSFUL`。
3. 装包 + `aa start` + `emu.sh cap` 截图，逐张判读。
4. 记录三个 ArkTS 编译坑（都写进了 [research/HDS-CAPABILITY.md](research/HDS-CAPABILITY.md) 7.5）：`HdsTabs` 要显式 import；对象字面量不能直接塞进 `barFloatingStyle`（要先声明 `HdsTabsFloatingStyle` 类型变量）；controller 必须是 `HdsTabsController` 而不是 `TabsController`。
5. 同步更新 [research/HDS-CAPABILITY.md](research/HDS-CAPABILITY.md)：重写 7.2/7.3，新增 7.5/7.6，订正零节速览表两行与一句话结论，重写第十一节「不能声称的事」与第十二节「下一步该验什么」。

### 10.4 已还原的东西

- 删 `entry/src/main/ets/pages/Probe.ets`。
- `entry/src/main/resources/base/profile/main_pages.json` 恢复 `{"src":["pages/Index"]}`。
- `entry/src/main/ets/entryability/EntryAbility.ets:18` 从备份还原为 `loadContent('pages/Index'`。
- 删根目录 `cap-*.jpeg` 临时截图；四张判读用截图归档到 `docs/screenshots/`。
- 收尾后重跑 `bash scripts/build.sh debug` → `BUILD SUCCESSFUL in 9s 203ms`，工程干净。

### 10.5 没做的

| 项 | 状态 |
| --- | --- |
| `HdsNavigation.titleBar` 的 `systemMaterialEffect`（顶栏材质）上机 | **没做** |
| `ScrollEffectType` 四档视觉对比 | **没做** |
| `gradientMask` / `miniBar` / `barOpacity` / `lightColor` / `thermoCtrl` | **没做** |
| `MaterialLevel` 四档差异 | **没做**（全程用 `GENTLE`） |
| 真机验证 | **没做**，本机没有真机 |
| 色散/折射/模糊半径这类细粒度材质特征的量化 | **没做**，没有测量手段 |

### 10.6 复跑

```bash
cd /n/HarmonyProjects/Finislegado-HarmonyOS
bash scripts/emu.sh claim --for "重跑 HDS 探针" --session my-test
# 重写 entry/src/main/ets/pages/Probe.ets（v6 源码见本次对话记录）
# main_pages.json 加 "pages/Probe"；EntryAbility.ets:18 改 'pages/Probe'
bash scripts/build.sh debug
cd entry/build/default/outputs/default && hdc install -r entry-default-unsigned.hap
hdc shell aa start -a EntryAbility -b io.legado.harmonyshell
cd - && bash scripts/emu.sh cap
# 收尾：删 Probe.ets、还原 main_pages.json 与 EntryAbility.ets、emu.sh release --session my-test
```

---

---

## 十一、2026-11-22 07:05 新增：信息架构基准改为上游 MD3

### 11.1 用户指示

User said（2026-11-22 06:37）：**「信息架构要不照搬上游的上游吧，毕竟上游还没开发完」**

这是对 T2–T6 全部任务书基准的口径变更：
- **旧基准**：`legado-with-md3-harmonyos`（阅读器工程，HarmonyOS 移植，进行中）
- **新基准**：`legado-with-MD3`（Android 原版 Legado，Material 3 版，完整）

理由（用户给的，也经实测印证）：阅读器工程自己还没开发完——41 个页面、七张对照表里「已接 1039 / 未接 156 / 不适用 31」，拿它当基准等于把「未接的 156 项」也继承下来。而且它自己有硬伤：49 个 `pages/*.ets` 里真正的路由页只有 `pages/Index.ets` 一个，没有页面栈。

### 11.2 新基准的实测规模（MD3 HEAD `bba5c64`）

| 指标 | 数字 |
| --- | --- |
| `.kt` 文件 / 总行 | **1,771 / 344,899** |
| `*Screen.kt` / 总行 | **92 / 49,628** |
| `*RouteScreen.kt` | 13 |
| `MainRoute` 实现类 | **72** |
| `MainRouteConst.ROUTE_*` 常量 | 51 |
| ui/main | 62 文件 / 23,663 行 |
| ui/main/homepage（首页信息流子系统） | 19 文件 / 4,983 行 |
| ui/config（设置域） | 82 文件 / 14,454 行 / **211 个设置项** |
| ui/book（书籍域） | 20 子域 / 43 个 Screen / 30,370 行 |
| ui/book/read（正文阅读） | 114 文件 / **43,914 行** |

### 11.3 新旧基准对比（照搬 MD3 意味着什么）

| 维度 | 阅读器工程（旧） | MD3（新） | 差异 |
| --- | --- | --- | --- |
| 路由 | 19 个 `AppRoute` + 11 个 `ProfileRoute` = 30 | **72** | 2.4× |
| 页面栈 | 无（一长串 `if / else if`） | 真 `NavKey` + `NavBackStack` | 结构不同物种 |
| 真路由页文件 | 1（`pages/Index.ets`） | 92 个 `*Screen.kt` | — |
| 首页 | 空壳 | 仪表盘 6 section + 信息流 8 种 module | 全新 |
| 书架 | 单层网格 3 列 | 分组 HorizontalPager + 三形态 + 13 浮层 + 横竖屏四组布局 | 3× 以上 |
| 设置 | 散落 | 1 hub 11 入口 + 15 子域 211 项 | 全新 |
| 人物/知识/事件 | 无 | 7 页 4,568 行 | 全新 |
| 漫画 | 无 | 15 文件 7,427 行 | 全新 |
| AI | 无独立页 | AiChatScreen + 4 个配置页 | 全新 |

**已对齐、可直接沿用的**：主导航五项（`MainDestination.kt` 与 `MainNavigationSettings.ets:12` 一致）、默认落地页 `bookshelf`（两边一致）、rail 判据 456/480/600（阅读器工程已对齐 MD3 的 `shouldUseNavigationRail`）。

### 11.4 做了什么

1. **新建 [research/IA-MD3.md](research/IA-MD3.md)（27,224 字节 / 447 行）**，十节：结论速览 / 主导航五项 / 路由总表 72 项（按域分 11 组，每项给行号+路由类+参数）/ 五个 tab 的信息架构 / 设置域（hub 11 入口 + 15 子域规模 + 设置数据类字段总账）/ 书籍域（20 子域 + 43 个 Screen 按行数降序）/ 其它域 / 与阅读器工程的 12 行差异对照 / 对本项目任务书的影响 / 明确不能声称的 5 件事 / 复跑命令。
2. **重写 [tasks/README.md](tasks/README.md)**：加「⚠ 基准已变更」章节、任务清单表加「基准」「状态」两列（T1 可执行不需改写；T2/T3/T5/T6 待改写；T4 基本可用需补注）、新旧规模对比表、七步改写计划。
3. **README.md**：状态行改为「2026-11-22 07:05」，文档索引补 3 行（IA-MD3.md / OFFICIAL-READER-REFERENCE.md / tasks/README.md）。
4. 订正 STATUS.md:453 的包名笔误：`io.legado.harmony-shell` → `io.legado.harmonyshell`（与 `AppScope/app.json5:4` 一致）。

### 11.5 文档初稿的错，已订正

| 初稿 | 实测 |
| --- | --- |
| homepage 子系统 4,275 行 | **4,983 行**（19 文件） |
| config 合计 84 文件 15,337 行 | **82 文件 14,454 行** |
| book 21 个子域 | **20 个** |
| book 37 个 Screen | **43 个** |

### 11.6 没做的

| 项 | 状态 |
| --- | --- |
| 六份任务书按 MD3 新口径改写 | **部分做了**：T2 已改写（见第十二节）；T3/T5/T6 仍按旧基准，T4 需补注 |
| T7（首页）任务书 | **已写**（2026-11-22 07:20，82,845 字节 / 1,250 行，见第十二节） |
| T8（设置域 211 项）任务书 | **没写** |
| MD3 的 73 个路由逐字抄成 ArkTS 类型 | **任务书里已定义（T2 5.1 节），代码未写** |
| 人物/知识/事件、漫画、AI 这些 MD3 独有页在鸿蒙端有没有对应能力 | **未查证** |

### 11.7 模拟器占用已释放（2026-11-22 06:52）

用户 2026-11-22 06:50 指示「你先取消对模拟器的占用」。核查与处置：

- 本项目锁 `tmp/emulator.lock`：**不存在**（上一轮 06:10 收尾时已 `emu.sh release`）。`bash scripts/emu.sh who` 返回「空闲（无锁）」。
- 本项目在模拟器上的应用 `io.legado.harmonyshell`：**已 `aa force-stop`**，进程查不到，前台已让给 `io.legado.harmony`（隔壁阅读器工程）。
- 工程残留：`Probe.ets` 不存在、`main_pages.json` 只有 `pages/Index`、`EntryAbility.ets:18` 指向 `pages/Index`、根目录无 `cap-*.jpeg`、`tmp/_wtest.txt` 已删。
- **隔壁阅读器工程的锁仍在**（`legado-with-md3-harmonyos/tmp/emulator.lock/owner`，session=`lead-booksource-ui-impl`，since=2026-11-22 04:37:18）。那是别的会话的锁，**没动**。两把锁互不可见（见第八节），所以下次本项目要用模拟器前必须两边都查。

## 十二、2026-11-22 07:25 新增：T2 按 MD3 改写完成 + T7 首页任务书落库

### 12.1 用户指示

User said (m01974)：「信息架构要不照搬上游的上游吧，毕竟上游还没开发完」
User said (m02171)：「那就继续写。」

即：把任务书的基准从阅读器工程（`legado-with-md3-harmonyos`）改成它的上游 MD3（`legado-with-MD3`，HEAD `bba5c64`），并继续写下去。

### 12.2 本轮做了什么

| 动作 | 文件 | 规模 |
| --- | --- | --- |
| 全量重写 | `docs/tasks/T2-NAVIGATION-STACK.md` | 56,634 字节 / 1,050 行（原 14,433 字节） |
| 新写 | `docs/tasks/T7-HOME.md` | 82,845 字节 / 1,250 行 |
| 更新 | `docs/tasks/README.md` | 6,909 字节 / 91 行（原 3,631 字节 / 84 行） |
| 更新 | `docs/STATUS.md` | 本节 |

`docs/tasks/` 现有 7 份任务书，合计 **234,298 字节**。

### 12.3 T2 的要点

- **73 个路由类**（不是 72，也不是旧基准的 19 个）。准确数字的复跑命令写在任务书 2.1 节：`grep -cE "^\\s*(data object|data class)\\s+MainRoute" MainNavKey.kt` = 71，加 `ui/rss/` 下 2 个独立文件（`MainRouteRssSort.kt` / `MainRouteRssRead.kt`）= 73；`grep -c "entry<" MainNavGraph.kt` = 73 交叉验证。
- 误记成 72 的根因已写进文档：grep 模式里带上 `|class|object` 时会把 `object MainRouteConst` 也算进去得 72，而真实现类是 71。
- **51 个 deep link 常量**逐字抄；剩下 22 个类没有常量，要求按类名转 kebab 补。
- **15 组栈操作规则**逐组抄（含 ReadBook 从 BookInfo 回来复用会话、ReadManga 全局单例、AudioPlay 单例、设置子页恒为三层、TxtTocRule 的双模式压栈等）。
- **三档过渡时长**：NAV_SLIDE_DURATION_MILLIS=480 / 阅读页 tween(600) / 详情页 tween(300)；modal overlay 组进出场都是 None。
- HDS 侧关键：`HdsNavigationInterface = (pathInfos?: NavPathStack) => HdsNavigationAttribute`（接原生 NavPathStack）；`NavDestinationBuilder = (name: string, pageInfos: Object) => void` **是两个参数**，不是原生单参数版；`.hideNavBar(true)` **必须给**，否则宽窗口自动 Split 会把 T1 的悬浮底栏顶掉。

### 12.4 T7 的要点

- 首页是 **MD3 的双层结构**：上层仪表盘（6 个可显隐 section）+ 下层信息流（9 种模块类型）。本项目现在的 `HomePage.ets`（69 行，三行 SectionHeader + BookStrip）与上游完全不同，要整体重写。
- 待办账本 **48 项**，本任务做 47 项；第 15 项（首页模块管理面板，533 行 + `manage/` 6 文件 1,046 行）拆出为 **T7b**；第 48 项（`getSourceExploreKinds`）上游自己也是空实现，记录在案不挂号。
- **三处写死的决策**（带理由，后续不许改口）：
  1. ArkUI `WaterFlow` 无跨列 item 能力 → 每个模块独立容器 + 外层 `Scroll`，不能像 MD3 那样在同一个 `LazyVerticalStaggeredGrid` 里混排。**这是已知偏离。**
  2. 不实现折叠顶栏（`GlassMediumFlexibleTopAppBar` 的 `collapsedFraction` 连续插值），改用固定 `Row`。挂号到 T2 的顶栏材质探针。
  3. WebDAV 三个按钮只改 mock 状态，不接真实备份。**这是明确降级。**
- 两个最容易做错的算法：
  - 辉光进度条（`HomeScreen.kt:934`）：`alpha = 0.18 * fromTop²`（**二次衰减，不是线性**）、`diffusion = 48 * (1 - fromTop)`（越靠上越宽）、`fadeStart = progressW - diffusion * 0.15`（起点左偏）。
  - 半圆进度条（`:1120`）：Compose 的 `drawArc(180f, 180f)` 是**上半圆**，ArkUI Canvas 的 `arc` 角度换算不同，写反会得到倒挂仪表。
- 文案：`string.json` 从 4 条扩到 31 条（新增 27 条），**不许写中文字面量**。

### 12.5 没做的

| 项 | 状态 |
| --- | --- |
| T3-MD3 书架任务书改写 | **已完成**（见第十三节） |
| T8 设置域（211 项）任务书 | **没做** |
| T5-MD3 / T6-MD3 改写 | **没做** |
| T4 补注 MD3 原文引用 | **没做** |
| T7b 首页模块管理面板任务书 | **没做** |
| 任何代码 | **一行没写**（本轮全部是文档） |
| 构建 / 上机 | **没跑**（无代码变更，不需要） |

### 12.6 复跑

```bash
cd /n/HarmonyProjects/Finislegado-HarmonyOS
wc -c docs/tasks/*.md
wc -l docs/tasks/T2-NAVIGATION-STACK.md docs/tasks/T7-HOME.md
# 路由数复核
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/main
grep -cE "^\s*(data object|data class)\s+MainRoute" MainNavKey.kt
grep -c "entry<" MainNavGraph.kt
```

## 十三、2026-11-22 07:42 新增：T3 书架按 MD3 改写完成

### 13.1 用户指示

User said (m02171):「那就继续写。」—— 承接 m01974「信息架构要不照搬上游的上游吧，毕竟上游还没开发完」，按 [tasks/README.md](tasks/README.md) 的改写计划，T2（07:15）、T7（07:25）之后本轮做 **T3 书架**。

### 13.2 做了什么

| 动作 | 结果 |
| --- | --- |
| 重写 [tasks/T3-BOOKSHELF.md](tasks/T3-BOOKSHELF.md) | 从 20,671 字节 / 358 行（旧基准：阅读器工程 `BookshelfPage.ets` 3,003 行）扩到 **79,258 字节 / 1,280 行**（新基准：MD3 `ui/main/bookshelf/`） |
| 更新 [tasks/README.md](tasks/README.md) | T3 行改「79,258 / 1,280」「已按新基准改写完成（v2）」；合计改 292,885 字节；改写计划第 3 项划掉；推进顺序图下一步指向 T8 |
| 本节 | 记录数字订正与遗留 |

九节结构照 T1/T2/T7 的格式：零起点 / 一目标 / 二上游口径（2.1–2.19）/ 三 ArkUI 能力事实（3.1–3.8）/ 四待办账本 **52 项** / 五实现规格（5.1–5.10）/ 六验收判据 **20 条** + 6.1 六条不构成通过 / 七汇报格式 / 八三条真红线 / 九已知会撞的坑 **15 条** / 附「不做的挂号到别处」。

### 13.3 任务书里写死的四条决策（带理由，后续不许改口）

1. **分组横滑用 `Swiper`，不用 `Tabs`**。理由：`Tabs` 的 bar 在「隐藏标签」形态下是负资产，`Swiper` 无 bar、三形态共用一套。**已知差异**：`.index(n)` 不是双向绑定（用户横滑后把它设回同值不生效），必须在 `onChange` 里同步回 `@State selectedGroupIndex`。
2. **两处永久做不到，必须写进汇报，不许伪造**：①拖拽时被拖项原位半透明（ArkUI 拖拽由系统接管预览，被拖项从原位移除）②预测性返回跟手（ArkUI 无预测性返回 API，`onBackPress` 只返回 true/false，做不到 `PredictiveBackHandler` 的 `seekTo(progress)`）。
3. **只用 `HdsSnackBar` 一个 HDS 组件**（对应上游 `ShowSnackbar`）。`HdsListItem`/`HdsListItemCard` 不用（列表行有 4~5 层信息还带横向滚动标签行，横向卡装不下）；`HdsActionBar` 不用（上游六个编辑动作在**顶栏**不是底栏）；`HdsSideBar` 不用（归 T4）；`hdsEffect` 不用（上游书架无此效果）。
4. **尺寸一律用 `onAreaChange` 拿到的 `contentWidth/contentHeight`，不用 `display.getDefaultDisplaySync()`**。理由：分屏 / 折叠屏 / 自由窗口下屏幕尺寸 ≠ 可用宽度。这条与 MD3 `AppAdaptiveNavigation.kt` 的注释同源（「判据必须来自当前窗口而不是设备」）。

### 13.4 数字订正（初稿的错，已全部改完）

| 项 | 初稿 | 实测 | 复核命令 |
| --- | --- | --- | --- |
| `BookshelfSettings` 字段数 | 50 | **51** | `grep -cE "^    val [a-zA-Z]+:" domain/model/settings/BookshelfSettings.kt` → 51（第 6–56 行） |
| `BookshelfOverlay` 浮层数 | 13 | **12** | `grep -cE "^    (data object\|data class) " ui/main/bookshelf/BookshelfUiState.kt` 在 27–42 行 → 12 |

**为什么容易错**：字段数漏了文件末尾紧贴右括号的 `saveTabPosition: Long = BookGroup.IdAll`；浮层数把 `uiState.isLoading` 的全屏遮罩也算进去了，但它是 `BookshelfOverlays` 里的独立 `if` 分支、**不走 `activeOverlay`**，属阻塞态不属浮层。任务书里两处都补了「为什么是 51 不是 50」「为什么是 12 不是 13」的说明，避免下次复跑再数错。

另订正旧版 T3 的一处基准混淆：旧稿写「`BookshelfLayout` 56 字段」，那是**阅读器工程**的口径，MD3 是 `BookshelfSettings` 51 字段，两者不能混用。

### 13.5 没做的

| 项 | 状态 |
| --- | --- |
| T8 设置域（1 hub + 11 入口 + 15 子域 211 项）任务书 | **没做**（下一个） |
| T5-MD3 正文阅读页 / T6-MD3 阅读设置改写 | **没做** |
| T4 补注 MD3 原文引用 | **没做** |
| T7b 首页模块管理面板任务书 | **没做** |
| 书架页任何代码 | **一行没写**（本轮全部是文档） |
| 构建 / 上机 | **没跑**（无代码变更，不需要；模拟器锁本项目仍未持有） |
| 书架管理页（`BookshelfManageScreen.kt` 1,777 行） | 挂号 **T9 待立项**，不在 T3 范围 |

### 13.6 复跑

```bash
cd /n/HarmonyProjects/Finislegado-HarmonyOS
wc -c -l docs/tasks/*.md
# 占位符残留检查：T3 文档里不应出现连续两个 @ 符号（写盘时的占位符未替换干净会留下）

cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
grep -cE "^    val [a-zA-Z]+:" domain/model/settings/BookshelfSettings.kt        # 51
grep -cE "^    (data object|data class) " ui/main/bookshelf/BookshelfUiState.kt  # 12
wc -l ui/main/bookshelf/BookshelfScreen.kt ui/main/bookshelf/BookshelfViewModel.kt \
      ui/main/bookshelf/BookItem.kt ui/main/bookshelf/BookshelfConfigSheet.kt
```

## 十四、2026-11-22 08:10 新增：T8 设置域按 MD3 改写完成

### 14.1 用户指示

User said (m02171)：「那就继续写。」——承接 m01974「信息架构要不照搬上游的上游吧」，继续按 MD3 基准改写任务书。T2 / T7 / T3 之后是 T8 设置域。

### 14.2 做了什么

| 动作 | 结果 |
| --- | --- |
| 新建 `docs/tasks/T8-SETTINGS.md` | **93,064 字节 / 1,606 行**，九节 + 附 |
| 更新 `docs/tasks/README.md` | 7,501 字节：T8 行加进清单表、合计改 384,573、改写计划第 4 项划掉、第 5 项 T5 标「下一个」 |
| 更新本节 | 第十四节 |

### 14.3 任务书里写死的五条决策（后续不许改口）

1. **设置项数是 186 不是 211。** 211 是 `ui/config` 15 子域的全部可配置字段（含无 UI 的 Config 门面、含 WebDAV 弹窗里的字段）；186 是屏幕上真实渲染的设置项调用数（按行首 `ClickableSettingItem|SwitchSettingItem|SliderSettingItem|DropdownListSettingItem|InputSettingItem|Tiny*` 精确计数）。任务书 2.1 节写了「211 vs 186 口径说明」，**验收按 186 算**。
2. **状态共享用 C 方案**：`AppStorage` 里存 JSON 字符串，每次改动重新 `setOrCreate` 整个字符串。理由：本任务不接后端，设置的真实持久化归后端阶段；C 方案让「改了就立刻生效、返回不丢」能通过，且不需要为 15 个类写 200 多个 `@Observed` 包装。**代价**：`JSON.parse` 出来的对象不是 class 实例，必须 `Object.assign(new XxxSettings(), parsed.xxx)` 逐个还原，否则派生方法全部失效（坑 1）。
3. **只消费 1 个 HDS 组件（`HdsSnackBar`），其余全自绘。** 理由不是「HDS 不好」，而是上游 `SettingItem` 是「标题 + 描述 + 选项文本 + 右侧控件」四层信息密度，`HdsListItemCard` 的「prefix + 文本 + suffix」三段式装不下。任务书 3.7 节给了 7 行用不用表。
4. **`AlertDialog.show` 不能放 `TextInput`。** 它是静态方法，没有组件上下文。需要输入框的对话框（WebDAV 账号密码、阅读目标分钟数、设密码）必须自己画 `Stack` 遮罩 + 卡片。
5. **子页骨架统一、`string.json` 键名不加前缀。** 上游 3,828 条文案的键名本身全局唯一（`theme_mode` / `miuix_monet` 这种），照抄能让后续对照上游一眼认出来。真撞了在 T8 里改名并记录。

### 14.4 挂号拆出（本任务边界，不是「上游没有」）

| 新编号 | 内容 | 规模 |
| --- | --- | --- |
| **T8b** | 主题与 sheet：自定义主题 269 / 主题编辑 403 / 封面相册 449 / 六个 themeConfig sheet 1,155 / 翻页按键 / 点击区域 / ThemeColorSelector 调色板 / 主题包 | 约 2,800 行 |
| **T8c** | AI 与朗读：AiProviderEdit 501 / AiModelEdit 259 / AiPromptConfig 178 / AiSummaryConfig 188 / readaloud 域 15,823 行（7 个二级页） | 约 17,000 行 |
| 后端阶段 | 备份恢复真实文件读写 / 语言切换真实生效 | — |

### 14.5 没做的

- T5 → T5-MD3（正文阅读页，基准改 `ui/book/read/` 114 文件 43,914 行）——**下一个**
- T6 → T6-MD3（阅读设置）
- T4 补注（MD3 原文引用）
- T7b 首页模块管理面板
- T8b / T8c
- **任何代码**：任务书是提示词，工程仍是一行没动
- 构建、上机：本轮没跑

### 14.6 复跑

```bash
# 任务书规模
wc -c -l /n/HarmonyProjects/Finislegado-HarmonyOS/docs/tasks/T8-SETTINGS.md
# → 93064 1606

# 各子域设置项数（186 的来源）
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/ui/config
for f in themeConfig/ThemeConfigScreen.kt readConfig/ReadConfigScreen.kt otherConfig/OtherConfigScreen.kt \
         coverConfig/CoverConfigScreen.kt backupConfig/BackupConfigScreen.kt \
         downloadCacheConfig/DownloadCacheConfigScreen.kt privateConfig/PrivateConfigScreen.kt \
         ai/AiConfigScreen.kt translation/TranslationConfigScreen.kt labConfig/LabConfigScreen.kt; do
  printf '%-46s' "$f"
  grep -cE '^\s*(ClickableSettingItem|SwitchSettingItem|SliderSettingItem|DropdownListSettingItem|InputSettingItem|Tiny[A-Za-z]*SettingItem)\s*\(' $f
done
# → 46 42 25 18 16 12 11 9 4 3，合计 186

# 15 个 Settings 类的字段数
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app/domain/model/settings
for f in ThemeSettings AppShellSettings OtherSettings CoverSettings BackupSettings DownloadCacheSettings LabSettings PrivateAccessSettings TranslationSettings ReadSettings BookshelfSettings MangaSettings ReadAloudSettings; do printf '%-28s' "$f"; sed -n "/^data class $f(/,/^)/p" $f.kt | grep -cE '^    (val|var) [a-zA-Z]'; done
```

## 十五、2026-11-22 10:05 新增：T5 正文阅读页按 MD3 改写完成

### 15.1 用户指示

User said (m02171)：「那就继续写。」——承接 m01974「信息架构要不照搬上游的上游吧」，T2 / T7 / T3 / T8 之后是 T5 正文阅读页。

### 15.2 做了什么

| 动作 | 结果 |
| --- | --- |
| 新建 `docs/tasks/T5-READER-PAGE.md` | **110,339 字节 / 1,312 行**，九节 + 附 |
| 更新 `docs/tasks/README.md` | T5 行改「已按新基准改写完成（v2）」、合计改 478,286、改写计划第 5 项划掉、推进顺序图 T5 标已完成 |
| 更新本节 | 第十五节 |

### 15.3 实测规模（全部可复跑）

| 目录 | 文件 | 行数 |
| --- | --- | --- |
| `ui/book/read/*.kt` | 50 | **24,400** |
| `ui/book/read/sheet/*.kt` | 46 | **17,545** |
| `feature/reader/*.kt` | 4 | **3,853**（ReaderCanvasSurface 3,747） |
| `feature/reader/core/*/*.kt` | 53 | **6,858** |
| **合计** | **153** | **52,656** |

最大 12 文件：ReaderCanvasSurface 3,747 / ReadBookController 3,355 / ReadBookViewModel 2,749 / ReadBookContract 2,083 / ReadAiDelegate 1,431 / ReadBookRouteScreen 1,181 / ReaderPaginator 1,172 / ReadBookMenuBar 1,044 / ReadBookMenuBarTitle 1,014 / ReadBookScreen 944 / ReadConfigUpdateDelegate 898 / ReaderChapterBlockMeasurer 771。

**决定性事实：`feature/reader/core/` 53 文件 6,858 行里一行 Compose 都没有**（`grep -rl 'androidx.compose' feature/reader/core/ | wc -l` → 0）。这是整个任务里唯一可以逐字翻译的部分。

### 15.4 任务书里写死的六条决策（后续不许改口）

1. **画布用 `DrawingRenderingContext` 不用 `CanvasRenderingContext2D`。** 理由：上游是「分页器算好每个 cluster 的 x/y/baseline，画布按坐标画」，这个结构只有 `drawing.Canvas` 能一对一对上（`drawRect` / `drawTextBlob` / `save` / `restore` / `clipRect` 同名）；`CanvasRenderingContext2D` 没有 `drawTextBlob`，一页 800 个 cluster 每次 `fillText` 都是独立字形布局。**代价**：单位模式 `LengthMetricsUnit.PX` 设定后不可改，必须一开始就给。
2. **文字绘制逐 cluster `drawTextBlob`，不用整行 `Paragraph.paint`。** 理由：`ReaderTextElement` 是逐 cluster 的，每 cluster 可能带不同 `style`（命中高亮、背景框、链接色、朗读高亮），整行 Paragraph 会把它们压平。**配套两条性能措施**：同段同基线同样式的连续 cluster 合并成一个 blob；blob 按 `value|fontSize|color|weight|italic` 做 LRU 缓存（上限约 3,000 条 = 一屏 × 4 页）。
3. **`@ohos.graphics.text` 的 `layoutWithConstraints` 不能用**：它是 @since 24 @stagemodelonly，本项目基线 6.0.0(20)。只用 `layoutSync(width)`。
4. **分五个阶段，不许跳**：P1 单页静态正文 → P2 翻页 → P3 菜单 → P4 十二 sheet → P5 页眉页脚/图片/无障碍/避让。**P1 的验收是硬数字**：同一文本同一视口下，页数与每页首字偏移必须与 MD3 完全一致，不一致就是分页器抄错。
5. **编排拆 `ReaderStore` + `ReaderOrchestrator` 两层，不写一个 3,000 行 Store。** 对齐上游 `ReadBookViewModel`（2,749，17 个 delegate 6,708）与 `ReadBookController`（3,355，渲染编排）的分工。本项目只做 6 个 delegate。**`ConfigUpdateAction` 16 项是「谁该重排、谁只重绘」的唯一判据所在地**，抄错就是「改个颜色整章重排」。
6. **无障碍必须自己补**：画布是纯绘制，读屏读不到。上游 `ReaderAccessibilityPolicy` 全文 22 行只给出「报什么」，ArkUI 侧要叠一个 `opacity(0)` + `accessibilityLevel('yes')` 的节点报 `page.text` + 三个自定义动作。**`opacity(0)` 不会从无障碍树消失，`visibility(Hidden)` 会** —— 这是唯一同时满足「看不见」和「读得到」的组合，必须上机用读屏实测。

### 15.5 三条 load-bearing 的上游口径（抄错就出可见 bug）

| 口径 | 抄错的后果 |
| --- | --- |
| **内容避让的入参必须是「忽略可见性」采样**（`getInsetsIgnoringVisibility`），页面创建时采一次、只在窗口尺寸/折叠变化时重采 | 用 `avoidAreaChange` 的瞬时值 → **每次开菜单整章重排，文字跳动** |
| **导航栏高度必须防抖**（当前值 > 0 才更新缓存，读到 0 用上次有效值） | 旋转 / 三键↔手势过渡期读到 0 → 面板底边距跳一下 |
| **编辑面板期间不销毁面板**（`menuHiddenBySheet` 期间保持 visible，只做 `translate`，距离取**整屏高**不是面板自身高度） | 用 `if` 销毁重建 → 面板顶部一条带子晚出 |

### 15.6 明确做不到的三件事（已写进任务书 3.5，不许伪造）

| 上游行为 | ArkUI 现状 | 处置 |
| --- | --- | --- |
| `RenderEffect.createBlurEffect` 实时背景模糊 | `backgroundBlurStyle` 只能模糊组件背后，不能模糊同一画布内其他元素 | 用 `BlurStyle.COMPONENT_ULTRA_THICK`，**汇报里必须说明与 Compose haze 不同** |
| `Bitmap.config RGB_565` 省内存档 | `PixelMap` 无对应 | 快照池按 `RGBA_8888` 算内存，上限相应调小 |
| `ViewConfiguration.getScaledTouchSlop` | 无直接 API | 写死 8vp，汇报里说明「与系统设置不同步」 |

另有一条 HDS 事实：**材质挂不到 `NavDestination` 上**（`systemMaterialEffect` 在 NavDestination 侧零命中），所以阅读页本身没有系统材质可用，菜单面板要么实色要么 `backgroundBlurStyle`。

### 15.7 挂号拆出（本任务边界，不是「上游没有」）

| 去向 | 内容 |
| --- | --- |
| **T8c** | AI 四 sheet + `ReadAiDelegate` 1,431 行；朗读五 sheet + `ReadAloudDelegate` 676 + `ReadAloudCastDelegate` 617 |
| **T8b** | `ReadStyleDelegate` 638 + `HighlightRuleDelegate` 386 + `ContentEditDelegate` 267 + 11 个次级 sheet |
| **T6 / 后端阶段** | 换源 / 书源登录 / 付费 / 下载 / 音频下载 / 预下载 |
| **后端阶段** | 真实章节内容（书源解析）；本任务用 mock 文本 |

### 15.8 没做的

- **任何代码**：任务书是提示词，工程仍是一行没动（`entry/src/main/ets/pages/Index.ets` 仍 98 行）
- 构建、上机：本轮没跑
- T6 → T6-MD3（阅读设置）——**下一个**
- T4 补注（MD3 原文引用）
- T7b 首页模块管理面板 / T8b / T8c

### 15.9 复跑

```bash
# 任务书规模
wc -c -l /n/HarmonyProjects/Finislegado-HarmonyOS/docs/tasks/T5-READER-PAGE.md
# → 110339 1312

# 四个目录的规模
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
wc -l ui/book/read/*.kt | tail -1              # 24400
wc -l ui/book/read/sheet/*.kt | tail -1        # 17545
wc -l feature/reader/*.kt | tail -1            # 3853
wc -l feature/reader/core/*/*.kt | tail -1     # 6858

# core 零 Compose（应输出 0）
grep -rl 'androidx.compose' feature/reader/core/ | wc -l

# 契约规模（319 / 71 / 46 / 7）
for s in ReadBookIntent ReadBookEffect ReadBookSheet ReadBookDialog; do
  printf '%-18s' "$s"
  awk "/^sealed interface $s/,/^}/" ui/book/read/ReadBookContract.kt | grep -cE '^\s+(data class|data object|object|class) '
done

# delegate 合计（6708）
wc -l ui/book/read/*Delegate.kt | tail -1
```


## 十六、2026-11-22 13:40 新增：T9 主壳五 tab（HDS 悬浮底栏）任务书落库

### 16.1 用户指示

- 用户此前定下主线（m00797 / m01648）：**我不写实现，只做①取证②判断③产出实现提示词**。
- 本次要的是「参考官方应用有 HDS 系统级界面能力的五个 tab」的实现提示词（m03818 + m03819）。
- 口径（m03864）：**「MD3 只是用来参考信息架构的」**。三条线分工：MD3 供信息架构与行为判据；qingye-reader 供 HDS 的 ArkTS 工程写法（GPL-3.0，只学思路不抄代码）；本机 SDK 供 API 签名。

### 16.2 做了什么

新写并落库 `docs/tasks/T9-HDS-FIVE-TABS.md`，**1,328 行 / 79,148 字节**，九节 + 三个附录：

| 节 | 行号 | 内容 |
| --- | --- | --- |
| 零 | L9 | 起点：主壳现状 / 五页各自画标题区 / 令牌 / 构建基线 / 模拟器 / 与 T1、T2 的关系 |
| 一 | L108 | 目标：三条可观察结果 |
| 二 | L120 | 上游口径 2.1–2.9（MD3 底栏行为判据逐字） |
| 三 | L319 | HDS 能力事实 3.1–3.10（全签名 + 上机实测 + 编译坑 + 不能声称的五件事） |
| 四 | L554 | 待办账本 A–E 组共 **50 项** + 未验证 6 条 L634 |
| 五 | L648 | 实现规格 5.1–5.9 + 5.4a（文件清单 / MaterialRuntime 逐方法 / Tokens 新增 / Index 骨架逐字） |
| 六 | L1128 | 验收判据 **26 条** |
| 七 | L1187 | 汇报格式 |
| 八 | L1223 | 三条真红线 |
| 九 | L1252 | 已知坑 |
| 附A | L1268 | 与 T1 的关系 |
| 附B | L1283 | 不照搬 qingye-reader 的七件事 |
| 附C | L1308 | 挂账汇总 |

账本项数（程序校验与声明一致）：**A 主壳容器 12 / B 图标与标签 12 / C 材质与几何 11 / D 状态与交互 7 / E 降级与配套 8**。判据 26 条分五组：编译静态 1–6 / 视觉 7–13 / 交互 14–19 / 降级 20–22 / 无回归与边界 23–26。

同时更新 `docs/tasks/README.md`（8,002 → **9,019 字节**）：加 T9 行、合计改为「九份 557,369 字节」、T1 状态改为「仅存档 —— 已被 T9 取代」、改写计划加第 8 条、推进顺序图首项从 T1 换成 T9。

### 16.3 任务书里写死的决策（后续不许改口）

1. **T9 取代 T1**。`docs/tasks/T1-HDS-FLOATING-BAR.md`（475 行，06:20 写，起点是当时 98 行主壳）仅存档可查；其第三节 API 签名与 2×2 上机实验仍有价值，待办账本已并入 T9 第四节不重复销账，**冲突以 T9 为准**。
2. **不依赖 T2**。`HdsTabs` 先挂在 `@Entry struct Index` 根上（与现状 `Tabs` 同一位置），**不引 HdsNavigation**；T2 落地后整棵 HdsTabs 子树挂载点挪进 `NavDestination("home")` 的 builder，子树代码不动。**由此产生未验证项：HdsTabs 在 NavDestination 内是否仍出胶囊与材质**（本机只在 @Entry 根上实测过）→ 已写进判据 24 与「什么没验」。
3. **默认悬浮**（用户明确要的效果），但留「将来能被设置关掉」的挂载点。上游 `useFloatingBottomBar` 默认 false，本项目默认 true，**这是有意的偏离，必须写进汇报**。
4. **不做底部选中胶囊（64×32 pill）**。`tab_content.d.ts:928-929` 官方注释「The bottom tab style does not include an indicator」；传 CustomBuilder 自己画会失去系统栏与 HDS 材质。
5. **图标走路线 A：定制 SVG 进** `entry/src/main/resources/rawfile/icons/`（5 个）。理由：一套未选中资源靠 `labelStyle/iconStyle` 染色出两态 / 不依赖系统符号名清单 / 语义学 MD3 但图形自绘。路线 B（`TabBarSymbol` + `sys.symbol`）挂号，路线 C（`symbolRegister` 自制符号字体）不做。
6. **降级路径 `plainTabs()` 不加模糊**：本项目五页都是 `Palette.BACKGROUND` 不透明底色，栏下无可透内容，模糊是纯开销（qingye 的纯模糊建立在其页面有可透内容之上）。
7. **状态共享与页签顺序固定五项**；`ForEach` 的教训只作为「将来改动态页签」的约束保留。

### 16.4 数字订正（含本节初稿自己的两处错）

| # | 先前写的 | 实测 |
| --- | --- | --- |
| 1 | 主壳 108 行 | **98 行 / 2,718 字节**（`wc -c -l`）；第十五节 15.8 里的「98 行」本来就是对的 |
| 2 | `Tokens.ets` 84 行 | **84 行 / 2,960 字节**（原值正确，不需改） |
| 3 | `Palette.BRAND` | **`Palette.ACCENT`**（映射 `sys.color.brand`，没有 BRAND）；`FontSize` 实际是 CAPTION/BODY_S/BODY/TITLE_S/TITLE/TITLE_L |
| 4 | `Spacing.M` 是 16 | **`Spacing.M` = 12，`Spacing.L` = 16** → 账本 C6 的 `barSideMargin` 改为 `Spacing.L` |

另有一处结构性订正：**`pages/Index.ets` 现状是显式五段 `TabContent`，不是 ForEach**。账本 A4 从「用 ForEach」改为「保留显式五段」（页签固定五项顺序压死；qingye 用 ForEach 是因为它页签 2~4 可变）。

**本节初稿错了两处，已按实测改回**：初稿把主壳写成「99 行 / 2,362 字节」、把令牌写成「85 行」，这两个数字**当时没有真跑 `wc`** —— 是把上一版摘要里的估算当成了实测。实际 `wc -c -l` 输出是 `98 2718` 与 `84 2960`。也就是说 **15.8 原来写的「98 行」一直是对的，我把它「订正」成 99 才是错的**。

教训（已并入 T9 第九节）：**凡要写进文档的行数、字节数、命中数，必须先跑命令看输出，不能凭记忆、也不能凭上一份摘要**；`wc -c -l` 的输出顺序是「行数在左、字节数在右」，别写反。

另一处同类历史错误：15.9 与 15.2 里 `# → 110339 1312` 这类备注把两个数写反了（实测 T5 是 1,311 行 / 110,339 字节），不影响结论，但复跑时对不上。

**第三处（本轮核对发现）**：先前对话摘要里把五页规模记成「HomePage 2,130 / Bookshelf 5,924 / Discover 5,915 / Rss 6,516 / My 3,232 行」，实测是 **69 / 179 / 168 / 190 / 106 行** —— 摘要把**字节数当成了行数**。已核实这些错值**从未写进任何文档**（第七节 7.2 一直是「27 个 .ets / 2,037 行」，正确），所以文档无需改；但这说明**被压缩的摘要不能当数据源**。

**顺带重写了第一节「现在停在哪」**：原文还停在 2026-11-21 15:29 的骨架快照（「2 个 .ets / 31 行 / 未上机」），与第七节及现状矛盾；现按实测改写为「27 个 .ets / 2,037 行 / 已上机 / 后端未接入 / 任务书九份 557,437 字节」。

### 16.5 本轮新核实的 SDK 事实（逐字，可复跑见 16.8）

- `getSystemMaterialTypes(): Array<MaterialType>`，在 `@hms.hds.hdsMaterial.d.ets:114` 的 `declare namespace hdsMaterial` 内。同文件 `:29` `MaterialType { NONE=0, ADAPTIVE=100, IMMERSIVE=101 }`、`:67` `MaterialLevel { EXQUISITE=0, GENTLE=1, SMOOTH=2, ADAPTIVE=10 }`。
- `@kit.UIDesignKit.d.ts` 聚合入口确认导出 HdsTabs 全家族与 `hdsMaterial`、`symbolRegister`。
- `tab_content.d.ts` `LabelStyle`（:329）可用字段：`font?: Font`（:412，@since 10）、`selectedColor?`（:425，@since 12）、`unselectedColor?`（:438）；`TabBarIconStyle`（:449–:484）**只有两个颜色字段**。
- `@ohos.window.d.ts` 有 `AvoidAreaType.TYPE_NAVIGATION_INDICATOR`、`getWindowAvoidArea`、`AVAvoidArea.bottomRect` —— 取系统手势条高度用它，不要用常量猜。
- `@hms.hds.symbolRegister.d.ets`（37 行）**只有** `registerSymbol(ttfSrc, jsonSrc): boolean`，**不提供系统符号名清单** —— 这是路线 B 做不了的直接证据。

### 16.6 不照搬 qingye-reader 的七件事（GPL-3.0，只学思路）

1. 它用 `@kit.ArkUI` 的 Router 多页模式；本项目 T2 已定 NavDestination 单栈。
2. 手动挂载/卸载状态机（`homeTabIsMounted`）—— 本项目五页都是 mock 轻页面，无加载闪烁问题。
3. `.key()` 绑主题 revision / 深浅色 —— 本项目 Palette 全 `sys.color` 自动跟随；但 `.key()` 仍要绑「可见页签 id 串」。
4. 页签数 2~4 可变、索引全算出 —— 本项目首版固定 5 个。
5. 朗读伴生条 / 智感握姿 / 底栏收起（`HdsTabsMiniBar`、`adaptToHandedness`）—— 挂号。
6. 纯模糊玻璃底栏 —— 见 16.3 第 6 条。
7. `BottomTabBarStyle` 的 11 号字与 `ACCESSORY_*` 那套 TTS 宽度常量 —— 本项目不复用 TTS 侧栏逻辑。

**照做的一条**：`ForEach` 生成 `TabContent` 时**不许在中间插空 `if` 分支**（qingye 原注释：「三页签时若在『我的』前面留一个空的 if 分支，系统更新页签栏项时会错位一格」）。

### 16.7 没做的

- **任何代码**：工程仍一行没动（主壳 98 行原封）。图标 SVG 一个都没画（任务书只给规格）。
- 构建、上机：本轮没跑。**HdsTabs 在 NavDestination 内是否仍出胶囊与材质，未验证。**
- 路线 B（`TabBarSymbol` + 系统符号）做不了，原因是拿不到符号名清单；**不是**因为 API 不存在。
- T6 → T6-MD3（阅读设置）——**下一个**；之后 T4 补注、T7b / T8b / T8c。

### 16.8 复跑

```bash
# 任务书规模
wc -c -l /n/HarmonyProjects/Finislegado-HarmonyOS/docs/tasks/T9-HDS-FIVE-TABS.md
# → 1328 79148

# 主壳现状（本轮订正 108 → 99）
wc -c -l /n/HarmonyProjects/Finislegado-HarmonyOS/entry/src/main/ets/pages/Index.ets
# → 98 2718
grep -c 'TabContent()' /n/HarmonyProjects/Finislegado-HarmonyOS/entry/src/main/ets/pages/Index.ets
# → 5（显式五段，不是 ForEach）

# 令牌（84 行 / 2,960 字节；Palette 无 BRAND）
wc -l /n/HarmonyProjects/Finislegado-HarmonyOS/entry/src/main/ets/theme/Tokens.ets
grep -nE 'ACCENT|BRAND|TAB_BAR|M12|L16' /n/HarmonyProjects/Finislegado-HarmonyOS/entry/src/main/ets/theme/Tokens.ets

# 账本项数与实际（应为 12 12 11 7 8 = 50）
cd /n/HarmonyProjects/Finislegado-HarmonyOS/docs/tasks
grep -cE '^\| [A-E][0-9]+ \|' T9-HDS-FIVE-TABS.md
grep -cE '^\| [A-E][0-9]+ \|' T9-HDS-FIVE-TABS.md   # 分组细看用 grep -cE '^\| A[0-9]+ \|'

# HDS 物料签名
D='/d/Program Files/Huawei/DevEco Studio/sdk/default/hms/ets/api'
grep -n 'getSystemMaterialTypes' "$D/@hms.hds.hdsMaterial.d.ets"        # :114
sed -n '29,105p' "$D/@hms.hds.hdsMaterial.d.ets" | grep -E '= [0-9]+'  # 两个枚举的成员值
grep -c 'registerSymbol' "$D/@hms.hds.symbolRegister.d.ets"           # 1（只有它）

# 标签样式与图标样式的可用字段
T='/d/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/tab_content.d.ts'
grep -n 'selectedColor\|unselectedColor\|font?: Font\|declare class TabBarIconStyle\|declare class LabelStyle' "$T"
```

---

**本轮之后的下一步**：T6 → T6-MD3（阅读设置，基准 `ui/config/readConfig/` 468 行 45 项 + `ui/book/read/sheet/` 44 文件）。

## 十七、2026-11-24 23:35 新增：理念重写为「最像官方阅读器的阅读器」+ T9 实现落地复核

### 17.1 用户指令（本节存在的原因）

- User said（m04276）：「在文档里面更新一下我们的理念」。
- User said（m04299）：「不对都不对，我们的理念应该是造一个最像官方阅读器的用 legado-with-md3-harmonyos 后端的阅读器」。
- User said（m04309）：「你之前不是说找到了官方备忘录的源码吗？然后我再给你提供一下华为阅读的截图什么的进行还原充分利用鸿蒙系统的特性」。

### 17.2 改了什么

| 文件 | 改动 |
| --- | --- |
| `AGENTS.md` | 〇节整体重写：从「〇、分工与理念」（工作方法）改为「〇、理念（它定义要造什么）」。0.1 三条必须同时成立 / 0.2 三路参照系与三件真话 / 0.3 华为阅读截图接收纪律 / 0.4 后端用它 / 0.5 IA 照 MD3 / 0.6 充分利用鸿蒙特性 / **0.7 原来的分工、任务书口径、数字纪律、三种状态、四条线降为「手段」** |
| `AGENTS.md` 顶部 | 状态数字按实测改为 28 个 `.ets` / 2,331 行、主壳 285 行；节名引用改为「〇、理念」 |
| `docs/STATUS.md` 第一节 | 按实测重写（上一版是 2026-11-22 13:57 的 27 / 2,037 / 主壳 98）；新增「T9 实现已落地」一行 |
| `docs/tasks/README.md` | 顶部加「工程规模快照说明」；`:4` 与 `:66` 的「AGENTS.md 第五节」改为「工作区根 `AGENTS.md` 第五节」（原写法有歧义：本项目第五节是「已知的坑」） |
| `docs/tasks/T2-NAVIGATION-STACK.md:734` | 同上，补「工作区根」 |
| `docs/tasks/T9-HDS-FIVE-TABS.md:1123` | 「AGENTS.md 第 2.3 节」→「本项目 `AGENTS.md` 第二节」（旧编号在重排后已不存在） |

### 17.3 理念的三路参照系（写进 `AGENTS.md` 0.2，此处记取证状态）

| 参照系 | 现状 | 证据在哪 |
| --- | --- | --- |
| 官方应用源码 `openharmony/applications_notes`（备忘录，Apache-2.0） | **已克隆并逐文件读完**（2026-11-25，HEAD `93b08f4`）：30 个 `.ets` / 8,581 行 + 3 个有效 `.ts` / 349 行 + 705 行 web 资产。四模块分家、三档断点、`@Provide`/`@Consume` + `@StorageLink` 两层状态、正文走 webview + HTML、唯一做实的鸿蒙特性是跨设备接续 | [research/OFFICIAL-NOTES-STUDY.md](research/OFFICIAL-NOTES-STUDY.md) 全十节 |
| 华为阅读截图 | **未收到，零取证** | 无 |
| 鸿蒙系统能力（HDS） | 已取证 11 个声明文件 9,113 行 / 946 条接口，并上机验证胶囊与 IMMERSIVE 材质 | [research/HDS-CAPABILITY.md](research/HDS-CAPABILITY.md) |

**三件真话**（已写进 `AGENTS.md` 0.2）：① 鸿蒙官方**没有**阅读器源码（`applications_app_samples` 全树 48,650 条过滤只命中 README），不许写「参考了官方阅读器源码」；② 但官方有可读的真实源码（备忘录、`code/UI/Immersive`），可以逐行读、学结构；③ 「像官方」不等于「照抄现成 App」——华为阅读是产品不是规范。

### 17.4 T9 实现落地（本轮复核发现的既成事实）

**这不是本轮做的**，是 2026-11-22 15:14 的既成事实，文档当时没跟：

- `entry/src/main/ets/pages/Index.ets` **98 → 285 行**；新增 `entry/src/main/ets/theme/MaterialRuntime.ets`（HDS 能力探测层）。
- 主壳文件头注释写明两条路径二选一：`HdsTabs` + `barFloatingStyle` + 系统材质（API ≥ 23）/ 原生 `Tabs` 平铺降级；并说明「T2 落地后整棵 HdsTabs 子树挪进 `NavDestination(home)` 的 builder」。
- `entry/build/default/outputs/default/entry-default-unsigned.hap` 大小 327,750 字节，时间同为 2026-11-22 15:14。
- **本轮只做文档，没有重新构建、没有上模拟器验证这份实现**。上面三行是文件与时间戳事实，「能跑」只有旧 HAP 的时间戳作旁证，没有本轮实测。

### 17.5 没做 / 没验（如实记账）

- **没做**：华为阅读截图一张都没收到，界面取证零进度；官方备忘录源码没有下载，只有目录级结论；`docs/FRONTEND.md` 与 T2/T3/T5/T7/T8 各任务书里的「27 个 .ets / 2,037 行」按「写时现状」保留未回改（已在 `docs/tasks/README.md` 顶部一次性说明）。
- **没验**：T9 落地实现是否真能编译通过、是否真出悬浮胶囊——本轮没构建、没上机。
- **做不到（已知，非本轮）**：选中 tab 的 64×32 底部胶囊（`tab_content.d.ts:928-929` 官方注释：底部 tab 样式不含指示器）。

---

## 十八、2026-11-25 00:20 新增：官方备忘录源码深读 + 后端改动量评估

### 18.1 做了什么

把 `openharmony/applications_notes` 克隆到本项目 `tmp/official-notes/notes`（HEAD `93b08f4afb1874b93329b19b879a6f52956af242`，2026-08-03，Apache-2.0；**在项目目录内，没有写到工作区根**），逐文件读完，落库 `docs/research/OFFICIAL-NOTES-STUDY.md`（**566 行 / 37,573 字节，十节**）。

### 18.2 对用户问题的正面回答

问题（m04464）：「如果要达到官方的效果后端会不会需要很大的改动？」**回答：按官方这份源码实际做出来的效果逐项核对，没有一项要求后端新增能力。**

| # | 官方效果 | 落在哪层 | 后端要不要改 |
| --- | --- | --- | --- |
| 1 | 三档断点 520 / 840 vp + 三栏 16 / 34 / 50 | 界面层 | 不改 |
| 2 | 抽屉式文件夹（translate + 蒙层 + 200ms） | 界面层 | 不改 |
| 3 | 沉浸式全屏 + 避让 | Ability + 页面 | 不改（改用 `expandSafeArea`） |
| 4 | 跨设备接续 | Ability 层 | 数据能力已存在（`ReadRecordRepository` 69 方法）；「一次序列化打开状态」无现成接口 → **未验** |
| 5 | 定位弹层（6 个 `@CustomDialog`） | 界面层 | 不改 |
| 6 | 8 色色盘 / 字号色 | 界面层令牌 | 不改 |
| 7 | 富文本编辑（webview + contenteditable） | 界面层 | 不改，**也不需要**（这块官方 3,385 行 = 它的 39%，阅读器不编辑书） |
| 8 | 全量内存数组进 AppStorage | 数据层 | **不能用**（量级不允许），改走后端分页接口 |

**真正可能逼后端改的只有两处，且都没验**：①多窗口分栏要的「`getBooks(offset, limit)` 级分页签名」；②接续要的「导出/导入整本书打开状态的聚合方法」（一处，可选）。

**一句话**：达到官方效果的成本在外壳，不在后端。后端真正的成本仍是把 `pages/Index.ets` 15,302 行的编排逻辑搬出来重写，与「像不像官方」无关。

### 18.3 数字订正（本轮复跑发现，已同步改两份文档）

| 项 | 旧值（`BACKEND-INTEGRATION-FEASIBILITY.md` 2026-11-24，重建版保留） | 本轮精确复跑 | 原因 |
| --- | --- | --- | --- |
| 后端 7 目录 | 269 文件 / 72,126 行 | **工作树 270 / 72,339**；**HEAD `a0a745b1` 提交态 268 / 71,702** | 2 个未跟踪 `.ets`（`bookSource/BookImageService.ets`、`data/CacheManageContract.ets`）+ 5 个未提交修改（+273/−21） |
| 全 `entry/src/main/ets` | 387 文件 / 158,149 行 | **388 / 158,362** | 同上 |
| Repository | 52 个 / 954 方法 | **53 个 / 959 方法**（HEAD 提交态与工作树一致） | **旧文档两个数都是错值**，不是口径差：`git ls-tree HEAD` 与 `find` 都得 53；`git show \| grep -c` 与 `cat \| grep -c` 都得 959 |
| 后端全部方法 | 1,810 | **HEAD 提交态 1,993 / 工作树 2,018**（7 目录递归） | 旧值 1,810 同样是错值（与提交态 1,993 差 183，未提交改动只能解释 25）；工作树多出的 25 个来自 5 个未提交修改 |

**教训（写进 `OFFICIAL-NOTES-STUDY.md` 9.1）**：`cat data/*.ets` 只取一层（63,458 行），`find data -name '*.ets' -exec cat {} +` 才是递归（72,339 行）；引用后端数字必须同时说 **HEAD** 与 **工作树 / 提交态**。

### 18.4 本轮新发现（此前不知道的）

1. **官方备忘录没有用 HDS**：`UIDesignKit` / `hdsMaterial` / `HdsTabs` / `HdsNavigation` 全仓 0 命中。→ 用 HDS 是本项目自己的决定，不能拿「官方都这么干」当理由，也别指望从这份源码抄到 HDS 用法。
2. **官方也没有页面栈、没有 Tabs/Grid/Swiper**：`Navigation(` / `NavDestination` / `NavPathStack` / `Tabs(` / `Grid(` / `Swiper(` 全 0；布局是 `Flex` + `layoutWeight` + `translate`，最窄档靠**两份组件**（`NoteHome.ets` 190 vs `NoteHomePortrait.ets` 95）而不是一份响应式组件。
3. **官方的断点不跟随窗口**：`MainAbility.ts:83-86` 把 `windowSizeChange` 监听整段注释掉，注释原文「可能导致freeze」。断点只在上电算一次。
4. **官方也用 `file:` 依赖**，且与 `build-profile.json5` 的 `modules[].srcPath` 并存。→ 不能再说「`file:` 必然崩」；阅读器工程那次 `00305010` 更可能是 srcPath 缺失或路径基准不一致。**但我没编译官方工程，不能断言 file: 没问题。**
5. **鸿蒙特性官方只做了一项**：跨设备接续（`onContinue` + `distributedFilesDir` 搬图片）。服务卡片 / 分布式数据 / 实况窗 / 意图框架全 0。
6. **官方代码有 3 条功能性失效**（不是风格问题）：`SearchModel.ets:47`/`:59` 正则套了斜杠写法不生效、`FolderUtil.ets:124` 是无效语句、`MyNoteHome.ets:69-76` 声明 `DISTRIBUTED_DATASYNC` 却申请 `MANAGE_DISPOSED_APP_STATUS`。**不宜照抄。**

### 18.5 没做 / 没验（如实记账）

- **没做**：没编译官方 `applications_notes` 工程（所以 `file:` 依赖是否可行仍未验）；没写任何实现代码；华为阅读截图仍一张未收到。
- **没验**：8.4 的两类后端需求（分页签名、接续状态导出）都只是推断，没查后端具体接口；后端数字只订正了「大小」，没逐文件核对 6755e1e..HEAD 的增量构成。
- **做不到（不是本轮引入）**：`applications_notes` 的 `runtimeOS` 是 `OpenHarmony`、基线 `26.0.0`，与本项目 `6.0.0(20)` 不同，它的写法不能直接照搬到我们的构建基线上。

## 十九、官方应用源码清单（2026-11-25）

### 19.1 做了什么

回答 User said (m04643)「还有没有其他官方源码可以参考啊」。新建 `docs/research/OFFICIAL-APPS-INVENTORY.md`（**358 行 / 24,757 字节**，十二节），并克隆 9 个 OpenHarmony 官方应用仓库做实测统计。**零代码改动**。

### 19.2 结论

| 问题 | 答案 |
| --- | --- |
| 还有没有官方源码 | 有。`applications_*` 共 **43 个**（gitcode API 前 8 页 800 仓库筛出） |
| 对阅读器最直接有用的 | **4 个**：`sound_recorder`（服务卡片 + 列表分类）、`players`（AVSession + 播放页）、`photos`（网格项 7,908 行）、`settings`（唯一真用 HDS） |
| HDS 有没有官方范本 | **几乎没有**。全生态只有 `applications_settings` 7 处调用点，且它自己的开关 24 处 `false` / 0 处 `true` |
| 官方示例仓有 HDS 样例吗 | **没有**。`applications_app_samples` 89,432 条路径，`hds\|uidesign` 零命中 |

### 19.3 已克隆实测的 9 个（`.ets` 文件数 / 行数）

| 仓库 | HEAD | 日期 | 文件 | 行 | `@kit` vs `@ohos` import |
| --- | --- | --- | --- | --- | --- |
| `applications_settings` | `4858fce` | 2026-11-19 | 1,895 | 346,183 | 403 / 2,034 |
| `applications_photos` | `282f7c2` | 2026-10-24 | 1,638 | 492,357 | 815 / 1,241 |
| `applications_intelligentscene` | `cdd3cb0` | 2026-08-26 | 444 | 62,923 | — |
| `applications_filepicker` | `0bfa702` | 2026-10-24 | 409 | 92,155 | — |
| `applications_players` | `9587269` | 2026-10-08 | 270 | 87,779 | 74 / 183 |
| `applications_sound_recorder` | `78b9f31` | 2026-09-24 | 188 | 52,575 | 167 / 268 |
| `applications_browser` | `bac0eec` | 2026-11-18 | 150 | 42,785 | **107 / 2** |
| `applications_launcher` | `f75dfb6` | 2025-08-19 | 55 | 9,077 | — |
| `applications_theme` | `5eec62e` | 2022-07-20 | 2 | 76 | — |

### 19.4 六条新发现

1. **HDS 在官方应用里几乎没被用起来**：9 个克隆仓库中只有 `applications_settings` 有真 import（7 处调用点）；`applications_filepicker` 与 `applications_intelligentscene` 的命中**全部是被注释掉的 import 块**（宽 grep 会误判成「官方用了 HDS」）。
2. **`applications_settings` 的 HDS 开关全关**：`common/src/main/ets/framework/model/SettingPageModel.ets:138` 定义 `hdsNavDestinationUx?: boolean;`，实测 `false` 24 处、`true` **0 处**。它是预埋，不是已启用。
3. **服务卡片有唯一完整范本**：`applications_sound_recorder` 的 `product/phone/src/main/ets/form/` 五件套（`PhoneFormAbility.ets` + `WidgetCard.ets` + `Record2x1Form.ets` + `Record2x2Form.ets` + `LockscreenForm.ets`）+ 1 个 `form_config.json`。
4. **`applications_theme` 是空壳**：2 个 `.ets` / 76 行 / 停在 2022-07-20，主题实现不在这个仓。
5. **`applications_browser` 是唯一现代写法**：107 处 `@kit.*`、只 2 处 `@ohos.*`，可作 ArkTS 写法对照。
6. **统计陷阱**：`applications_players` 的最大文件是 `common/src/main/ets/utils/PinyinDict.ets`（20,943 行拼音字典），会把「最大文件」排位带偏；`applications_photos` 78M 里大半是 `demo/`、`open_source/`、`browserCommonPC/`。

### 19.5 没做 / 没验

- **没做**：没逐行读任何服务卡片实现；没读 `applications_players` 的 AVSession 两文件；没克隆 C/D 级仓库；没逐个核对 LICENSE（仅 `applications_sound_recorder` 文件头确认 Apache-2.0）。
- **没验**：一个官方仓库都没编译；没上模拟器跑任何官方应用；没验证 `HdsNavigation` 内嵌二级栈在 `6.0.0(20)` 基线下能否编译。
- **不完整**：仓库清单只取到前 800 个（第 9 页请求失败），**可能遗漏**。
- 本地克隆在 `tmp/repo-probe/`（9 个仓库约 250M，可删）；清单 JSON 在 `tmp/openharmony-repos.json`。

## 二十、2026-11-25 01:10 新增：T10 一级界面两页任务书落库

### 20.1 用户指令（逐字）

User said (m04739)：「写一份时实现提示词，先让他去盘一下书架页的信息架构，再加上这份 @tmp\profile-uicheck\information-architecture.md 我的页的信息架构，先搞这两页，只设计一级界面，二级界面先忽略，但一级界面上的溢出菜单，浮窗啊，控件啊，这些用户可感知的东西都要有。一定要结合官方的前端设计艺术。」

User said (m04753)：「让他在我点头之前不要上机测试」。

### 20.2 做了什么

| 动作 | 文件 | 实测 |
| --- | --- | --- |
| 新写任务书 | `docs/tasks/T10-LEVEL1-BOOKSHELF-MY.md` | **85,735 字节 / 1,143 行**（`wc -l`） |
| 登记进索引 | `docs/tasks/README.md` | 加 T10 行、改写计划第 9 条、推进顺序图；*** 见 20.3 |
| 本节 | `docs/STATUS.md` | 新增第二十节 + 订正第一、三行与 26/27 行 |

T10 分块写入：第 3～8 块为 10,600 / 12,476 / 11,195 / 12,913 / 7,043 / 12,754 字节；第 1、2 块（标题 + 零节 + 一节 + 二节）首次写入时被覆盖丢失，本轮按原规划重写补回，约 8,739 + 9,000 字节。十节：零 约束与边界 / 一 起点与可复用件 / 二 书架 IA 盘点法 / 三 书架一级规格 / 四 我的页规格 / 五 官方前端设计艺术 / 六 ArkUI 落点 / 七 待办账本 / 八 验收判据 / 九 红线与坑 / 十 动手顺序。

### 20.3 任务书里写死的判断（后续不许改口，除非有新证据）

1. **上机禁令写成了命令级允许/禁止表**（0.4 节）：允许 `bash scripts/build.sh`、静态统计、读文件；禁止 `scripts/emu.sh` 全部子命令、`hdc install`/`hdc shell`/`hdc file send`、`aa start`/`aa force-stop`、截图录屏 uitest hidumper、触碰 `tmp/emulator.lock`。目的：让「点头前不上机」是**可核查的**，不是靠自觉。
2. **实现方第一件交付物不是代码，是盘点表** `docs/notes/T10-BOOKSHELF-IA-AUDIT.md`（七列表：编号/元素/载体/触发/上游证据/本轮做·空壳·挂号/去向）。动代码前先交。这是把「一级界面上用户可感知的东西都要有」变成可验收的方法 —— 不盘就无法证明「都有」。
3. **「我的」页那一轮对比文档不能当目标**：用户提供的 `tmp/profile-uicheck/information-architecture.md` 比对的是**阅读器工程**的 `pages/ProfilePage.ets`（142 行 / 2 个 struct，自绘 Column + 硬编码灰 + 1vp 分隔线）。任务书 4.6 明确写了「目标 = 上游 M3 形态，不是本地现状」，并整页重建 mock。
4. **两页都不用 HDS 组件**：设置行是「图标 + 标题 + 描述 + 右侧控件」四层，`HdsListItemCard` 是 prefix + 文本 + suffix 的三段横向卡，装不下 —— 理由写成「信息密度不匹配，不是 HDS 不好」，避免被读成「官方库不好用」。全任务书只在提示类用 `HdsSnackBar`（此处两页改用 `promptAction.showToast`）。
5. **不许引 `HD-*` 规则 ID**：开场简报（m00001）列的 `HD-FOUNDATION-004`/`HD-ADAPT-002`/`HD-NAV-004`/`HD-ASYNC-001`/`HD-VISUAL-002`/`HD-FOUNDATION-006`，在本机 `~/.dsh/skills` 的三个 HarmonyOS 技能文件里 **grep 零命中**（SKILL.md 15,674 字节 + references 6 文件全查过）。任务书 5.1 因此写死「只能引 SKILL.md 的节号与 review 的十三项编号」。**这是防止伪证的一条硬规则。**
6. **出口先做一个假的**：本项目**没有 `router/`**（T2 未实现）。任务书 3.9 要求新建 `entry/src/main/ets/nav/Exit.ets` 的 `openExit(route, label, param?)`，行为是 toast「页面『X』由 T2 导航栈实现，本轮未做」+ hilog。这样出口数可静态统计（判据 4：书架 ≥5、我的 ≥13），后续 T2 落地时只改这一个文件。
7. **拖拽「原位半透明」改虚线边框**：ArkUI 拖拽预览由系统接管，做不出「原位 ghosts 半透明」。任务书 3.5.5 要求用虚线边框替代，并在汇报里写明这是偏离。
8. **快速滚动条挂号**：`FastScrollLazyVerticalGrid` 是 MD3 自绘组件，ArkUI 没有可拖动的快速滚动条组件，A29 挂号 D3。
9. **先做「我的」页再做书架**（第十节）：我的页结构是「组 + 行 + 图标」，是两页里最小最完整的视觉单元，先把它做到位能定下「行高 / 图标 / 圆角 / 间距」基线；反过来先做书架会在 40 多个元素里同时调这些值。

### 20.4 数字订正（本轮复跑，已同步改文档）

| 项 | 旧记录 | 实测 | 原因 |
| --- | --- | --- | --- |
| `T2-NAVIGATION-STACK.md` | 56,634 字节 | **56,649** | 2026-11-24 同步引用订正（`:734` 补「工作区根」）后字节变大 |
| `T8-SETTINGS.md` | 93,064 字节 | **93,067** | 旧记录是错值（合计 557,437 用的就是 93,067，表格里写成了 93,064） |
| `T9-HDS-FIVE-TABS.md` | 79,148 字节 | **79,158** | 同步引用订正（「第 2.3 节」→「本项目 AGENTS.md 第二节」） |
| 任务书合计 | 九份 557,437 | **十份 643,197 字节 / 10,015 行** | 新增 T10 85,735，并并入上述三处订正 |
| `docs/` 下 `.md` 份数 | 25 份 | **30 份** | 新增 T10、OFFICIAL-APPS-INVENTORY、`reference/huawei-read/INDEX.md` 等 |

**行数口径**：一律 `wc -l`（数换行符）。T5 末尾无换行，其逻辑行数 1,312 而 `wc -l` 为 1,311；T10 末尾有换行，`wc -l` = 1,143。README 的合计行数 10,015 用 `wc -l` 值相加。

工程规模本轮复跑确认无变化：**28 个 `.ets` / 2,331 行**；六页 69 / 198 / 168 / 190 / 106 / 285 = 1,016 行。

### 20.5 本轮新核实的 SDK 事实

1. **`SymbolGlyph` 实测签名**（`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/component/symbolglyph.d.ts`，28,160 字节）：`fontSize(number|string|Resource)` :641、**`fontColor(Array<ResourceColor>)` :659 —— 收数组**、`fontWeight` :695、`effectStrategy(SymbolEffectStrategy)` :727、`renderingStrategy(SymbolRenderingStrategy)` :745、`symbolEffect(effect, isActive?)` :761 与 `(effect, triggerValue)` :777、`shaderStyle` :847。枚举：`SymbolRenderingStrategy{SINGLE=0, MULTIPLE_COLOR=1, MULTIPLE_OPACITY=2}`、`SymbolEffectStrategy{NONE=0, SCALE=1, HIERARCHICAL=2}`。
2. **`SymbolGlyph.fontColor` 收数组是编译期硬约束**：`Text` 的同名方法收单值，两者签名不同，写错只报「Argument of type ResourceColor is not assignable to Array<ResourceColor>」。
3. **`@hms.hds.symbolRegister.d.ts` 提供自有图标注册**：`registerSymbol(ttfSrc: resourceManager.Resource, jsonSrc: resourceManager.Resource): boolean`，`@since 5.1.1(19)`，`@syscap SystemCapability.UIDesign.Core`，注释原文「registering and loading custom symbol icon and animation parameter resources」。→ 可把自有图标 TTF 注册进系统符号体系（本轮不做，T10 挂号 D11）。
4. **SDK 里没有 symbol 名清单文件**：`Get-ChildItem -Filter "*symbol*" -Depth 3` 只找到上述 3 个 `.d.ts`。symbol 名只能在编译期探测（写一个探针页逐个试，**名字错是运行期空白，不报编译错**）。
5. **本项目现在 `sys.symbol` 命中 0**：底栏 5 个图标是 `$rawfile('icons/tab_*.svg')`（`pages/Index.ets` 的 `TAB_ICONS` 常量数组，注释写明「`$rawfile` 实参必须字面量」）。T10 要求两页新增图标一律 `SymbolGlyph`，底栏统一挂账（C6/D8）。

### 20.6 没做 / 没验（如实记账）

- **没做**：没有编译。没有上机（User m04753 明确要求点头前不许）。没有写 `docs/notes/T10-BOOKSHELF-IA-AUDIT.md` —— 那是实现方的第一件交付物，不是取证方该先做的。没有改任何 `.ets`。
- **没验**：T10 第八节写的 14 条静态判据**一条都没跑过**（它们描述的是实现完成后的检查方式，现在没有实现可查）。
- **没验**：T10 六节 6.1 的 23 个候选 symbol 名**全部未验证存在性**，任务书里标了「必须逐个验证」，验证方法是写 `SymbolProbe.ets` 逐个渲染、验完删除。
- **没验**：华为阅读截图仍然**一张都没有**（`docs/reference/huawei-read/INDEX.md` 记的接收状态未变）。T10 里**没有任何**「华为阅读是这样」的说法，任务书末尾也明确写了这一点。
- **没验**：真实设备（非模拟器）上的任何表现。全部结论来自静态源码/SDK 声明/模拟器，这条限制从建项目至今未变。
- **本轮发现并修复的一处自身缺陷**：T10 首次写入时，第 1、2 块（一级标题 + 零节 + 一节 + 二节）用了覆盖式写入，被第 3 块起的追加覆盖掉，导致文件曾从 `---` 直接跳到「三、书架页一级界面规格」。**是核对章节标题时才发现的**（`/^## /` 只列出三～十，缺零/一/二）。已按原规划重写补回，章节现连续（零～十 + 附），字节数由此从 66,981 变为 85,735。**教训：长文档分块写入必须一律 `appendFileSync`，且每块写完都核对一次标题行清单与总字节；只看 `append` 返回值不算核对。**

## 二十一、2026-11-25 01:35 新增：项目更名为 Finislegado-HarmonyOS（中文名「末页」）

### 21.1 用户指令（逐字）

> User said（2026-11-25，m04921）：「项目更名为 Finislegado-HarmonyOS 中文名 末页 修改项目文件夹名称和相关文档」

### 21.2 改了什么

| 项 | 旧 | 新 |
| --- | --- | --- |
| 工作目录 | `N:\HarmonyProjects\legado-harmony-shell` | `N:\HarmonyProjects\Finislegado-HarmonyOS` |
| 文档里的名字与路径 | `legado-harmony-shell`（**20 个文件 43 处**） | `Finislegado-HarmonyOS` |
| 应用显示名 | `阅读 Shell` | **`末页`**（`AppScope/resources/base/element/string.json` 的 `app_name`、`entry/src/main/resources/base/element/string.json` 的 `entry_name`） |
| 包描述 | 两个 `oh-package.json5` 的 `description` | 各加「（末页）」 |
| 构建脚本首行 | `scripts/build.sh:2` 注释 | 加「（末页）」 |
| `AppScope/app.json5` | 注释「标识符待定」 | 写明更名后 bundleName 仍是占位名、是否随之改名**待用户定** |
| 文档一级标题 | `AGENTS.md` / `PROJECT-IDENTITY.md` / `README.md` | 一律加「（末页）」 |
| `PROJECT-IDENTITY.md` 一、名字 | 「暂定名，可改」+ 讲 `legado-` / `harmony` / `shell` 三段 | 定名 + 英文三段构成（`Finis` / `legado` / `HarmonyOS`）+ 旧名与日志保留说明 |
| `AGENTS.md` 头部 | 「九份提示词（557,437 字节）」 | **十份（643,206 字节 / 10,015 行）**（含 T10，文档此前漏改） |

**更名带来的数字变化**：9 处旧目录名（T1 / T3 / T5 / T7 两处 / T8 / T9 两处 / T10 各 1 处）每处 +1 字节，任务书十份合计由 643,197 变为 **643,206 字节**，行数不变（仍 10,015）；`docs/` 下 `.md` 仍 30 份。

43 处的分布：`docs/STATUS.md` 14、`AGENTS.md` 3、`docs/PROJECT-IDENTITY.md` 3、`docs/research/OFFICIAL-NOTES-STUDY.md` 3、`docs/FRONTEND.md` 2、`docs/KICKOFF.md` 2、`docs/tasks/T7-HOME.md` 2、`docs/tasks/T9-HDS-FIVE-TABS.md` 2、其余 12 个文件各 1 处。

### 21.3 目录是怎么改的（rename 被拒后的实况）

`fs.renameSync(旧, 新)` **失败**：`EPERM: operation not permitted, rename 'N:\HarmonyProjects\legado-harmony-shell' -> 'N:\HarmonyProjects\Finislegado-HarmonyOS'`。

排查三步，排掉两个可能原因：

1. 在工作区根 `N:\HarmonyProjects` 建目录再改名 → **成功**（沙箱允许 rename，不是沙箱拦的）
2. 在项目内 `tmp/` 子目录改名 → **成功**（权限 ACL 正常）
3. 因此认定是**目标目录被某个句柄占用**（CWD 在其中、或 GUI 侧边栏打开了里面的文件）；`docs/` 单独改名同样 `EPERM`，其余 13 个顶层条目却可以移

处置（内容无损，每步都是原子的）：先 `mkdir` 新目录，再对旧目录 14 个顶层条目逐个 `renameSync` —— **13 项一次成功，仅 `docs/` 失败**；转而对 `docs/` 的 13 个子项逐个 rename —— **全部成功**；最后 `rmdirSync` 删空 `docs/` 与空旧根，均成功。

核对：改名前后同口径（排除 `build` / `oh_modules` / `node_modules` / `.hvigor` / `.git`）**文件数都是 10,586**；`entry/src` 下 `.ets` 仍 **28**；`app_name` 已是「末页」。

### 21.4 有意保留旧名的地方

| 文件 | 处数 | 理由 |
| --- | --- | --- |
| `.build/npm-cache/_logs/` 下 3 个 debug log | 5 / 10 / 5 | npm 缓存日志，原始输出 |
| `docs/t9-build.log` | 9 | 2026-11-22 的构建日志原文 |
| `tmp/t9-build-final.log` | 9 | 同上 |
| `docs/tasks/T9-REPORT.md` | 10 | 里面是 hvigor 的 `ArkTS:WARN File: N:/HarmonyProjects/...` 原文，改了等于篡改记录；已在 3.1 节后加一行注记说明目录已改名、按该节复跑时换路径 |

**这些文件曾在我第一遍批量替换时被误改**（排除列表拿的是不带前导斜杠的相对路径，而遍历给出的路径带前导斜杠，判断没命中），已全部还原为旧名并复查过处数。

| 同样保留未改 | 现值 | 理由 |
| --- | --- | --- |
| `bundleName` | `io.legado.harmonyshell` | 改它等于换应用身份：模拟器上会多出一个包、要重新 `hdc install`；**待用户定** |
| `vendor` | `Legado community` | 同属身份信息；**待用户定** |
| `docs/tasks/T5-READER-PAGE.md` 里 3 处「末页」 | `:214` / `:226` / `:1182` | 是「**章末页**」（章节最后一页）的技术含义，与项目中文名同名但**无关**，不许动 |

### 21.5 没做 / 没验

- **没做**：没改 `bundleName` / `vendor`（等用户定）。没动任何业务 `.ets`。没跑构建。
- **没验**：改名后**没有重新构建**。`hvigor` 必须 `danger-full-access`，且 `.hvigor/` 里可能存着指向旧绝对路径的缓存（22 个文件随目录一起搬了，内容未逐个检查）。**下次构建若报路径类错误，先清 `.hvigor/` 再试。**
- **没验**：`scripts/emu.sh`（597 行）与 `scripts/emu-nav.py` 里是否还有硬编码旧绝对路径——批量替换已覆盖所有含旧名的文本（全项目 10,586 文件扫过，旧名只剩 21.4 表里那 6 个文件），但**没有实跑任何一个子命令**。
- **没验**：模拟器上应用的旧包（`io.legado.harmonyshell`，显示名仍是安装时的「阅读 Shell」）仍在设备上；改名只改了源码里的显示名，**不重装不会变**。

## 二十二、2026-11-25 11:10 新增：自述文件瘦身 + 文档索引

### 22.1 用户指令（逐字）

- User said（m05057）：「优化一下自述文件，格式参考两个上游」
- User said（m05073）：「把一些不该出现在自述文件上的东西总结一下，写到其他文件上去」

### 22.2 判定标准：什么不该出现在自述文件上

自述文件（`README.md`）对外只回答四件事：**这是什么、现在能做什么、怎么跑起来、许可与免责**。
以下是工程内部事实，**不属于自述文件**，一律分流：

| 原在 README 里的内容 | 为什么不该在 README | 现在在哪 |
| --- | --- | --- |
| 「当前状态」明细（28 个 `.ets` / 行数 / 主壳 285 行 / 文件时间 / HAP 时间） | 是进度快照，写完就过时；对外读者不需要 | 本文第一节 |
| 「前一状态（2026-11-21 16:00 历史）」（27 个 `.ets` / 2,037 行） | 同一件事的旧快照，两份放一起只会互相矛盾 | 本文第一节的历史括号（已并入） |
| 18 行文档表 | 是导航，不是自述；文档一多就撑爆首页 | 新建 [INDEX.md](INDEX.md) |
| 「一句话结论」里的取证数字（反向依赖 3 处 / `Index.ets` 12,214 行 / 191 async / 708 处仓储调用 / 49 个 `pages/*.ets` 不是 49 页） | 是研究报告的结论，不是项目介绍 | [SEAM.md](SEAM.md)、[research/IA-INVENTORY.md](research/IA-INVENTORY.md)（原本就在，README 只是重复） |
| 「后端一行都没复制 / 没有持久化 / 没有网络 / 没有页面跳转」 | 工程现状，属于内部口径 | [FRONTEND.md](FRONTEND.md) 第四节「明确没做的」+ 本文第一节 |

### 22.3 新建 `docs/INDEX.md`

**7,474 字节 / 90 行**，七节：①接手必读（按顺序 6 份）②工程与构建（3 份）③进度与交付记录（4 份）④取证研究 `research/`（9 份）⑤实现任务书 `tasks/`（12 份，带字节/行数与状态）⑥参考素材 `reference/`（1 份）⑦本文怎么复核（给命令，并提醒 `wc -c -l` 输出是「行数 字节数」）。

### 22.4 本轮实测发现的四件事（都不是我改的，是复核出来的）

| # | 发现 | 证据 |
| --- | --- | --- |
| 1 | **应用代码 2,331 → 3,831 行**（+1,500）。`BookshelfPage.ets` 198 → **862** 行、`MyPage.ets` 106 → **210** 行 | `find entry/src -name *.ets -exec cat {} + \| wc -l` → 3,831；`wc -l pages/*.ets` → 69/862/168/190/210/285 |
| 2 | **T10 的两页已实现**（并行会话落地）：12 个文件改动，8 个 `components/` 全部重写或扩展，`mock/MockBooks.ets` 542 行 / 24 本书 | 各文件 mtime 2026-11-25 02:03 – 10:43（本地）；HAP 479,210 字节 / 10:43:35 |
| 3 | **T10 交付报告曾落后于后续迭代，已于 2026-11-25 11:22 补齐** | 报告先后停在 2026-11-25 07:55，而 `.hvigor/outputs/t10-verify/` 里有 **10:20–11:02 的 `v2_*` / `v3_*` 截图与 layout json**（锁定分组、拖拽、编辑菜单、私密分组、排序、sheet 开合、刷新）；实现方补写第五节后，M1–M10 十项全部 PASS（M2 修复后 PASS，M3/M5/M6/M7/M10 第二轮完成验证）。`readdirSync` 顶层 **62** 个文件，最早 07:39:21（`t10_bookshelf.png`）、最晚 10:56:37（`v3_all_tab.json`） |
| 4 | `docs/` 下 `.md` 实为 **32 份**（不是 30）：此前漏计 `docs/notes/` 两份；加新建 INDEX 共 **33 份** | `find docs -name *.md \| wc -l` → 33 |

第 3 条必须记住：**「T10 已交付」不等于「T10 的验证记录是全的」**。目前能说的只有两种：

- 2026-11-25 07:55 的报告里，14 条静态判据 13 PASS / 1 PARTIAL，M1–M10 当时只有 3 PASS / 1 PARTIAL / 5 NOT VERIFIED / 1 N/A；
- 2026-11-25 10:20–11:02 的截图与 layout 转储，**原无文字结论**；2026-11-25 11:22 实现方补齐交付报告第五节，现为 M1–M10 十项全 PASS。

不许把后者写成「已验证」。

### 22.5 没做 / 没验

- **没做**：没有重跑构建（改用 `bash scripts/build.sh`），也没有再上机；HAP 的时间与大小是读取文件得到的，不是本轮构建产物。
- **没做**：没有补 `LICENSE` 文件。本目录顶层**没有 `LICENSE`**（也不存在 `.git`、`NOTICE.md`、`CHANGELOG.md`、`screenshots/`），而 README 一直声称 GPL-3.0。这是**实质缺口**，不是措辞问题：GPL-3.0 第 4 条要求随分发附带许可全文。补不补、何时补待用户定。
- **没验**：`v2_*` / `v3_*` 那两轮到底动了哪些文件（mtime 只能给出范围）、有没有回归。
- **没验**：改名后首次构建能否通过（`.hvigor/` 内可能残留旧绝对路径）。

### 22.6 自述文件重写结果（README 落盘 2026-11-25 11:17:53，本节 11:24 记账）

`README.md` 从 **47 行 / 5,560 字节 / 7 节**重写为 **156 行 / 10,848 字节 / 12 节**，采用两个上游共有的版式要素（emoji 节标题 + `---` 分隔线 + 表格化完成度 + 致谢带许可证 + 末节免责声明指向独立文件）：

| 节 | 行 | 内容要点 |
| --- | --- | --- |
| `# Finislegado-HarmonyOS（末页）` | 1 | 标题带中文名 |
| `## 📖 介绍` | 12 | 一句话定位（对齐上游句式）+「接力不是竞争」+ 目标形态引用 `AGENTS.md` 〇节 |
| `## ✨ 与阅读器工程的差别` | 22 | 6 条：HDS 系统材质 / 悬浮胶囊底栏 / 系统符号 / 系统语义色 / 按上游 IA 还原的一级界面 / 诚实的空壳 |
| `## 📊 完成度` | 35 | 两张表：外壳侧 9 行（已做 3 / 骨架 1 / 未做 5）、后端侧 4 行（全未接） |
| `## 🧭 参照系` | 64 | 5 行表 + 三件真话（官方没有阅读器源码 / 但有真实应用源码 / 像官方≠照抄） |
| `## 📦 构建与运行` | 78 | 上游有「获取与安装」，本项目**没有发行包**，故改为构建说明 + `danger-full-access` 原因 |
| `## 🧪 已验 / 未验` | 93 | 7 行：编译 / 上机 / 14 条静态判据 / 10 条目视 / v2·v3 无结论 / 多尺寸未验 / 挂号 3 项 |
| `## 📚 文档` | 107 | 只留入口 `docs/INDEX.md`（33 份）+ 5 份最常读，明细移出 |
| `## ⚠️ 注意事项` | 119 | 6 条硬披露：假数据 / 后端未接 / 不是 git 仓库 / **无 `LICENSE` 文件** / 单一尺寸 / 商店 GPL 口径未查证（**这是 2026-11-25 当时的 README**；其中「不是 git 仓库」「无 LICENSE」两条现已不成立，见第二十六节） |
| `## 💬 交流` | 130 | 上游有 Issues / Telegram，本项目无仓库，如实写「尚未建立公开仓库」 |
| `## ❤️ 致谢` | 138 | 6 项，逐项标许可证（阅读器工程 GPL-3.0 / MD3 GPL-3.0 / gedoor GPL-3.0 / 备忘录 Apache-2.0 / HarmonyOS-Design Apache-2.0 且注明**非华为官方规范** / qingye-reader GPL-3.0 未整文件复制） |
| `## ⚠️ 许可证与免责声明` | 149 | GPL-3.0 衍生定性 + 「不能闭源≠不能上架收费」+ 指向 `LICENSING.md` 并注明**不是法律意见** |

校验：README 的 15 个相对链接**全部实测存在**（`path.resolve` 逐个 `existsSync`，失效 0）；`docs/` 下 `.md` 仍 **33 份**（README 在根，不计入）。

**新增进 README 的两处主动披露**（此前从未在任何对外文档写过）：① 顶层没有 `LICENSE` 文件，GPL-3.0 第 4 条要求的许可全文尚未落盘；② 顶层同时缺 `NOTICE.md` / `CHANGELOG.md` / `screenshots/`。这两条以前只在 STATUS 里，现在是对外可见的。

**本轮未做**：没有补 `LICENSE` 全文；没有改 `bundleName` / `vendor`；没有重新构建（改名后首次构建仍未验）。

### 22.7 本轮两次「订正自己刚写下的东西」（2026-11-25 11:30）

#### 22.7.1 时间口径：mtime 的 ISO 时间被当成了本地时间，差 8 小时

`fs.statSync().mtime.toISOString()` 给的是 **UTC**（末尾带 `Z`）。上一轮把 `2026-11-25T02:43:35.886Z` 读成「02:43」，实际本地（Asia/Shanghai）是 **10:43:35**。核对写法：`new Date(mtimeMs).toLocaleString("zh-CN",{timeZone:"Asia/Shanghai",hour12:false})`。

| 原值（UTC 被当本地） | 订正为（本地） | 依据（mtime） |
| --- | --- | --- |
| 代码 2026-11-25 00:18–02:43 | **08:18–10:43** | `BookshelfPage.ets` 08:25:47、`MockBooks.ets` 10:43:03 |
| HAP 02:43:35 | **10:43:35** | `entry-default-unsigned.hap` |
| v2/v3 02:20–03:02 | **10:20–11:02** | `v3_after_sheet.png` 10:53:09、`v3_all_tab.json` 10:56:37 |
| 各文件 2026-11-24 18:03 – 2026-11-25 02:43 | **2026-11-25 02:03 – 10:43** | 同上 |
| 报告 2026-11-24 23:55 | **2026-11-25 07:55** | — |
| `t10_*` 最早 23:39 | **07:39:21** | `t10_bookshelf.png` |

顺带订正：`.hvigor/outputs/t10-verify/` 顶层 **62** 个文件（原写 63）。

**未回改**：第 17–22 节**标题**里的时间（`2026-11-24 23:35` / `00:20` / `01:10` / `01:35` / `11:10`）是当时按本地时间写的，没有逐条与 mtime 对账。第 20 节「01:10」与 T10 任务书 mtime 01:11:32 吻合，可视为本地口径。

#### 22.7.2 交付报告被并行会话补齐 → 三处结论必须更新

2026-11-25 11:22:20（本轮核对期间）**另一个会话**改写了 `docs/notes/T10-DELIVERY-REPORT.md`（11,941 → **13,009 字节 / 153 行**），新增第五节「上机目视核对（M1–M10）」：**十项全部 PASS**——M2 是修复后 PASS，M3/M5/M6/M7/M10 五项在第二轮（10:20–11:02）完成验证，每项带 dumpLayout 或截图证据。

由此更新三处：①本节 22.4 第 3 条（「报告没跟上」→「曾落后、已于 11:22 补齐，十项全 PASS」）②第一节第 13 行与第 24 行（时间与报告状态）③`README.md`「🧪 已验 / 未验」两行。

**发现方式**：对全项目 walk 一遍 `stat` 比对时间。11:00–11:30 内本项目只有 5 个文件被改（`docs/INDEX.md` 11:09:50、`README.md` 11:17:53、`docs/notes/T10-DELIVERY-REPORT.md` 11:22:20、`AGENTS.md` 11:23:32、本节 11:24:15），除交付报告外都是我改的。**这也是本轮唯一由别的会话造成的文件变化。**

#### 22.7.3 未验

- **没重跑构建**：10:43 的 HAP 是否在改名后的新路径上编出来的，只能由「旧目录已删除 + HAP mtime 晚于改名（01:14）」推断，**没有构建日志**。
- **没复核交付报告第五节的证据链本身**：M5 的「1.2s 后截图 sha256 不变」、M6 的 Sheet 节点消失、M7 的 `x=56 → x=459` 都是报告作者的自述，本轮只核对了文件存在与时间，没有重跑 `uitest uiInput drag` 等操作。

---

## 二十三、2026-11-25 22:55 新增：模拟器指南扩充 + 术语表 + 编码规约

本轮按用户 m05214 的要求，把三份「接手就要用」的文档补齐，并把它们挂进索引。

### 23.1 新增与改动（体量实测）

| 文件 | 变化 | 说明 |
| --- | --- | --- |
| `docs/GLOSSARY.md` | **新增，124 行 / 11,969 字节** | 术语表，四域 26 条：项目与基准 7 / 鸿蒙与 HDS 8 / 设计与代码 5 / 流程与证据 8，每条带「避免怎么用错」 |
| `docs/CODE-CONVENTIONS.md` | **新增，299 行 / 11,866 字节** | 编码与写作规约，九节；是 `AGENTS.md` 第四节的可执行细则 |
| `docs/EMULATOR.md` | 276 → **359 行 / 21,621 字节** | 新增第十二节「先验这一步真的发生了」、第十三节「版本与环境核对」；导语加最后复核时间 |
| `scripts/md-check.py` | **新增，177 行 / 6,744 字节** | 搬自阅读器工程同名脚本（源 178 行），只改 docstring 两处，功能未改；四项硬检 + 孤立 `@` 提示 |
| `AGENTS.md` | 223 → **226 行 / 22,582 字节** | 第四节加细则与术语两处链接；第五节模拟器条补「脚本落后母本」 |
| `docs/INDEX.md` | 90 → **92 行 / 7,918 字节** | 第一节加术语表、第二节加编码规约；文档计数改为 35 |
| `README.md` | 155 → **157 行 / 11,276 字节** | 文档节加两行、份数 33 → 35 |

### 23.2 三个事实（写进文档的）

- **本项目 `scripts/emu.sh` 597 行，母本 648 行**：母本多 `shot` / `diff` / `--pixels`，本项目尚未同步。所以 EMULATOR 第十二节写的是「没有差分命令时怎么做」。
- **版本三层不一致**：SDK `apiVersion 26`（HarmonyOS 26.0.0 / 26.0.0.105）、模拟器 `OpenHarmony-7.0.0.105`（`const.ohos.apiversion = 26`）、项目声明 `6.0.0(20)`（`build-profile.json5:6-7`）。声明 ≠ 运行。
- **代码现状实测（28 个 .ets / 3,831 行）**：`@State` 39 / `@Prop` 26 / `@StorageProp` 5 / `@Builder` 31 / `@Component` 14；`ForEach(` **14 处全部未给 keyGenerator**；`: any` / `as any` / `: unknown` 均 0；硬编码 hex 颜色 14 处；`.fontSize(` 88 处（其中数字 15 处）；2 个 .ets 是 CRLF（`components/GroupTabs.ets`、`pages/BookshelfPage.ets`）。

### 23.3 体检

`python scripts/md-check.py` 对 `AGENTS.md` / `README.md` / `docs/INDEX.md` / `docs/EMULATOR.md` / `docs/GLOSSARY.md` / `docs/CODE-CONVENTIONS.md` 六份 → **0 个 FAIL，0 条提示**；表格列数自检 4 + 0 + 1 + 6 张全 0 错列；相对链接 13 + 18 + 40 + 2 + 5 + 5 条全可解析。

修掉的两处真问题：`docs/EMULATOR.md` 两处表格单元格里的 `|` 未转义（第 116 行 `tasklist | grep`、第 300 行 `ps -A | grep`），已改 `\|`；同文件指向阅读器工程的链接少一层 `../`（原 `../legado-with-md3-harmonyos` → 实际应为 `../../legado-with-md3-harmonyos`）。

**顺带把全库拉平**：`md-check.py docs -r` 扫 35 份，发现 7 份**既有文档**共 **21 处**「标题前缺空行」——`research/HDS-CAPABILITY.md` 5 处、`research/OFFICIAL-APPS-INVENTORY.md` 3 处、`tasks/T10` 3 处、`tasks/T2` 1 处、`tasks/T5` 4 处、`tasks/T8` 4 处、`tasks/T9` 1 处；已全部插入空行（纯格式，内容未改）。另修 `tasks/T5-READER-PAGE.md` 两处 `@@` 笔误（`:52` `feature/reader@@` → `feature/reader`；`:247` `` `textBottomJustify@@ `` → `` `textBottomJustify` ``）。

**由此任务书数字变化**：十份正文 **643,206 / 10,015 → 643,217 / 10,028**（+13 行来自本目录内 13 处空行，+11 字节 = 13 − 2）。已同步 `docs/INDEX.md`、`docs/tasks/README.md`、`AGENTS.md` 顶部与本节第一节。

### 23.4 没做 / 没验

- **没上机**。三份文档都是文字工作，没有启动模拟器，没有复测母本那三条差分基线（0.000% / 37.274% / 0.000%）。
- **没同步 `emu.sh`**：`shot` / `diff` / `--pixels` 仍未搬，属独立任务。
- **没动代码**：28 个 .ets 一个未改，项目当时仍不是 git 仓库（2026-11-30 已建，见第二十六节）。
- `CODE-CONVENTIONS.md` 里的规则全部来自本轮实测或既有踩坑记录；**没有一条是新验证的**（例如「ForEach 必须 key」是本项目 14 处全未给的现状，不是上机验证过的收益）。

## 二十四、2026-11-26 14:45 新增：与阅读器工程的差距盘点 + 主题风格可行性 + 数据层澄清

本轮按用户 m05442 的要求，把三块内容写进文档。起因是三次提问：m05374「我们相比 legado-with-md3-harmonyos 还有什么缺的地方吗」、m05399「阅读器工程那边不是有一个主题风格设置吗，现在实现的风格能不能作为一种主题风格加上去，和原来的前端共存？」、m05433「你之前说的数据层是什么意思，我们用的不是对方的后端吗？」

### 24.1 新增与改动

| 文件 | 变化 | 说明 |
| --- | --- | --- |
| `docs/GAPS-VS-READER.md` | **新增，180 行 / 11,739 字节** | 差距盘点：总量对照、11 个缺失域、工程基建 6 项、能力层零命中 6 项、数据层三层澄清、补法顺序 |
| `docs/research/THEME-STYLE-COMPATIBILITY.md` | **新增，121 行 / 8,534 字节** | 主题风格共存可行性：`composeEngine` 取证、三档可行性、A/B/C 三方案、6 条障碍 |
| `docs/SEAM.md` | +1 节（8.4） | 数据层三层边界，指向 GAPS 第五节 |
| `docs/FRONTEND.md` | +1 行提示 | 顶部标注「2026-11-21 历史快照」，指向 STATUS 与 GAPS |
| `docs/INDEX.md` | 6 处 | 挂两份新文档；文档计数 35 → 37、research 9 → 10 |

### 24.2 差距盘点核心数字（2026-11-26 14:35–14:40 实测）

- 本项目 **29 文件 / 6,681 行**；阅读器工程 **424 文件 / 179,182 行**（HEAD `dc20b9f`，2026-11-25）。本项目是对方的 **3.7%**。
- 页面：本项目 7 个 vs 阅读器 60 个（51 顶层 + 7 `pages/knowledge/` + 2 `pages/rss/`）；**53 个页面语义上没有对应实现**。
- 缺失域最大一块是阅读域 **25,439 行 / 14 文件**：ReaderPage 11,776 / ReaderSettingsPage 4,937 / CatalogPage 1,930 / LocalReaderPaginator 1,758 / ReaderHighlightRuleSheet 1,035 / ReadAloudPlayerPage 771 / ReaderSearchPage 671 / ReaderMarkingEditor 566 / ReaderTextProcessingSheet 543 / TxtTocRulePreviewPage 390 / 朗读另 3 页 991 / ReaderBookmarkEditor 71。
- 其余域：书籍详情 4,959 / 搜索 2,114 / 书源 1,888 / 设置群 12,112 / 书架管理 2,541 / 人物知识事件 3,178 / RSS 二级 1,710 / 发现二级 1,587 / 阅读记录 522 / 杂项 1,943。
- 能力层：`@ohos.net.http` / `@kit.NetworkKit` / `relationalStore` / `@kit.ArkData` / `fileIo` **全部 0 文件命中**；`pushPath` **0 次**（`NavPathStack` 2 处、`Navigation(` 1 处、`NavDestination` 3 处——骨架在、跳转没接）。
- 工程基建：**当时不是 git 仓库**（14:35 复跑确认；2026-11-30 已建并公开，见第二十六节）；当时无 LICENSE（2026-11-26 已补）、无测试、无签名配置；`emu.sh` 597 vs 母本 648。
- **一个必须说清的口径**：GAPS 第二节 11 个域合计 57,993 行，不等于 `pages/` 总量 77,748——差额约 19,755 行是主壳 `Index.ets` 16,149 行与五个一级页等「本项目已有对应」的部分。

### 24.3 主题风格结论

- 上游「主题风格」= `composeEngine`（`PreferKey.kt:226` / `AppShellSettings.kt:6`，`material` / `miuix` 两档），换的是**控件引擎**，ArkUI 没有对应概念。
- 阅读器工程**没搬**：`ThemeSnapshot` 69 字段无 `composeEngine`（:47-213），零切换 UI，全仓唯一字符串在 `BackupRepository.ets:632` 的备份排除名单。
- 能做的：① 视觉值 → 预置主题包（`ThemePortableConfig` 40+ 字段 + `ThemeManagePage` 导入导出）；② 底栏形态 + HDS 材质 → 要新增一档。**不能**把页面布局 / 路由 / IA 当主题。
- 三方案：A 预置主题包（推荐）/ B 底栏材质双实现（A 的必要补充）/ C 整套前端分叉（不建议）。
- 第一步不是写代码，是**字段映射表**（`ThemePortableConfig` ↔ 本项目 `theme/Tokens.ets`）；THEME 文档第七节只给了格式示例，一行未填。

### 24.4 数据层澄清

- 三层：① 后端数据层（阅读器工程四目录 **262 文件 / 77,472 行**，**不做**）② 实体模型（`model/` **28 文件 / 1,602 行**，纯类型零 import，**可直接拿**）③ 前端接入层（**本项目，只有 5 个 `BookView` + 5 个 mock**）。
- 上一轮「数据层缺」的表述有歧义（把「model 5 个 273 行」与「仓储/网络/持久化 0」并列），已在 `GAPS-VS-READER.md` 第五节与 `SEAM.md` 8.4 写明：缺的是 ③，不是 ①。
- 量级：`fromBook()` 约 20 行 + 每页状态/事件接线 200–500 行；**两页 500 行以内**。编排不能 import 的理由：阅读器 `Index.ets` 16,149 行、数百个方法，编排逻辑物理上住在页面文件里。
- 完整四步全未做：HAR 化 → import 仓储 → 每页 adapter → `BookView`/mock 退场。`sourceengine` 必须 `modules[].srcPath`，`file:` 依赖打包崩 `00305010 Syntax Error`。

### 24.5 体检与没做

- 五份文档 `python scripts/md-check.py` 全部 **0 FAIL / 0 提示**：GAPS（LF / fences 2 / headings 14）、THEME（LF / fences 2 / headings 14）、SEAM（fences 10 / headings 20）、FRONTEND（fences 8 / headings 17）、INDEX（fences 2 / headings 8）。
- GAPS 6 张表、THEME 5 张表，自写逐字符扫描（跳过 `\|`）**0 错列**。
- **没编译、没上机**：差距盘点与主题可行性都是静态读码。
- **没改任何 `.ets`**；项目当时仍不是 git 仓库（2026-11-30 已建）。
- **没做主题包字段映射**；THEME 第七节只有格式示例。
- **`preferences` 的 0 命中未在本轮复跑**（14:19 旧值）。
- 新文档分片在 `tmp/docsgen/`（项目内临时目录）；分片未删。

---

## 二十五、文档误覆盖事故与重建（2026-11-26）

### 25.1 事故

- 14:59 写 `docs/research/BACKEND-INTEGRATION-FEASIBILITY.md` 时用 `fs.writeFileSync` 直接覆盖，没有先 `existsSync`。
- 该文件创建于 **2026-11-24 23:49**，被 10 处引用：`INDEX.md:52` / `README.md:60` / `GAPS-VS-READER.md:124/140/147` / `STATUS.md:1043-1048` / `OFFICIAL-NOTES-STUDY.md:450/467` / `T10-LEVEL1-BOOKSHELF-MY.md:26/1019`。
- 原文内容不可恢复。

### 25.2 恢复尝试（全部失败）

| 途径 | 结果 |
| --- | --- |
| git | 当时本项目不是 git 仓库（2026-11-30 才建；即便现在有仓库，历史里也没有 2026-11-26 之前的版本） |
| 全盘同内容副本 | 无 |
| `vssadmin list shadows` | 无管理员权限 |
| DSH 会话库 `session-127aa02a-03bd-416a-8639-ffbce76df83e` | 解压 24,547 帧 / 71.8M 字符，只有 6 处引用文件名，无写入记录 |

### 25.3 重建（用户选方案 A）

| 文件 | 状态 |
| --- | --- |
| `docs/research/BACKEND-INTEGRATION-UI-KEEP.md` | 新内容另存：**177 行 / 10,800 字节 / 10 表 0 错列** |
| `docs/research/BACKEND-INTEGRATION-FEASIBILITY.md` | **重建版 139 行 / 7,829 字节 / 7 表 0 错列 / md-check 0 FAIL**，顶部标「重建版，不是原文」 |

重建依据：`STATUS.md:1043-1048` 的旧值表、`README.md:60` 的结论句、`GAPS-VS-READER.md:124` 的阻碍三条、`T10-LEVEL1-BOOKSHELF-MY.md:26/1019` 的三前提引用、`INDEX.md:52` 的结构描述、`OFFICIAL-NOTES-STUDY.md:450/467` 的数字口径。

### 25.4 不能恢复的部分

- SEAM「四条结论」的第 4 条。
- 「三前提」三条具体内容。
- A/B/C 三案原论证。
- 完整阻碍清单（只恢复被引用过的 6 条）。

### 25.5 教训

- 写任何已有路径前先 `existsSync`；项目内文档一律用 `tools.write`（自带「未读」保护）。
- 覆盖检测：`fs.statSync(p).birthtimeMs` 明显早于本次写入时间 → 文件之前存在过。
- 已记 `N:/HarmonyProjects/错误.txt` **E-034**。
---

## 二十六、2026-11-30 新增：建立公开 git 仓库

### 26.1 做了什么

- `git init -b main`；本地提交身份沿用上游账号（`hbxs0571` / `85401292+hbxs0571@users.noreply.github.com`，取自阅读器工程 `git log --format='%an <%ae>'`）。
- 公开仓库 <https://github.com/hbxs0571/Finislegado-HarmonyOS>，默认分支 `main`。
- 两次提交：`47803b7`「chore: 初始提交（前端外壳 + 文档 + 任务书）」（**149 files changed, 40,007 insertions(+)**，7.9 MB，含 33 张截图 5.3 MB）与 `6a3a240`「chore: 建立公开仓库托管」（README 托管表述 + `.gitattributes`）。
- 远端校验（GitHub API）：`private: false`、`visibility: public`、`default_branch: main`；`/license` → `key: gpl-3.0`、`name: GNU General Public License v3.0`；`git ls-tree -r --name-only origin/main | wc -l` → **149**；证件类扩展名 `p12|p7b|cer|jks|keystore|pfx|pem|key` 零命中。

### 26.2 推送前隐私检查（四类命中，逐条判定）

| 命中 | 位置 | 判定 |
| --- | --- | --- |
| `192.168.1.100:1122` | `entry/src/main/ets/pages/MyPage.ets:69` 的 `@State webServiceAddress` | **不是隐私**：任务书 `docs/tasks/T10-LEVEL1-BOOKSHELF-MY.md:664` 明写「用这种明显像示例的地址，不要写本机真实 IP」 |
| 本机系统用户名（`C:\Users\` 后那段） | **6 处**：`docs/BUILD.md:46` 与 `:64`、`docs/FRONTEND-SPEC.md:1174` 与 `:1304`、`docs/tasks/T3-BOOKSHELF.md:57`、`docs/tasks/T5-READER-PAGE.md:36` | **真实风险，已全部替换为 `<用户名>`**，全项目复核 0 残 |
| 长十六进制串 | 8 个文件 | 不是隐私：上游 commit hash（`bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9` 等）、`LICENSE` 的 md5 `ba8f0a5eee8cd5fdc2639634fe55cc4b`、华为文档 URL 里的数字 ID `0000001760867048` |
| `6f9d2a25d62a1afe` | `docs/research/HDS-OFFICIAL-DOCS.md:14` | 不是隐私：华为官方文档页 sha256 前 16 位 |

**最大的风险区在 `tmp/`（1,720 个文件），但它没有入库。** 里面有 **29 个官方仓库的签名文件**（`applications_*/signature/OpenHarmony.p12` 8,252B、`browser.p7b`、`HmFileManager.cer`、`OpenHarmony.csr`、`notes/signature/note.p7b` 等）。`.gitignore` 的 `tmp/` 与 `*.p12` / `*.p7b` / `*.cer` 两道拦住，`git status --ignored` 已确认不在暂存区。

### 26.3 `.gitignore` 补三条

`.backup/`（43 个改动前整份快照，253 KB）、`*.bak-*`（源码目录里 `BookshelfPage.ets.bak-before-dualnav` 与 `.bak-before-dynamichide`）、`*.bak20`（旧基线配置 `build-profile.json5.bak20`）。原有已含 `.build/`、`.hvigor/`、`entry/build/`、`oh_modules/`、`node_modules/`、`local.properties`、`*.p7b`、`*.cer`、`*.p12`、`tmp/`。

### 26.4 `.gitattributes`（新增）

- `*.ets linguist-language=TypeScript`：**GitHub linguist 不认 `.ets`**，不声明的话 41 个 ArkTS 文件的字节全部不计入语言统计——首次推送后 `/languages` 只显示 `{"Shell": 24862, "Python": 23943, "TypeScript": 216}`（对应 `scripts/emu.sh`+`build.sh`、`emu-nav.py`+`md-check.py`、两个 `hvigorfile.ts`）。
- `* text=auto eol=lf`、`*.log -text`、`*.jpeg` / `*.png binary`。加完实测 `git status --short` 只有 `.gitattributes` 自身，**未引起任何既有文件 modified** ⇒ 索引里本来就是 LF（`git ls-files --eol` 抽查 `Index.ets` 是 `i/lf w/crlf`：工作区 CRLF、索引 LF）。工作区 CRLF 文件共 8 个：`LICENSE`、`docs/t9-build.log`、`entry/src/main/ets/components/GroupTabs.ets`、`pages/BookshelfPage.ets`、`pages/Index.ets`、`pages/MyPage.ets`、`pages/SearchPage.ets`、`pages/ThemeConfigPage.ets`。

### 26.5 推送环境（会反复撞）

- **直连 `github.com:443` 不通**（`Failed to connect to github.com:443 after 21078 ms`），必须带代理：`git -c http.proxy=http://127.0.0.1:7897 -c https.proxy=http://127.0.0.1:7897 push`。Git 不读 Windows 系统代理，`curl` 读，所以 `api.github.com` 能通、`curl` 打网页返回 `HTTP=000`。
- **PowerShell 里跑任何 git 子命令都失败**（`ResourceUnavailable: Access to the path '\\.\pipe\LOCAL\dotnet_<id>' is denied`，`git --version` 反而不受影响）。**本项目 git 操作一律走 Git Bash。** 已记 `N:/HarmonyProjects/错误.txt` **E-039**。
- `~/.git-credentials` 与 `$HOME\.ssh` 被 CC Safety Net 拦，不得重试。本机无 `gh` CLI、无 `GITHUB_TOKEN` / `GH_TOKEN`。
- `git ls-remote` 对空仓库返回空输出是正常的，不是失败信号。

### 26.6 连带订正的过时表述（共 18 处）

「本项目不是 git 仓库」这句话原本散落在 18 处，其中**判据类必须改**（否则任务书会要求实现方不要做一件已经做完的事）：

| 文件 | 位置 | 处置 |
| --- | --- | --- |
| `AGENTS.md` | `:5` 状态段末 | 改为「源码已托管：<…>」 |
| `docs/KICKOFF.md` | `:19` | 补「仓库已于 2026-11-30 建立并公开」 |
| `docs/STATUS.md` | `:38` 现状表 | 改为「已建并公开（2026-11-30）」 |
| `docs/STATUS.md` | `:177` 明确不做的事 | 原文划线保留 + 标「已作废（2026-11-30）」 |
| `docs/STATUS.md` | `:1260` / `:1303` / `:1384` / `:1408` / `:1431` / `:1450` | 历史条目**保留原句**，加当时态标注 |
| `docs/tasks/T2-NAVIGATION-STACK.md` | `:1029` 红线第 3 条 | 「不许顺手 `git init`」→「已有自己的仓库，提交只推本工程」 |
| `docs/tasks/T7-HOME.md` | `:1163` 判据 25 | 改为 `git diff`（已建仓库） |
| `docs/tasks/T10-LEVEL1-BOOKSHELF-MY.md` | `:85` / `:1041` 判据 10 | 改为优先 `git status`，mtime 作兜底 |
| `docs/GAPS-VS-READER.md` | `:56` 对照表 / `:139` 建议 | 改为「是（2026-11-30 建）」+ 标注建议已办 |
| `docs/research/THEME-STYLE-COMPATIBILITY.md` | `:87` | 改为「当时不是（2026-11-30 已建）」 |
| `docs/research/BACKEND-INTEGRATION-FEASIBILITY.md` | `:4` | 改为「当时还不是 git 仓库」 |

原则：**历史章节不改写当时的事实**，只加「2026-11-30 已建」的标注；判据与现状表直接改成可执行的事实。

### 26.7 没做 / 没验

- **没验**语言统计是否已更正（GitHub 重新索引需要时间，推送后无法即时确认）。
- **没做** CI、Releases、Discussions、`CHANGELOG.md`、仓库内 `screenshots/`。
- **签名仍未配**（沿用第一节现状表）。
- 本轮**没跑构建**（改动全是 Markdown 与 `.gitattributes`，不影响编译，但没有验证）。

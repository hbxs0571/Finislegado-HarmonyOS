# Finislegado-HarmonyOS（末页）

基于 [legado-with-md3-harmonyos](../legado-with-md3-harmonyos) 的后端、以上游 [Legado with MD3](https://github.com/HapeLee/legado-with-MD3) 的信息架构为基准，重做的鸿蒙界面外壳。使用 ArkTS、ArkUI、Stage 模型与 HDS（`@kit.UIDesignKit`）开发。

**当前处于外壳阶段：界面能跑，后端还没接，所有内容是假数据。** 与上游项目及华为均无隶属关系，也未获其官方认证或背书。

> [!IMPORTANT]
> 本工程**不提供可安装的发行包**。界面里的书名、进度、章节、统计全是 mock；按钮点了只会弹一句「该页由导航栈实现，本轮未做」，不会真的跳转。

---

## 📖 介绍

**这不是又一个从零实现的阅读器。** 阅读引擎、书源、正文排版、朗读、书架与阅读数据都在 [legado-with-md3-harmonyos](../legado-with-md3-harmonyos) 里（约 15.8 万行 ArkTS，2026-11-25 实测）。本工程只做外壳：把那些能力搬到一套真正用得上鸿蒙系统能力的界面上，而不是继续在 Material 3 的皮里加功能。

两个工程是**接力**，不是竞争：那个工程负责把 Android 的功能搬过来，本工程负责搬过来之后按鸿蒙的方式重新摆一遍。

目标形态只有一句：**看起来就像鸿蒙官方出品的阅读器。** 「官方」指三路参照系——官方应用源码（`openharmony/applications_notes`，Apache-2.0）、华为阅读的真实产品形态、鸿蒙系统能力（HDS）；信息架构则以上游 Android 原版为基准。三者的分工与边界见 [AGENTS.md](AGENTS.md) 〇节。

---

## ✨ 与阅读器工程的差别

同一个后端，换一套外壳，差别集中在这几处：

* **HDS 系统材质**：主壳底栏走 `hdsMaterial` 的沉浸材质（`barFloatingStyle` + `systemMaterialEffect`），材质会采样背景色，不是固定色遮罩；不支持的设备运行时降级为原生 `Tabs` 平铺（`theme/MaterialRuntime.ets`）。
* **悬浮胶囊底栏**：`HdsTabs` + `barOverlap(true)`，边距 16vp。这是在模拟器上实测出来的，不是照图臆想。
* **系统符号优先**：新增图标用 `SymbolGlyph`，不再往 `rawfile` 里塞图片。
* **系统语义色优先**：两页里只剩两个字面色，都是压暗层（`#000000B3` / `#00000066`），其余走 `sys.color.*`。
* **按上游信息架构还原的一级界面**：书架 3 列 5:7 封面、文本 tab + 指示条（不用胶囊 chip）、内置分组用负数 ID、内容区五态、11 项溢出菜单、12 个浮层、编辑浮条；「我的」3 组 14 行、底部让位 120vp 防止被悬浮底栏遮挡。
* **诚实的空壳**：所有指向二级页面的出口都显式写「本轮未做」并留痕，不做假跳转。

---

## 🖼️ 界面演示

![五个一级界面：首页、书架、发现、订阅、我的](docs/images/level1-demo-strip.png)

从左到右依次是五个一级界面：**首页**、**书架**、**发现**、**订阅**、**我的**。拍摄环境：模拟器 1280×2832 / 密度 3.5，2026-11-30 实拍，五张截图横向拼接，下方标注为页面名。

> [!NOTE]
> **以上图片仅作演示，不代表最终实际 UI。** 工程仍在开发中，骨架、间距、配色、材质与交互都还会继续调整，最终形态以实际运行结果为准。另外，图中所有书名、进度、章节、分组与统计都是 mock 数据，见下方「注意事项」。

---

## 📊 完成度

### 外壳侧（本工程的产出）

| 项 | 状态 | 说明 |
| --- | --- | --- |
| 五个 tab 主壳 | 已做 | HDS 悬浮底栏 + 原生平铺降级双路径 |
| 书架页（一级界面） | 已做 | 按上游 IA 还原；mock 24 本书，含 7 类边界样本 |
| 「我的」页（一级界面） | 已做 | 3 组 14 行，行卡与组托盘双层圆角 |
| 首页 / 发现 / 订阅 | 骨架 | 2026-11-21 的初版，尚未按任务书重做 |
| 二级页面与页面栈 | 未做 | 所有出口只弹提示（T2 任务书已写） |
| 正文阅读页 | 未做 | T5 任务书已写（MD3 基准） |
| 阅读设置面板 | 未做 | T6 任务书仍是旧基准，待改写 |
| 多端（平板 / 折叠 / PC） | 未做 | T4 待补注 |
| 服务卡片 / 分布式 / 实况窗 | 未做 | 鸿蒙特色能力尚未铺底 |

### 后端侧（复用阅读器工程，本工程未接入）

| 能力 | 状态 |
| --- | --- |
| 数据仓储与持久化 | 未接 |
| 正文排版与分页 | 未接 |
| 书源引擎 | 未接 |
| 朗读 | 未接 |

接入方案与阻碍清单见 [docs/research/BACKEND-INTEGRATION-FEASIBILITY.md](docs/research/BACKEND-INTEGRATION-FEASIBILITY.md)（**重建版**，原文 2026-11-26 被误覆盖）与 [UI-KEEP 版](docs/research/BACKEND-INTEGRATION-UI-KEEP.md)（结论：边界允许，但现在还不该接）。

---

## 🧭 参照系

| 参照 | 只供什么 | 不许拿来做什么 |
| --- | --- | --- |
| 上游 [Legado with MD3](https://github.com/HapeLee/legado-with-MD3)（Android 原版） | 信息架构与行为：有哪些页面、每页显示什么、点了发生什么、文案原文 | 当 ArkTS 写法参考——Compose 搬不成 ArkUI |
| [legado-with-md3-harmonyos](../legado-with-md3-harmonyos) | 后端能力、鸿蒙工程写法、已踩过的坑 | 当信息架构基准——它自己还没开发完 |
| 官方应用源码 `openharmony/applications_notes` | 官方在鸿蒙上怎么组织一个真实应用：分层、状态共享、页面进出、横竖屏、沉浸式 | 当阅读器的信息架构——备忘录没有书架、翻页、书源 |
| 华为阅读（截图） | 「最像官方阅读器」的产品画像 | 抄私有资源、图标、品牌色 |
| 本机 SDK（HDS / ArkUI 声明文件） | 接口签名、`@since`、能力边界 | 凭记忆断言某 API 存在 |

三件必须说清的真话：**鸿蒙官方没有阅读器源码**（`applications_app_samples` 全树 48,650 条按 `read|book|epub|novel|magazine|reader` 过滤只命中 README）；但**官方有可读的真实应用源码**；「像官方」**不等于照抄某个现成 App**。详见 [docs/research/OFFICIAL-READER-REFERENCE.md](docs/research/OFFICIAL-READER-REFERENCE.md)。

---

## 📦 构建与运行

前置：DevEco Studio 与 HarmonyOS SDK（基线 `6.0.0(20)`，模拟器为 API 26）。构建脚本会自己设好四个必需的环境变量：

```bash
cd N:/HarmonyProjects/Finislegado-HarmonyOS
bash scripts/build.sh
```

产物是**未签名 HAP**：`entry/build/default/outputs/default/entry-default-unsigned.hap`。未签名包不能双击安装，只能装进模拟器或走 DevEco 自动签名。

**构建必须在 `danger-full-access` 下跑。** `hvigorw` 会往工作区外建 junction（源码级原因见 [docs/BUILD.md](docs/BUILD.md)），沙箱内必然 `EPERM`；四条绕法均已实测失败，不要重试。

---

## 🧪 已验 / 未验

| 项 | 结论 |
| --- | --- |
| 编译 | 已验：产出未签名 HAP **479,210 字节 / 2026-11-25 10:43:35**，构建发生在改名（01:14）之后、走的是新目录路径。`BUILD SUCCESSFUL` 的原始输出没有存档 |
| 上机 | 已做：模拟器 API 26 / 1280×2832 / 密度 3.5，截图在 `.hvigor/outputs/t10-verify/`（62 个文件，07:39–10:56） |
| 书架 + 我的：14 条静态判据 | 13 PASS / 1 PARTIAL（PARTIAL 项是另一页的历史遗留 `Text('›')`，不在本轮两页内） |
| 书架 + 我的：10 条目视判据 | **10 项全部 PASS**（M2 为修复后 PASS；M3 / M5 / M6 / M7 / M10 在第二轮完成验证），逐条证据见 [T10 交付报告](docs/notes/T10-DELIVERY-REPORT.md) 第五节 |
| 2026-11-25 10:20–11:02 的 v2 / v3 迭代 | 已补文字结论（交付报告 5.2–5.4）：私密分组锁定封面 `blur=20px`、`Refresh` + 指示器、半模态 Sheet 下拉关闭、拖拽后卡片位置真移动、编辑浮条不遮挡第一行 |
| 平板 / 折叠屏 / PC / 真机 | **未验**（只有单一模拟器尺寸） |
| 折叠顶栏、快速滚动条、网格「仅封面」样式 | 挂号未做（见 [docs/tasks/T10-LEVEL1-BOOKSHELF-MY.md](docs/tasks/T10-LEVEL1-BOOKSHELF-MY.md) 第七节账本） |

---

## 📚 文档

全部文档的入口在 **[docs/INDEX.md](docs/INDEX.md)**（39 份，按「接手必读 / 工程与构建 / 进度与交付 / 取证研究 / 实现任务书 / 参考素材」分类）。最常读的几份：

* [AGENTS.md](AGENTS.md)：理念与工作约束（接手第一份）
* [docs/STATUS.md](docs/STATUS.md)：停在哪、已确认什么、下次动手前必须先解决什么
* [docs/PROJECT-IDENTITY.md](docs/PROJECT-IDENTITY.md)：名字、身份、与阅读器工程的关系、许可证定性
* [docs/KICKOFF.md](docs/KICKOFF.md)：可整段贴进新对话的开场简报
* [docs/GLOSSARY.md](docs/GLOSSARY.md)：术语表（读到不熟的名字先查这里）
* [docs/CODE-CONVENTIONS.md](docs/CODE-CONVENTIONS.md)：编码与写作规约（动代码或写文档前看）
* [docs/FRONTEND-SPEC.md](docs/FRONTEND-SPEC.md)：前端构建规范（改界面前必读；1,315 行，含 12 条待还账）
* [docs/tasks/README.md](docs/tasks/README.md)：实现任务书索引（十份，带待办账本与验收判据）

---

## ⚠️ 注意事项

* **全部是假数据。** 书、进度、章节、分组、统计都是 mock，界面上的数字不代表任何真实阅读记录。
* **后端未接入。** 没有持久化、没有网络请求、没有书源、没有朗读。
* **源码已托管（2026-11-30）。** 公开仓库 <https://github.com/hbxs0571/Finislegado-HarmonyOS>，默认分支 `main`，问题走 Issues。
* **许可已落盘（2026-11-26）。** 根目录有 [`LICENSE`](LICENSE)（GPL-3.0 全文 674 行）与 [`NOTICE.md`](NOTICE.md)（上游链条、代码来源、资源来源、修改声明位置）。仍缺 `CHANGELOG.md` / `screenshots/`。
* **只在单一尺寸验过。** 1280×2832 的模拟器；平板、折叠屏、PC、真机均无验证记录。
* **应用商店对 GPL 应用的审核口径尚未查证。** 不要在任何场合把本项目说成「已确认可上架」。

---

## 💬 交流

仓库公开，问题与讨论请提到 [Issues](https://github.com/hbxs0571/Finislegado-HarmonyOS/issues)。没有邮件列表或群组。

提交问题前请移除书名、账号、Cookie、令牌等个人信息。

---

## ❤️ 致谢

* [legado-with-md3-harmonyos](https://github.com/hbxs0571/legado-with-md3-harmonyos)（GPL-3.0）：后端来源——阅读引擎、书源、排版、朗读、数据层与鸿蒙工程写法。
* [HapeLee/legado-with-MD3](https://github.com/HapeLee/legado-with-MD3)（GPL-3.0）：信息架构与行为基准。
* [gedoor/legado](https://github.com/gedoor/legado)（GPL-3.0）：原始开源阅读器，两个上游的共同源头。
* [openharmony/applications_notes](https://gitcode.com/openharmony/applications_notes)（Apache-2.0）：官方备忘录源码，官方写法的直接证据。
* [dososo/HarmonyOS-Design](https://github.com/dososo/HarmonyOS-Design)（Apache-2.0）：鸿蒙界面设计规则库，**社区整理、非华为官方规范**。
* [wip3l/qingye-reader](https://github.com/wip3l/qingye-reader)（GPL-3.0）：HDS 系统材质与悬浮底栏的工程写法参考，未整文件复制。

---

## ⚠️ 许可证与免责声明

**本项目是 GPL-3.0 衍生工程，不能闭源。** 这不是选择，是先决条件：外壳复用了阅读器工程的后端，而那个工程本身就在 `NOTICE.md` 里自认「GPL-3.0 衍生工程」（它逐段移植了上游 Android 项目）。

但「不能闭源」不等于「不能上架商店或收费」。GPL 不禁止商业使用、不禁止上架应用商店、不要求放弃自己新增部分的版权；它要求的是分发二进制时向接收者提供对应源码。完整论证、四条合法路径与取证命令见 [docs/LICENSING.md](docs/LICENSING.md)（**该文不是法律意见**）。许可全文见 [LICENSE](LICENSE)，来源与修改说明见 [NOTICE.md](NOTICE.md)。

本项目为非官方社区工程：用户导入或配置的内容，由用户自行判断来源、合法性与使用方式，并遵守适用法律与服务条款。第三方依赖与资源可能适用各自的许可。

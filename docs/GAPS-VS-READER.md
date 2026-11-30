# 与阅读器工程的差距盘点

> 问题：**本项目相比 `N:\HarmonyProjects\legado-with-md3-harmonyos`，还缺什么？**
> 只盘点、不排期。所有数字带实测时刻与口径，复跑命令见第九节。

---

## 〇、读之前要知道的三件事

1. **数字会变。** 2026-11-26 14:35 实测时，另一会话正在实时改本项目：`ThemeConfigPage.ets` 在两分钟内从 977 涨到 1,492 行，整包从 6,057 涨到 6,681 行。引用本文任何数字前请复跑第九节。
2. **两个工程不是同一种东西。** 阅读器工程是已写 179,182 行的完整实现（HEAD `dc20b9f`，2026-11-25）；本项目是 6,681 行的外壳骨架。
3. **「缺」不等于「都该做」。** 后端数据层（77,472 行）永远不该在本项目重写；该做的是「接线层」。第五节把三层分开。

## 一、总量对照

| 项 | 本项目（14:35） | 阅读器工程（14:40，HEAD `dc20b9f`） |
| --- | --- | --- |
| `entry/src/main/ets` 全部 `.ets` | **29 文件 / 6,681 行** | **424 文件 / 179,182 行** |
| `pages/` | 7 文件 / 4,507 行 | 60 文件 / 77,748 行（51 顶层 + 7 `knowledge/` + 2 `rss/`） |
| `components/` | 8 / 722 | 68 / 15,100 |
| `mock/` | 5 / 824 | —（无此目录） |
| `model/` | 5 / 273（视图模型） | 28 / 1,602（后端实体，纯类型） |
| 后端四目录（`data/` `reader/` `bookSource/` `lib/`） | 0 | 262 / 77,472 |
| `readaloud/` | 0 | 4 / 1,407 |
| `viewmodel/` | **空目录，0 文件** | 1 / 753 |
| `theme/` | 2 / 212 | 0（主题在 `data/` 与 `pages/`） |

一句话：**本项目是阅读器工程的 3.7%**（6,681 / 179,182）。

## 二、页面级缺失清单（按域）

只列「阅读器工程有、本项目 0」的域；行数为阅读器工程侧实测（2026-11-26 14:40，HEAD `dc20b9f`）。

| 域 | 行数 | 主要文件（文件 行数） | 本项目 |
| --- | --- | --- | --- |
| 阅读（正文/目录/搜索/标注/朗读/分页） | **25,439** | ReaderPage 11,776 / ReaderSettingsPage 4,937 / CatalogPage 1,930 / LocalReaderPaginator 1,758 / ReaderHighlightRuleSheet 1,035 / ReadAloudPlayerPage 771 / ReaderSearchPage 671 / ReaderMarkingEditor 566 / ReaderTextProcessingSheet 543 / TxtTocRulePreviewPage 390 / 朗读另 3 页 991 / ReaderBookmarkEditor 71 | **0** |
| 书籍详情与换源 | **4,959** | BookInfoPage 2,956 / BookInfoEditPage 1,024 / BatchChangeSourceSheet 772 / ChangeSourceSheet 207 | 0 |
| 搜索 | **2,114** | SearchPage 2,114 | 0 |
| 书源编辑/调试/登录 | **1,888** | BookSourceEditPage 962 / BookSourceDebugPage 601 / SourceLoginPage 248 / SourceWebPage 77 | 0 |
| 设置群 | **12,112** | ProfileSubPages 9,571（11 页）+ 8 个 `App*SettingsPage` 合计 2,541 | 只有 ThemeConfigPage 1,492 |
| 书架管理 | **2,541** | BookshelfManagePage 2,541 | 0 |
| 人物/知识/事件 | **3,178** | CharacterDetailPage 1,148 / CharacterNetworkPage 623 / KnowledgeDetailPage 425 / CharacterListPage 330 / EventDetailPage 291 / KnowledgeListPage 183 / EventListPage 178（`pages/knowledge/`） | 0 |
| RSS 二级 | **1,710** | RssArticleListPage 843 / RssReadPage 867（`pages/rss/`） | 0 |
| 发现二级 | **1,587** | ExploreShowPage 1,587 | 0 |
| 阅读记录 | **522** | ReadRecordOverviewPage 522 | 0 |
| 杂项 | **1,943** | Onboarding 398 / SubscriptionSubPages 340 / FileManager 255 / LocalBookImport 239 / OpenSourceLicense 108 / PrivacyNotice 81 / SubscriptionPage 余量 | 0 |

**覆盖：阅读器 60 个页面，本项目 7 个（主壳 + 5 个一级页 + ThemeConfigPage）；按页面语义算，53 个没有对应实现。**

上表合计 57,993 行，**不等于** `pages/` 总量 77,748——差的约 19,755 行是主壳 `Index.ets` 16,149 行与五个一级页等「本项目已有对应」的部分。

## 三、工程基建缺口

| 项 | 现状 | 影响 |
| --- | --- | --- |
| git 仓库 | **是**（2026-11-30 建，`main` 首个提交 `47803b7`；本文写作时还不是） | 本文写作时无历史、无回滚、无法分工；现已可回滚与分工 |
| LICENSE 文件 | 根目录无（只有 `docs/LICENSING.md` 的论证） | 分发前必须补；GPL-3.0 衍生工程 |
| 测试 | 无 `ohosTest/`、无 `test/` | 无自动化回归 |
| 签名配置 | `build-profile.json5` 0 处 `signingConfigs` | 只能装未签名 HAP（模拟器允许，真机不行） |
| `scripts/emu.sh` | 597 行 vs 母本 648 行 | 缺 `shot` / `diff` / `--pixels` 三个证据子命令 |
| 文档与代码同步 | `docs/STATUS.md` 第一节仍写 28 个 / 3,831 行（实测 29 个 / 6,681 行） | 读数会错 |

> 后四行是 2026-11-26 14:19 的核验结果；`git` 一行在 14:35 复跑过。其余项复跑命令见第九节。

## 四、能力层为零的六项

在本项目 `entry/src/main/ets` 下逐个 `grep -rl`，**0 个文件命中**：

| 能力 | 搜索词 | 命中文件 |
| --- | --- | --- |
| 网络 | `@ohos.net.http` / `@kit.NetworkKit` | 0 / 0 |
| 数据库 | `relationalStore` / `@kit.ArkData` | 0 / 0 |
| 文件读写 | `fileIo` | 0 |
| 持久化偏好 | `preferences` | 0（14:19 口径，本轮未复跑） |
| 页面跳转 | `pushPath` | 0（`NavPathStack` 2 处、`Navigation(` 1 处、`NavDestination` 3 处——骨架在，没跳） |
| 状态编排 | `viewmodel/` 目录 | 空目录 |

这六项合起来的意思：**本项目现在是一个纯静态外壳，所有数据来自 `mock/`（5 文件 / 824 行假数据），关掉应用数据全丢。**

## 五、数据层三层澄清（最重要）

用户问过「我们用的不是对方的后端吗？为什么还要再做数据层？」——**这是在澄清一个表述歧义，不是计划变了。**

| 层 | 内容 | 谁做 | 本项目现状 |
| --- | --- | --- | --- |
| ① 后端数据层 | SQLite 建表、文件读写、TXT/EPUB/PDF 解析、网络、书源引擎、缓存 | **阅读器工程**（四目录 262 文件 / 77,472 行） | **0，且不该做** |
| ② 实体模型 | `Book` / `BookGroup` / `BookChapter`… 纯类型、零 import | 阅读器工程 `model/` 28 文件 / 1,602 行 | 0，**可直接拿** |
| ③ 前端接入层 | `Book → BookView` 映射、调仓储、管页面状态 | **本项目** | 只有 5 个 `BookView` + 5 个 mock |

### 5.1 为什么 ③ 不能省

**1. 后端的 `Book` 是持久化实体，界面只需要其中一部分。**

`model/BookView.ets:1-12` 的注释原文：「这不是后端的 Book 实体。后端的 Book（阅读器工程 `model/Book.ets`，245 行）带 50 多个与持久化相关的字段…等真正接后端时，这里加一个 `fromBook()` 映射函数即可，界面代码不用改。」

（注释写 `model/Book.ets` 245 行，实测 **323 行**——旧数字，属「数字纪律」要抓的那类。）

**2. 编排逻辑住在 `pages/Index.ets` 里，不能 import。**

阅读器工程 `pages/Index.ets` **16,149 行**，`Repository.` 调用数百处、方法数百个；本项目走真路由 + 独立页，**不能 import 另一个页面文件里的方法**。`docs/SEAM.md` 8.1 已定规矩：「以后每个新功能，编排写在独立文件里，不往 `Index.ets` 加方法」。

**3. 状态管理方式不同。**

阅读器工程：`Index.ets` 一个巨型 `@State` 集合 + 192 个 `@Prop` 往下传；本项目：独立页自管 `@State` / `@StorageProp`。数据变了谁刷新，要按本项目的页面结构重接。

### 5.2 实际要写多少（以书架页为例）

| 工作 | 量级 | 说明 |
| --- | --- | --- |
| `fromBook(book: Book): BookView` | 约 20 行 | 纯映射 |
| 调仓储 | **0 行实现** | `BookRepository.getBooks(context)` 等直接 import |
| 页面状态接线 | 100–300 行 | 拉数据 → 转 View → 存 `@State` → 增删改后重拉 |
| 事件接线 | 100–200 行 | 点击/拖拽 → `BookRepository.saveBookOrder()` 等 |

**两页（书架 + 我的）500 行以内**，不是 77,472 行。

### 5.3 完整链条四步（全未做）

1. 后端四目录 + `model/` 复制成 HAR 模块
2. 本项目 import HAR 的仓储
3. 每页写 adapter + 状态接线
4. `BookView` / `mock` 退场或保留做投影

**已知坑**：`sourceengine` 必须作为工程内模块（根 `build-profile.json5` 的 `modules[].srcPath`），写成 `file:` 依赖会在打包 `.abc` 崩 `00305010 Syntax Error`。更多阻碍（反向依赖 6 文件 8 条、目录回边成环、`AppStorage` 48 键）见 [research/BACKEND-INTEGRATION-FEASIBILITY.md](research/BACKEND-INTEGRATION-FEASIBILITY.md)（**重建版**）与 [UI-KEEP 版](research/BACKEND-INTEGRATION-UI-KEEP.md)。

## 六、差距的性质

不是「缺几个功能」，是**缺整个实现层**：

- 本项目只有 **7 个页面**，阅读器工程 **60 个**；缺的 53 个里，25,439 行集中在阅读域（最重要的正文页是 0）。
- 本项目**没有任何能力层**（网络 / 数据库 / 文件 / 持久化全 0），因为所有数据来自 `mock/`。
- 本项目的路由**骨架在、跳转没接**（`pushPath` 0 次）。
- 后端**一行没接**（四步全未做，见 5.3）。

所以当前状态准确的描述是：**一个能编译、能上机、能点击切换的静态外壳**，不是能用的阅读器。

## 七、怎么补（只有顺序，不含排期）

1. **先把仓库立起来**（`git init` + LICENSE + 签名配置）——否则后面每个改动都无法回滚、无法分工。**（仓库与 LICENSE 已办：2026-11-30 建仓、2026-11-26 补 LICENSE；签名仍未配）**
2. **后端 HAR 化**（5.3 四步的第 1 步）。这是第一道真门槛；[research/BACKEND-INTEGRATION-FEASIBILITY.md](research/BACKEND-INTEGRATION-FEASIBILITY.md) 有**重建版**（原文 2026-11-26 被误覆盖——阻碍清单只恢复被引用过的 6 条，A/B/C 方案为 2026-11-26 补写）。
3. **接两页做样板**（书架 + 我的），验证 `fromBook()` + 状态接线这套模式能跑通。
4. **按域补页面**，每域用一份任务书（`docs/tasks/` 已有 T2/T3/T5/T6/T7/T8/T9/T10 的 MD3 规格可复用）。
5. **同步 `emu.sh` 的 `shot` / `diff` / `--pixels`**——证据纪律要求「先验这一步真的发生」，现在缺工具。

## 八、没验的部分

- **没编译、没上机。** 本文是静态盘点；「能接」只能说到静态边界允许（`BACKEND-INTEGRATION-FEASIBILITY.md` 重建版也是这个口径）。
- **数字是快照。** 实测时另一会话在改本项目，6,681 这个数几分钟内就会变。
- **`preferences` 的 0 命中没有在本轮复跑**（14:19 的旧值）。
- **没核「人物/知识/事件」7 页的数据依赖**——只核了文件与行数。
- **没剔测试/脚手架**：阅读器工程 179,182 行是 `entry/src/main/ets` 全量，没有区分生产代码与测试辅助。
- **没核本项目与阅读器工程同名文件的语义差异**（例如两边都有 `BookshelfPage.ets`，行数 4,507 vs 4,840，但功能覆盖完全不同）。

## 九、复跑命令

```bash
# 本项目（Git Bash 下）
cd N:/HarmonyProjects/Finislegado-HarmonyOS
find entry/src/main/ets -name '*.ets' | wc -l
find entry/src/main/ets -name '*.ets' -exec cat {} + | wc -l
for d in pages components mock model theme util entryability viewmodel; do
  printf '%s ' "$d"; find entry/src/main/ets/$d -name '*.ets' | wc -l
done
grep -rl '@ohos.net.http' entry/src/main/ets | wc -l    # 应为 0
grep -rl 'pushPath' entry/src/main/ets | wc -l          # 应为 0
git rev-parse --short HEAD 2>&1 | head -1               # 应报 not a git repository

# 阅读器工程（先看 HEAD，数字随 HEAD 变）
cd N:/HarmonyProjects/legado-with-md3-harmonyos
git log -1 --format='%h %ad' --date=short
cd entry/src/main/ets
find . -name '*.ets' | wc -l
find . -name '*.ets' -exec cat {} + | wc -l
wc -l pages/*.ets pages/knowledge/*.ets pages/rss/*.ets | tail -1
for d in data reader bookSource lib model readaloud viewmodel; do
  printf '%s ' "$d"; find $d -name '*.ets' | wc -l
done
```

> 注意 `wc -c -l` 输出顺序是**行数在左、字节数在右**；本文件所有行数都用 `wc -l` 单独取。

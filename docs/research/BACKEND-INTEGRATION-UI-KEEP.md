# 接后端可行性评估（只改自己 · 保持现有 UI）

> 实测时间：2026-11-26 14:50–14:57（Asia/Shanghai）。阅读器工程 HEAD `dc20b9f`（2026-11-25），本项目 29 个 .ets / 6,681 行。
> 本文只回答「能不能」和「代价多大」，不是实施方案。所有数字都会随两个工程继续开发而漂移，复跑命令见第十节。

---

## 〇、一句话结论

**能。** 前提是接受「复制后端子集进本项目、不与阅读器工程共享代码」——这是「只改自己」约束下的唯一路径，因为把阅读器工程改造成 HAR 需要改它的 `build-profile.json5`。

代价分三层：只接书架 **48 文件 / 17,864 行**；再加阅读渲染 **15 文件 / 10,679 行**；全量后端 **290 文件 / 79,087 行**。UI 渲染层可以一行不改，但会多出 5 个界面变化（见第三节，都不是缺陷）。

---

## 一、「只改自己」的路径边界

阅读器工程是 entry 类型 HAP，不是 HAR 模块。要让它产出 HAR，必须改它的 `build-profile.json5` 与模块类型——违反「准备阶段不动阅读器工程一行」。所以只剩三条路：

| 路径 | 做法 | 代价 | 结论 |
| --- | --- | --- | --- |
| A 复制源码 | 把后端目录复制进本项目，目录结构保持一致 | 复制 290 文件 / 79,087 行；之后手动同步 | **推荐**，唯一稳定路径 |
| B 引用对方目录 | 本项目 `modules[].srcPath` 指向 `../legado-with-md3-harmonyos/...` | 不改对方文件，但耦合对方目录结构；hvigor 能否接受工程外 srcPath **未验证** | 备选，脆弱 |
| C 自写薄数据层 | 只实现需要的方法，直接读写同一套数据库/文件格式 | 要复刻 30 张表、40 处 `CREATE TABLE`、TXT/EPUB/PDF 解析与书源引擎 | 不推荐，等于重写后端 |

路径 A 的复制范围（全量）：`data/` 160 文件 49,752 行、`reader/` 47 文件 15,495 行、`bookSource/` 39 文件 9,024 行、`lib/` 16 文件 3,214 行、`model/` 28 文件 1,602 行 = **290 文件 / 79,087 行**；另加 `pages/LocalReaderPaginator.ets` 1,758 行（后端 4 个文件依赖它，纯逻辑零 `@Component`）。

---

## 二、现有 UI 能保持不变的四条依据

| # | 依据 | 实测证据 |
| --- | --- | --- |
| 1 | 后端没有 UI 成分 | 四个后端目录全扫，`@Component` / `@Builder` 命中 **0 文件** |
| 2 | 页面数据入口是纯视图模型 | `pages/BookshelfPage.ets:49-50` 是 `@State books: BookView[] = MOCK_BOOKS` / `@State groups: BookGroupView[] = MOCK_GROUPS`，换数据源不动渲染代码 |
| 3 | adapter 能隔离字段演化 | `model/BookView.ets` **28 字段** vs 后端 `model/Book.ets` **71 字段**，UI 只认前者 |
| 4 | 主题体系独立 | 本项目用 `theme/Tokens.ets`（143 行）+ `theme/MaterialRuntime.ets`（69 行）；**不接**后端 `ThemeSettingsRepository`（69 字段）就不会被换肤 |

依据 3 的边界：`BookView` 的 28 字段是按上游 `BookShelfItem` 展示语义挑的，覆盖书架卡片所需；如果页面要展示后端独有字段（例如书籍变量、阅读时长），要逐个补映射，不是零成本。

---

## 三、接入后会看到的 5 个变化

| # | 变化 | 原因 | 性质与处置 |
| --- | --- | --- | --- |
| 1 | 空库时显示空态（**正常行为**） | 现在 mock 固定 24 本永远有数据 | 不是缺陷，不需要避免；组件与分支已实现（`BookshelfPage.ets:209-210` → `:681-696`） |
| 2 | 分组从 5 个内置扩到 14 个（正常语义扩展） | 本项目 `BUILTIN_GROUP` 只有 ALL/LOCAL/READING/UNREAD/READ_FINISHED；后端还有 9 个负数 ID（IdNetNone/IdLocalNone/IdManga/IdText/IdError/IdReadFinishedUpdate/IdReadFinishedComplete 等） | 正常语义扩展，按后端 14 个 ID 接 |
| 3 | 加载态/刷新态会真的出现（**正常行为**） | 现在 mock 同步渲染，真数据异步 | 不是缺陷，不需要避免 |
| 4 | 我的页「Web 服务」仍显示未迁移 | 阅读器工程只有设置项（`pages/OtherSettingsPage.ets`），没有真服务 | **真缺口**：后端也没有这个服务，接后端不会补上 |
| 5 | 封面从 mock 字符串变真实路径 | 后端封面是沙箱文件或缓存路径 | 适配项：`BookCover` 要支持 `file://` 与沙箱绝对路径 |

---

## 四、依赖闭包实测（决定代价的关键数字）

从入口文件沿相对 import 做 BFS（脚本 `tmp/_dep_closure.py`），只算静态依赖，不含运行时初始化与资源配置：

| 目标 | 闭包文件 | 行数 | 目录构成 |
| --- | --- | --- | --- |
| 书架（`data/BookRepository.ets` + `data/BookGroupRepository.ets`） | **48** | **17,864** | data 31 / bookSource 6 / model 6 / lib 3 / reader 2 |
| 阅读渲染（`reader/ReaderCanvasSurface.ets`） | **15** | **10,679** | reader 11 / data 1 / lib 2 / pages 1 |
| 书源（`bookSource/BookSourceRuntime.ets`） | **13** | **2,707** | bookSource 5 / data 6 / lib 1 / model 1 |

三个数字的关系：它们有重叠（都含 `model/` 与部分 `lib/`），不是简单相加。全量 290 文件是上界，分阶段接时按实际闭包取。

闭包只到文件级，**不含**：`RdbStore` / `RdbSchema` / `RdbMigration` 的初始化调用、preferences 键、权限声明、`entryability` 的启动序列。这些是接入时另算的工作量。

---

## 五、硬耦合：native 书源引擎绕不开

书架闭包里那 6 个 `bookSource` 文件，有 **5 个 import `@legado/sourceengine`**：

| 文件 | 是否 import `@legado/sourceengine` |
| --- | --- |
| `bookSource/BookSourceCallback.ets` | 是 |
| `bookSource/BookSourceRuntime.ets` | 是 |
| `bookSource/LegadoSourceMapper.ets` | 是 |
| `bookSource/SourceHttp.ets` | 是 |
| `bookSource/WebBookService.ets` | 是 |
| `bookSource/SourceModels.ets` | 否（纯类型） |

所以**即使只接书架，也必须一起带 native 书源引擎**：

| 模块 | 源文件 | 体积 | 说明 |
| --- | --- | --- | --- |
| `third_party/.../sourceengine` | 79 | 1.5M | ArkTS 侧引擎封装 |
| `third_party/.../quickjs` | 26 | 23M | 含 15 个预编译 `.a`/`.so` 与 build/.cxx/oh_modules；源码部分远小于 23M |

且必须作为**工程内模块**接入（根 `build-profile.json5` 的 `modules[].srcPath`），写成 `file:` 依赖打包 `.abc` 时会崩 `00305010 Syntax Error`——这条在 `docs/SEAM.md` 已记录。

---

## 六、必须改的 7 件事（全在本项目内）

| # | 事项 | 具体内容 |
| --- | --- | --- |
| 1 | 复制后端 | 5 个目录（data / reader / bookSource / lib / model）+ `pages/LocalReaderPaginator.ets` |
| 2 | 处理跨目录 import | 共 **11 处**：4 处指向 `LocalReaderPaginator`（随复制解决）；6 处指向 `components/` 的纯类型（`BookShelfState` / `AppGlyphName` / `BookshelfConflict` / `ConflictBookSummary`）→ 抽 4 个类型到 `model/`，改 6 行 import |
| 3 | 加权限 | `entry/src/main/module.json5` 加 4 个：`ohos.permission.INTERNET` / `FILE_ACCESS_PERSIST` / `ACCESS_BIOMETRIC` / `KEEP_BACKGROUND_RUNNING` |
| 4 | 加 native 模块 | 根 `build-profile.json5` 的 `modules[]` 加 `sourceengine` / `quickjs` 两个 `srcPath` |
| 5 | 初始化数据层 | `RdbStore` + `RdbSchema`（30 个表名、40 处 `CREATE TABLE`）+ `RdbMigration` + preferences + 启动恢复序列 |
| 6 | 写 adapter | `Book → BookView`、`BookGroup → BookGroupView`；封面路径转换 |
| 7 | 页面接线 | 书架 / 发现 / 我的 / 订阅 / 首页，每页 200–500 行状态接线 |

第 2 项的类型抽取只动本项目副本，不动阅读器工程。第 5 项的初始化序列目前在阅读器工程 `entryability/EntryAbility.ets` 与 `pages/Index.ets:1113 aboutToAppear` 里，复制时要一并搬。

---

## 七、代价与风险

| # | 风险 | 严重度 | 说明 |
| --- | --- | --- | --- |
| 1 | 复制即分叉 | **最高** | 阅读器工程还在开发（HEAD `dc20b9f`），它每次改后端，本项目复制品都要手动挑。这是长期成本，不是一次性 |
| 2 | 编译未验证 | 高 | 后端从未单独编译过（阅读器工程是整体编译）。290 文件复制后可能出现循环依赖、路径问题——**未验证** |
| 3 | HAP 体积 | 中 | 现在约 479 KB（2026-11-25 记录，未复测）；加 79K 行 ArkTS + native 库，估计 10–20MB 量级——**未实测** |
| 4 | 阅读页从 0 到 1 | 高 | `reader/` 15,495 行是排版/渲染/分页，接它才有阅读页。不破坏现有 UI（现在没有阅读页），但是最大一块工作量 |
| 5 | 数据库迁移 | 中 | `RdbMigration.ets` 有历史迁移链，接的时候要处理版本兼容与已有数据 |

许可证层面：复制阅读器工程代码进本项目会扩大 GPL-3.0 衍生范围，但本项目本来就是 GPL-3.0 衍生工程，不新增定性风险。

---

## 八、四阶段路线

| 阶段 | 内容 | 规模 | 产出 |
| --- | --- | --- | --- |
| 1 | 书架数据 | 48 文件 / 17,864 行 + native 引擎 | 书架显示真书、真分组、真进度 |
| 2 | RSS 订阅 | 少量仓储（未算闭包） | 订阅页真数据 |
| 3 | 书源搜索 | +13 文件 / 2,707 行（书源闭包） | 发现页能搜索、能加书 |
| 4 | 阅读引擎 | +15 文件 / 10,679 行（渲染闭包） | 阅读页从 0 到 1 |

每个阶段的 UI 都是「换数据源」，渲染层一行不动。阶段 1 是唯一值得先做可行性验证的——它同时验证 native 编译、数据库初始化、adapter 三条链路。

---

## 九、没验

| # | 没验证的事 | 为什么重要 |
| --- | --- | --- |
| 1 | **没有实际复制编译** | 「复制后能编过」是推断，不是实测；这是本文最大空白 |
| 2 | HAP 体积 | 只给了量级估计 |
| 3 | 已有数据上的数据库迁移 | `RdbMigration` 的版本链未逐条读 |
| 4 | quickjs 复制的最小文件集 | 23M 里大半是构建产物，源码子集未核 |
| 5 | `modules[].srcPath` 指向工程外目录是否可行 | 路径 B 的前提 |

---

## 十、复跑命令

```bash
# 1) 后端规模
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
for d in data reader bookSource lib model; do printf '%s ' $d; find $d -name '*.ets' | wc -l; find $d -name '*.ets' -exec cat {} + | wc -l; done

# 2) 依赖闭包（脚本在 tmp/_dep_closure.py）
cd /n/HarmonyProjects/Finislegado-HarmonyOS && python tmp/_dep_closure.py

# 3) 后端 UI 成分
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
grep -rl '@Component\|@Builder' data reader bookSource lib | wc -l

# 4) 跨目录 import
grep -rn "from '\.\./\(pages\|components\)/" data reader bookSource lib

# 5) 权限
grep -n 'requestPermissions' -A 20 /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/module.json5
```

---

## 附：与其它文档的关系

- 差距全量（缺哪些页面/能力）：[GAPS-VS-READER.md](../GAPS-VS-READER.md)
- 前后端边界与 HAR 步骤：[SEAM.md](../SEAM.md) 第 5、8 节
- 数据层三层澄清：同上 8.4 节

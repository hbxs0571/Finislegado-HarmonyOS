# 后端接入可行性（重建版）

> **本文是重建版，不是原文。**
> 原文创建于 2026-11-24 23:49，2026-11-26 14:59 被本会话误覆盖（写同名新文档前没有检查文件是否存在）。原内容已无法从本地恢复：当时本项目还不是 git 仓库（2026-11-30 才建，历史里没有 2026-11-26 之前的版本）、无同内容副本、`vssadmin` 无管理员权限、DSH 会话库中只搜到对该文档名的 6 处引用而无写入记录。
> 重建依据（现存引用）：`docs/INDEX.md:52`（结构）、`docs/STATUS.md:1043-1048`（旧值表）、`docs/GAPS-VS-READER.md:124/140/147`（阻碍清单要点）、`README.md:60`（结论）、`docs/tasks/T10-LEVEL1-BOOKSHELF-MY.md:26/1019`（三前提）、`docs/research/OFFICIAL-NOTES-STUDY.md:450/467`（数字与口径）。
> **凡标注「原文已失」的部分，只保留引用能证明的骨架，细节无法恢复。** 重建时间：2026-11-26 15:20（Asia/Shanghai）。

---

## 〇、本文回答什么

阅读器工程的后端能不能被本项目接入、接到什么程度、阻碍有哪些、有哪几条路可选。

原文结论（`README.md:60` 引述）：**边界允许，但现在还不该接。**

---

## 一、规模对比（原文 2026-11-24 数据）

以下数字来自 `STATUS.md:1043-1048` 的「旧值（`BACKEND-INTEGRATION-FEASIBILITY.md` 2026-11-24）」列。**这些是原文值，已被 2026-11-25 的精确复跑部分推翻，引用时必须带口径。**

| 项 | 原文值（2026-11-24） | 2026-11-25 精确复跑 | 差异原因 |
| --- | --- | --- | --- |
| 后端 7 目录 | 269 文件 / 72,126 行 | 工作树 270 / 72,339；HEAD `a0a745b1` 提交态 268 / 71,702 | 2 个未跟踪 `.ets` + 5 个未提交修改（+273/−21） |
| 全 `entry/src/main/ets` | 387 文件 / 158,149 行 | 388 / 158,362 | 同上 |
| Repository | 52 个 / 954 方法 | **53 个 / 959 方法** | 原文两个数都是错值，不是口径差 |
| 后端全部方法 | 1,810 | HEAD 提交态 1,993 / 工作树 2,018（7 目录递归） | 原文 1,810 同样是错值 |

**口径教训（原文记于 `OFFICIAL-NOTES-STUDY.md:9.1`）**：`cat data/*.ets` 只取一层（63,458 行），`find data -name '*.ets' -exec cat {} +` 才是递归（72,339 行）；引用后端数字必须同时说 HEAD 与工作树。

---

## 二、SEAM 四条结论的现状（原文称「破了一条」）

`docs/SEAM.md` 第一节现存三条结论：

| # | SEAM 原文结论 | 2026-11-24 复核结果 |
| --- | --- | --- |
| 1 | 后端 → 界面的反向依赖只有 3 处，全部指向 `pages/LocalReaderPaginator.ets` | **已被推翻**：`GAPS-VS-READER.md:124` 记「反向依赖 6 文件 8 条」 |
| 2 | 渲染引擎已和 ArkUI 解耦（只依赖 `@kit.ArkGraphics2D`） | 未见推翻记录 |
| 3 | 真正贵的地方在 `pages/Index.ets`（12,131 行、514 个方法、475 处仓储调用） | 未见推翻记录；原文另引「15,302 行编排逻辑搬出来重写」（`OFFICIAL-NOTES-STUDY.md:450`） |

**「四条结论」的第 4 条：原文已失。** `INDEX.md:52` 只写「SEAM 四条结论现状（破了一条）」，没有展开。**不复原、不猜。**

---

## 三、阻碍清单（原文要点，按现存引用汇总）

| # | 阻碍 | 出处 | 原文细节 |
| --- | --- | --- | --- |
| 1 | 反向依赖 **6 文件 8 条** | `GAPS-VS-READER.md:124` | 逐条清单原文已失 |
| 2 | **目录回边成环** | `GAPS-VS-READER.md:124` | 具体环原文已失 |
| 3 | `AppStorage` **48 键** | `GAPS-VS-READER.md:124` | 键名清单原文已失 |
| 4 | `sourceengine` 必须作为工程内模块（`modules[].srcPath`），`file:` 依赖打包 `.abc` 崩 `00305010 Syntax Error` | `GAPS-VS-READER.md:124` / `docs/SEAM.md` | 完整 |
| 5 | `pages/Index.ets` 编排逻辑（原文引 15,302 行）搬出来重写 | `OFFICIAL-NOTES-STUDY.md:450` | 原文细节已失 |
| 6 | 后端高频更新（一天 +61,370 行） | `T10-LEVEL1-BOOKSHELF-MY.md:26` | 完整 |

**清单不全**：原文的完整阻碍清单无法恢复，上表只列出被其它文档引用/复述过的 6 条。

---

## 四、A/B/C 三方案对比（原文标题，内容已失）

`INDEX.md:52` 只写「A/B/C 三方案对比」，三案各自的具体内容与取舍**原文已失**。

2026-11-26 按同一主题重测的三案（**是补写，不是原文**）：

| 方案 | 做法 | 代价 | 结论 |
| --- | --- | --- | --- |
| A 复制源码 | 把后端目录复制进本项目，目录结构保持一致 | 全量 290 文件 / 79,087 行；之后手动同步 | 唯一稳定路径 |
| B 引用对方目录 | 本项目 `modules[].srcPath` 指向 `../legado-with-md3-harmonyos/...` | 不改对方文件，但耦合对方目录结构；hvigor 能否接受工程外 `srcPath` **未验证** | 备选，脆弱 |
| C 自写薄数据层 | 只实现需要的方法，直接读写同一套数据库/文件格式 | 要复刻 30 张表、40 处 `CREATE TABLE`、解析器与书源引擎 | 不推荐，等于重写后端 |

---

## 五、「三前提」（原文已失）

`T10-LEVEL1-BOOKSHELF-MY.md:26` 与 `:1019` 两处引用「`BACKEND-INTEGRATION-FEASIBILITY.md` 的三前提」，但**两条引用都没有展开三条是什么**。

**原文已失，不复原、不猜。** 若后续要恢复，只能从原文备份或写它的那个会话里找。

---

## 六、2026-11-26 补测（不是原文，是同日重做）

> 这一节是 2026-11-26 14:50–14:57 重做的实测，起因是用户问「能在只改自己、保持现有 UI 的情况下接上后端吗」。详细版见 [BACKEND-INTEGRATION-UI-KEEP.md](BACKEND-INTEGRATION-UI-KEEP.md)。

| 项 | 2026-11-26 实测 |
| --- | --- |
| 全量后端 | 290 文件 / 79,087 行（data 160/49,752、reader 47/15,495、bookSource 39/9,024、lib 16/3,214、model 28/1,602） |
| 书架闭包 | 48 文件 / 17,864 行 |
| 阅读渲染闭包 | 15 文件 / 10,679 行 |
| 书源闭包 | 13 文件 / 2,707 行 |
| 后端 UI 成分 | `@Component` / `@Builder` 命中 0 文件 |
| 跨目录 import | 11 处（4 处 `pages/LocalReaderPaginator` + 6 处 `components` 纯类型 + 1 处说明见 UI-KEEP） |
| native 模块 | `sourceengine` 79 源文件 / 1.5M；`quickjs` 26 源文件 / 23M（含构建产物） |

---

## 七、没验 / 没恢复

| # | 项 | 说明 |
| --- | --- | --- |
| 1 | 原文全文 | 已永久丢失，本文是骨架重建 |
| 2 | 「四条结论」第 4 条 | 无法恢复 |
| 3 | 「三前提」三条内容 | 无法恢复 |
| 4 | A/B/C 三案的原始论证 | 无法恢复，第四节只有 2026-11-26 补写 |
| 5 | 阻碍清单完整性 | 只恢复 6 条被引用过的 |
| 6 | 2026-11-26 补测的编译验证 | 未复制编译，属静态闭包 |

---

## 八、复跑命令（2026-11-26 补测）

```bash
# 后端规模
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
for d in data reader bookSource lib model; do printf '%s ' $d; find $d -name '*.ets' | wc -l; find $d -name '*.ets' -exec cat {} + | wc -l; done

# 依赖闭包
cd /n/HarmonyProjects/Finislegado-HarmonyOS && python tmp/_dep_closure.py

# 后端 UI 成分
cd /n/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
grep -rl '@Component\|@Builder' data reader bookSource lib | wc -l
```

---

## 九、事故记录

| 项 | 内容 |
| --- | --- |
| 时间 | 2026-11-26 14:59:27（Asia/Shanghai） |
| 操作 | 本会话用 `fs.writeFileSync` 直接写入 `docs/research/BACKEND-INTEGRATION-FEASIBILITY.md`，未先 `existsSync` |
| 后果 | 覆盖 2026-11-24 23:49 创建的原文，内容不可恢复 |
| 已尝试 | git（非仓库）、副本搜索（无）、`vssadmin`（无权限）、DSH 会话库（无写入记录） |
| 教训 | 写任何已有路径前先 `existsSync`；项目内文档一律用 `tools.write`（自带「未读」保护） |
| 记录位置 | `N:/HarmonyProjects/错误.txt`（E-016） |

# 前后端边界实测报告

> 本文件回答一个问题：**阅读器工程的后端能不能干净地拆出来，代价多大。**
> 所有数字按 2026-11-21 实测（阅读器工程工作区，非 HEAD），复跑命令见末节。
> 本文件只报事实与判断，不含实施方案——方案要等动手时再写。

## 一、结论

**能拆，而且比预期干净。但要拆的不是「后端」，是编排层。**

分三句话：

1. **后端 → 界面的反向依赖只有 3 处**，全部指向同一个放错位置的纯逻辑文件 `pages/LocalReaderPaginator.ets`（840 行、零 `@Component`）。把它挪进 `reader/`，反向依赖就是零。
2. **渲染引擎已经和 ArkUI 解耦**：`reader/` 只依赖 `@kit.ArkGraphics2D`，绘制入口接的是 `drawing.Canvas` 而不是 ArkUI 的 `CanvasRenderingContext2D`。换外壳时正文排版与绘制一行不用改。
3. **真正贵的地方在 `pages/Index.ets`**：12,131 行、514 个方法、475 处仓储调用。其中相当一部分是「先读哪个仓储、失败怎么回滚、几个仓储之间怎么排序」这类编排，物理上住在界面层，逻辑上属于中间层。**只搬后端，新外壳还得把这 514 个方法重写一遍。**

## 二、规模实测

`entry/src/main/ets` 下（`wc -l` 累加）：

| 层 | 文件数 | 行数 | 性质 |
| --- | --- | --- | --- |
| `data/` | 118 | 36,403 | 仓储 + SQL + 迁移 |
| `reader/` | 10 | 5,776 | 排版 / 分页 / 绘制 / 翻页几何 |
| `bookSource/` | 16 | 2,004 | 书源调度（引擎在 `third_party/`） |
| `readaloud/` | 4 | 1,407 | 朗读播放 |
| `lib/` | 8 | 1,155 | WebDAV / 日志 |
| `model/` | 25 | 1,356 | 纯数据类 |
| **后端合计** | **181** | **48,101** | |
| `pages/` | 49 | 53,662 | 界面（含 1 个纯逻辑文件） |
| `components/` | 29 | 3,879 | 通用组件 |
| `entryability/` | 1 | 191 | 启动入口 |
| **界面合计** | **79** | **57,732** | |

后端 : 界面 ≈ **48,101 : 57,732**，接近 1:1.2。

## 三、反向依赖：只有 3 条，且同一个文件

后端各层 import 界面层的全部命中：

```
reader/ReaderCanvasSurface.ets:3     → ../pages/LocalReaderPaginator
reader/ReaderChapterPageCache.ets:1  → ../pages/LocalReaderPaginator
reader/ReaderPageIdentity.ets:1      → ../pages/LocalReaderPaginator
```

`data/`、`model/`、`bookSource/`、`readaloud/`、`lib/` 对 `pages/` 与 `components/` 的依赖是**零**。

`LocalReaderPaginator.ets` 是什么：840 行、`@Component` 命中 0、导出 `LocalReaderLineItem` / `LocalReaderLine` / `LocalReaderTitleBlock` / `LocalReaderPage` / `LocalReaderPaginator` 等纯类型与纯类。**它是排版分页器，只是被放在了 `pages/` 目录下。**

`components/` 对 `pages/` 的依赖同样是零。

## 四、渲染引擎的解耦程度（最值得说的一点）

`reader/` 五个文件的外部依赖只有 `@kit.ArkGraphics2D`：

```
reader/ReaderCanvasSurface.ets:1   import { text, drawing, common2D } from '@kit.ArkGraphics2D'
reader/ReaderPageCurl.ets:9        import { drawing } from '@kit.ArkGraphics2D'
reader/ReaderSvgPath.ets:1         import { drawing } from '@kit.ArkGraphics2D'
reader/ReaderTextBackground.ets:1  import { common2D } from '@kit.ArkGraphics2D'
reader/ReaderTextLayoutEngine.ets:1 import { text } from '@kit.ArkGraphics2D'
```

零 `@Component`、零 `@kit.ArkUI`。绘制入口签名：

```
draw(canvas: drawing.Canvas, request: ReaderCanvasDrawRequest): void
  // entry/src/main/ets/reader/ReaderCanvasSurface.ets:1147
```

它接的是**图形层的 `drawing.Canvas`**，不是 ArkUI 的 `CanvasRenderingContext2D`。

真正的接缝只有一处：`entry/src/main/ets/pages/ReaderPage.ets:720` 的

```
private readerCanvasContext: DrawingRenderingContext =
  new DrawingRenderingContext(LengthMetricsUnit.PX);
```

由 ArkUI 组件提供这张画布，然后传给 `ReaderCanvasRenderer.draw()`。

**含义**：换外壳时，只要新外壳能提供一个 `drawing.Canvas`，正文排版与绘制引擎**一行都不用改**。

## 五、粘连点清单（按处理成本排序）

### 5.1 必须处理：`LocalReaderPaginator` 放错位置

见第三节。**一条移动，反向依赖归零。** 成本几乎为零。

### 5.2 轻度污染：后端碰了 UI 层的东西

| 文件 | 依赖 | 为什么算污染 | 处理 |
| --- | --- | --- | --- |
| `data/ReaderFontRepository.ets:2` | `import { UIContext } from '@kit.ArkUI'` | 用来量文字宽度与行高（`:152` / `:180` / `:215`） | `reader/ReaderTextLayoutEngine.ets` 已用 `@kit.ArkGraphics2D` 的 `text` 做同样的事，可以对齐过去 |
| `data/StartWindowBackground.ets:1` | `import { window, ColorMetrics } from '@kit.ArkUI'` | 设置启动窗口（闪屏）底色，纯界面关注点 | 上移到外壳的 `entryability/` |

后端 `import '@kit.ArkUI'` 的文件**总共只有这两个**。

### 5.3 跨层通信：`AppStorage`

后端有 3 个文件往 `AppStorage` 写键（`AppStorage` 是 ArkUI 的状态容器）：

| 文件 | 写入 | 键 |
| --- | --- | --- |
| `data/ThemePalette.ets:901-921` | 20 处 | `themeColor*` 共 20 个 |
| `data/PrivateAccessRepository.ets` | 18 处 | `private*` 共 12 个（用常量写，`:45-59`）。集中写入在 `:168` 起，另有一处补充写在 `:504`（授权分组追加 `PRIVATE_STORE_GRANTED_GROUP_IDS`） |
| `data/TocRefreshQueue.ets:77` | 1 处 | `tocPendingCount` |

它承担的是「数据变了通知界面」。解耦方式：换成 `@ohos.events.emitter`（SDK 自带，684 行声明、17 个 function，带泛型版 `on<T>`）。阅读器工程的 `docs/ARCHITECTURE.md:123` 已经记过这条。

### 5.4 最贵：`pages/Index.ets` 的编排逻辑

`entry/src/main/ets/pages/Index.ets` 实测：

| 指标 | 值 |
| --- | --- |
| 行数 | 12,131 |
| 状态装饰器（`@State` / `@StorageProp` / `@Prop` / `@Watch`） | 360 |
| 方法总数 | 514 |
| 其中 `async` | 189 |
| `Repository.` 调用 | 475（占全仓 `pages/` 699 处的 68%） |

这些方法里有相当一部分不是界面逻辑，是编排：先读哪个仓储、失败怎么回滚、几个仓储之间怎么排序。它们物理上住在 `pages/` 里。

**这是拆分的真实成本，不是那 48,101 行后端。**

阅读器工程的 `docs/ARCHITECTURE.md:163` 估过：只做 Store 化约 2,000–3,000 行改动，`Index.ets` 可减 1,500–2,000 行；全量对齐上游四层是 2–3 万行。

### 5.5 全局状态传播的规模

`@StorageProp` 实测：**62 个唯一键、968 次出现、散在 71 个 .ets 文件**。按前缀分组：

| 前缀 | 键数 | 写入方 |
| --- | --- | --- |
| `themeColor*` | 18 | 后端 `ThemePalette` |
| `rset*` | 13 | 界面 `ReaderSettingsPage`（是 `themeColor*` 的转发层，不是第二套主题） |
| `private*` | 10 | 后端 `PrivateAccessRepository`（12 个键，其中 10 个被 `@StorageProp` 消费） |
| 其余 | 21 | 界面 `Index.ets` 为主 |

这是 ArkUI 没有 `CompositionLocal` 等价物的必然结果——每个用到全局量的 `@Component` 都得自己声明一行。新外壳同样躲不掉，但可以借机收敛成 Store 形态。

另外：`@StorageLink` 全仓只有 **2 处**（其中 1 处是注释），`@Provide` / `@Consume` / `@ObservedV2` / `@Trace` / `@ComponentV2` **全部为零**。

## 六、没有障碍的部分

以下都不构成拆分障碍：

- **`model/` 层零 import**：25 个文件全是纯类型定义，不依赖任何东西。
- **后端零 `@Component`**：`data/` / `reader/` / `bookSource/` / `readaloud/` / `lib/` 合计 156 个文件里没有一个 ArkUI 组件。
- **`Context` 是显式参数**：后端 181 个文件里 72 个声明了 `context: Context` 参数，是构造注入点，不是隐式全局。
- **`taskpool` 用得极少**：只有 3 个文件（`data/ReaderSearchRegex.ets` / `data/ReplaceRuleEngine.ets` / `data/TocRulePreviewEngine.ets`），并发面很小。
- **备份格式是稳定的对外契约**：30 个文件名在 `data/BackupRepository.ets:590-591`，与上游逐条对齐。新外壳只要不改这些文件，备份包继续互通。

## 七、多模块的先例

阅读器工程**已经做过一次多模块**：`third_party/harmony-book-source-engine/sourceengine` 是个正经的 `"type": "har"` 模块（`sourceengine/src/main/module.json5` 实测），根 `build-profile.json5` 用 `srcPath` 挂进去。

但它的接入方式有个硬结论（`docs/KNOWN-ISSUES.md:1986-1998` 实测）：

| 接法 | 结果 |
| --- | --- |
| 工程内模块（`modules[].srcPath`） | ✅ 成功 |
| `file:` 依赖 | ❌ 编译阶段过、打包 .abc 崩（`00305010 Syntax Error`） |

原因是 `sourceengine` 的 `main` 是 `Index.ts` 而不是编译产物，必须作为工程内模块参与编译。**本项目拆 HAR 时会再遇到同一个坑。**

## 八、判断

### 8.1 现在该做什么

三件成本近乎为零的事：

1. **把 `pages/LocalReaderPaginator.ets` 挪进 `reader/`** —— 反向依赖归零。
2. **把 `StartWindowBackground` 的窗口操作上移到 `entryability/`** —— 后端不该碰 `window`。
3. **以后每个新功能，编排写在独立文件里，不往 `Index.ets` 加方法** —— 不花钱，只是换个落点。

### 8.2 现在不该做什么

**不要现在就把 `Index.ets` 那 514 个方法挖出来。** 理由：

- 那是 2,000–3,000 行量级的改动，挖的过程中阅读器工程的主线功能会停摆。
- 等真要开新项目时再挖，那时已经知道新外壳需要哪些方法，挖得准。

### 8.3 一个反直觉的结论

**现在定边界，比「等阅读器工程完成后再拆」更省。**

项目越完成，`Index.ets` 越大，拆分越贵。而且阅读器工程的 `docs/ARCHITECTURE.md:159` 已经立了一条规矩：

> 跨页面共享的新状态一律进 `@ObservedV2` 单例 Store，不再往 `Index.ets` 加 `@State`、往页面加 `@Prop`。存量不动。

这条规矩本身就是为「将来换外壳」准备的——新状态走 Store，就等于新状态天然在后端侧，不绑在 UI 上。本项目可以直接继承这条规矩。

### 8.4 数据层的三层边界（2026-11-26 补）

「接后端」三个字容易混成两件事，拆开说：

| 层 | 内容 | 谁做 | 本项目 |
| --- | --- | --- | --- |
| ① 后端数据层 | SQLite 建表、文件读写、TXT/EPUB/PDF 解析、网络、书源引擎、缓存 | 阅读器工程四目录 **262 文件 / 77,472 行** | **0，且不该做** |
| ② 实体模型 | `Book` / `BookGroup` / `BookChapter`… 纯类型、零 import | 阅读器工程 `model/` **28 文件 / 1,602 行** | 0，**可直接拿** |
| ③ 前端接入层 | `Book → BookView` 映射、调仓储、管页面状态 | **本项目** | 只有 5 个 `BookView` + 5 个 mock |

所以「数据层缺」指的是 ③，不是 ①。③ 不能省的理由、实际量级（两页 500 行以内）与 HAR 四步链条，见 [GAPS-VS-READER.md](GAPS-VS-READER.md) 第五节。

## 九、怎么复跑本文的数字

全部在 `N:\HarmonyProjects\legado-with-md3-harmonyos` 下执行：

```bash
cd entry/src/main/ets

# 各层文件数与行数
for d in data model bookSource readaloud lib reader pages components entryability; do
  printf '%-14s files=%-4s lines=%s\n' "$d" \
    "$(find $d -name '*.ets' | wc -l)" \
    "$(find $d -name '*.ets' -exec cat {} + | wc -l)"; done

# 反向依赖（应为 3 条，全部指向 LocalReaderPaginator）
grep -rn "from '\.\./pages/\|from '\.\./components/\|from '\.\./entryability/" \
  data/ model/ bookSource/ readaloud/ lib/ reader/

# 后端碰 ArkUI 的文件（应为 2 个）
grep -rln "@kit.ArkUI" data/ model/ bookSource/ readaloud/ lib/ reader/

# @StorageProp 规模
grep -rhoE "@StorageProp\('[^']+'" . --include=*.ets | sort -u | wc -l   # 唯一键 = 62
grep -rho "@StorageProp(" . --include=*.ets | wc -l                      # 出现次数 = 968

# Index.ets 的编排密度
wc -l pages/Index.ets
grep -c "async [a-zA-Z]*(" pages/Index.ets                               # = 189
grep -rho "Repository\." pages/*.ets | wc -l                            # = 699（全仓 pages）
```

## 十、没验的部分

**以上全部是静态依赖分析**（grep + 读码 + `wc -l`），**没有实际把后端拆成一个独立 HAR 编译一遍**。

所以「拆出来能编译通过」这句话目前**没有证据**，只能说依赖方向上没有拦路的东西。真要动手，第一步应该是先做那个 HAR 模块、跑通编译，再谈新外壳。

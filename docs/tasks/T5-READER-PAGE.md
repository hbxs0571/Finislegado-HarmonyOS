# T5 · 正文阅读页（基准：legado-with-MD3）

> 取证时间：2026-11-22 09:40
> 基准仓：`N:\HarmonyProjects\legado-with-MD3`，HEAD `bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`（2026-10-26 03:27:51 +0800）
> 配套证据：[../research/IA-MD3.md](../research/IA-MD3.md)（信息架构总账）、[T2-NAVIGATION-STACK.md](T2-NAVIGATION-STACK.md)（本页是 73 个路由里的 `ReadBook`）、[T6-READER-SETTINGS.md](T6-READER-SETTINGS.md)（菜单里的设置项）、[../research/HDS-CAPABILITY.md](../research/HDS-CAPABILITY.md)（HDS 能力边界）
> **本版基准已变更**：v1（2026-11-22 06:0x，基准阅读器工程 `pages/ReaderPage.ets` 9,728 行）已作废。v1 的所有数字与结论一律不再引用。

---

## 零、起点

### 0.1 本项目阅读页现状：**不存在**

本项目目前**没有任何阅读页**。`entry/src/main/ets/pages/` 下只有 6 个文件（Index 98 / BookshelfPage 179 / DiscoverPage 168 / HomePage 69 / MyPage 106 / RssPage 190），全部是列表壳。点开一本书这个动作**一次都没有实现过**。

也就是说：**T5 是本项目第一份「从零建一个真页面」的任务书**，不是改造。T2（页面栈）给了 `ReadBook` 这个路由名，但没有给目的地实现；本任务书就是那个目的地。

### 0.2 相关文件现状

| 文件 | 行 | 与上游的关系 |
| --- | --- | --- |
| `pages/Index.ets` | 98 | 五个 `TabContent` 的壳。`Tabs({ barPosition: BarPosition.End })` + `.barHeight(MIN_TOUCH_TARGET + 16)`（=56）。**本任务不碰它**（T1/T2 负责换壳） |
| `theme/Tokens.ets` | 84 | `Spacing/Radius/FontSize/Palette/Motion` 五组 + `MIN_TOUCH_TARGET=40`。**无材质/模糊/光感 token，本任务要新增阅读页专用一组** |
| `model/BookView.ets` | 87 | `BookView` 11 字段。阅读页需要的是 `ReaderPage` 21 字段 + 9 种 `ReaderElement`，**不是同一个东西** |
| `mock/MockBooks.ets` | 179 | 造 12 本书。阅读页需要「章节正文文本」，mock 里没有 |
| 其余 components/mock/model/util | — | 全部是列表/设置用，阅读页一个都用不上 |

### 0.3 工程规模（2026-11-22 09:40 实测）

`entry/src/main/ets` 共 27 个 `.ets` / 2,037 行（pages 6、components 8、model 5、mock 5、util 1、theme 1、entryability 1）。

复跑：`find entry/src/main/ets -name '*.ets' | wc -l && find entry/src/main/ets -name '*.ets' | xargs wc -l | tail -1`

### 0.4 构建与上机

- 构建：`bash scripts/build.sh debug`，**必须带 `sandbox_permissions:"danger-full-access"`**（hvigor 固定写 `C:\Users\<用户名>\.hvigor\project_caches\<hash>\workspace`，pnpm 装依赖靠符号链接；`workspace-write` 下必然 EPERM，四条绕法全部失败过，不要重试）。
- 模拟器：`bash scripts/emu.sh claim --for "T5 阅读页上机"`，用完 `release`。**两把锁互不可见**：本项目 `Finislegado-HarmonyOS/tmp/emulator.lock` 与隔壁 `legado-with-md3-harmonyos/tmp/emulator.lock` 各查一遍。
- 装包：先 `cd` 到 HAP 所在目录再用相对文件名（正斜杠绝对路径会失败）。
- 截图：`hdc shell snapshot_display -f /data/local/tmp/x.jpeg` 再 `hdc file recv`，`export MSYS_NO_PATHCONV=1`，文件名每次换新。
- 细节见 [../EMULATOR.md](../EMULATOR.md)。

---

## 一、目标

把 MD3 的正文阅读页在 ArkUI 上重建一遍：**分页正确、翻页六档能切、菜单三层能开、选中能跨页、页眉页脚能配**。

一句话验收：**一本 3,000 字的中文 txt 打开后，第一屏文字位置与上游逐行一致；六种翻页动画都能走完；菜单主面板 / 六个二级路由 / 46 个 sheet 里至少 20 个能打开并改到真值；改字号后分页立刻重算且当前阅读位置不丢。**

**行为对齐，不是像素对齐。** 字号、行高、内边距、分页断行必须逐值照抄（这些决定「一行放几个字」，抄错就是另一本书）；动画曲线、折页几何允许按 ArkUI 能力等价替换（见第三节）。

**这是本项目最难的一份任务书**：上游这部分是 43,914 行 Kotlin（`ui/book/read` 114 文件）+ 12,918 行（`feature/reader` 68 文件），合计 **56,832 行**。不要指望一轮做完，按 5.1 的分阶段推进，每个阶段都要能上机看到东西。

---

## 二、上游口径

### 2.1 规模总账（`wc -l` 实测，全在 `app/src/main/java/io/legado/app`）

| 层 | 文件 | 行 | 说明 |
| --- | --- | --- | --- |
| `ui/book/read/` 顶层 | 50 | **24,400** | 页面、ViewModel、Controller、菜单三件套、选区菜单 |
| `ui/book/read/sheet/` | 46 | **17,545** | 46 个 sheet 各自实现 |
| `feature/reader/` 顶层 | 4 | 3,853 | `ReaderCanvasSurface` 3,747 是绘制主体 |
| `feature/reader/core/` | 53 | **6,858** | 分页 / 测量 / 模型 / 过渡 / 选区 / 手势 / 朗读 / 多角色 |
| `feature/reader/platform/`、`legacy/` | 11 | 2,207 | Android 专用（Paint / Bitmap / TextPaint），**本项目不用** |
| **合计** | **~164** | **~54,900** | 与既有结论 56,832 的差异来自是否含 `ui/book/readaloud` 与测试 |

复跑：
```bash
cd N:/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
wc -l ui/book/read/*.kt | tail -1            # 24400
wc -l ui/book/read/sheet/*.kt | tail -1      # 17545
wc -l feature/reader/*.kt | tail -1          # 3853
wc -l feature/reader/core/*/*.kt | tail -1   # 6858
```

**最大的 12 个文件**（决定了工作量的分布）：

| 文件 | 行 | 本任务书里的位置 |
| --- | --- | --- |
| `feature/reader/ReaderCanvasSurface.kt` | 3,747 | 5.4 渲染 |
| `ui/book/read/ReadBookController.kt` | 3,355 | 5.6 编排（不是 UI） |
| `ui/book/read/ReadBookViewModel.kt` | 2,749 | 5.6（17 个 delegate） |
| `ui/book/read/ReadBookContract.kt` | 2,083 | 5.6（319 Intent / 71 Effect / 46 Sheet / 7 Dialog） |
| `ui/book/read/ReadAiDelegate.kt` | 1,431 | 挂号 T8c |
| `ui/book/read/ReadBookRouteScreen.kt` | 1,181 | 5.3 页面骨架 |
| `feature/reader/core/layout/ReaderPaginator.kt` | 1,172 | 5.5 分页 |
| `ui/book/read/ReadBookMenuBar.kt` | 1,044 | 5.7 菜单 |
| `ui/book/read/ReadBookMenuBarTitle.kt` | 1,014 | 5.7 菜单顶栏 |
| `ui/book/read/ReadBookScreen.kt` | 944 | 5.3 |
| `ui/book/read/ReadConfigUpdateDelegate.kt` | 898 | 5.6 |
| `feature/reader/core/layout/ReaderChapterBlockMeasurer.kt` | 771 | 5.5 测量 |

### 2.2 分层职责（上游怎么分的，本项目照这个分）

| 上游层 | 干什么 | 本项目对应 | 备注 |
| --- | --- | --- | --- |
| `feature/reader/core/model` | 纯数据：`ReaderPage` / `ReaderElement` / `ReaderRect` / 九宫格 | `model/reader/ReaderPage.ets` 等 | **零平台依赖，可逐字搬** |
| `feature/reader/core/layout` | 测量 + 分页（纯算法） | `reader/layout/*.ets` | 纯算法，**逐字搬**，见 5.5 |
| `feature/reader/core/transition` | 翻页几何与判定（纯数学） | `reader/transition/*.ets` | 纯数学，逐字搬 |
| `feature/reader/core/selection`、`gesture`、`navigation`、`accessibility` | 选区、九宫格、窗口、无障碍策略 | `reader/*/*.ets` | 纯逻辑，逐字搬 |
| `feature/reader/ReaderCanvasSurface.kt` | Compose 画布：手势 + 绘制 + 动画状态机 | `components/reader/ReaderCanvas.ets` | **最大改造点**：Compose → ArkUI |
| `feature/reader/platform`、`legacy` | Android Paint / Bitmap / TextPaint | 换 `@ohos.graphics.text` + `drawing` | 见 3.1 |
| `ui/book/read/ReadBookViewModel.kt` + 17 delegate | 状态与业务编排 | `reader/ReadBookStore.ets` + delegate | 见 5.6 |
| `ui/book/read/ReadBookController.kt` | **渲染编排**（不是 UI）：页窗、分页调度、图片缓存 | 同 | **不要并进 Store**，理由见 5.6 |
| `ui/book/read/ReadBookRouteScreen.kt` | 页面骨架：系统栏、亮度、传感器、返回键 | `pages/reader/ReaderPage.ets` | |
| `ui/book/read/ReadBookMenuBar*.kt` | 菜单三层 | `components/reader/menu/*.ets` | 见 5.7 |
| `ui/book/read/sheet/*.kt` | 46 个 sheet | `components/reader/sheet/*.ets` | 分批做，见 5.8 |

**这条分层是本任务书最重要的结构决策**：上游把「纯算法」（core，无 Compose、无 Android UI）与「Compose 画布」严格分开，core 里 6,858 行**一行 Compose 都没有**。本项目照搬这个切法，就能把 6,858 行几乎逐字搬成 ArkTS，只需要重写 `ReaderCanvasSurface` 那 3,747 行。

### 2.3 数据模型（`feature/reader/core/model/ReaderPage.kt` 445 行）

#### `ReaderPage`（21 字段，逐字）

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `id` | `ReaderPageId(chapterIndex, pageIndex)` | 页身份。**同 id 真实页替换占位页**靠它 |
| `chapterTitle` | String | |
| `text` | String | 整页纯文本，无障碍与搜索用 |
| `widthPx` / `heightPx` | Int | |
| `contentTopPx` / `contentBottomPx` | Float | 内容区上下界（不含页眉页脚） |
| `contentLeftPx = 0f` / `contentRightPx = widthPx` | Float | |
| `elements` | `List<ReaderElement>` | 绘制单元 |
| `revision` | Long | 任何变化都涨 |
| `layoutRevision = revision` | Long | **只在几何/分页变化时涨**；纯视觉刷新保持不动（绘制缓存靠它复用） |
| `scrollExtentPx = heightPx` | Float | 滚动模式下这一页的堆叠高度 |
| `decoration` | `ReaderPageDecoration` | 页眉 / 页脚 / 书签角标 |
| `inlineImagesPreserveScrollLine = true` | Boolean | |
| `emphasisUnderlineStyle` | `ReaderEmphasisUnderline?` | |
| `searchStart` / `searchEndInclusive` / `searchIsTitle` | Int? / Int? / Boolean | **动态搜索高亮**，不进 `elements` |
| `readAloudParagraphIndex` | Int? | **动态朗读高亮**，同样不进 `elements` |
| `isPlaceholder = false` | Boolean | 邻章未装载时的「加载中」占位页 |

三条 load-bearing 注释（逐字）：
- 「Dynamic search range, kept separate from immutable layout elements for draw-cache reuse.」
- 「Whether the dynamic search range is in the independent title coordinate space.」
- 「Dynamic read-aloud paragraph, likewise independent of the pagination layout.」

**结论：搜索命中与朗读高亮绝对不许塞进 `elements`。** 塞进去 = 每次搜索都让整页几何变、`layoutRevision` 涨、绘制缓存全废。ArkUI 侧同理：这两项要放在画布组件的独立 `@State` 上，绘制时叠加。

方法：`elementAt(x, y) = elements.firstOrNull { (if (it is Image) it.touchBounds else it.bounds).contains(x, y) }`（**图片用 touchBounds 不是 bounds**）；`hasSameGeometryAs(other)` 比对 `id/widthPx/heightPx/contentTopPx/contentBottomPx/scrollExtentPx/elements.size` + 每个元素的 `::class` 与 `bounds`。

`data class ReaderPageWindow(previous: ReaderPage? = null, current = null, next = null, nextPlus = null)` —— **四槽**。`nextPlus` 是「下下页」：滚动视口能露出它，分页模式只作预热。

#### `ReaderElement`（9 个子类，逐字）

| 子类 | 字段 | 备注 |
| --- | --- | --- |
| `Text` | `bounds, baselinePx, value, style, selected, emphasized, readAloud=false, searchResult=false, emphasisUnderline?, link?, markingId?, chapterPosition, paragraphIndex=-1, backgroundFrameTop/Bottom/Left/RightPx=0f, continuesBackgroundRun=false` | 一个 **cluster** 一个 Text 元素（不是一行一个）。`emphasized` = 标题。`resolvedColorArgb(accent)`：link / readAloud / searchResult 任一为真就用 accent 色 |
| `Image` | `bounds, source, action?, chapterPosition=0, inline=false, touchBounds=bounds` | `inline` 注释逐字：「文字嵌入（行内图）…**宽恒为一个字符格**，高按实际加载到的位图长宽比换算，竖直居中于行盒且允许高于当前行。[bounds] 里的高是测量期由 imageDimensionsResolver 给出的长宽比，只用于行盒预留；**绘制期必须按位图重算**（见 `ReaderImageDrawLayout.forElement`），否则测量期长宽比与位图不一致时 fitCenter 会在格内留白、把图片画小。」 |
| `Review` | `bounds, count: Int, paragraphIndex, baselinePx = bounds.bottom, textSizePx = bounds.height` | 段评气泡 |
| `Action` | `bounds, key: String` | 可点区域 |
| `RoleCast` | `bounds, name, voicePoolLabel, avatarUri, assigned, voiceEffectMark, quoteOrdinal, characterId, chapterPosition` | 多角色胶囊。`avatarUri` 空串 = 画字符占位圆 |
| `BgmScene` | `bounds, paragraphIndex, poolName, trackName, chapterPosition` | `paragraphIndex` 是**正文段落序号**（bgm_scene_marks 的键），不是字符偏移 |
| `Spacer` | `bounds, chapterPosition, paragraphIndex` | |
| `ParagraphMarker` | `bounds, colorArgb, strokeWidthPx, circular` | 段落装饰（引用/列表） |
| `Rule` | `bounds, colorArgb, widthPx, dashed, dashOnPx=6f, dashOffPx=6f, overlayStyledUnderline=false` | 分隔线 / 自定义下划线 |

#### `ReaderTextStyle`（20 字段）

`colorArgb` / `fontSizePx` / `fontPath` / `fontWeight=400` / `italic` / `backgroundArgb?` / `borderColorArgb?` / `borderWidthPx` / `borderRadiusPx` / `underline: ReaderUnderline?` / `shadow: ReaderTextShadow?` / `backgroundImage: ReaderTextBackgroundImage?` / `fontFamily="sans-serif"` / `linearText` / `strikeThrough` / `nativeUnderline` / `matchSpacingBeforePx` / `matchSpacingAfterPx` / `linePadTopPx` / `linePadBottomPx`

四条命中字距注释（load-bearing，逐字）：
- 「命中字距（px）：这一格是命中段的首字时要在它左边让出的空白。**段内的字恒为 0**——留白属于命中段与相邻字之间，不属于段内。」
- 「这一格是命中段的末字时要在它右边让出的空白。」
- 「命中行行距（px）：包含命中的那一行整行往下抬这一截，**行盒本身高度不变**。」
- 「这一行之后多留的空白。」

`ReaderUnderline(mode: Int, colorArgb, widthPx, offsetPx, svgPath="", dashOnPx=8f, dashOffPx=5f, waveAmplitudePx=3f, waveLengthPx=12f, doubleLineGapPx=3f)`；`ReaderTextShadow(colorArgb, radiusPx, dxPx, dyPx)`。

#### `ReaderTextBackgroundImage`（九宫格气泡，14 字段 + 5 派生函数）

字段：`source` / `fit: Int` / `scale` / `ninePatchLeft/Right/Top/Bottom = 0.1f` / `lengthOffsetLeftPx/RightPx = 0f` / `contentInsetLeft/Right/Top/BottomPx` / `contentBandHeightPx = 0f`；`hasNinePatchBorder = source.substringBefore('?').substringBefore('#').endsWith(".9.png", ignoreCase = true)`。

**`withBitmapSize(widthPx, heightPx)`（等比不形变的核心，逐字逻辑）**：
1. `if (fit != 3 || widthPx <= 0) return this`（fit != 3 = 不是九宫格）
2. `borderPx = if (hasNinePatchBorder) 1 else 0`；`contentWidthPx = widthPx - borderPx*2`、`contentHeightPx = heightPx - borderPx*2`
3. 四条切线先按比例取整成整像素
4. **纵向夹取**：`maxEdgePx = contentHeightPx - minContentBandPx(contentHeightPx)`，若 `topPx+bottomPx > maxEdgePx` 按比例缩且**余量全给下边**（`bottomPx = maxEdgePx - topPx`；注释：两条边的和正好落在上限上，倍率才不会因取整再多出一格）
5. **横向夹取**：`maxColumnPx = contentWidthPx - 1`（注释：中间那一列只要还剩一个像素可拉就够，两条线交叉时图案不被切断），余量给右边
6. 写回 `ninePatchXxx = naturalFraction(px, contentXxxPx)`、`contentInsetXxxPx = 源图像素厚度（一个像素都不乘 scale）`、`contentBandHeightPx = contentHeightPx - topPx - bottomPx`

注释逐字：「这四个都是**源图自己**的厚度，一个像素都不乘 [scale]：图片大小是整张图的倍率，只在 [verticalScalePx] 里乘一次。乘在这里就会被那个倍率再除回去，『图片大小』调了没反应。」

`minContentBandRatio = 0.25f`；`minContentBandPx(h) = (h * 0.25f).roundToInt().coerceIn(0, h)`。注释：「带子越窄，整张图按同一个倍率放得越大；不设下限的话两条线一挤到中间，倍率就奔着无穷去（气泡高到出屏）。」

派生：`sizeFactor() = scale.coerceIn(0.1f, 5f)`；`verticalScalePx(lineHeightPx)` = **唯一倍率**（`lineHeightPx * sizeFactor() / contentBandHeightPx`，fit != 3 或带子高 <= 0 时返回 1f）；`bandOverhangPx`、`frameTopPx`、`frameBottomPx`、`frameLeftPx`、`frameRightPx` 全用这一个倍率；`stretchLeftPx(textWidthPx) = lengthOffsetLeftPx.coerceAtLeast(-textWidthPx / 2f)`（注释：缩到底只能把中间那一格挤成零宽，不许它翻过去和另一条切分线交叉）。

### 2.4 分页（`ReaderPaginator.kt` 1,172 行 + `ChineseLineBreaker.kt` 232 行）

#### `ReaderPaginationConfig`（约 30 字段，逐字）

`chapterIndex` / `chapterTitle` / `viewportWidthPx` / `viewportHeightPx` / `paddingLeftPx` / `paddingTopPx` / `paddingRightPx` / `paddingBottomPx` / `lineHeightPx` / `baselineOffsetPx` / `paragraphSpacingPx=0f` / `letterSpacingPx=0f` / `revision=0L` / `decoration=ReaderPageDecoration()` / `titleTopSpacingPx=0f` / `titleBottomSpacingPx=0f` / `titleParagraphSpacingPx: Float?=null` / `titleSegmentSpacingPx=0f` / `titlePageCenterVertical=false` / `columnCount=1` / `lineSpacingMultiplier=1f` / `continuousScroll=false` / `singleImageStyle=false` / `chapterEndPaddingPx=0f` / `textBottomJustify=false` / `htmlLineSpacingAddPx=0f` / `pageUnderline: ReaderPageUnderline?=null` / `inlineImagesPreserveScrollLine=true` / `emphasisUnderlineStyle: ReaderEmphasisUnderline?=null` / `castOptions: ReaderCastOptions = Disabled`

`init { require(columnCount in 1..2) }`；派生：
- `columnStridePx = viewportWidthPx / columnCount`
- `contentWidthPx = (columnStridePx - paddingLeftPx - paddingRightPx).coerceAtLeast(0f)`
- `contentBottomPx = (viewportHeightPx - paddingBottomPx).coerceAtLeast(paddingTopPx)`

注释逐字：「Both columns have their own left/right padding, matching the View reader's gutter.」→ **双列时每一列都各带一次左右内边距，不是两列共享一份。**

四条字段注释（load-bearing，逐字）：
- `singleImageStyle`：「旧实现 `setTypeText` 对**每一行文本**都做 `if (textPage.height < visibleHeight) textPage.height = visibleHeight`，因此该样式下含文本的页在滚动堆叠时恒为一屏；纯图片页不受影响。」
- `chapterEndPaddingPx`：「旧 `TextChapterLayout.setTypeText` 收尾时统一 `height = max(height, durY + 20.dpToPx())`…**只在连续滚动模式生效**——分页模式每页高度恒为一屏，这个量不参与布局。」
- `htmlLineSpacingAddPx`：「…行距之外每行再加一次 `paragraphSpacing`（原始设置值），并随后由行距乘数再放大一次（旧 `durY += lineHeight * lineSpacingExtra`，**乘数被算两次**）。只作用于 HTML 块（测量期以 `justifyAtWordBoundaries` 标记）。」
- `titlePageCenterVertical`：「卷/空正文章整页只有标题时，标题块在内容区内垂直居中（对照原版空章标题页）。」

#### 推式分页会话（`ReaderPaginationSession`）

`object ReaderPaginator.paginateBlocks(blocks, config)`：空则 `emptyList()`，否则建 session、`blocks.forEach(session::accept)`、`return session.finish()`。注释逐字：「整章批次入口：一次拿回全部页。逐页流出走 `ReaderPaginationSession`——旧 View `TextChapterLayout.onPageCompleted()` 是每完成一页就 `channel.trySend`，批次只是它的收尾。」

`var onPage: ((ReaderPage) -> Unit)? = null` —— **每页成型即回调，章末页在 `finish()` 内回调**。

状态：`pages` / `pageTexts` / `pageExtents` / `resultPages` / `elements` / `pageText: StringBuilder` / `y = config.paddingTopPx` / `columnIndex` / `columnElementStart` / `columnRows` / `centeredPageShiftPx`，加 **1-block 前瞻** `pendingBlock` / `pendingIndex`（注释：标题间距要读下一个 block，与旧 `blocks.getOrNull(index + 1)` 同义）。

**`accept(block)`**：把上一个 pending 用 `hasFollowingBlock = true, nextIsTitle = block.isTitle()` 交给 `processBlock`，再把自己存为 pending。

**`finish()`** 顺序：处理最后 pending（`hasFollowingBlock=false, nextIsTitle=false`）→ 空则返回 → `finishPage()` → 标题页垂直居中 → `emitPage(pages.lastIndex, isLastPage = true)` → 返回 `resultPages`。

**标题页居中**（判据与实现，逐字注释）：「旧 `TextChapterLayout.kt:977-1010` 只在『标题单独占本章第一页、页内还没有正文行』时把标题块垂直居中，且只对空正文与 `imgStyleSingle` 生效。**判据是『第一页且页内只有标题』，不是『整章只有一页』**——后者会把有正文的卷章整体下移，又漏掉单图样式里『标题页 + 正文页』的居中。」实现：`delta = config.paddingTopPx + (available - (bottom-top)) / 2f - top`，整页元素 `shiftElement(_, delta)`，记 `centeredPageShiftPx`（注释：布局期平移保证命中测试、选区与进度映射共用同一几何）。

**`finishPage()` 的延迟一页流出**（关键机制）：收尾时 `pages += elements`，然后
```kotlin
// 延迟一页流出：刚收尾的页可能是章末页（堆叠高度要加 chapterEndPaddingPx），
// 只有下一次收尾或 finish() 才知道它是不是最后一页。
if (pages.size >= 2) emitPage(pages.size - 2, isLastPage = false)
```
滚动模式的页高：`(y + bottomJustifyShift - config.paddingTopPx).coerceAtLeast(0f)`；分页模式恒 `config.viewportHeightPx.toFloat()`。注释逐字：「Legacy TextChapterLayout records the scroll-page height from its current layout cursor (durY). In particular, durY already contains the final line advance and paragraph spacing. **Do not expand it to a viewport here**: the next scroll page must begin immediately after that spacing, including when a paragraph boundary is also a page boundary.」

**`addParagraph` 的行排布**（决定「一行放几个字」，逐值照抄）：
1. `lineHeight = paragraph.lineHeightPx ?: config.lineHeightPx`；`letterSpacing = paragraph.letterSpacingPx ?: config.letterSpacingPx`
2. `indentWidth = paragraph.indentWidthPx ?: (paragraph.style.fontSizePx + letterSpacing) * paragraph.indentCharacters`
3. `ideographWidth = paragraph.clusterWidthsPx.firstOrNull { it > 0f } ?: paragraph.style.fontSizePx`（**第一个非零宽度当汉字宽**，不是字号）
4. `breakerWidthsPx[i] = clusterWidthsPx[i] + letterSpacing`（注释：The shared breaker expects advances including spacing; its width limit compensates for the final, undrawn trailing gap）
5. 建 `ChineseLineBreaker(clusters, breakerWidthsPx, indentCharacters=0, widthPx=contentWidthPx.toInt(), ideographWidthPx=ideographWidth+letterSpacing, letterSpacingPx=letterSpacing, firstLineWidthPx=(contentWidthPx-indentWidth).coerceAtLeast(0f).toInt())`
6. 逐行：`if (y + lineHeight > config.contentBottomPx && columnHasContent()) advanceColumn()`
7. `naturalWidth = widths.sum() + letterSpacing * (widths.size - 1).coerceAtLeast(0)`；`indent = if (lineIndex == 0) indentWidth else 0f`
8. `justifyGap = if (alignment == JUSTIFY && lineIndex < lineCount-1 && widths.size > 1) ((available - naturalWidth) / (widths.size - 1)).coerceAtLeast(0f) else 0f`（**末行不对齐**）
9. 起始 x：CENTER → `(available - naturalWidth)/2`；END → `available - naturalWidth`；其余 0
10. 逐 cluster 产出 `ReaderElement.Text`：`bounds = ReaderRect(x, y, x+width, y+lineHeight)`、`baselinePx = y + baselineOffset`、`continuesBackgroundRun = paragraph.style.backgroundImage != null && clusterIndex > from`；`x += width + letterSpacing + justifyGap`
11. `addPageUnderline(rowElementStart, y + lineHeight)`；记 `columnRows += ReaderLayoutRow(rowElementStart, elements.size, y, y+lineHeight)`
12. `y += lineHeight * (paragraph.lineSpacingMultiplier ?: config.lineSpacingMultiplier)`（**行距乘数只加在行高上，不加在间距上**）
13. 段末（`appendSeparator`）：`pageText.append('\n')`；`y += if (paragraph.isTitle) titleParagraphSpacingPx ?: paragraphSpacingPx else paragraphSpacingPx`

**`justifyColumnBottom()`（底部对齐）**：`textBottomJustify` 且 `columnRows.size > 1`；最后一行是独立图则不动；`reservedLineSpacing = lineHeightPx * lineSpacingMultiplier`；若 `contentBottomPx - (last.bottom + reservedLineSpacing) >= lastHeight` 返回 0（**还放得下下一行，不拉伸**）；否则 `surplus = contentBottomPx - last.bottom`，`gap = surplus / (columnRows.size - 1)`，第 i 行（i>0）下移 `gap * i`。返回 `surplus`（滚动模式必须计入页高，注释：否则下一页会压在当前页最后几行上）。

**`addImage`**：`pageBreakBefore → advanceColumn()`；`singleImage = scaleMode == FIT_PAGE || (pageBreakBefore && pageBreakAfter)`；`continuousFullImage = continuousScroll && scaleMode == FIT_WIDTH`；缩放四分支（singleImage → `min(contentW/srcW, availableH/srcH)` 且 **y 竖直居中**；continuousFullImage → `contentW/srcW`；CONTAIN_NO_UPSCALE → 再 `min(..., 1f)`；FIT_WIDTH → `min(contentW/srcW, availableH/srcH)`）；换列条件：`(if (continuousFullImage) y > contentBottomPx else y + height > contentBottomPx) && columnHasContent()`；`pageText.append('\uFFFC')`（**对象替换字符当占位**）；`y += height + paragraphSpacingPx`。

#### `ChineseLineBreaker`（避头尾，必须逐字搬）

构造：`(clusters: List<String>, widthsPx: FloatArray, indentCharacters: Int, widthPx: Int, ideographWidthPx: Float, letterSpacingPx: Float, firstLineWidthPx: Int = widthPx)`，`require(clusters.size == widthsPx.size)`。暴露 `lineStarts`（字符偏移）/ `lineClusterStarts` / `lineWidthsPx` / `lineCount`。内部 `widthLimit = widthPx + letterSpacingPx`、`firstWidthLimit = firstLineWidthPx + letterSpacingPx`（**宽度上限各加一次 letterSpacing，补偿末字不画的尾随间隙**）。

五个断行处置（`Mode`）：
1. **行首不留词间空格**：`keepSpaceAtLineEnd = isWordSpace(cluster) && index > clusterStarts.last()` → **不换行**（注释：尾随空格不可见，由紧随其后的词首字符触发正常的整词回退断行；否则英文每次断在词间都会在行首多出一个空格）
2. **`HANG`（悬挂）**：行尾全角标点留在本行、行宽**允许超出右边界**，下一行从它之后开始
3. **`PULL_PREVIOUS`（回退）**：`carryFrom(index - 1)`
4. **`NORMAL`**：`carryFrom(index)`；但**同一标点连打**（`Yes！！！！！”` 里那一串）时 `clusters[index-1] == cluster` → 就地断行、本行填满
5. **`REWIND`**：`needsRecheck = mode == PULL_PREVIOUS && (previousClosing || nextClosing)` 且 `index > 2` 时从 `index downTo lineStart+1` 回扫，找到第一个 `clusters[candidate] !in closing && clusters[candidate-1] !in opening`，改 `REWIND` 并记 `rewindClusters`

两条谓词（`ReaderPaginationSession` 收窄行尾时依赖**同一口径**）：
```kotlin
internal fun isForbiddenBreak(previous: String, next: String) =
    (next in closing && previous != next) || previous in opening
internal fun isWordSpace(cluster: String) =
    cluster.isNotEmpty() && cluster.all { it.isWhitespace() || Character.isSpaceChar(it) }
```
注释：避头尾——收尾标点不落行首、开引号不留行尾；**唯一例外是同一个标点连打**。

`closing` 集合（35 个，逐字）：`！ ， 。 、 ； ： ？ ” ’ ） ］ ｝ 》 〉 〕 】 〗 」 』 ﹂ ﹄ … — ～ · ! , . : ; ? ) ] } >`
`opening` 集合（18 个，逐字）：`“ ‘ （ ［ ｛ 《 〈 〔 【 〖 『 「 ﹁ ﹃ ( [ { <`

`safeBreakStart(candidate, lineStart)`（注释逐字）：「Keeps a candidate line start from splitting a Latin word that fits on a fresh line. 词首（或断点本身）前紧贴开引号/开括号时，只回退到词首会把开标点留在行尾——正是 `isForbiddenBreak` 判定的非法断点。此时连开标点（含连续多个，如 `“(`）一起回退…（#2449：`[Energy]` 被拆成 `[E|nergy`）。开标点串一直贴到本行行首时无处再退——再退本行就空了且断点非法——保留原断点，按字符回退（同超长词）。」

`latinWordStartBefore(index)`：`if (index == 0 || !clusters[index].isLatinWordPart() || !clusters[index-1].isLatinWordPart()) return null`，否则向前扫到词首（注释：**已经在本行开始的超长词故意不回退**，让它落到字符级断行）。`isLatinWordPart()`：按 code point 迭代，`Character.isLetter && UnicodeScript == LATIN` 才算字母，允许 digit / NON_SPACING_MARK / COMBINING_SPACING_MARK / `'` / `\u2019`。

### 2.5 测量（`ReaderChapterBlockMeasurer.kt` 771 行）

入口：`suspend fun measure(source: ReaderChapterSource, style: ReaderChapterMeasureStyle, onBlock: ((ReaderMeasuredBlock) -> Unit)? = null): ReaderChapterMeasureResult`。

**流式测量**（load-bearing，逐字注释）：「测量整章。给出 [onBlock] 时每产出一个 block 就立即回调——旧 View `TextChapterLayout` 边排版边 `channel.trySend`，分页光标因此可以在测量过程中推进，**首屏不必等整章测完**（见 `ReaderPaginationSession`）。」实现用了一个 `ArrayList` 匿名子类覆盖 `add`：流式路径转发后不保留（`return if (onBlock == null) super.add(element) else true`，让测量项被 GC），批式路径照常收集。

`ReaderChapterMeasureStyle`（24 字段，逐字）：`bodyStyle` / `titleStyle` / `bodyIndentCharacters` / `bodyAlignment` / `titleAlignment` / `imagePageBreakBefore=false` / `imagePageBreakAfter=false` / `titlePageBreakAfter=false`（注释：单图样式：标题段排版结束后立即断页，让章标题独占一页） / `bodyLineHeightPx: Float?` / `bodyBaselineOffsetPx: Float?` / `titleLineHeightPx` / `titleBaselineOffsetPx` / `standaloneImageThresholdPx = 80f` / `styleRanges: List<ReaderStyleRange>` / `bodyLineSpacingMultiplier=1f` / `titleLineSpacingMultiplier=1f` / `letterSpacingEm: Float?` / `bodyIndentText: String?` / `imageLayoutMode: ReaderImageLayoutMode = AUTO` / `imageAlignment: ReaderTextAlignment?`（注释：书级 `imageStyle` 为 LEFT/RIGHT 时的整图对齐。旧 `setTypeImage` 用「有效样式」（单图 style 优先）取对齐，单图 style 存在但不是 LEFT/RIGHT 时**不**回落到书级） / `imageAvailableWidthPx: Float?` / `excludeActionImages=false`（注释：true = 带 click 动作脚本的图片（段评气泡）不参与排版）

`sealed interface ReaderChapterMeasureResult` = `Success(blocks)` | `Unsupported(reason: String)`。

缩进宽度：`bodyIndentText ?: "　".repeat(bodyIndentCharacters)`，宽度 = `shaped.widthsPx.sum() + (letterSpacingEm ?: 0f) * bodyStyle.fontSizePx * shaped.text.size`。

行内图占位宽（注释逐字）：「行内图的占位宽 = 旧 View 插入正文的占位字（`袮` / `꧁`）在**本段 paint** 下的 advance，不是字号。同一样式只求一次。」字体缺字量到 0 宽时**回落到字号保证至少一格**。

### 2.6 画布（`ReaderCanvasSurface.kt` 3,747 行）—— 本项目最大的改造点

顶层签名（节选关键参数，逐字）：

```kotlin
@Composable
fun ReaderCanvasSurface(
    hostPages: ReaderPageWindow, redrawRevision: Long,
    transitionMode: ReaderTransitionMode, pageTurnSpeed: ReaderPageTurnSpeed,
    backgroundColor: Color, backgroundImage: Drawable?, backgroundRevision: Long,
    backgroundImageAlpha: Float, selectionColor: Color, selectionPreviewStyle: TextProcessStyle?,
    textAccentColor: Color, autoPageIndicatorColor: Color,
    onPreviousPage: () -> ReaderPageWindow?, onNextPage: () -> ReaderPageWindow?,
    onPageBoundaryReached: (ReaderTurnDirection) -> Unit,
    hasNextChapter: () -> Boolean, hasPreviousChapter: () -> Boolean,
    onToggleMenu: () -> Unit, onToggleBookmark: () -> Unit, swipeToBookmarkEnabled: Boolean,
    hasBookmarkOnCurrentPage: () -> Boolean,
    cachedImage: (ReaderElement.Image) -> Bitmap?, loadImage: suspend (ReaderElement.Image) -> Bitmap?,
    autoPageActive: Boolean, autoPagePaused: Boolean, autoReadSpeedSeconds: Int, isEInkMode: Boolean,
    onAutoPageStop: () -> Unit,
    onShowSelectionMenu: (ReaderSelection, String, ReaderSelectionMenuAnchor) -> Unit,
    onDismissSelectionMenu: () -> Unit,
    onElementClick: (ReaderElement) -> Boolean,
    onElementLongPress: (ReaderElement, Float, Float) -> Boolean,
    selectionEnabled: Boolean, selectionHapticsEnabled: Boolean,
    tapActionGrid: ReaderTapActionGrid, onTapAction: (ReaderTapAction) -> Unit,
    onReaderInteraction: () -> Unit, configuredTouchSlopPx: Int, noAnimationScrollPage: Boolean,
    externalPageTurns: Flow<ReaderTurnDirection>,
    externalSelectionCancels: Flow<Unit>,
    externalSelections: Flow<ReaderSelection>,
    onVisibleBodyTextPositionProvider: ((() -> ReaderVisibleTextPosition?)?) -> Unit,
)
```

**翻页同步换窗**（注释逐字）：「所有翻页同步换窗：宿主回调直接返回新窗口，先写入 pending 供绘制与手势立即使用；宿主 StateFlow 回声（同一实例）或外部窗口变化会将其清除。对照旧 View 版 `ContentTextView.scroll` 的同步折算语义。」→ `onPreviousPage/onNextPage` **返回新窗口**，不是「发事件等宿主更新状态」。

**组合期读 transition 会每帧重组整屏**（load-bearing，逐字）：「换页分支的判定只依赖低频状态：`transition` 每帧都会因 `offsetPx` 变化而失效，在组合期读它会让整个画布每帧重组。`turnDirection` 只在一次换页开始/结束（或模式切换）时改变；**位移、透明度、折页几何一律在绘制期/layer 期读取**。」「[transition] 的唯一写入口…**不要把 transition 读到组合期，否则拖拽的每一帧都会重组整个画布**。」

**手势协程长驻，闭包捕获会过期**（逐字）：「手势协程长驻（pointerInput 只在 key 变化时重启），闭包捕获的组合期值会过期；热路径窗口必须经 `rememberUpdatedState` 现读。」

**翻页放行判据**（逐字，重要）：「旧实现是 `hasNextChapter() || 本章还有下一页`…只看『书里还有没有邻章/本章还有没有下一页』，**与邻章是否已完成排版无关**。Canvas 早期版本只看 `ReaderPageWindow.next` 是否为 null（排版就绪），邻章排版滞后时会把可翻的边界误判成书末，点按/拖拽只弹『没有下一页』且不再触发装载，**形成死端**。」

绘制单元：`ReaderPageCanvas(page, background, backgroundImage, backgroundImageAlpha, selection, readAloud, modifier, activeSelection, selectionPreviewStyle, cachedImage, loadImage, drawBackground=true, drawDecoration=true, redrawSignal: State<Long>)`。

**绘制缓存的分层**（照这个分层做 ArkUI 侧）：
| 缓存对象 | key | 为什么 |
| --- | --- | --- |
| `textElements` | `page.elements` | 过滤出 Text |
| `paints` | `textElements.map{it.style}.distinct()` | **一个 style 一个 Paint**，不是一字一个 |
| `decorationDrawCache` | `page.elements, activeSelection, previewing` | 页眉页脚 + 书签角标 |
| `textBackgroundBands` | `textElements, activeSelection, previewing` | 气泡九宫格合并区间 |
| `selectedTextBounds` | `textElements, activeSelection, page.searchStart, page.searchEndInclusive` | 选区 + 搜索 |
| `tipPaints` | `page.decoration.header, footer, drawDecoration` | 页眉页脚字体 |

**气泡位图不许进组合状态**（load-bearing 注释逐字，这段要照抄进 ArkUI 实现）：「位图归 `ReaderTextBackgroundLoader` 的字节上限 LRU 所有，组合里只留一个『解完了没有』的重绘信号。『源→位图』的映射不能存进组合状态（如 `produceState`）：换页时源列表一换键，映射就被重置成初始值，而初始值是组合期那一次同步查表——只要那一次没命中（LRU 被挤掉，或这一页的气泡源首次进入窗口），**正文先画出来、气泡晚一两帧才补上，看着就是翻页闪一下**。绘制期直读缓存（与滚动模式同一口径）没有这个窗口期：命中就画，而预热保证翻页前必命中。」

**背景图不许开抗锯齿**（逐字）：「背景图不许开抗锯齿：九宫格相邻两格各画一条半覆盖的边会合成出一条透底的切割线。」→ `Paint(Paint.FILTER_BITMAP_FLAG)`，不是 `ANTI_ALIAS_FLAG`。ArkUI 对应：`drawing.Brush` 的 `setAntiAlias(false)`。

**角色胶囊取色**（逐字）：「角色胶囊只跟主题（深浅模式切换），**绝不跟正文/高亮样式取色**。」→ `LegadoTheme.colorScheme.onSurface` / `onSurfaceVariant`。

绘制子模块清单（函数名 → 行号 → 干什么）：

| 函数 | 行 | 干什么 |
| --- | --- | --- |
| `ScrollPageStack` | 1,903 | 滚动模式：多页纵向堆叠 |
| `drawScrollPageContent` | 2,001 | 滚动页内容绘制 |
| `SimulationPageStack` | 2,117 | 仿真折页 |
| `PageSnapshotBitmapPool` | 2,348 | 翻页快照位图池 |
| `drawPageBackgroundImage` | 2,409 | 背景图 |
| `drawPageSnapshot` / `PageSnapshotLayer` | 2,420 / 2,445 | 快照层 |
| `drawCurlFrontShadows` | 2,476 | 折页正面阴影（三道） |
| `ReaderCurlRenderPaths` | 2,561 | 折页路径生成 |
| `drawCurlBackShadow` / `drawCurlFolderShadow` | 2,623 / 2,634 | 折页背面 / 折缝阴影 |
| `ReaderPageCanvas` | 2,645 | 单页绘制主体 |
| `drawSelectionStylePreview` | 2,889 | 选区样式预览 |
| `ReaderBackgroundSurface` | 2,958 | 背景（色/图） |
| `ReaderPageDecorationOverlay` | 3,006 | 页眉页脚覆盖层 |
| `drawPageDecoration` | 3,032 | 页眉页脚绘制 |
| `drawTextBackground` | 3,098 | 文字背景（色块/描边/气泡） |
| `drawNineSliceBackground` | 3,164 | **九宫格气泡** |
| `drawCapsuleBackground` | 3,206 | 胶囊背景 |
| `drawBgmScene` / `drawRoleCast` | 3,241 / 3,277 | BGM 场景 / 角色胶囊 |
| `drawReaderTipDivider` / `drawTipRow` / `drawVisualTip` / `drawBatteryGlyph` | 3,472 / 3,517 / 3,585 / 3,696 | 页眉页脚分隔线与电池图形 |

### 2.7 翻页动画（`feature/reader/core/transition/` 三文件，纯数学，逐字搬）

`enum ReaderTransitionMode { COVER, SLIDE, SIMULATION, SCROLL, FADE, NONE }`，`fromPageAnim(value)`：`0→COVER / 1→SLIDE / 2→SIMULATION / 3→SCROLL / 4→FADE / else→NONE`。**落盘值是 ordinal，不许重排。**

`enum ReaderPageTurnSpeed(val baseDurationMillis: Int)`：`FASTEST(240) / FAST(300) / MODERATE(360) / ELEGANT(540)`。注释逐字：「挡位给的是**绝对时长而不是倍率**：倍率乘完再取整会在 300 / 360 这类比例上被截断（`360 * 0.8333f = 299.99…`），绝对时长没有这个问题。」`BASE_DURATION_MILLIS = 360`；`fromValue(value) = entries.getOrNull(value) ?: Default`（越界回落）。

`object ReaderCoverShadowPolicy`：`colorArgb = 0x30111111`、`widthDp = 36f`；`edgePx(direction, displayOffsetPx, pageWidthPx)`：PREVIOUS → `displayOffsetPx`，NEXT → `pageWidthPx + displayOffsetPx`。

`data class ReaderPageTransition(direction: ReaderTurnDirection?, offsetPx=0f, pageExtentPx=0f, dragging=false)`，`progress = if (pageExtentPx <= 0f) 0f else (abs(offsetPx)/pageExtentPx).coerceIn(0f,1f)`。

`ReaderPageTransitionPolicy` 四个纯函数：
- `settleDurationMillis(mode, currentOffsetPx, targetOffsetPx, pageExtentPx, baseDurationMillis)`：FADE 恒用满时长；其余 `baseDurationMillis * abs(target-current) / pageExtentPx`，`coerceIn(0, base)`
- `drag(deltaPx, pageExtentPx, hasPrevious, hasNext, lockedDirection)`：无邻页时 `offsetPx = 0f, dragging = false`（**拖不动**，不是拖了回弹）
- `release(transition, velocityPxPerSecond, commitProgress = 0.35f, flingVelocityPxPerSecond = 900f, cancelled, lastDragDeltaPx)`：提交判据 = `progress >= 0.35` 或速度越过 900；有 `lastDragDeltaPx` 时**以最后一段非零拖动方向为准**（注释：Horizontal View delegates decide from the final non-zero drag direction）
- `forComposedWindow(transition, composedCurrentPageId, committedPageId)`：已提交则归零

`ReaderPageTransition.transforms(mode)` 六档几何（逐字）：
| 方向 | 模式 | 几何 |
| --- | --- | --- |
| PREVIOUS | FADE | `previous.alpha = progress` |
| PREVIOUS | COVER | `previous.translationX = -width + offsetPx` |
| PREVIOUS | SLIDE | `previous.translationX = -width + offsetPx`、`current.translationX = offsetPx` |
| NEXT | FADE | `next.alpha = progress` |
| NEXT | COVER | `current.translationX = offsetPx`、`currentOnTop = true` |
| NEXT | SLIDE | `current.translationX = offsetPx`、`next.translationX = width + offsetPx`、`currentOnTop = true`（注释：SlidePageDelegate draws the destination first, then the current page） |
| 其它 | — | `ReaderTransitionTransforms()`（默认：current 不动、无邻页变换） |

`PageCurlGeometry.kt`（243 行，仿真折页）：`CurlPoint(x,y).isFinite`、`CurlMirror(scaleX, skewX, skewY, scaleY, translateX, translateY)`、`PageCurlFrame(touch, corner, control1, control2, start1, start2, end1, end2, vertex1, vertex2, degrees, touchToCornerDistance, mirror)`（`isValid` = 全部点有限）。三道阴影峰值：`backShadowDarkArgb = 0x99111111`、`frontShadowDarkArgb = 0x4D111111`、`folderShadowDarkArgb = 0x73333333`（注释：峰值 alpha 整体按约六成调轻，全不透明的折缝黑边是「阴影偏重」观感的主要来源）。收尾时长：`minDurationMillis = (baseDurationMillis * 0.25f).toInt().coerceAtLeast(1)`（注释：写死 90ms 会让快速挡的短距离收尾慢得不成比例，`90/240 = 37%` 而 `90/540 = 17%`，换挡就不再是「整体快慢」）。`dragX` 有 `snapFraction = .04f`（注释：让进入页随动画揭开，而不是横向捕捉开始时突然弹入）。

`ReaderScrollPolicy.pageStep`（点击翻页步距，逐字注释）：「Click paging keeps one visible text row for context, matching ScrollPageDelegate. Non-inline image pages and empty pages move by one full viewport.」步距基准是**相邻页合成内容**（把 previous / current / next / nextPlus 按 `scrollExtentPx` 拼起来算可见行），不是单页。

### 2.8 选区（`feature/reader/core/selection/` 7 文件 503 行）

`ReaderPageWindow.selectionPages() = listOfNotNull(current, next, nextPlus)` —— 注释逐字：「选区可跨的页：对照旧 `ContentTextView.upSelectChars`（`relativePage(0..2)`）——当前页、下一页、下下页，**不含上一页**；滚动模式的连续堆叠允许选到邻章首页（`nextPlusPage` 语义），分页模式实际只有当前页可见。」

`ReaderSelection(chapterIndex, anchor: Int, focus: Int, anchorIsTitle=false, focusIsTitle=anchorIsTitle, focusChapterIndex=chapterIndex)`。**标题偏移与正文偏移是两套独立坐标系**（注释逐字）：「Title offsets and body offsets are independent. Document order puts the title first and the body after it; the chapter is the outermost key.」→ `comparePosition(chapterIndex, isTitle, pos, ...)` 三级比较。

派生：`startChapterIndex` / `endChapterIndex` / `start` / `endInclusive` / `includesTitle` / `bodyStart: Int?`（两处都是标题 → null；含标题 → 0；否则 start）。

`contains(element: ReaderElement.Text, pageChapterIndex)`：`comparePosition(page, element.emphasized, element.chapterPosition, start...) >= 0 && ... <= 0`。

`ReaderSelectionMenuAnchor`（25 行）、`ReaderSelectionDragState`（20 行）、`ReaderSelectionCoordinates`（28 行）、`ReaderSelectionBounds`（31 行）、`ReaderSelectionLifecyclePolicy`（18 行）—— 都是小纯函数，逐字搬。

### 2.9 点击九宫格（`feature/reader/core/gesture/ReaderTapAction.kt`，全文 60 行）

`enum ReaderTapAction(val legacyValue: Int)`（**14 项，带 legacy 整数，落盘值不许重排**）：
`NONE(-1) / MENU(0) / NEXT_PAGE(1) / PREVIOUS_PAGE(2) / NEXT_CHAPTER(3) / PREVIOUS_CHAPTER(4) / READ_ALOUD_PREVIOUS_PARAGRAPH(5) / READ_ALOUD_NEXT_PARAGRAPH(6) / ADD_BOOKMARK(7) / OPEN_CONTENT_EDIT(8) / TOGGLE_REPLACE(9) / OPEN_CHAPTER_LIST(10) / OPEN_SEARCH(11) / SYNC_PROGRESS(12) / TOGGLE_READ_ALOUD_PAUSE(13)`

`ReaderTapActionGrid(topLeft..bottomRight)` 九字段，`actionAt(x, y, width, height)`：越界返回 `NONE`；列 `x < w*0.33 → 0, x < w*0.66 → 1, else 2`；行同理；返回 `[row*3+column]`。**0.33 / 0.66 是写死的，不是 1/3 精确值。**

### 2.10 页面导航（`core/navigation/` 2 文件 416 行）

- `rebasePageIndex(pages, previousPageId)`：注释「Page-table insertions, removals and same-id replacements must not reuse an old index.」
- `retainChapterWindow(pages, chapterIndex, displayedChapterIndex)`：保留 `chapterIndex-1..chapterIndex+1` 与当前显示章
- `resolveWindow(host, pendingBase, pending)`：pending 未清时优先
- `window(pages, pageIndex)`：四槽窗口
- `missingAdjacentChapters(pages, pageIndex, chapterCount)`：注释逐字「当前真实页的邻章在书中存在但尚未分页进 pages 时，需要预置占位页…**判定不看邻章正文是否已缓存**：旧 View 在邻章还没有页时一律给出 `R.string.data_loading` 兜底页，而『正文已缓存、只差排版』恰恰是最容易读到章末的窗口——缺了占位页，章末残页下方就没有任何页面承接。」
- `needsSwipeTipNextPlus(window, hasNextChapter) = hasNextChapter && window.next != null && window.nextPlus == null`（注释：本章最后一页的下一章还没有第二页时用「继续滑动以加载下一章…」提示页占住第三槽）
- `move(pages, pageIndex, delta)` → `ReaderNavigationResult(pageIndex, window, hitBoundary)`
- `bodyParagraphAt(pages, chapterIndex, chapterPosition)`：取 `!emphasized && paragraphIndex >= 0 && chapterPosition <= 目标` 里最大 chapterPosition 的 paragraphIndex

### 2.11 无障碍（`core/accessibility/ReaderAccessibilityPolicy.kt`，全文 22 行）

`data class ReaderAccessibilityPage(text, canGoPrevious, canGoNext, isBookmarked)`；`snapshot(window)`：current 为 null 返回 null，否则取 `current.text` + 邻页存在性 + `decoration.bookmarkBadge != null`。

**这就是 ArkUI 侧要做的事**：画布是纯绘制，读屏读不到任何东西。必须在 Canvas 上叠一个不可见但可聚焦的节点，把 `page.text` 当无障碍文本报出去，并用自定义动作暴露「上一页 / 下一页 / 加书签」。见 5.9。

### 2.12 内容避让（`ui/book/read/ReaderContentAvoidancePolicy.kt`，全文 49 行，逐字）

注释原文：「正文/页眉/页脚对系统栏的避让策略，对照原版 PageView 占位 View 语义（配置驱动）：
- 状态栏占位 = vwStatusBar：高度恒为状态栏高，`isGone = hideStatusBar || 多窗口`；导航栏占位 = vwNavigationBar：`isGone = hideNavigationBar`。**两者都不跟随系统栏瞬时可见性**——菜单打开时系统栏只是 overlay，正文不重排（原版 LAYOUT_HIDE_NAVIGATION 的布局稳定语义）。
- 刘海避让 = paddingDisplayCutouts：开启时按 displayCutout insets 避让左右/下，顶部只在状态栏占位消失时避让。
- **IME 不参与正文避让**。
- 高度入参必须是『忽略可见性』的平台采样（`getInsetsIgnoringVisibility`），隐藏/显隐动画期间恒定——本策略因此天然事件化：**只有配置、多窗口或屏幕形状变化才改写结果，系统栏显隐动画与菜单开关不再触发整章重排**。」

实现：`statusPlaceholderGone = hideStatusBar || inMultiWindow`、`navPlaceholderGone = hideNavigationBar || inMultiWindow`、`cutout = if (paddingDisplayCutouts) insets else SystemBarInsets()`；返回 `ReaderPadding(left = cutout.cutoutLeftPx, top = (if (statusPlaceholderGone) 0 else insets.statusBarTopPx) + (if (statusPlaceholderGone) cutout.cutoutTopPx else 0), right = cutout.cutoutRightPx, bottom = (if (navPlaceholderGone) 0 else insets.navigationBarBottomPx) + cutout.cutoutBottomPx)`。

**ArkUI 对应**：`window.getWindowAvoidArea` 拿到的是**当前**值，会随系统栏显隐变化；要用「忽略可见性」的口径就不能监听 `avoidAreaChange` 的瞬时值，而要在页面创建时采样一次并只在窗口尺寸/折叠状态变化时重采。**这一条直接决定「开菜单会不会重排整章」，抄错就是每次开菜单文字跳动。**

### 2.13 菜单三层（`ui/book/read/ReadBookMenuBar*.kt` 三文件 2,519 行）

三层结构：**主面板（`ReadBookMenuRoute.Main`）→ 六个二级路由 → 46 个 sheet**。二级路由 8 项：
`Main / ReadStyle / ReadAloud / AutoRead / TypographyConfig / InformationConfig / PaddingConfig / ThemeList`（`ReadBookMenuRoute`，**这是菜单内部第二级栈，与页面栈无关**）。

`ReadBookMenuState(visible=false, routeStack = persistentListOf(Main))`；`currentRoute = routeStack.lastOrNull() ?: Main`；`canNavigateBack = routeStack.size > 1`。

**面板几何（逐字）**：
| 量 | 值 | 注释 |
| --- | --- | --- |
| 面板高度上限 | `windowHeight * fraction`，`fraction = if (route == ReadAloud) 0.92f else 0.64f` | 「朗读设置这一页是我们自己加的按钮最密的一页…沿用官方那 64% 的高度装不下，只能上下滑才看全，所以**只给这一路抬高上限**，其它路由的观感保持不变。」 |
| 弹窗宽度 | `dialogAvailableWidth = screenWidth - 48.dp`；`dialogWidth = min(dialogAvailableWidth, 560.dp)` | |
| 悬浮左右边距 | `isFloating ? 16.dp : 0.dp` | |
| 悬浮底边距 | `isFloating ? 16.dp + navBarHeight : 0.dp` | |
| 导航栏高度 | **防抖**：当前值 > 0 才更新缓存，否则用上次有效值 | 旋转 / 三键↔手势过渡期会是 0 |
| 圆角 | 展开且非悬浮 → 上角 24.dp；`corner = lerp(bottomTopCorner, 28.dp, morphProgress)`、`bottomCorner = lerp(0.dp, 28.dp, morphProgress)` | |
| 拖动降透明度 | `menuSurfaceAlpha = readMenuBlurAlpha.coerceIn(0,100)`、`dragMenuAlpha = min(menuSurfaceAlpha, 30)`、`tween(200)` | 「拖动时降低不透明度（≤30%），露出背后排版以便实时预览」 |
| 展开态下限 | `bottomBarFillAlpha = (menuSurfaceAlpha/100f).coerceAtLeast(0.85f)` | |

**面板内边距不许用 safeDrawing**（load-bearing，逐字）：「它含 IME：键盘弹起时底部内边距会变成键盘高度，而面板高度又被 maxHeight 钉住 ⇒ 内容整体被顶上去（表现为『弹窗飞顶』，且 surfaceH/lift 都不变）。用 `WindowInsets.systemBars.union(WindowInsets.displayCutout)`（= safeDrawing 去掉 IME）：**面板永远不因键盘避让**。」

**编辑面板期间不销毁面板**（load-bearing，逐字）：「面板挂在 AnimatedVisibility 里，退场动画一结束内容就被销毁、恢复时重建，而重建那一瞬绘制跟不上 ⇒ 顶部一条带子晚出。撑住 visible 就没有这一瞬。收起/弹出改在**绘制层**做位移（graphicsLayer.translationY，只改绘制、不占布局）⇒ 面板既不重建、尺寸与位置也一字节不动…」位移距离 = **整屏高**（`LocalWindowInfo.current.containerSize.height`），不是面板自身高度（注释：居中面板被 offset 抬升过，只滑自身高度会让上面一截还留在屏幕里）。

**进出场**：上下都是「整块面板高度」的位移 + 淡入淡出（`slideInVertically(initialOffsetY = { -it }) + fadeIn()` / `slideOutVertically(targetOffsetY = { it }) + fadeOut()`），**没有额外缓动参数**（Compose 默认 spring）。遮罩层 `fadeIn()/fadeOut()` + 点击关闭。

**亮度竖条**：只在 `showBrightnessView == "2" && menuVisible && currentRoute == Main` 出现；`brightnessVwPos == "0"` 为左；`slideInHorizontally(initialOffsetX = ±it) + fadeIn()`；形状 `RoundedCornerShape(40.dp)`；左右外边距 8dp。

**顶栏 dp 常量（逐字）**：行 `padding(horizontal = 16.dp, vertical = 4.dp)`、`spacedBy(16.dp)`；小按钮 `padding(horizontal = 8.dp, vertical = 4.dp)`；图标 `size(20.dp)`、按钮 `size(36.dp)`；玻璃按钮 `outerSize = if (glassEnabled) 48.dp else 40.dp`、`innerSize = 40.dp`、`blurRadius = 32.dp`；选中描边 `BorderStroke(1.5.dp, colorScheme.secondary)`；非玻璃样式 2 描边 `BorderStroke(1.dp, tint.copy(alpha = 0.45f))`；进度条 `height(40.dp) + padding(start = 12.dp)`；分隔线 `width(1.dp).height(20.dp)`；小圆点 `size(8.dp)`、`width(24.dp)`。

**底栏 dp 常量（逐字）**：`toolButtonsBottomPadding = if (buttonGlassEnabled) 6.dp else 0.dp`；`padding(top = 8.dp, bottom = contentBottomPadding)`；`Spacer(4.dp)`、`Spacer(12.dp)`；按钮行 `padding(horizontal = 16.dp)`、`spacedBy(8.dp)`；单按钮 `width(if (buttonGlassEnabled) 64.dp else 56.dp).padding(vertical = 12.dp, horizontal = 4.dp)`、`spacedBy(10.dp)`；滑块区 `height = 168.dp`；按钮尺寸 `if (buttonGlassEnabled) 48.dp else 40.dp`。

### 2.14 按钮注册表（`ReadMenuActionDefs.kt` 517 行）—— **三处 UI 共用的唯一事实来源**

文件头注释逐字：「阅读菜单按钮注册表：顶栏、浮动图标行、底栏三处共用的唯一事实来源。一个按钮的图标、文案、点击动作、适用条件只在这里写一遍；三处 UI 各按自己的配置（顺序 + 开关）从 `buildAllReadMenuActionDefs` 取用，并按 `ReadMenuActionDef.applicable` 过滤掉当前书籍用不上的按钮。」

`ReadBookButtonIds`（22 项）：`ai_chat / ai_summary / ai_rewrite / more_actions / search / auto_page / catalog / read_aloud / eye_protection / setting / addBookmark / theme / prev_chapter / next_chapter / replace / replace_badge / translate / refresh_current / multi_role_read / multi_role_cast / cast_table / ai_cast`

`ReadBookTopBarOnlyActionIds`（11 项）：`download / refresh / change_source / audio_download / source_custom_button / toc_rule / charset / source_login / source_pay / edit_source / disable_source`（注释：「书源四项：原本只挂在顶栏『章名 + 书源』那一行，开了标题胶囊或『精简顶部按钮』后这行/这批按钮会消失，所以单独进池。」）

`MAX_TITLE_BAR_ACTIONS = 6`（注释：与旧版固定顶栏一致，避免挤压书名与章节名）；解析顺序 = 配置顺序 + 适用条件 + `.take(6)`。

`isReadMenuActionApplicable(id, state)` 八条：`source_custom_button → !isLocalBook && bookSource?.customButton == true`；`change_source / refresh / download → !isLocalBook`；`source_login → !isLocalBook && !loginUrl.isNullOrBlank()`；`source_pay → chapterPayable`；`edit_source / disable_source → !isLocalBook`；`toc_rule → isLocalBook && isLocalTxt`；`charset → isLocalBook`；其余 true。

`MoreActionIds`（28 项）：`source_custom_button / source_login / source_pay / edit_source / disable_source / change_source / refresh / download / audio_download / ai_chat / edit_content / add_bookmark / text_processing / reverse_content / re_segment / del_ruby / del_h / toc_rule / charset / image_style / page_anim / simulated_reading / get_progress / cover_progress / highlight_rule / read_style / bottom_button_config / log`

### 2.15 状态契约（`ReadBookContract.kt` 2,083 行）

- `ReadBookUiState` 约 **100 字段**（书籍 / 搜索 / 朗读 30 / 替换 / 浮层 / 翻译 / 预下载 / 样式）
- `ReadBookIntent` **319 项**（复跑：`awk '/^sealed interface ReadBookIntent/,/^}/' ui/book/read/ReadBookContract.kt | grep -cE '^\s+(data class|data object|object|class) '`）
- `ReadBookEffect` **71 项**
- `ReadBookSheet` **46 项**
- `ReadBookDialog` **7 项**
- `ConfigUpdateAction` **16 项**（替代魔法整数：`UpdateSystemUi / UpdateBackground / UpdateStyle / UpdateBackgroundAlpha / UpdatePageSlopSquare / RefreshInlineImages / ReloadContent / RelayoutContent / UpdateContent / UpdateChapterStyle / InvalidateTextPage / UpdateLayout / RebuildWholeBookPageIndex / UpdateWholeBookPageDemand / SubmitRenderTask / UpdatePageAnim`）

**`sheetStack` 的复用语义（必须照抄）**：
```kotlin
fun withSheet(sheet: ReadBookSheet?): ReadBookUiState {
    // Reuse an existing layer of the same kind rather than opening duplicate modal windows.
    val existing = sheetStack.indexOfLast { it::class == sheet::class }
    val parents = if (existing >= 0) sheetStack.take(existing) else sheetStack
    return copy(sheetStack = parents + sheet)
}
```
→ **同类 sheet 再打开时，先截断到它上一次出现的位置，再放进去。** 不这么做，用户点两次「目录」会叠两层。

`withMenuRoute(route, replaceTop = false, resetStack = false)`：分段切换**替换栈顶**，普通跳转保留返回路径，重复打开栈顶不叠加。`SwitchReadMenuRoute` 走替换（注释：主题弹窗顶部「主题/排版」分段切换走这条，**在排版面板按返回是回主菜单而不是回到上一个 Tab**）。

**朗读配置 tab 存在 UiState 不存卡片里**（load-bearing，逐字）：「朗读设置卡片当前停在哪个 tab（0 常规 / 1 引擎与音色 / 2 角色与配乐）。**存在这里而不是卡片里**：卡片是窗口级浮层，压进整屏页时它会被拆掉，`rememberPagerState` 的初值回到 0，回来就落在常规 tab。」

**页眉页脚时钟电量不进 uiState**（load-bearing，逐字）：「页眉页脚要烘进 `LegacyReaderPageDecorationFactory` decoration 的时钟与电量：只有 `ReadBookController` 直读，刷新由 `ReadBookEffect.UpTime` / `UpBattery` 重发页窗驱动。**不进 uiState——一次广播就重组整屏。**」→ `@Volatile var pageTime: String` / `@Volatile var pageBatteryPercent: Int` 走旁路。

### 2.16 编排（`ReadBookViewModel.kt` 2,749 行 → 17 个 delegate 6,708 行）

**这是 MD3 最值得学的结构决策**：2,749 行的 ViewModel 靠 17 个 delegate 拆开，每个 delegate 一个关注点。

| delegate | 行 | 关注点 |
| --- | --- | --- |
| `ReadAiDelegate` | 1,431 | AI 对话 / 摘要 / 改写（**挂号 T8c**） |
| `ReadConfigUpdateDelegate` | 898 | 配置变更 → 16 种 `ConfigUpdateAction` 分派 |
| `ReadAloudDelegate` | 676 | 朗读引擎控制（**挂号 T8c**） |
| `ReadStyleDelegate` | 638 | 阅读样式方案 |
| `ReadAloudCastDelegate` | 617 | 多角色分配 |
| `ReadBookLoadDelegate` | 444 | 章节装载 |
| `HighlightRuleDelegate` | 386 | 高亮规则 |
| `MarkingDelegate` | 286 | 划线笔记 |
| `ContentEditDelegate` | 267 | 正文编辑 |
| `ButtonConfigDelegate` | 231 | 按钮配置 |
| `BookmarkDelegate` | 187 | 书签 |
| `ReadContentProcessDelegate` | 169 | 内容处理（替换/净化） |
| `BookmarkNavigateDelegate` | 135 | 书签跳转 |
| `ReadRecordAliasDelegate` | 104 | 阅读记录别名 |
| `ReplaceRuleDelegate` | 93 | 替换规则 |
| `BookmarkBadgeDelegate` | 91 | 书签角标 |
| `ReadingProgressSyncDelegate` | 55 | 进度同步 |

**Delegate 模式（逐字照抄结构）**：每个 delegate 用 `by lazy { XxxDelegate(scope, context, <repo>, host = object : XxxDelegate.Host { ... }) }`，Host 接口把「改全局 uiState / 发 effect / 跳转 / 重载」回灌给 ViewModel。对外只暴露只读快照。

**跨域复用判定合在一处**（load-bearing，逐字）：「书籍信息/目录有两种呈现：`useNewTocSheet` 开着时在阅读页内开 Sheet，否则按老路子发 Effect 开新页。两个入口的判断完全一致，合在一处，免得以后只改一边。」→ `private fun openBookNavigation(tab, fallbackEffect)`。

**`ReadBookController`（3,355 行）是渲染编排，不是 UI**：页窗发布（`publishReaderPageWindow` :744 / `publishStreamedReaderWindow` :1023 / `publishDirectReaderWindow` :964）、分页调度（`scheduleAdjacentReaderChapterPagination` :1527 / `startReaderChapterPagination` :1557 / `recycleReaderChapterPaginationJobs` :1431）、图片缓存（`readerImageCacheKey` :169 / `cancelReaderImageLoadsExcept` :188）、翻页（`completeComposePageTurn` :2825 / `crossComposeChapterBoundary` :2917 / `keyPageDebounce` :3136）、朗读进度（`updateReadAloudProgress` :2626）、系统（`registerTimeBatteryReceiver` :3226 / `applyReadBrightness` :3179 / `setOrientation` :3257）。**不要并进 Store**：它是「谁该重排、谁只重绘」的判据所在地，混进状态容器会让状态变更变成重排。

### 2.17 46 个 sheet 清单（`ReadBookSheet`，逐字）

`MoreActions / BookNavigation(initialTab) / PageAnim / Download / AudioDownload / Charset / SimulatedReading / ToolButtonConfig / EyeProtection / FloatingBarIconConfig / TitleBarActionConfig / EffectiveReplaces / ContentProcesses / TextProcessing / ContentEdit / ChapterSummary / AiTextClean / AiTextRewrite / AiRewritePresetConfig / AppLog / ChangeChapterSource(chapterIndex, chapterTitle) / ChangeBookSource / ShadowSet / AiCastDialog(sceneOnly=false) / RoleCast(ordinal) / BgmScene(paragraphIndex) / BgmSceneTable / UnderlineConfig / FontSelect / TitleFontSelect / HighlightRuleConfig / Marking / MoreConfig / TextSelectMenuConfig / BgTextConfig / ReadAloudConfig / PreDownloadConfig / PreSynthesisConcurrencyConfig / AudioCacheCleanConfig / ParagraphIntervalConfig / ClickActionConfig / PageKeyConfig / InfoConfig / Dict(word) / Bookmark(bookmark, editPos=-1) / Photo(src, sourceOrigin)`

本任务书只做 **12 个**（见 5.8），其余挂 T8b / T8c。

---

## 三、ArkUI 能力事实（动笔前必须知道的边界）

### 3.1 文字绘制：`@ohos.graphics.text` + `DrawingRenderingContext`

SDK 声明文件：`D:/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/ets/api/@ohos.graphics.text.d.ts`（4,305 行）。

| API | 签名 | 版本 | 备注 |
| --- | --- | --- | --- |
| `ParagraphBuilder` | `constructor(paragraphStyle: ParagraphStyle, fontCollection: FontCollection)` | @since 12 | |
| | `pushStyle(textStyle): void` / `popStyle(): void` | 12 | 栈空时回落到 `ParagraphStyle.textStyle` |
| | `addText(text: string)` | 12 | |
| | `addPlaceholder(placeholderSpan)` | 12 | **行内图用它** |
| | `build(): Paragraph` | 12 | **build 后必须新建 builder 才能再排** |
| `Paragraph` | `layoutSync(width: number): void` | 12 | 单位 px |
| | `layoutWithConstraints(size: TextRectSize): TextLayoutResult` | **24，@stagemodelonly** | 本项目基线 6.0.0(20)，**不能用** |
| | `paint(canvas: drawing.Canvas, x, y)` | 12 | 单位 px；**必须先 layout 否则不显示** |
| | `getMaxWidth()` / `getHeight()` / `getLongestLine()` | 12 | |
| `TypographicBounds` | `ascent / descent / leading / top / baseline / bottom / next line top` 八个量 | 12 | 宽度**含行首行尾空格**；`"j"` 与 `"E"` 排版边界相同 |
| `DrawingRenderingContext` | `get size(): Size` / `get canvas(): DrawingCanvas` / `invalidate(): void` | 12 | |
| | `constructor(unit?: LengthMetricsUnit)` | 12 | **单位模式设定后不可改**；px 模式要显式传 `LengthMetricsUnit.PX` |

**两个 Canvas 不能共享同一个 DrawingRenderingContext**（SDK 注释逐字）。**Canvas 组件的 context 参数可以是 DrawingRenderingContext**（`ets/component/canvas.d.ts:3472`）。

**上游 `android.graphics.Paint` → ArkUI 的对照**（这是本项目 3,747 行画布的主要翻译工作）：

| 上游 | ArkUI 对应 | 备注 |
| --- | --- | --- |
| `TextPaint` + `StaticLayout` | `ParagraphBuilder` + `Paragraph` | **不能一行一行画**：上游虽然是一 cluster 一个 Text 元素，但它**位置是分页器算好的**，所以逐 cluster `fillText` 也可行（见 5.4 方案 B） |
| `Paint.textSize` | `TextStyle.fontSize` | |
| `Paint.typeface` | `TextStyle.fontFamilies` | 自定义字体路径要 `font.registerFont` 先注册 |
| `Paint.color` | `TextStyle.color`（`drawing.Brush` 的 `setColor`） | |
| `Paint.ANTI_ALIAS_FLAG` | `Brush.setAntiAlias(true)` | |
| `Paint.FILTER_BITMAP_FLAG` | `Brush.setAntiAlias(false)` + 位图滤波 | **九宫格必须关抗锯齿** |
| `canvas.drawText(value, x, baseline, paint)` | `canvas.drawTextBlob` 或 `Paragraph.paint` | `drawTextBlob` 需要先 `TextBlob` 化 |
| `canvas.drawRect / drawRoundRect` | `canvas.drawRect / drawRoundRect` | 同名 |
| `canvas.save/restore/clipRect` | `canvas.save/restore/clipRect` | 同名 |
| `Bitmap` | `image.PixelMap` | 解码用 `image.createImageSource` |
| `Drawable`（背景图） | `PixelMap` | 上游 `isolatedCopy()` 对应「每页持一份独立 PixelMap 引用」 |

**关键判断**：上游是「分页器算好每个 cluster 的 x/y/baseline，画布只负责按坐标画」。这个结构**在 ArkUI 上可以照搬**——用 `canvas.drawTextBlob` 逐 cluster 画，或用一个 `Paragraph` 画整行。两者取舍见 5.4。

### 3.2 手势

| 上游 | ArkUI |
| --- | --- |
| `pointerInput { detectHorizontalDragGestures }` | `PanGesture({ direction: PanDirection.Horizontal })` 或 `.gesture(GestureGroup(...))` |
| `detectTapGestures(onTap, onLongPress)` | `TapGesture({ count: 1 })` + `LongPressGesture({ repeat: false })` |
| `awaitEachGesture { awaitPointerEvent }`（选区拖拽） | `PanGesture` + `onActionUpdate`；**没有 `awaitEachGesture` 等价物**，要自己用 `onTouch` 原始事件 |
| `LocalHapticFeedback.current.performHapticFeedback` | `@ohos.vibrator` 的 `startVibration` |
| `rememberSplineBasedDecay`（惯性） | `animateTo({ curve: curves.springMotion(...) })`；**没有 spline decay 等价物**，滚动惯性要自己积分 |

**`configuredTouchSlopPx`**：上游从 ViewConfiguration 读。ArkUI 没有直接暴露该值，用 `GestureEvent` 的 `fingerList` 自行判定，或直接用 `PanGesture` 的默认阈值（约 5vp，与 Android 的 8dp 不同，见 5.10 坑 3）。

### 3.3 动画

| 上游 | ArkUI |
| --- | --- |
| `animateFloatAsState(targetValue, spring(stiffness = Spring.StiffnessMediumLow))` | `animateTo({ curve: curves.springMotion(0.35, 0.9) })` + `@State` |
| `tween(200)` | `animateTo({ duration: 200, curve: Curve.EaseInOut })` |
| `graphicsLayer.translationY`（只改绘制不改布局） | `.translate({ y: ... })` —— **ArkUI 的 translate 是布局后的绘制变换，语义等价** |
| `AnimatedVisibility` | `if (visible) { ... }.transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ y: '100%' })))` |
| `animateContentSize` | `.animation({ duration: 200 })` 配 `@State` 尺寸 |

**ArkUI 的 `animateTo` 必须在 UI 上下文内调用**：不能在异步回调里直接调，要 `getUIContext().animateTo(...)`。

### 3.4 HDS 在阅读页能用什么

| 能力 | 能不能用 | 理由 |
| --- | --- | --- |
| `hdsMaterial.MaterialType.IMMERSIVE` | **能用，但只挂得到 `HdsTabs` 的 `barFloatingStyle` 与 `TitleBarStyleOptions`** | 阅读页没有 tab 栏，材质只能挂到菜单顶栏 |
| `HdsTabs` 悬浮胶囊 | 菜单底栏可用 | 与 T1 同一套做法（见 T1-HDS-FLOATING-BAR.md） |
| `HdsNavigation` | **不用** | 阅读页是 `NavDestination` 的**全屏目的地**，自带返回手势会与翻页手势冲突 |
| `HdsSnackBar` | 能用 | 换源/下载/替换结果提示 |
| `HdsListItemCard` | 部分 sheet 能用 | 46 个 sheet 里 `MoreActions` / `AppLog` 这类列表页可用 |

**材质挂不到 `NavDestination` 上**（HDS 取证结论：`NavDestination` 侧 `systemMaterialEffect` 零命中）。所以**阅读页本身是纯画布 + 自绘菜单，没有系统材质可用**。菜单面板要么实色、要么自己画半透明 + `backgroundBlurStyle`（ArkUI 原生 `BlurStyle`）。

### 3.5 明确做不到的三件事（不许伪造）

| 上游行为 | ArkUI 现状 | 处置 |
| --- | --- | --- |
| `RenderEffect.createBlurEffect` 实时背景模糊（菜单背后） | `backgroundBlurStyle` 只能模糊**组件背后的内容**，不能模糊「同一画布内的其他元素」 | 菜单面板用 `.backgroundBlurStyle(BlurStyle.COMPONENT_ULTRA_THICK)`，**效果与 Compose 的 haze 不完全相同，必须如实汇报** |
| `Bitmap.config` 位图格式精细控制 | `PixelMap` 有 `PixelMapFormat`，但没有 `RGB_565` 这种省内存档 | 快照池按 `RGBA_8888` 算内存，池上限要相应调小 |
| `ViewConfiguration.getScaledTouchSlop` | 无直接 API | 写死 8vp 并在汇报里说明「与系统设置不同步」 |

---

## 四、待办账本

> 状态一栏只有两种合法取值：`未做，挂号` 或 `已做，见 <文件:行号>`。**不许写「基本完成」「部分实现」。**
> 本任务（T5）负责第 1–58 项；第 59–66 项挂号到别处；第 67–72 项是配套资产。

### 4.1 数据模型与纯逻辑（1–10）

| # | 待办 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 1 | `ReaderPage` 21 字段 + `hasSameGeometryAs` + `elementAt` | `feature/reader/core/model/ReaderPage.kt` | 未做，挂号 |
| 2 | `ReaderElement` 9 子类（Text/Image/Review/Action/RoleCast/BgmScene/Spacer/ParagraphMarker/Rule） | 同上 | 未做，挂号 |
| 3 | `ReaderTextStyle` 20 字段 + 四条命中字距注释的语义 | 同上 | 未做，挂号 |
| 4 | `ReaderTextBackgroundImage` 九宫格 14 字段 + `withBitmapSize` 等比不形变算法 | 同上 | 未做，挂号 |
| 5 | `ReaderTextShadow` / `ReaderUnderline` / `ReaderEmphasisUnderline` | 同上 | 未做，挂号 |
| 6 | `ReaderPageDecoration` + `ReaderTipRow` + `ReaderTipVisual` 六种 | 同上 | 未做，挂号 |
| 7 | `ReaderPageId` / `ReaderRect` / `ReaderPageWindow` 四槽 | 同上 | 未做，挂号 |
| 8 | `ChineseLineBreaker` 五 Mode（NORMAL/PULL_PREVIOUS/HANG/REWIND）+ `safeBreakStart` + 35 收标点 / 18 开标点 | `core/layout/ChineseLineBreaker.kt` | 未做，挂号 |
| 9 | `ReaderTapAction` 14 项 + `ReaderTapActionGrid` 0.33/0.66 | `core/gesture/ReaderTapAction.kt` | 未做，挂号 |
| 10 | `ReaderPageTransitionPolicy` 六档 + `ReaderPageTurnSpeed` 四挡 + `ReaderCoverShadowPolicy` | `core/animation/` | 未做，挂号 |

### 4.2 分页器（11–20）

| # | 待办 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 11 | `ReaderPaginationConfig` 30 字段 + 四个派生量 | `core/layout/ReaderPaginator.kt` | 未做，挂号 |
| 12 | 推式 `ReaderPaginationSession`（`onPage` 逐页回调 + 1-block 前瞻 + 延迟一页流出） | 同上 :501 | 未做，挂号 |
| 13 | `addParagraph` 13 步行排布（含 ideographWidth 取首个非零宽、末行不对齐、justifyGap 公式） | 同上 :542 | 未做，挂号 |
| 14 | `justifyColumnBottom` 四条早退判据 + `gap = surplus/(rows-1)` | 同上 :481 | 未做，挂号 |
| 15 | `addImage` 四种缩放分支 + `singleImage` 竖直居中 | 同上 :620 | 未做，挂号 |
| 16 | `addInlineParagraph` / `addRule` / `addBlankLine` / `addPageUnderline` | 同上 :436/:675/:1071/:1091 | 未做，挂号 |
| 17 | 双栏 `columnCount in 1..2` + `columnStridePx` + `advanceColumn` | 同上 :531 | 未做，挂号 |
| 18 | 标题页垂直居中（判据是「第一页且页内只有标题」） | 同上 `finish()` | 未做，挂号 |
| 19 | `ReaderChapterBlockMeasurer` 流式 add 覆盖 + `ReaderChapterMeasureStyle` 24 字段 | `core/layout/ReaderChapterBlockMeasurer.kt` | 未做，挂号 |
| 20 | `ReaderPageNavigator` 七方法 + `missingAdjacentChapters` + `needsSwipeTipNextPlus` | `core/navigation/` | 未做，挂号 |

### 4.3 画布（21–32）

| # | 待办 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 21 | `DrawingRenderingContext` 建 Canvas（`LengthMetricsUnit.PX`，**设定后不可改**） | `ets/component/canvas.d.ts:3472` | 未做，挂号 |
| 22 | 文字绘制：逐 cluster `drawTextBlob` 或整行 `Paragraph.paint`（取舍见 5.4） | `ReaderCanvasSurface.kt` | 未做，挂号 |
| 23 | `ReaderTextStyle` → `drawing.TextStyle` 映射（含字体族回落 `sans-serif`） | 同上 | 未做，挂号 |
| 24 | 自定义字体 `font.registerFont` + `fontPath` 为空回落正文 | 同上 | 未做，挂号 |
| 25 | 背景图九宫格绘制（`verticalScalePx` 唯一倍率 + 四边 `frameXxxPx` + **关抗锯齿**） | 同上 | 未做，挂号 |
| 26 | 下划线/删除线/波浪线/双线（`ReaderUnderline` 10 字段） | 同上 | 未做，挂号 |
| 27 | 文字阴影 `ReaderTextShadow` | 同上 | 未做，挂号 |
| 28 | 页眉页脚 `ReaderTipRow` + 六种 `ReaderTipVisual`（含电量图标） | 同上 | 未做，挂号 |
| 29 | 书签角标 `ReaderBookmarkBadge` | 同上 | 未做，挂号 |
| 30 | 图片元素（`image.PixelMap` + `fitCenter` + 行内图按位图重算长宽比） | 同上 | 未做，挂号 |
| 31 | 绘制缓存分层（页级快照 / 行级复用 / 静态层与动态层分离） | `ScrollPageDrawCache.kt` | 未做，挂号 |
| 32 | `drawing.Canvas` 的 `save/restore/clipRect` 栈管理（每页一个作用域） | `ReaderCanvasSurface.kt` | 未做，挂号 |

### 4.4 翻页与手势（33–40）

| # | 待办 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 33 | 六档 `ReaderTransitionMode`（COVER/SLIDE/SIMULATION/SCROLL/FADE/NONE） | `core/animation/` | 未做，挂号 |
| 34 | `transforms(mode)` 六条分支（`currentOnTop` 只有 NEXT 的 COVER/SLIDE 置 true） | 同上 | 未做，挂号 |
| 35 | `release()` 阈值：`commitProgress = 0.35` / `flingVelocity = 900` | 同上 | 未做，挂号 |
| 36 | 仿真卷曲 `PageCurlGeometry`（243 行纯数学 + 三道阴影 + `minDurationMillis = base*0.25`） | `PageCurlGeometry.kt` | 未做，挂号 |
| 37 | 九宫格点击 `actionAt` + 14 个动作分派 | `core/gesture/` | 未做，挂号 |
| 38 | 长按选区拖拽（**ArkUI 无 `awaitEachGesture`**，用 `onTouch` 原始事件自己实现） | 同上 | 未做，挂号 |
| 39 | 音量键/键盘翻页（`isPrevKey` / `isNextKey` + `keyPageDebounce`） | `ReadBookController.kt:3136` | 未做，挂号 |
| 40 | 滚动模式惯性（**ArkUI 无 spline decay**，自己积分） | `core/animation/ReaderScrollPolicy.kt` | 未做，挂号 |

### 4.5 菜单（41–50）

| # | 待办 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 41 | `ReadBookMenuState` 三级栈（`routeStack` 8 项 `ReadBookMenuRoute`） | `ReadBookContract.kt:50` | 未做，挂号 |
| 42 | `withMenuRoute(route, replaceTop, resetStack)` 三种语义 | 同上 | 未做，挂号 |
| 43 | 面板几何：`fraction = ReadAloud ? 0.92 : 0.64` / `dialogWidth = min(w-48, 560)` | `ReadBookMenuBar.kt:354` | 未做，挂号 |
| 44 | 导航栏高度防抖（当前值 > 0 才更新缓存） | 同上 | 未做，挂号 |
| 45 | 拖动降透明度（`dragMenuAlpha = min(alpha, 30)` + `tween(200)`） | 同上 | 未做，挂号 |
| 46 | `menuHiddenBySheet` 撑住面板不销毁 + 绘制层位移（距离 = **整屏高**） | 同上 | 未做，挂号 |
| 47 | 进出场：整块面板高度位移 + 淡入淡出，无额外缓动 | `ReaderMenuPrimitives.kt` | 未做，挂号 |
| 48 | 顶栏（`ReadBookMenuBarTitle.kt` 1,014 行）：胶囊 / 书名 / 章名 / 进度条 / `MAX_TITLE_BAR_ACTIONS = 6` | `ReadBookMenuBarTitle.kt` | 未做，挂号 |
| 49 | 底栏（`ReadBookMenuBarBottom.kt` 461 行）：浮动图标行 / 按钮行 / 滑块区 168dp / 亮度竖条 | `ReadBookMenuBarBottom.kt` | 未做，挂号 |
| 50 | `ReadMenuActionDefs` 唯一注册表（22 + 11 + 28 项 + `isReadMenuActionApplicable` 八条） | `ReadMenuActionDefs.kt` | 未做，挂号 |

### 4.6 十二个 sheet（51–56）

> 只做这 12 个：`MoreActions` / `BookNavigation` / `PageAnim` / `EyeProtection` / `FontSelect` / `UnderlineConfig` / `ShadowSet` / `BgTextConfig` / `TextSelectMenuConfig` / `ClickActionConfig` / `PageKeyConfig` / `Bookmark`。
> 其余 34 个挂 T8b（设置类）/ T8c（AI 与朗读）。

| # | 待办 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 51 | `sheetStack` 容器 + `withSheet` 同类复用语义 | `ReadBookContract.kt` | 未做，挂号 |
| 52 | `MoreActions`（28 项二级菜单 + 开关类条目） | `sheet/MoreActionsSheet.kt` | 未做，挂号 |
| 53 | `BookNavigation` 抽屉（目录/书签/笔记三 tab + `initialTab`） | `sheet/ReaderBookSheet.kt` | 未做，挂号 |
| 54 | `PageAnim` / `FontSelect` / `UnderlineConfig` / `ShadowSet` | `sheet/` | 未做，挂号 |
| 55 | `EyeProtection` / `BgTextConfig` / `TextSelectMenuConfig` / `ClickActionConfig` / `PageKeyConfig` | `sheet/` | 未做，挂号 |
| 56 | `Bookmark`（`editPos` 语义） | `sheet/BookmarkSheet.kt` | 未做，挂号 |

### 4.7 无障碍与内容避让（57–58）

| # | 待办 | 上游位置 | 状态 |
| --- | --- | --- | --- |
| 57 | 画布上叠不可见可聚焦节点，报 `page.text` + 三个自定义动作（上一页/下一页/加书签） | `core/accessibility/ReaderAccessibilityPolicy.kt` | 未做，挂号 |
| 58 | 内容避让：**忽略可见性采样**（页面创建时一次 + 只在窗口尺寸/折叠变化时重采） | `ReaderContentAvoidancePolicy.kt` | 未做，挂号 |

### 4.8 挂号到别处（59–66）

| # | 待办 | 上游位置 | 挂号去向 |
| --- | --- | --- | --- |
| 59 | AI 四 sheet（`AiTextClean` / `AiTextRewrite` / `AiRewritePresetConfig` / `ChapterSummary`）+ `ReadAiDelegate` 1,431 行 | `sheet/` + `ReadAiDelegate.kt` | T8c |
| 60 | 朗读相关（`ReadAloudConfig` / `RoleCast` / `BgmScene` / `BgmSceneTable` / `AiCastDialog`）+ `ReadAloudDelegate` 676 + `ReadAloudCastDelegate` 617 | 同上 | T8c |
| 61 | `ReadStyleDelegate` 638 行 + 阅读样式方案导入导出 | `ReadStyleDelegate.kt` | T8b |
| 62 | `HighlightRuleDelegate` 386 行 + 高亮规则导入导出 | `HighlightRuleDelegate.kt` | T8b |
| 63 | `ContentEditDelegate` 267 行 + `ContentEdit` sheet | `ContentEditDelegate.kt` | T8b |
| 64 | 换源（`ChangeBookSource` / `ChangeChapterSource`）+ 书源登录/付费 | `sheet/` | T6 / 后端阶段 |
| 65 | 下载（`Download` / `AudioDownload` / `PreDownloadConfig`） | `sheet/` | T6 / 后端阶段 |
| 66 | `AppLog` / `Charset` / `SimulatedReading` / `EffectiveReplaces` / `ContentProcesses` / `TextProcessing` / `Marking` / `MoreConfig` / `InfoConfig` / `Dict` / `Photo` | `sheet/` | T8b |

### 4.9 配套资产（67–72）

| # | 待办 | 来源 | 状态 |
| --- | --- | --- | --- |
| 67 | 阅读页全部中文文案（约 180 条） | `docs/research/COPY-ASSETS.md` | 未做，挂号 |
| 68 | 22 个按钮图标（`ReadBookButtonIds` 全部）+ 11 个顶栏专属图标 | MD3 `Icons.AutoMirrored` 对照表 | 未做，挂号 |
| 69 | 五档字号 / 三档行距 / 两种字体的默认值常量 | `ReadStyleDelegate.kt` | 未做，挂号 |
| 70 | 九宫格默认配置（`ReaderTapActionGrid` 默认值） | `ReadSettings.kt` | 未做，挂号 |
| 71 | 六档翻页动画的中文名（封面/滑动/仿真/滚动/淡入/无） | `ReadSettings.kt` | 未做，挂号 |
| 72 | 页眉页脚 21 项乱序表 `READ_INFO_TIP_VALUES` | `ReadSettings.kt` | 未做，挂号 |

---

## 五、实现规格

### 5.1 五个阶段（不许跳）

56,832 行不可能一次做完。分五阶段，**每阶段结束都必须能上机看见东西**，前阶段不通过不许开下一阶段。

| 阶段 | 做什么 | 判据 | 预估 |
| --- | --- | --- | --- |
| **P1 单页静态正文** | 数据模型 + 分页器 + 画布，只画一页纯文字（无页眉页脚、无图片、无翻页动画） | 上机能看见第一章第一页，字数与上游同一屏一致 | 最大 |
| **P2 翻页** | 四槽窗口 + 六档动画 + 九宫格点击 + 章节边界 | 左右滑、点击、跨章都对 | 中 |
| **P3 菜单** | 顶栏 + 底栏 + 八个二级路由 + 主面板 | 点中间出菜单、进二级路由、返回正确 | 大 |
| **P4 十二个 sheet** | 见 4.6 | 每个都能开能关，`sheetStack` 复用语义对 | 中 |
| **P5 页眉页脚 + 图片 + 无障碍 + 避让** | `ReaderTipRow` + 图片元素 + 无障碍节点 + 忽略可见性避让 | 开关菜单文字不跳、读屏能读 | 中 |

**P1 的验收数字必须复跑**：取 MD3 同一个测试文本（建议第一章前 3,000 字），两侧用同样的视口宽高 / 字号 / 行距 / 内边距，**页数与每页首字偏移必须一致**。不一致就是分页器抄错了，不是「差不多」。

### 5.2 文件结构

```
entry/src/main/ets/
  reader/
    model/
      ReaderPage.ets            // ReaderPage + ReaderPageId + ReaderRect + ReaderPageWindow
      ReaderElement.ets         // 9 子类 sealed 等价物（用 abstract class + 判别字段）
      ReaderTextStyle.ets       // 20 字段 + ReaderTextBackgroundImage 九宫格
      ReaderDecoration.ets      // ReaderTipRow / ReaderTipVisual / ReaderBookmarkBadge
    layout/
      ChineseLineBreaker.ets    // 五 Mode + safeBreakStart（可逐字搬）
      ReaderPaginator.ets       // PaginationConfig + PaginationSession
      ReaderChapterBlockMeasurer.ets
    navigation/
      ReaderPageNavigator.ets   // 四槽窗口 + 邻章占位
    gesture/
      ReaderTapAction.ets       // 14 项 + 九宫格
    animation/
      ReaderPageTransition.ets  // 六档纯数学
      PageCurlGeometry.ets      // 仿真卷曲（P2 之后再做，可先留桩）
    draw/
      ReaderCanvasRenderer.ets  // 3,747 行的 ArkTS 版（本任务最大单文件）
      ReaderTextPainter.ets     // 文字绘制
      ReaderNinePatchPainter.ets// 九宫格
      ReaderTipPainter.ets      // 页眉页脚
      ReaderDrawCache.ets       // 绘制缓存分层
    menu/
      ReaderMenuBar.ets         // 三层容器
      ReaderMenuTitleBar.ets
      ReaderMenuBottomBar.ets
      ReaderMenuActionDefs.ets  // 唯一注册表
    sheet/
      ...12 个 sheet
    ReaderPage.ets              // 页面本身（NavDestination 的目的地）
    ReaderStore.ets             // 状态容器（对齐 UiState）
    ReaderOrchestrator.ets      // 对齐 ReadBookController：谁该重排 / 谁只重绘
```

**为什么 `reader/` 而不是 `pages/`**：与阅读器工程把 840 行纯逻辑 `LocalReaderPaginator.ets` 放错目录的教训对齐 —— 纯逻辑与页面分离，纯逻辑目录里不许出现 `@Component`。

### 5.3 数据层怎么落（ArkTS 没有 sealed interface）

上游 `sealed interface ReaderElement` 9 子类，ArkTS 用「基类 + `kind` 判别字段」：

```typescript
export enum ReaderElementKind { TEXT, IMAGE, REVIEW, ACTION, ROLE_CAST, BGM_SCENE, SPACER, PARAGRAPH_MARKER, RULE }

export abstract class ReaderElement {
  kind: ReaderElementKind = ReaderElementKind.TEXT;
  bounds: ReaderRect = new ReaderRect(0, 0, 0, 0);
}

export class ReaderTextElement extends ReaderElement {
  // 必须重声明并赋初值：ArkTS 的 @State 对 class 实例字段变更才触发刷新
  kind: ReaderElementKind = ReaderElementKind.TEXT;
  baselinePx: number = 0;
  value: string = '';
  style: ReaderTextStyle = new ReaderTextStyle();
  selected: boolean = false;
  emphasized: boolean = false;      // 标题行为 true
  readAloud: boolean = false;
  searchResult: boolean = false;
  emphasisUnderline: ReaderEmphasisUnderline | null = null;
  link: string | null = null;
  markingId: string | null = null;
  chapterPosition: number = 0;
  paragraphIndex: number = -1;
  backgroundFrameTopPx: number = 0;
  backgroundFrameBottomPx: number = 0;
  backgroundFrameLeftPx: number = 0;
  backgroundFrameRightPx: number = 0;
  continuesBackgroundRun: boolean = false;
}
```

**五条硬规矩**：

1. **所有类必须是 `class` 不是 `interface`**，且每个字段都给初值。ArkTS 的 `@State` 对 `interface` 实例的字段变更不触发刷新（T3 已踩过：`BookShelfItem` 用 class）。
2. **不用 `as` 强转做类型收窄**。`element.kind === ReaderElementKind.TEXT` 之后要拿到 `value`，用 `instanceof ReaderTextElement`（ArkTS 支持），或用辅助函数 `asText(el): ReaderTextElement | null`。
3. **`ReaderTextStyle` 的 20 个字段一个都不许省**。省掉的字段在 P3 做样式面板时会全部回来，那时改签名要重排整个画布。
4. **`ReaderRect` 用 class 不用 interface**，且 `contains` / `offsetY` 写成方法而不是独立函数。
5. **数字字段全部 `number`，不用 `Float` / `Int`**。ArkTS 只有 `number`（double）。上游 `Float` 的取整点要显式 `Math.round` / `Math.floor` 保留，不许让 double 精度悄悄替你做决定。

### 5.4 画布（本任务最大的技术决策）

**问题**：上游 `ReaderCanvasSurface.kt` 3,747 行，用 `android.graphics.Canvas` + `StaticLayout` 逐元素绘制。ArkUI 有两个入口：

| 方案 | 做法 | 优点 | 缺点 |
| --- | --- | --- | --- |
| **A：`DrawingRenderingContext`** | `Canvas(this.drawingCtx)`，在 `onReady` 里拿 `drawingCtx.canvas` 画 `drawing.Canvas` | 与上游 `android.graphics.Canvas` **API 几乎一一对应**（`drawRect` / `drawTextBlob` / `save` / `restore` / `clipRect` 同名）；重绘由 `drawingCtx.invalidate()` 触发，**不走 ArkUI 的 diff** | 单位模式设定后不可改，必须一开始就 `LengthMetricsUnit.PX`；**两个 Canvas 不能共享一个 context** |
| **B：`CanvasRenderingContext2D`** | `Canvas(this.ctx2d)` + `ctx2d.fillText` | 更熟，文档多 | **没有 `drawTextBlob`**，只有 `fillText`；没有 `TextBlob`；`save/restore` 有但裁剪语义不同；**每次 `fillText` 都是一个独立字形布局，一页 800 个 cluster 会有明显开销** |

**结论：用 A（`DrawingRenderingContext`）**。理由：上游是「分页器算好坐标、画布按坐标画」，这个结构只有 `drawing.Canvas` 能一对一对上。

**A 方案的四个必做动作**：

```typescript
private ctx: DrawingRenderingContext =
  new DrawingRenderingContext(LengthMetricsUnit.PX);   // ① px 模式必须显式给，之后改不了

Canvas(this.ctx)
  .width('100%').height('100%')
  .onReady(() => {
    // ② 首次绘制在 onReady 之后才安全：此时 ctx.size 已有值
    this.redraw();
  })

private redraw(): void {
  const c = this.ctx.canvas;              // ③ 每帧重新取，不缓存 canvas 对象
  c.save();
  c.clipRect(0, 0, this.ctx.size.width, this.ctx.size.height);
  this.renderer.draw(c, this.page, this.pageWindow);
  c.restore();
  this.ctx.invalidate();                  // ④ 主动触发重绘，不等状态 diff
}
```

**文字绘制的两个子方案**：

| 子方案 | 做法 | 何时用 |
| --- | --- | --- |
| **A1：逐 cluster `drawTextBlob`** | 每个 `ReaderTextElement` 一个 `TextBlob`（`TextBlob.makeFromString`），按 `(x, baselinePx)` 画 | **与上游一一对应**：上游就是一 cluster 一个 Text 元素，坐标是分页器算的。选这个 |
| **A2：整行 `Paragraph.paint`** | 一行建一个 `ParagraphBuilder`，`layoutSync` 后 `paint` | 只在 justify 拉伸时更准；但**每个 cluster 的独立高亮/下划线/背景框就没了** |

**选 A1**。理由：`ReaderTextElement` 是**逐 cluster** 的，每 cluster 可能带不同的 `style`（命中高亮、背景框、链接色、朗读高亮），A2 会把它们压平成一行一个样式。

**A1 的两个性能坑（必须提前处理）**：

1. **`TextBlob` 要缓存，不能每帧重建**。`ReaderTextElement` 的 `value + style` 不变时 blob 可复用。缓存键用 `${value}|${fontSize}|${colorArgb}|${fontWeight}|${italic}`，LRU 上限按「一屏 cluster 数 × 4 页」算（约 3,000 条）。
2. **同一样式的连续 cluster 要合并成一次 `drawTextBlob`**。分页器出的 cluster 顺序是连续的，同行同样式的一整段可以拼成一个 blob（`TextBlob.makeFromString` 接受整串），**这是把 800 次绘制压到 40 次的关键**。合并的判据：相邻、同行（`baselinePx` 相同）、`style` 全等、`x` 连续（`prevX + prevWidth + letterSpacing === x`）。

### 5.5 分页器怎么搬

**这一块是本任务唯一可以「逐字翻译」的部分**：`core/` 53 文件 6,858 行**零 Compose**，只有 Kotlin 集合操作和算术。

翻译顺序（每步都能单独跑通）：

1. `ReaderRect` / `ReaderPageId` / `ReaderTextStyle` / `ReaderElement` —— 纯数据
2. `ChineseLineBreaker` —— **先写它，写完全套单元测试**。35 个收标点、18 个开标点、五个 Mode、`safeBreakStart` 的三层回退，一个字符都不许改
3. `ReaderPaginator` —— `addParagraph` 的 13 步按注释顺序写，**注释一起抄过来**
4. `ReaderChapterBlockMeasurer` —— 流式 `add` 覆盖在 ArkTS 里做不到（不能覆盖数组的 push），改成回调 `onBlock` 逐个吐
5. `ReaderPageNavigator` —— 纯函数，最后写

**Kotlin → ArkTS 的六个翻译坑**：

| Kotlin | ArkTS | 说明 |
| --- | --- | --- |
| `data class` 自动 `copy()` | 手写 `copyWith(patch: Partial<X>)` 或逐字段构造 | ArkTS 没有 `copy` |
| `listOf / mutableListOf` | `[]` + `push` | |
| `firstOrNull { }` | `find` / 手写循环 | |
| `coerceIn(a, b)` | `Math.min(Math.max(v, a), b)` | **写个工具函数 `coerceIn`，别每处手写** |
| `require(x)` | `if (!x) { throw new Error(...) }` | |
| `StringBuilder` | `string[]` + `join('')` | ArkTS 有 `string` 拼接但大循环会退化 |

**`IntArray` / `FloatArray` 怎么办**：`ChineseLineBreaker` 用 `IntArray` 存 `lineStarts`、`FloatArray` 存 `widthsPx`。ArkTS 用 `number[]`。**这会慢一点但正确性不变**；如果实测卡顿，再考虑 `Float32Array`（ArkTS 支持 TypedArray）。

---

### 5.6 编排怎么落（对齐 `ReadBookController` 3,355 行）

**不要写一个 3,000 行的 `ReaderStore`。** 上游把「状态」和「谁该重排」分成两个东西：

- `ReadBookViewModel`（2,749 行）= 状态 + 17 个 delegate（6,708 行）
- `ReadBookController`（3,355 行）= **渲染编排**，不进状态

ArkTS 对应：

| 上游 | 本项目 | 规模预估 |
| --- | --- | --- |
| `ReadBookViewModel` | `ReaderStore`（`@Observed` class + `AppStorage` 暴露） | 800–1,000 行 |
| 17 个 delegate | **只做 6 个**：`ContentProcess`（内容处理）/ `Marking`（划线）/ `Bookmark`（书签）/ `Load`（章节装载）/ `ButtonConfig`（按钮配置）/ `ConfigUpdate`（配置分派） | 合计 1,200 行 |
| `ReadBookController` | `ReaderOrchestrator` | 1,000–1,400 行 |

**`ReaderOrchestrator` 的职责边界（照抄上游）**：

1. **页窗发布**：`publishReaderPageWindow` / `publishStreamedReaderWindow` —— 决定当前/上一/下一/下下四槽分别是什么页
2. **分页调度**：`scheduleAdjacentReaderChapterPagination` —— 只给相邻章排队，不给自己排队
3. **图片缓存**：`readerImageCacheKey` / `cancelReaderImageLoadsExcept` —— 只留可见页的图，其余取消
4. **翻页**：`completeComposePageTurn` / `crossComposeChapterBoundary` —— 章节边界要跨章取页
5. **配置分派**：`ConfigUpdateAction` 16 项 —— **这是「谁该重排、谁只重绘」的唯一判据所在地**

**第 5 条是本任务最容易做错的地方**。16 个动作分三类，抄错就是「改个颜色整章重排」：

| 类别 | 动作 | 后果 |
| --- | --- | --- |
| **只重绘** | `UpdateSystemUi` / `UpdateBackground` / `UpdateBackgroundAlpha` / `InvalidateTextPage` / `UpdatePageAnim` | 不动布局，只 `invalidate()` |
| **重排当前章** | `UpdateStyle` / `UpdateLayout` / `UpdateChapterStyle` / `RelayoutContent` / `UpdatePageSlopSquare` | 当前章重分页，邻章作废 |
| **整书重排** | `RebuildWholeBookPageIndex` / `UpdateWholeBookPageDemand` | 全部分页结果作废 |
| **重新取内容** | `ReloadContent` / `UpdateContent` | 重跑书源规则 |
| **其他** | `RefreshInlineImages` / `SubmitRenderTask` | 见下 |

**`RefreshInlineImages` 只给样式方案/预设切换用**（load-bearing，逐字）：「仅样式方案/预设切换使用；**单项颜色修改对齐旧 View，不带本动作**——旧 View 只有事件 5（重跑书源规则），没有『删缓存重下』」。

**页眉页脚的时钟电量走旁路**（load-bearing，逐字）：「页眉页脚要烘进 decoration 的时钟与电量：只有 `ReadBookController` 直读，刷新由 `ReadBookEffect.UpTime` / `UpBattery` 重发页窗驱动。**不进 uiState——一次广播就重组整屏。**」→ ArkTS 侧：`ReaderOrchestrator` 持有 `pageTime: string` / `pageBatteryPercent: number` 两个普通字段（**不是 `@State`**），定时器直接改字段后调 `invalidate()`。

### 5.7 菜单怎么落

**三层结构照抄**：主面板 → 八个二级路由 → 十二个 sheet。

```typescript
// 第二级栈：与页面栈无关，只活在菜单内部
export class ReaderMenuState {
  visible: boolean = false;
  routeStack: ReaderMenuRoute[] = [ReaderMenuRoute.MAIN];
  get currentRoute(): ReaderMenuRoute { return this.routeStack[this.routeStack.length - 1]; }
  get canNavigateBack(): boolean { return this.routeStack.length > 1; }
}
```

**面板容器用一个 `Stack` + 三个 `if` 分支**，不要用 `Navigation` / `Tabs`（会引入自己的一套栈）：

```typescript
Stack({ alignContent: Alignment.Bottom }) {
  // ① 遮罩层
  if (this.menu.visible) {
    Column()
      .width('100%').height('100%')
      .backgroundColor('#00000000')
      .transition(TransitionEffect.OPACITY)
      .onClick(() => this.closeMenu())
  }
  // ② 顶栏（dialogLikeRoute 时隐藏）
  if (this.menu.visible && !this.isDialogLikeRoute()) {
    this.TitleBar()
      .transition(TransitionEffect.OPACITY.combine(
        TransitionEffect.translate({ y: -100 }).animation({ duration: 250 })))
  }
  // ③ 底面板
  if (this.menu.visible) {
    this.Surface()
      .transition(TransitionEffect.OPACITY.combine(
        TransitionEffect.translate({ y: 200 }).animation({ duration: 250 })))
  }
}
.width('100%').height('100%')
.hitTestBehavior(this.menu.visible ? HitTestMode.Default : HitTestMode.Transparent)
```

**六个必须照抄的几何量**（见 2.13）：

```typescript
// ① 高度上限：朗读路由单独抬高
const fraction: number = this.menu.currentRoute === ReaderMenuRoute.READ_ALOUD ? 0.92 : 0.64;
const maxHeightVp: number = this.windowHeightVp * fraction;

// ② 弹窗宽度
const dialogAvailableVp: number = this.screenWidthVp - 48;
const dialogWidthVp: number = Math.min(dialogAvailableVp, 560);

// ③ 悬浮边距
const floatingHorizontalMargin: number = this.isFloating ? 16 : 0;
const floatingBottomMargin: number = this.isFloating ? 16 + this.navBarHeightVp : 0;

// ④ 拖动降透明度
const menuSurfaceAlpha: number = coerceIn(this.menuConfig.readMenuBlurAlpha, 0, 100);
const dragMenuAlpha: number = Math.min(menuSurfaceAlpha, 30);

// ⑤ 展开态填充下限
const bottomBarFillAlpha: number = Math.max(menuSurfaceAlpha / 100, 0.85);

// ⑥ 圆角
const bottomTopCorner: number = (this.expanded && !this.isFloating) ? 24 : 0;
```

**导航栏高度必须防抖**（照抄上游，注释逐字）：「旋转 / 三键↔手势过渡期 `navigationBars` 会读到 0」：

```typescript
@State navBarHeightVp: number = 0;
private lastValidNavBarVp: number = 0;

private onAvoidAreaChange(area: window.AvoidArea): void {
  const v: number = px2vp(area.bottomRect.height);
  if (v > 0 && v !== this.lastValidNavBarVp) {
    this.lastValidNavBarVp = v;
  }
  this.navBarHeightVp = v > 0 ? v : this.lastValidNavBarVp;   // 读到 0 时用上次有效值
}
```

**面板内边距不许用 `safeAreaPadding` 的 safeDrawing 口径**（load-bearing，逐字）：「它含 IME：键盘弹起时底部内边距会变成键盘高度，而面板高度又被 maxHeight 钉住 ⇒ 内容整体被顶上去（表现为『弹窗飞顶』）。用 systemBars ∪ displayCutout（= safeDrawing 去掉 IME）：**面板永远不因键盘避让**。」

ArkTS 侧：用 `window.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM)` + `TYPE_CUTOUT` 自己加，**不要** `.expandSafeArea`（它按组件真实安全区算，会含 IME）。

**编辑面板期间不销毁面板**：`menuHiddenBySheet` 为 true 时保持 `visible` 为 true，只把整个面板 `.translate({ y: screenHeightVp })` 移出屏外（**距离取整屏高，不是面板自身高度**），并用 `animateTo` 过渡。这样面板不重建、尺寸位置一字节不动。

### 5.8 十二个 sheet 的实现口径

**统一容器**（照抄 `sheetStack` 语义）：

```typescript
withSheet(sheet: ReaderSheet | null): void {
  if (sheet === null) { this.sheetStack = []; return; }
  // 同类 sheet 复用：先截断到它上次出现的位置，再放进去
  let existing: number = -1;
  for (let i = this.sheetStack.length - 1; i >= 0; i--) {
    if (this.sheetStack[i].kind === sheet.kind) { existing = i; break; }
  }
  const parents: ReaderSheet[] = existing >= 0 ? this.sheetStack.slice(0, existing) : this.sheetStack;
  this.sheetStack = parents.concat([sheet]);
}
```

| sheet | 关键点 |
| --- | --- |
| `MoreActions` | 28 项，列表 + 开关两类；`applicable` 复用 `isReadMenuActionApplicable`，**不许写第二份判定** |
| `BookNavigation` | 三 tab（目录/书签/笔记）+ `initialTab`；目录用 `List` + `LazyForEach` |
| `PageAnim` | 六档单选，落盘值 ordinal |
| `FontSelect` | 字体列表 + 自定义字体路径选择 |
| `UnderlineConfig` | 模式 / 颜色 / 粗细 / 偏移 / 虚线段长 |
| `ShadowSet` | 颜色 / 半径 / dx / dy |
| `BgTextConfig` | 九宫格 14 字段全暴露 |
| `TextSelectMenuConfig` | 选中菜单项排序与开关 |
| `ClickActionConfig` | 九宫格 9 格 × 14 选项 |
| `PageKeyConfig` | 音量键 / 键盘映射 |
| `Bookmark` | `editPos = -1` 表示新建，否则编辑 |
| `EyeProtection` | 开关 / 强度 / 自动夜间 / 定时；遮罩层 `.blendMode(BlendMode.MULTIPLY)` + `hitTestBehavior(HitTestMode.None)` |

### 5.9 无障碍（画布必须自己补）

画布是纯绘制，读屏读不到任何东西。上游 `ReaderAccessibilityPolicy` 全文 22 行，只给出「这一页该报什么」。ArkUI 侧：

```typescript
Stack() {
  Canvas(this.ctx).width('100%').height('100%').onReady(() => this.redraw())
  // 叠一个不可见但可聚焦的节点：读屏走它，视觉走画布
  Column()
    .width('100%').height('100%')
    .opacity(0)                          // 不可见
    .accessibilityLevel('yes')           // 可被读屏聚焦
    .accessibilityText(this.currentPageText)
    .accessibilityGroup(true)
    .accessibilityActions([
      { name: '上一页', action: () => this.turnPrevious() },
      { name: '下一页', action: () => this.turnNext() },
      { name: '加书签', action: () => this.toggleBookmark() }
    ])
}
```

**`opacity(0)` 不会让节点从无障碍树消失**（与 `visibility(Hidden)` 不同），这是唯一能同时满足「看不见」和「读得到」的组合。**必须上机用读屏实测**，模拟器 + TalkBack 能验。

### 5.10 已知会撞的坑

| # | 现象 | 原因 | 处置 |
| --- | --- | --- | --- |
| 1 | 画布全黑 / 什么都不画 | `DrawingRenderingContext` 没 `invalidate()`，或 `paint` 前没 `layoutSync` | 每次重绘末尾必调 `invalidate()`；文字必须先 `layoutSync(width)` 再 `paint` |
| 2 | 文字位置整体偏移 | `DrawingRenderingContext` 默认单位是 vp 不是 px | 构造时显式 `new DrawingRenderingContext(LengthMetricsUnit.PX)`，**设定后改不了，要重建组件** |
| 3 | 点击翻页阈值手感不对 | `PanGesture` 默认阈值约 5vp，上游是 8dp | 用 `PanGesture({ distance: 8 })` 显式给；汇报里写明「与系统触摸阈值设置不同步」 |
| 4 | 开菜单时文字跳动 / 整章重排 | 避让用了 `avoidAreaChange` 的瞬时值 | 按 2.12：页面创建时采样一次，只在窗口尺寸/折叠变化时重采 |
| 5 | 面板顶部一条带子晚出 | 面板被 `if` 销毁重建 | 按 5.7：`menuHiddenBySheet` 期间保持 visible，只做 `translate` |
| 6 | 键盘弹起时面板飞顶 | 内边距用了含 IME 的 safeDrawing | 按 5.7：systemBars ∪ displayCutout，自己去 IME |
| 7 | 同类 sheet 叠两层 | `withSheet` 没做截断复用 | 按 5.8：`slice(0, existing)` 再 concat |
| 8 | 一页 800 个 cluster 卡顿 | 逐 cluster 画且每次重建 `TextBlob` | 按 5.4：同段合并 + blob LRU 缓存 |
| 9 | `@State` 改了页面不刷新 | 数据类是 `interface` 不是 `class` | 按 5.3：全用 class + 每字段给初值 |
| 10 | 九宫格背景图糊成一团 | 没关位图滤波 | `Brush.setAntiAlias(false)` + 按源图整像素对齐 |
| 11 | `layoutWithConstraints` 编译报错 | 它是 @since 24 @stagemodelonly，基线 6.0.0(20) 没有 | 只用 `layoutSync(width)` |
| 12 | 菜单背后没有模糊 | HDS 材质挂不到 `NavDestination` | 用 `.backgroundBlurStyle(BlurStyle.COMPONENT_ULTRA_THICK)`，**汇报里说明与 Compose haze 不同** |

---

## 六、验收判据

> 每条都要能复跑。**「看起来对」不算通过。**

### 6.1 分页正确性（P1，最重要）

| # | 判据 | 怎么验 |
| --- | --- | --- |
| 1 | 同一文本、同一视口、同一字号行距内边距下，**页数与每页首字偏移与 MD3 完全一致** | 在 MD3 侧写一个临时单测打印 `pages.map { it.text.take(1) }` 与 `pages.size`；本项目侧打印同样两份，逐行 diff。**不一致就是分页器抄错，不许写「基本一致」** |
| 2 | `ChineseLineBreaker` 的 35 个收标点 / 18 个开标点，每个都有单测 | 把两个集合逐字抄成两个数组，对每个字符构造一行刚好装不下的文本，断言断点位置 |
| 3 | 五个 Mode 每个都有单测：NORMAL / PULL_PREVIOUS / HANG / REWIND / 同行同标点连打 | 构造对应用例。HANG 的判据：行宽**允许超过** contentWidth |
| 4 | `safeBreakStart` 三层回退：`[Energy]` 不被拆成 `[E|nergy` | 直接拿上游 #2449 的用例 |
| 5 | 标点悬挂行**不换行**，下一行从悬挂字符之后开始 | 断言 `lineStarts` 递增且跳过了悬挂字符 |

### 6.2 画布（P1/P5）

| # | 判据 | 怎么验 |
| --- | --- | --- |
| 6 | 上机截图与 MD3 同页截图**逐字位置对照**（允许亚像素差，不允许整行偏移） | 两侧各截一张，叠图对比。差异 > 1px 要说明原因 |
| 7 | 一页 800 cluster 的绘制时间 < 16ms（60fps） | `console.info` 打时间戳；或 DevEco Profiler |
| 8 | `TextBlob` 缓存命中率 > 90%（连续翻页场景） | 打命中计数 |
| 9 | 九宫格背景图在 1×1 / 3×3 / 拉伸三种尺寸下**边线宽度恒为源图整像素** | 目视 + 像素级测量 |
| 10 | 自定义字体（`.ttf`）能加载且中文正常显示 | `font.registerFont` 后画一段中文 |

### 6.3 翻页（P2）

| # | 判据 | 怎么验 |
| --- | --- | --- |
| 11 | 六档动画每档都能选到且行为不同 | 逐档切换，录屏对比 |
| 12 | `release()` 阈值：拖动 < 35% 回弹、>= 35% 提交 | 慢速拖到 30% 松手应回弹 |
| 13 | 无邻页时**拖不动**（`offsetPx` 恒 0） | 在第一章第一页往右拖，页面不许动 |
| 14 | 章节边界跨章取页正确（上一章末页 / 下一章首页） | 跳章测试 |
| 15 | 九宫格 9 格每格都能配成 14 个动作中任意一个，且点击生效 | 逐格配 + 逐格点 |
| 16 | 仿真卷曲模式在 60fps 下不卡（或如实汇报掉帧） | Profiler |

### 6.4 菜单（P3）

| # | 判据 | 怎么验 |
| --- | --- | --- |
| 17 | 点中间出菜单、点遮罩关菜单 | 上机 |
| 18 | 八个二级路由进出正确，`SwitchReadMenuRoute` 是**替换栈顶**（在排版面板按返回回主菜单，不回上一个 tab） | 逐路由进 + 返回 |
| 19 | 朗读路由面板高度 92%，其余 64% | 量高度 |
| 20 | 弹窗宽度 = `min(screenW - 48, 560)` | 宽屏（平板）上量 |
| 21 | 拖动滑块时面板透明度降到 ≤30%，松手恢复 | 目视 |
| 22 | 编辑面板（`InformationConfig` / `PaddingConfig` / `ThemeList`）时**顶栏隐藏** | 进这三路由看顶栏 |
| 23 | 打开编辑面板期间面板**不重建**（顶部无带子晚出） | 录屏逐帧看 |
| 24 | 键盘弹起时面板**不飞顶** | 在有个输入框的 sheet 里弹键盘 |
| 25 | 旋转屏幕 / 三键↔手势切换时导航栏高度不跳 0 | 切换导航模式观察 |
| 26 | `MAX_TITLE_BAR_ACTIONS = 6`：顶栏超过 6 个动作时只取前 6 个 | 配 8 个动作看顶栏 |

### 6.5 sheet 与无障碍（P4/P5）

| # | 判据 | 怎么验 |
| --- | --- | --- |
| 27 | 十二个 sheet 每个都能开能关 | 逐个 |
| 28 | 同类 sheet 连开两次**不叠两层** | 点两次「目录」 |
| 29 | `MoreActions` 的 28 项按 `applicable` 过滤（本地书不出现「换源」） | 用本地 txt 书测 |
| 30 | 读屏能读出当前页全文 + 三个自定义动作 | 模拟器 + TalkBack 实测 |
| 31 | 开关菜单时正文**不重排**（文字位置一像素不动） | 开菜单前后各截一张，叠图 |

### 6.6 工程（每阶段）

| # | 判据 | 怎么验 |
| --- | --- | --- |
| 32 | `bash scripts/build.sh debug` → BUILD SUCCESSFUL，**新增 WARN 数 = 0** | 对比构建前后 WARN 计数 |
| 33 | `reader/` 目录下**零 `@Component`**（除 `ReaderPage.ets` 与 `menu/` / `sheet/`） | `grep -rn '@Component' entry/src/main/ets/reader/` |
| 34 | `reader/model` / `layout` / `navigation` / `gesture` / `animation` 五个目录**零 ArkUI import** | `grep -rn "@kit.ArkUI\|@ohos.arkui" entry/src/main/ets/reader/` 应无命中 |
| 35 | 新增代码**零中文字面量**（文案全走 `$r('app.string.xxx')`） | `grep -rnP "'[^']*[\x{4e00}-\x{9fa5}][^']*'" entry/src/main/ets/reader/` 应无命中 |
| 36 | `entry/src/main/resources/base/element/string.json` 新增条目数与 4.9 第 67 项一致 | `jq '.string | length'` |

---

## 七、汇报格式

每完成一个阶段，按这四件事汇报，**缺一条视为未完成**：

1. **改了什么**：文件清单 + 行数（`wc -l` 实测）
2. **为什么这么改**：引用本任务书的具体节号（如「按 5.4 选 A1 逐 cluster `drawTextBlob`，理由：`ReaderTextElement` 是逐 cluster 的，A2 会压平样式」）
3. **什么没改**：明确列出本阶段未触碰的部分（如「P1 不碰菜单，`menu/` 目录未创建」）
4. **什么没验**：明确列出未验证项（如「真机未验，只在模拟器 365×809vp 下跑过；平板与折叠屏未验」）

**必须附的硬证据**：

- 构建输出末尾 10 行（含 `BUILD SUCCESSFUL`）
- 上机截图（`docs/screenshots/` 下，文件名带阶段号）
- 分页对照结果（6.1 第 1 项）的逐行 diff

**禁止的汇报方式**：

- 「基本实现」「大致完成」「差不多对」
- 把「编译通过」写成「功能完成」
- 把「模拟器通过」写成「已验证」
- 拿近似结果顶替（如分页不一致时说「差异很小」）

---

## 八、只有三条真红线

> 除这三条外，**任何实现选择都允许，只要写进汇报**。不要因为「任务书没写」就不做，也不要因为「任务书写了」就不敢偏离——偏离要说明理由。

1. **不加装饰**：上游没有的视觉元素一律不加。不许给菜单面板加投影、给按钮加入场动画、给正文加渐变遮罩、给书页加纸张纹理。**「看起来更精致」不是理由。**
2. **不伪造证据**：没跑过的判据不许打勾；没上机的功能不许写「已验证」；分页对不上不许写「基本一致」；ArkUI 做不到的（3.5 三条、5.10 第 3/12 条）必须如实写进汇报，**不许用近似方案冒充并声称已还原**。
3. **上游仓只读**：`N:/HarmonyProjects/legado-with-MD3` 只读不写不 push。要验证上游行为，在 `tmp/` 下写临时脚本跑，**不许改上游一行**。

---

## 九、复跑命令与证据链

```bash
# 规模
cd /n/HarmonyProjects/legado-with-MD3/app/src/main/java/io/legado/app
wc -l ui/book/read/*.kt | tail -1                    # 24,400
wc -l ui/book/read/sheet/*.kt | tail -1              # 17,545
wc -l feature/reader/*.kt | tail -1                  # 3,853
wc -l feature/reader/core/*/*.kt | tail -1           # 6,858

# 契约规模
awk '/^sealed interface ReadBookIntent/,/^}/' ui/book/read/ReadBookContract.kt | grep -cE '^\s+(data class|data object|object|class) '   # 319
awk '/^sealed interface ReadBookEffect/,/^}/' ui/book/read/ReadBookContract.kt | grep -cE '^\s+(data class|data object|object|class) '   # 71
awk '/^sealed interface ReadBookSheet/,/^}/'  ui/book/read/ReadBookContract.kt | grep -cE '^\s+(data class|data object|object|class) '   # 46
awk '/^sealed interface ReadBookDialog/,/^}/' ui/book/read/ReadBookContract.kt | grep -cE '^\s+(data class|data object|object|class) '   # 7

# delegate 规模
wc -l ui/book/read/*Delegate.kt | sort -rn | head -20  # 合计 6,708

# 按钮池
grep -c '"' ui/book/read/ReadBookContract.kt   # 需人工核对 22 + 28

# core 零 Compose 验证（应输出 0）
grep -rl 'androidx.compose' feature/reader/core/ | wc -l
```

**证据链**：

| 证据 | 位置 |
| --- | --- |
| 上游规模与结构 | 本文第二节（复跑命令见上） |
| ArkUI 能力边界 | 本文第三节（SDK 声明文件路径已给） |
| HDS 材质能力 | `docs/research/HDS-CAPABILITY.md` |
| 官方阅读器参考 | `docs/research/OFFICIAL-READER-REFERENCE.md` |
| MD3 信息架构 | `docs/research/IA-MD3.md` |
| 文案资产 | `docs/research/COPY-ASSETS.md` |
| 导航栈口径 | `docs/tasks/T2-NAVIGATION-STACK.md` |
| 底栏 HDS 口径 | `docs/tasks/T1-HDS-FLOATING-BAR.md` |

---

## 附：不做的挂号到别处

| 项 | 挂号去向 | 理由 |
| --- | --- | --- |
| AI 四 sheet + `ReadAiDelegate` 1,431 行 | T8c | 依赖 AI 后端，本任务不接后端 |
| 朗读相关 5 sheet + `ReadAloudDelegate` 676 + `ReadAloudCastDelegate` 617 | T8c | 依赖 TTS 引擎 |
| `ReadStyleDelegate` 638 行 + 样式方案导入导出 | T8b | 设置域，与 T8 同源 |
| `HighlightRuleDelegate` 386 行 + 高亮规则导入导出 | T8b | 同上 |
| `ContentEditDelegate` 267 行 + `ContentEdit` sheet | T8b | 编辑能力属设置域 |
| 换源 / 书源登录 / 付费 | T6 + 后端阶段 | 依赖书源引擎 |
| 下载 / 音频下载 / 预下载 | T6 + 后端阶段 | 依赖下载器 |
| `AppLog` / `Charset` / `SimulatedReading` / `EffectiveReplaces` / `ContentProcesses` / `TextProcessing` / `Marking` / `MoreConfig` / `InfoConfig` / `Dict` / `Photo` | T8b | 11 个次级 sheet，本任务只做主干 |
| 真实章节内容（书源解析） | 后端阶段 | 本任务用 mock 文本 |

**这份任务书本身的边界**：只覆盖正文阅读页。书架（T3）、设置（T8）、首页（T7）、导航栈（T2）、多端（T4）各有自己的任务书。
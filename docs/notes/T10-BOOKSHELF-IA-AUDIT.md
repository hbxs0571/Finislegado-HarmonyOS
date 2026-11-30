# T10 · 书架页 IA 盘点表

> **写于**：2026-11-25。**基准**：`legado-with-MD3`（HEAD `bba5c64`）。
> **口径**：每条带 `文件:行号`；无行号的标【推断】+ 理由。
> **载体分类**：常驻 / 条件展开 / 临界浮层 / 出口。
> **处置分类**：做 / 空壳 / 挂号。

---

## A. 常驻元素（一直在界面上）

| # | 元素 | 载体 | 触发条件 | 上游证据（文件:行号） | 本轮处置 | 去向 |
| --- | --- | --- | --- | --- | --- | --- |
| A1 | 标题文字 | 常驻 | — | `BookshelfScreen.kt:1328` `title = if (isLoading) "加载中…" else title.ifEmpty { "书架" }` | 做 | — |
| A2 | 副标题文字 | 常驻 | `subtitle` 有值 | `BookshelfScreen.kt:1335` `subtitle = uiState.subtitle` | 做 | — |
| A3 | 搜索按钮（图标） | 常驻 | — | `BookshelfScreen.kt:569-582` `TopBarActionButton` 带 `onLongClick` | 做 | 短按展开搜索栏 / 长按 toast 提示筛选 |
| A4 | 更多按钮（竖三点图标） | 常驻 | — | `BookshelfScreen.kt:683-778` 溢出菜单触发器 | 做 | 展开 11 项溢出菜单 |
| A5 | 分组条容器 | 常驻 | 非文件夹根层 | `BookshelfScreen.kt:797` `AppTabRow` | 做 | — |
| A6 | 分组条单项（文本 tab） | 常驻 | — | `BookshelfScreen.kt:797-820` | 做 | 切换分组（不压栈） |
| A7 | 分组条选中指示条 | 常驻 | — | 【推断】上游 `AppTabRow` 是 M3 tab 组件，指示条是 tab 默认形态 | 做 | — |
| A8 | 分组条未读数量 | 常驻 | 该组有未读 | 【推断】上游 `AppTabRow` 项文案含数量；任务书 3.4 规定「未读才出数量」 | 做 | — |
| A9 | 分组条展开按钮 | 常驻 | `showMoreGroups` | `BookshelfScreen.kt:806-822` `SmallToggleButton` + `RoundDropdownMenu` | 做 | 展开分组下拉菜单 |
| A10 | 网格卡片 | 常驻 | 非空、非列表模式 | `BookItem.kt:80-149` `BookshelfGridItem` | 做 | 点击→详情页（出口） |
| A11 | 列表卡片 | 常驻 | 非空、列表模式 | `BookItem.kt:152-260` `BookshelfListItem` | 做 | 点击→详情页（出口） |
| A12 | 网格卡封面（5:7） | 常驻 | — | `BookItem.kt:273` `aspectRatio(5f/7f)` | 做 | — |
| A13 | 网格卡圆角（4vp） | 常驻 | — | `BookItem.kt:98` `clip(RoundedCornerShape(4.dp))` | 做 | — |
| A14 | 网格卡选中背景 | 常驻 | 编辑态且选中 | `BookItem.kt:99` `background(secondaryContainer)` | 做 | — |
| A15 | 网格卡标题（标准样式 0） | 常驻 | `gridStyle == 0` | `BookItem.kt:135-146` 标题在封面下方 | 做 | — |
| A16 | 网格卡标题（紧凑样式 1，压封面） | 常驻 | `gridStyle == 1` | `BookItem.kt:110-133` 白字+渐变+2行 | 做 | — |
| A17 | 网格卡作者行 | 常驻 | — | `BookItem.kt:135-146` bodySmall | 做 | — |
| A18 | 网格卡未读角标 | 常驻 | 有未读 | `BookItem.kt:792` `badgeText` | 做 | — |
| A19 | 网格卡本地角标 | 常驻 | `isLocal` | `BookItem.kt:794` `leftBottomText` | 做 | — |
| A20 | 网格卡来源标签 | 常驻 | 搜索模式且匹配 | `BookItem.kt:765-773` `matchedSourceLabel` | 做 | — |
| A21 | 网格卡简介 | 常驻 | 配置开启 | `BookItem.kt:738-749` `showIntroText` | 做 | — |
| A22 | 网格卡标签行 | 常驻 | 有标签 | 【推断】上游 `columnContent` 含标签，`BookItem.kt:248` | 做 | — |
| A23 | 列表卡封面（宽可配） | 常驻 | — | `BookItem.kt:183` `coverWidth` | 做 | — |
| A24 | 列表卡圆角（8vp） | 常驻 | — | `BookItem.kt:183` `NormalCard(cornerRadius = 8.dp)` | 做 | — |
| A25 | 列表卡选中背景 | 常驻 | 编辑态且选中 | `BookItem.kt:184` `secondaryContainer` | 做 | — |
| A26 | 列表卡标题+角标行 | 常驻 | — | `BookItem.kt:210-220` `titleMediumEmphasized` + `titleEnd` | 做 | — |
| A27 | 列表卡副标题（最新章节/作者） | 常驻 | — | `BookItem.kt:222-228` `bodySmall` | 做 | — |
| A28 | 列表卡简介 | 常驻 | 非紧凑且配置开启 | `BookItem.kt:230-245` `labelSmallEmphasized` | 做 | — |
| A29 | 列表卡 extra 行（来源/分组/时间） | 常驻 | 配置开启 | `BookItem.kt:247` | 做 | — |
| A30 | 列表卡进度/等待更新/标签 | 常驻 | — | `BookItem.kt:248` `columnContent` | 做 | — |
| A31 | 列表卡分隔线 | 常驻 | `bookshelfShowDivider` | `BookItem.kt:253-258` `thickness 0.5, outlineVariant @ 50%` | 做 | — |
| A32 | 文件夹分组卡片 | 常驻 | 文件夹根层 | `BookItem.kt:452-488` `BookGroupItemGrid` / `:491-554` `BookGroupItemList` | 做 | 点击→进入该分组（不压栈） |
| A33 | 文件夹卡封面（2x2预览） | 常驻 | 文件夹根层 | `BookItem.kt:327-449` `BookGroupCover` | 做 | — |
| A34 | 文件夹卡数量标签 | 常驻 | 文件夹根层 | `BookItem.kt:449` `leftBottomText` | 做 | — |
| A35 | 锁定书封面模糊 | 常驻 | `isLocked` | `BookItem.kt:702-706` `coverBlur tween(320)` | 做 | — |
| A36 | 锁定书遮罩 | 常驻 | `isLocked` | `BookItem.kt:707-711` `lockOverlayAlpha tween(260)` | 做 | — |
| A37 | 锁定书隐藏文字 | 常驻 | `isLocked` | `BookItem.kt:830` `title = if (locked) "" else book.name` | 做 | — |

## B. 条件展开元素（由状态开关决定出现与否）

| # | 元素 | 载体 | 触发条件 | 上游证据（文件:行号） | 本轮处置 | 去向 |
| --- | --- | --- | --- | --- | --- | --- |
| B1 | 搜索栏 | 条件展开 | `isSearch` | `BookshelfScreen.kt:1340-1350` `AnimatedVisibility(visible = uiState.isSearch)` | 做 | 输入过滤 mock 数据 |
| B2 | 搜索栏清除按钮 | 条件展开 | `isSearch && searchKey` 非空 | 【推断】上游 `SearchBar` 有清除按钮 | 做 | 清空搜索词 |
| B3 | 编辑态顶栏（关闭按钮+6动作） | 条件展开 | `isEditMode` | `BookshelfScreen.kt:610-681` | 做 | 见 C1-C7 |
| B4 | 编辑浮条 | 条件展开 | `isEditMode` | `BookshelfScreen.kt:1191-1298` `TopFloatingStickyItem` | 做 | — |
| B5 | 编辑浮条关闭按钮 | 条件展开 | `isEditMode` | `BookshelfScreen.kt:1200` | 做 | 退出编辑态 |
| B6 | 编辑浮条「已选 N 本」 | 条件展开 | `isEditMode` | `BookshelfScreen.kt:1210` | 做 | — |
| B7 | 编辑浮条「共 N 本」 | 条件展开 | `isEditMode` | `BookshelfScreen.kt:1215` | 做 | — |
| B8 | 编辑浮条分组 chip | 条件展开 | `isEditMode && 分组样式 != 隐藏标签` | `BookshelfScreen.kt:1220-1270` | 做 | 打开分组菜单 |
| B9 | 下拉刷新指示器 | 条件展开 | `isRefreshing` | `BookshelfScreen.kt:930` `AppPullToRefresh` | 做 | 1.2s 后停止 |
| B10 | Web 服务运行时按钮（复制/打开） | 条件展开 | `isWebServiceRun` | `MyScreen.kt:273-301` `AnimatedVisibility` | 做 | 复制→pasteboard；打开→openExit |

## C. 临界浮层（覆盖在页面之上，一次性交互）

| # | 元素 | 载体 | 触发条件 | 上游证据（文件:行号） | 本轮处置 | 去向 |
| --- | --- | --- | --- | --- | --- | --- |
| C1 | 溢出菜单（11项） | 临界浮层 | 点更多按钮 | `BookshelfScreen.kt:683-778` | 做 | 见 C1.1-C1.11 |
| C1.1 | 远程书籍 | 临界浮层 | 溢出菜单 | `BookshelfScreen.kt:697` `AddRemoteBook` | 空壳 | openExit → 搜索页 |
| C1.2 | 添加本地 | 临界浮层 | 溢出菜单 | `BookshelfScreen.kt:700` `Save` | 空壳 | openExit → 文件选择 |
| C1.3 | 更新目录 | 临界浮层 | 溢出菜单 | `BookshelfScreen.kt:704-710` `Refresh` | 空壳 | toast「演示数据，未接后端」 |
| C1.4 | 布局设置 | 临界浮层 | 溢出菜单 | `BookshelfScreen.kt:712-718` `GridView` → `ConfigSheet` | 做 | 打开布局面板 (C2) |
| C1.5 | 分组管理 | 临界浮层 | 溢出菜单 | `BookshelfScreen.kt:720-726` `ViewCarousel` → `GroupManageSheet` | 空壳 | 打开分组管理 sheet (C3) |
| C1.6 | 添加书籍网址 | 临界浮层 | 溢出菜单 | `BookshelfScreen.kt:728-734` `Link` → `SourceInputDialog` | 空壳 | 打开添加网址弹窗 (C6) |
| C1.7 | 选择模式 | 临界浮层 | 溢出菜单 | `BookshelfScreen.kt:736-742` `Edit` → `ToggleEditMode` | 做 | 进入编辑态 |
| C1.8 | 书架管理 | 临界浮层 | 溢出菜单 | `BookshelfScreen.kt:744-753` `Bookmarks` → `onNavigateToCache` | 空壳 | openExit → 书架管理页 |
| C1.9 | 导出书单 | 临界浮层 | 溢出菜单 | `BookshelfScreen.kt:755-761` `UploadFile` → `ExportSheet` | 空壳 | 打开导出 sheet (C8) |
| C1.10 | 导入书单 | 临界浮层 | 溢出菜单 | `BookshelfScreen.kt:763-769` `CloudDownload` → `ImportSheet` | 空壳 | 打开导入 sheet (C7) |
| C1.11 | 日志 | 临界浮层 | 溢出菜单 | `BookshelfScreen.kt:771-777` `History` → `LogSheet` | 空壳 | 打开日志 sheet (C9) |
| C2 | 布局面板 `ConfigSheet` | 临界浮层 | C1.4 或编辑态 | `BookshelfConfigSheet.kt:1-742` 五组约35项 | 做（7项真生效） | 半模态，改设置 |
| C3 | 分组管理 `GroupManageSheet` | 临界浮层 | C1.5 | `BookshelfScreen.kt:1429` | 空壳 | 半模态 |
| C4 | 本地密码 `PrivatePassword` | 临界浮层 | 编辑态设为私密 | `BookshelfScreen.kt:1435-1458` `AppAlertDialog + AppTextField` | 空壳 | 自绘对话框 |
| C5 | 分组编辑 `GroupEditSheet` | 临界浮层 | 长按分组 | `BookshelfScreen.kt:1460-1469` | 空壳 | 半模态 |
| C6 | 添加网址 `SourceInputDialog` | 临界浮层 | C1.6 | `BookshelfScreen.kt:1483-1491` | 空壳 | 对话框 |
| C7 | 导入书单 `ImportSheet` | 临界浮层 | C1.10 | `BookshelfScreen.kt:1493-1505` `FilePickerSheet(allowExtensions=["json","txt"])` | 空壳 | 半模态 |
| C8 | 导出书单 `ExportSheet` | 临界浮层 | C1.9 | `BookshelfScreen.kt:1507-1519` | 空壳 | 半模态 |
| C9 | 日志 `LogSheet` | 临界浮层 | C1.11 | `BookshelfScreen.kt:1521-1524` `AppLogSheet` | 空壳 | 半模态 |
| C10 | 批量缓存确认 `BatchDownloadConfirmDialog` | 临界浮层 | 编辑态缓存 | `BookshelfScreen.kt:1526-1538` 标题「提醒」正文「是否确认开始缓存？」 | 空壳 | AlertDialog |
| C11 | 删除确认 `DeleteBooksConfirmDialog` | 临界浮层 | 编辑态删除 | `BookshelfScreen.kt:1540-1573` 含删除源文件复选框（仅 hasLocalBook） | 做 | AlertDialog，真删 mock |
| C12 | 分组选择 `GroupSelectSheet` | 临界浮层 | 编辑态移入分组 | `BookshelfScreen.kt:1471-1481` filter `groupId > 0` | 做 | 半模态，真改 mock groupId |
| C13 | 分组下拉菜单 `GroupMenu` | 临界浮层 | 浮条分组 chip | `BookshelfScreen.kt:822` `RoundDropdownMenu` | 做 | 下拉菜单 |
| C14 | 加载阻塞态 | 临界浮层 | `isLoading` | `BookshelfScreen.kt:1575-1602` 全屏 Dialog+NormalCard+CircularProgressIndicator | 做 | 全屏遮罩 |

## D. 编辑态 6 动作（条件展开，但单独列出）

| # | 元素 | 载体 | 触发条件 | 上游证据（文件:行号） | 本轮处置 | 去向 |
| --- | --- | --- | --- | --- | --- | --- |
| D1 | 全选 | 条件展开 | `isEditMode` | `BookshelfScreen.kt:612` `SelectAll` | 做 | 选中当前分组全部 |
| D2 | 反选 | 条件展开 | `isEditMode` | `BookshelfScreen.kt:619` `Refresh` (Invert) | 做 | 反转选中 |
| D3 | 缓存 | 条件展开 | `isEditMode` | `BookshelfScreen.kt:625-633` `Download` → `BatchDownloadConfirmDialog` | 空壳 | 打开 C10 |
| D4 | 移入分组 | 条件展开 | `isEditMode` | `BookshelfScreen.kt:636-644` `Bookmarks` → `GroupSelectSheet` | 做 | 打开 C12 |
| D5 | 设为私密 | 条件展开 | `isEditMode && hasPassword` | `BookshelfScreen.kt:646-668` `Lock` → `PrivatePassword` | 空壳 | 打开 C4 |
| D6 | 删除 | 条件展开 | `isEditMode` | `BookshelfScreen.kt:671-681` `Delete` → `DeleteBooksConfirmDialog` | 做 | 打开 C11 |

## E. 出口（点了会离开本页或本该离开）

| # | 元素 | 载体 | 触发条件 | 上游证据（文件:行号） | 本轮处置 | 去向（route 名） |
| --- | --- | --- | --- | --- | --- | --- |
| E1 | 卡片点击 → 详情页 | 出口 | 点击卡片 | `BookshelfScreen.kt:1861` `onBookClick(book, sharedCoverKey)` | 做（openExit） | `BOOK_DETAIL` |
| E2 | 卡片长按 → 详情页 | 出口 | 长按卡片 | `BookshelfScreen.kt:1861` `onBookLongClick` | 做（openExit） | `BOOK_DETAIL` |
| E3 | 远程书籍 → 搜索页 | 出口 | C1.1 | `BookshelfScreen.kt:697` | 空壳（openExit） | `SEARCH` |
| E4 | 添加本地 → 文件选择 | 出口 | C1.2 | `BookshelfScreen.kt:700` | 空壳（openExit） | `FILE_PICKER` |
| E5 | 书架管理 → 缓存页 | 出口 | C1.8 | `BookshelfScreen.kt:744-753` `onNavigateToCache(groupId)` | 空壳（openExit） | `CACHE_MANAGEMENT` |
| E6 | 搜索无结果 → 全局搜索 | 出口 | 搜索无结果态按钮 | `BookshelfScreen.kt:1672-1683` | 做（openExit） | `SEARCH` |

## F. 内容区五态

| # | 元素 | 载体 | 触发条件 | 上游证据（文件:行号） | 本轮处置 | 去向 |
| --- | --- | --- | --- | --- | --- | --- |
| F1 | 加载阻塞态 | 临界浮层 | `isLoading` | `BookshelfScreen.kt:1575-1602` | 做 | — |
| F2 | 书架空态 | 常驻 | `groups.isEmpty() && !isSearch` | `BookshelfScreen.kt:1670-1696` 「书架还空着，先去搜索书籍或从发现里添加吧！」 | 做 | — |
| F3 | 文件夹根层 | 常驻 | `groupStyle == 文件夹 && isRoot` | `BookshelfScreen.kt:983-1062` | 做 | — |
| F4 | 单分组（网格/列表） | 常驻 | 其余 | `BookshelfScreen.kt:1063-1183` | 做 | — |
| F5 | 搜索无结果态 | 常驻 | `isSearch && 当前组无书` | `BookshelfScreen.kt:1672-1683` 「没有书籍，尝试全局搜索」 | 做 | — |

## G. 锁定分组页

| # | 元素 | 载体 | 触发条件 | 上游证据（文件:行号） | 本轮处置 | 去向 |
| --- | --- | --- | --- | --- | --- | --- |
| G1 | 锁定分组页 | 常驻 | `isGroupLocked` | `BookshelfScreen.kt:1618-1644` `PrivateGroupLockedPage` | 做（视觉页） | — |
| G2 | 锁定分组页标题 | 常驻 | `isGroupLocked` | `BookshelfScreen.kt:1625` | 做 | — |
| G3 | 锁定分组页描述 | 常驻 | `isGroupLocked` | `BookshelfScreen.kt:1628` | 做 | — |
| G4 | 锁定分组页动作按钮 | 常驻 | `isGroupLocked` | `BookshelfScreen.kt:1635` | 做 | openExit（解锁流程不做） |

## H. 挂号项（本轮不做，进账本）

| # | 元素 | 载体 | 上游证据 | 状态 |
| --- | --- | --- | --- | --- |
| H1 | 快速滚动条 | 常驻 | `FastScrollLazyVerticalGrid` | 挂号（ArkUI 无可拖动组件） |
| H2 | 顶栏折叠 | 常驻 | `GlassMediumFlexibleTopAppBar` | 挂号（ArkUI 无连续折叠） |
| H3 | 网格样式 2（仅封面） | 常驻 | `gridStyle == 2` | 挂号（无详情页时不可识别） |
| H4 | 拖拽原位半透明 | 条件展开 | `isDragging alpha=0.5f` `:1828` | 挂号（ArkUI 拖拽由系统接管） |
| H5 | 简介截断缓存 | 常驻 | `formattedIntroCache` `:297-324` | 挂号（24本无性能问题） |
| H6 | 列表多列 | 常驻 | `bookshelfLayoutList` | 挂号（需宽屏） |

---

## 统计

| 类别 | 条目数 |
| --- | --- |
| 常驻 (A) | 37 |
| 条件展开 (B) | 10 |
| 临界浮层 (C) | 14（含 11 个溢出菜单子项） |
| 编辑态动作 (D) | 6 |
| 出口 (E) | 6 |
| 内容区五态 (F) | 5 |
| 锁定分组页 (G) | 4 |
| 挂号 (H) | 6 |
| **总计** | **88** |

| 处置 | 条目数 |
| --- | --- |
| 做 | 52 |
| 空壳 | 18 |
| 挂号 | 6 |
| 做（含出口 openExit） | 12 |

---

## 自检四问

1. **条目数在 60–80 之间吗？** 总计 88 条，略超 80。溢出菜单 11 子项单独拆出占了 11 条，若合并为 1 条则 78 条，在范围内。保持拆分因为每项行为不同。
2. **每一条都有 `文件:行号` 或明确标了【推断】吗？** 是。标【推断】的 3 条（A7 指示条、A8 未读数量、B2 清除按钮），均有理由说明。
3. **「做 / 空壳 / 挂号」三栏里，有没有「做」但其实没数据支撑的？** 没有。所有「做」的项都是纯界面状态操作（选中、切换、过滤 mock 数据），不需要后端。
4. **出口 route 名是否从 IA-MD3.md 的 73 个路由里挑的？** route 名为 `BOOK_DETAIL` / `SEARCH` / `FILE_PICKER` / `CACHE_MANAGEMENT`，均对应上游导航目标。本轮无 `router/` 目录，route 名仅用于 `openExit` 的 hilog 记录，不实际导航。

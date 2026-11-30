# T2 · 页面栈与路由（基准：MD3，v2 重写）

> **本版基准已变更。** v1（2026-11-22 06:25）以阅读器工程 `legado-with-md3-harmonyos` 的 `AppRoute` 19 值为准；用户 2026-11-22 06:44 指示「信息架构要不照搬上游的上游吧，毕竟上游还没开发完」，本版改以 **`legado-with-MD3`（Android 原版 Legado，Material 3 版，HEAD `bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`）** 为准。
>
> 改了什么：路由从 19 个变成 **73 个**；从「无页面栈的 if 链」变成「真导航栈」；新增 MainNavigator 的 15 组栈操作规则；新增 deep link 51 个常量；新增过渡时长三档。
> 没改的：T2 的任务边界仍然是「栈 + 路由表 + 详情页 + 目录页」，正文页归 T5，阅读设置归 T6，搜索页挂号。

---

## 零、起点：工程现在长什么样

### 0.1 主壳（`entry/src/main/ets/pages/Index.ets`，98 行）

```
@Entry @Component struct Index
  @State currentIndex: number = 1                    // 默认落地书架
  private readonly TABS: TabItem[] = [首页, 书架, 发现, 订阅, 我的]
  build():
    Tabs({ barPosition: BarPosition.End, index: this.currentIndex }) {
      五个 TabContent
    }
    .barHeight(MIN_TOUCH_TARGET + 16)                // = 56
    .barBackgroundColor(Palette.SURFACE)
    .scrollable(false)
    .animationDuration(0)
    .onChange((index) => { this.currentIndex = index })
```

`@Builder barItem(index: number)` 只有 `Text`，注释自陈「只用文字不用图标：现阶段没有图标资源」。
文件末尾 `interface TabItem { title: string; index: number; }`。

**原文注释（要删掉的那句）**：「为什么不用 Navigation 包一层：现在这五个是并列的顶层，不是栈」——本任务正是要把它变成栈。

### 0.2 全工程规模

`entry/src/main/ets` 共 **27 个 .ets / 2,037 行**：

| 目录 | 文件 |
| --- | --- |
| components/（8） | BookCard、BookCover、BookRow、BookStrip、EmptyState、GroupTabs、SectionHeader、SortBar |
| entryability/（1） | EntryAbility.ets |
| mock/（5） | MockBooks、MockDiscover、MockHome、MockRss、MockSettings |
| model/（5） | BookView、DiscoverView、HomeView、RssView、SettingsView |
| pages/（6） | BookshelfPage、DiscoverPage、HomePage、Index、MyPage、RssPage |
| theme/（1） | Tokens.ets（84 行） |
| util/（1） | TimeFormat.ets（35 行） |

**没有任何 router/ 目录，没有任何 NavPathStack 使用。**

### 0.3 T1 完成后的起点（本任务的前置）

T1 做完后 `Index.ets` 的结构应该是：

```
Stack() {
  if (this.useHdsBar) { this.hdsTabs() } else { this.compatTabs() }
}
```

即「HDS 悬浮底栏 + 原生 Tabs 降级」二选一。本任务要在这层外面再包 `Navigation`。

**如果 T1 还没做完，本任务仍然可以做** —— 只是 `Index.ets` 里包的是现在这个原生 `Tabs`。两条路都能走，不要因为 T1 没做完就停。

### 0.4 构建与上机

- 构建：`bash scripts/build.sh debug`（脚本已固化 4 个必需环境变量）
- 产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`
- 装：先 `cd` 到产物目录，再 `hdc install -r entry-default-unsigned.hap`（**正斜杠绝对路径会失败**）
- 起：`hdc shell aa start -a EntryAbility -b io.legado.harmonyshell`
- 模拟器必须先排队：`bash scripts/emu.sh claim --for "T2 上机验证"`

---

## 一、目标（一句话）

**把「一个 Index 装五个并列 tab」改成「Navigation 包住五个 tab，外面挂 73 个可压栈的目的地」，并且栈操作规则逐条照抄 MD3 的 `MainNavigator`。**

---

## 二、上游口径（MD3 为准，不许自己发挥）

### 2.1 73 个路由（基准：`ui/main/MainNavKey.kt` 71 个 + `ui/rss/` 2 个）

**准确数字是 73，不是 72。** 三条可复跑的实测：

```
# MainNavKey.kt 里声明的 MainRoute 实现类（只数 data object / data class）
grep -cE "^\s*(data object|data class)\s+MainRoute" MainNavKey.kt          # -> 71
# 另外两个定义在别的包，但同样实现 NavKey
cat ui/rss/article/MainRouteRssSort.kt    # data class MainRouteRssSort(...) : NavKey
cat ui/rss/read/MainRouteRssRead.kt       # data class MainRouteRssRead(...) : NavKey
# 路由图里注册了几个（去重后同样是 73）
grep -c "entry<" MainNavGraph.kt                                             # -> 73
grep -oE "entry<[A-Za-z]+>" MainNavGraph.kt | sort -u | wc -l                # -> 73
```

> 曾经误记成 72 的原因：把 grep 的模式写成 `^\s*(data object|data class|class|object)\s+MainRoute` 时，`object MainRouteConst` 也会被算进去，得到 72，而真正的实现类是 71；再漏掉 `ui/rss/` 那两个，就正好错成 72。**这个坑记在这里，别人复跑时不要重复。**

下面按功能分组，**每个类的参数逐字抄自源码**（这是本任务最重要的表，Routes.ets 就按它写）。分组合计：9 + 12 + 8 + 8 + 5 + 4 + 3 + 6 + 9 + 8 + 1 = **73**。

#### A 组 · 主壳与设置 hub（9 个）

| 路由类 | 参数（逐字） | 行号 |
| --- | --- | --- |
| `MainRouteHome` | 无（data object） | :25 |
| `MainRouteReadAloudPlayer` | 无（data object）。注释「只兼容旧版本保存的导航栈，新入口使用 Activity 播放浮层。」 | :29 |
| `MainRouteSettings` | 无 | :71 |
| `MainRouteSettingsOther` | 无 | :74 |
| `MainRouteSettingsRead` | 无 | :77 |
| `MainRouteSettingsCover` | 无 | :80 |
| `MainRouteSettingsCoverAlbums` | 无 | :83 |
| `MainRouteSettingsTheme` | 无 | :86 |
| `MainRouteSettingsBackup` | 无 | :89 |

#### B 组 · 设置子页（16 个）

| 路由类 | 参数 | 行号 |
| --- | --- | --- |
| `MainRouteSettingsAi` | 无 | :92 |
| `MainRouteSettingsAiSummary` | 无 | :115 |
| `MainRouteSettingsAiPrompt` | 无 | :118 |
| `MainRouteSettingsAiProviderEdit` | `providerId: String? = null` | :104 |
| `MainRouteSettingsAiModelEdit` | `providerId: String? = null, modelProfileId: String? = null` | :109 |
| `MainRouteSettingsCustomTheme` | 无 | :121 |
| `MainRouteSettingsThemeManage` | 无 | :124 |
| `MainRouteSettingsPrivate` | 无 | :127 |
| `MainRouteSettingsLabConfig` | 无 | :130 |
| `MainRouteSettingsDownloadCache` | 无 | :133 |
| `MainRouteSettingsTranslation` | 无 | :136 |
| `MainRouteAiChat` | `bookUrl: String? = null, bookName: String? = null, bookAuthor: String? = null, chapterIndex: Int? = null, chapterTitle: String? = null` | :95 |

#### C 组 · 阅读与书籍（7 个）

| 路由类 | 参数（逐字） | 行号 |
| --- | --- | --- |
| `MainRouteReadBook` | `bookUrl: String? = null, readAloud: Boolean = false, inBookshelf: Boolean = true, chapterChanged: Boolean = false, sharedCoverKey: String? = null` | :157 |
| `MainRouteReadManga` | `bookUrl: String? = null, inBookshelf: Boolean = true, chapterChanged: Boolean = false, openRequestId: Long = 0L, sharedCoverKey: String? = null`（注释「Distinguishes repeated open requests for the same book after an external TOC selection.」） | :166 |
| `MainRouteAudioPlay` | `bookUrl: String? = null, inBookshelf: Boolean = true, sharedCoverKey: String? = null` | :176 |
| `MainRouteToc` | `bookUrl: String, initialPage: Int = 0` | :13 |
| `MainRouteBookInfo` | `name: String?, author: String?, bookUrl: String, origin: String? = null, coverPath: String? = null, sharedCoverKey: String? = null, openRequestId: Long = 0L`（**前三个没有默认值**） | :189 |
| `MainRouteBookInfoEdit` | `bookUrl: String` | :16 |
| `MainRouteSearch` | `key: String?, scopeRaw: String? = null` | :183 |
| `MainRouteSearchContent` | `bookUrl: String, searchWord: String? = null, searchResultIndex: Int = 0, autoFocus: Boolean = true` | :262 |

#### D 组 · 书源与登录（7 个）

| 路由类 | 参数 | 行号 |
| --- | --- | --- |
| `MainRouteBookSourceManage` | `importUrl: String? = null` | :51 |
| `MainRouteBookSourceEdit` | `sourceUrl: String? = null` | :56 |
| `MainRouteBookSourceDebug` | `sourceUrl: String? = null` | :65 |
| `MainRouteRssSourceManage` | 无 | :59 |
| `MainRouteRssSourceEdit` | `sourceUrl: String? = null` | :62 |
| `MainRouteRssSourceDebug` | `sourceUrl: String? = null` | :68 |
| `MainRouteSourceLogin` | `type: SourceLoginType, sourceKey: String? = null, bookUrl: String? = null` | :32 |
| `MainRouteWebView` | `title: String? = null, url: String, sourceOrigin: String? = null, sourceName: String? = null, sourceType: Int? = null, sourceVerificationEnable: Boolean = false, refetchAfterSuccess: Boolean = true, html: String? = null`（**url 无默认值**） | :39 |

#### E 组 · 订阅（5 个）

| 路由类 | 参数（逐字） | 位置 |
| --- | --- | --- |
| `MainRouteRssFavorites` | 无 | `MainNavKey.kt:249` |
| `MainRouteRuleSub` | 无 | `MainNavKey.kt:252` |
| `MainRouteExploreShow` | `title: String?, sourceUrl: String, exploreUrl: String?` | `MainNavKey.kt:255` |
| `MainRouteRssSort` | `sourceUrl: String, sortUrl: String? = null, key: String? = null` | **`ui/rss/article/MainRouteRssSort.kt:7`**（不在 MainNavKey.kt） |
| `MainRouteRssRead` | `title: String? = null, origin: String, link: String? = null, openUrl: String? = null, startPage: Boolean = false`（**origin 无默认值**） | **`ui/rss/read/MainRouteRssRead.kt:7`**（不在 MainNavKey.kt） |

#### F 组 · 导入与缓存（5 个）

| 路由类 | 参数 | 行号 |
| --- | --- | --- |
| `MainRouteImportLocal` | 无 | :139 |
| `MainRouteImportRemote` | 无 | :142 |
| `MainRouteCache` | `groupId: Long` | :151 |
| `MainRouteBookCacheManage` | 无 | :154 |

#### G 组 · 阅读记录与书签（3 个）

| 路由类 | 参数 | 行号 |
| --- | --- | --- |
| `MainRouteReadRecord` | 无 | :145 |
| `MainRouteReadRecordOverview` | 无 | :148 |
| `MainRouteAllBookmark` | 无 | :295 |

#### H 组 · 规则（6 个）

| 路由类 | 参数 | 行号 |
| --- | --- | --- |
| `MainRouteReplaceRules` | `bookUrl: String? = null` | :19 |
| `MainRouteReplaceEdit` | `editor: ReplaceEditRoute` | :22 |
| `MainRouteHighlightTagRule` | 无 | :270 |
| `MainRouteDictRule` | 无 | :273 |
| `MainRouteTxtTocRule` | `initialRule: String? = null, pickForBookUrl: String? = null`（注释：「pickForBookUrl 非空表示**选择模式**：这是为 MainRouteToc 挑一条规则而打开的，选中后把结果回传给那个目录页（见 BookPageResult.TxtTocRuleChosen），而不是切换选中态。」） | :282 |
| `MainRouteTxtTocRulePreview` | `bookUrl: String, currentTocRegex: String? = null`（注释「把一条规则套到 bookUrl 这本书上，可应用，也可跳到规则列表。」） | :289 |

#### I 组 · 人物/知识/事件（9 个）

| 路由类 | 参数 | 行号 |
| --- | --- | --- |
| `MainRouteBookCharacterDetail` | `bookUrl: String, characterId: String? = null` | :200 |
| `MainRouteBookCharacterNetwork` | `bookUrl: String` | :206 |
| `MainRouteBookCharacterList` | `bookUrl: String` | :211 |
| `MainRouteBookVoiceCasting` | `bookUrl: String` | :216 |
| `MainRouteCloudTtsEngines` | `bookUrl: String? = null` | :221 |
| `MainRouteBookKnowledgeList` | `bookUrl: String` | :227 |
| `MainRouteBookKnowledgeDetail` | `bookUrl: String, entryId: String? = null` | :232 |
| `MainRouteBookEventList` | `bookUrl: String` | :238 |
| `MainRouteBookEventDetail` | `bookUrl: String, eventId: String? = null` | :243 |

#### J 组 · 朗读设置（7 个）

| 路由类 | 参数 | 行号 |
| --- | --- | --- |
| `MainRouteTtsCache` | 无 | :224 |
| `MainRouteMultiRoleRule` | 无（注释「朗读设置 hub（设置 → 朗读设置）：变声器 / 引擎 / 识别 / 正则角色。」） | :299 |
| `MainRouteVoicePool` | 无（注释「角色声音池：池与池内音色管理。」） | :303 |
| `MainRouteBgmPool` | 无（注释「背景音乐池：导入的配乐文件管理，朗读时可作背景音。」） | :307 |
| `MainRouteMultiRoleRecognition` | 无（注释「多角色识别：标记包裹符号与声音池分隔符号配置。」） | :311 |
| `MainRouteVoiceEffect` | 无（注释「变声器：音高/混响预设管理，角色配音时可选。」） | :315 |
| `MainRouteCastCapsuleStyle` | 无（注释「朗读胶囊设置：三类胶囊的圆角、背景与头像形状位置。」） | :319 |
| `MainRouteRegexCastRule` | 无（注释「正则角色管理：命中正文文字换音色 / 不念改放音效。」） | :323 |

#### K 组 · 杂项（1 个）

| 路由类 | 参数 | 行号 |
| --- | --- | --- |
| `MainRouteAbout` | 无 | :326 |

#### 附属：朗读子页映射（`MainNavKey.kt:329`）

```
fun ReadAloudSubPage.toMainRoute(): MainRoute = when (this) {
    ReadAloudSubPage.VoicePool -> MainRouteVoicePool
    ReadAloudSubPage.BgmPool -> MainRouteBgmPool
    ReadAloudSubPage.CapsuleStyle -> MainRouteCastCapsuleStyle
}
```

### 2.2 51 个 deep link 常量（`object MainRouteConst`，`MainNavKey.kt:335-387`，逐字）

**只有 51 个路由有常量，73 个类不是一一对应。** 这些是**字符串**，本任务的 `Routes.ets` 应该直接用它们当路由名（这样将来接 deep link 不用改）：

```
ROUTE_MAIN = "main"                          ROUTE_BOOK_CACHE_MANAGE = "book/cache/manage"
ROUTE_SOURCE_LOGIN = "source/login"          ROUTE_READ_BOOK = "book/read"
ROUTE_WEB_VIEW = "web/view"                  ROUTE_READ_MANGA = "book/read/manga"
ROUTE_BOOK_SOURCE_MANAGE = "source/book/manage"   ROUTE_AUDIO_PLAY = "book/read/audio"
ROUTE_BOOK_SOURCE_EDIT = "source/book/edit"  ROUTE_SEARCH = "search"
ROUTE_RSS_SOURCE_MANAGE = "source/rss/manage"     ROUTE_SEARCH_CONTENT = "book/searchContent"
ROUTE_RSS_SOURCE_EDIT = "source/rss/edit"    ROUTE_BOOK_INFO = "book/info"
ROUTE_BOOK_SOURCE_DEBUG = "source/book/debug"     ROUTE_BOOK_CHARACTER_DETAIL = "book/character/detail"
ROUTE_RSS_SOURCE_DEBUG = "source/rss/debug"  ROUTE_BOOK_CHARACTER_NETWORK = "book/character/network"
ROUTE_SETTINGS = "settings"                  ROUTE_BOOK_CHARACTER_LIST = "book/character/list"
ROUTE_SETTINGS_OTHER = "settings/other"      ROUTE_BOOK_KNOWLEDGE_LIST = "book/knowledge/list"
ROUTE_SETTINGS_READ = "settings/read"        ROUTE_BOOK_KNOWLEDGE_DETAIL = "book/knowledge/detail"
ROUTE_SETTINGS_COVER = "settings/cover"      ROUTE_BOOK_EVENT_LIST = "book/event/list"
ROUTE_SETTINGS_COVER_ALBUMS = "settings/cover/albums"   ROUTE_BOOK_EVENT_DETAIL = "book/event/detail"
ROUTE_SETTINGS_THEME = "settings/theme"      ROUTE_EXPLORE_SHOW = "explore/show"
ROUTE_SETTINGS_BACKUP = "settings/backup"    ROUTE_RSS_SORT = "rss/sort"
ROUTE_SETTINGS_AI = "settings/ai"            ROUTE_RSS_READ = "rss/read"
ROUTE_SETTINGS_AI_SUMMARY = "settings/ai/summary"     ROUTE_RSS_FAVORITES = "rss/favorites"
ROUTE_SETTINGS_AI_PROMPT = "settings/ai/prompt"       ROUTE_RULE_SUB = "rss/rule_sub"
ROUTE_AI_CHAT = "ai/chat"                    ROUTE_READ_RECORD = "read_record"
ROUTE_SETTINGS_CUSTOM_THEME = "settings/custom_theme" ROUTE_READ_RECORD_OVERVIEW = "read_record_overview"
ROUTE_SETTINGS_PRIVATE = "settings/private"  ROUTE_ABOUT = "about"
ROUTE_SETTINGS_LAB_CONFIG = "settings/lab_config"     ROUTE_TTS_CACHE = "tts_cache"
ROUTE_SETTINGS_DOWNLOAD_CACHE = "settings/download_cache"
ROUTE_SETTINGS_TRANSLATION = "settings/translation"
ROUTE_IMPORT_LOCAL = "import/local"
ROUTE_IMPORT_REMOTE = "import/remote"
ROUTE_CACHE = "cache"
```

**注意这 51 个里没有的**：VoicePool / BgmPool / VoiceEffect / CastCapsuleStyle / RegexCastRule / MultiRoleRecognition / MultiRoleRule / HighlightTagRule / DictRule / TxtTocRule / TxtTocRulePreview / AllBookmark / BookInfoEdit / ReplaceRules / ReplaceEdit / ReadAloudPlayer / SettingsAiProviderEdit / SettingsAiModelEdit / SettingsThemeManage。这些只能压栈，没有 deep link 入口——本任务给它们补自己的名字（用类名转 kebab，见 5.1）。

### 2.3 栈操作规则（`ui/main/MainNavigator.kt`，`navigateToRouteInternal` `:48-400`）

**这是本任务最该照抄的部分。** 阅读器工程的 `AppRoute` if 链是「替换」，MD3 是「真栈 + 15 组规则决定压栈还是清栈」。

#### 2.3.1 通用前置六条（`:57-100`，顺序不能变）

```
1. if (resetToHome) { backStack.clear(); backStack.add(MainRouteHome) }
2. val currentRoute = backStack.lastOrNull(); if (currentRoute == route) return
3. ReadBook 从 BookInfo 回来复用已有会话：
   if (route is MainRouteReadBook && currentRoute is MainRouteBookInfo) {
       val readerIndex = backStack.indexOfLast { it is MainRouteReadBook && it.bookUrl == route.bookUrl }
       if (readerIndex >= 0) {
           while (backStack.lastIndex > readerIndex) backStack.removeAt(backStack.lastIndex)
           if (route.chapterChanged) backStack[readerIndex] = route
           return
       }
   }
4. ReadManga 单例：
   if (route is MainRouteReadManga) {
       val existingReaderIndex = backStack.indexOfLast { it is MainRouteReadManga }
       if (existingReaderIndex >= 0) {
           while (backStack.lastIndex > existingReaderIndex) backStack.removeAt(backStack.lastIndex)
           backStack[existingReaderIndex] = route
           return
       }
   }
5. ReadBook 防重复压栈（注释「朗读通知的「回到正在读的书」不带 bookUrl（空即最后读过的那本），路由键和栈顶那份必然不相等」）：
   if (route is MainRouteReadBook && currentRoute is MainRouteReadBook &&
       (route.bookUrl == null || route.bookUrl == currentRoute.bookUrl)) return
6. if (route is MainRouteReadBook) ReaderPerfTrace.marker("open.request")
   if (route is MainRouteReadBook && !route.chapterChanged) route.bookUrl?.let { ReadBook.prefetchForOpen(it) }
   （注释「导航动画和阅读页组合要花几百毫秒, 这段时间足够把正文读出来并排版好」）
```

#### 2.3.2 按类型分派（`when(route)`，15 组）

| 组 | 涉及路由 | 规则（逐字意译） |
| --- | --- | --- |
| **纯压栈**（不清栈） | Toc、BookInfoEdit、ReplaceRules、ReplaceEdit、SourceLogin、WebView、BookSourceManage、BookSourceEdit、RssSourceManage、RssSourceEdit、BookSourceDebug、RssSourceDebug、ReadAloudPlayer、SearchContent、**朗读设置六子页**（VoicePool/BgmPool/VoiceEffect/CastCapsuleStyle/RegexCastRule/MultiRoleRecognition） | `backStack.add(route)` |
| **Home** | Home | `backStack.clear(); backStack.add(MainRouteHome)` |
| **Settings** | Settings | `if (currentRoute == Home) add else { clear; add(Home); add(Settings) }` |
| **AiChat** | AiChat | `if (currentRoute == SettingsAi \|\| Home \|\| ReadBook \|\| ReadManga) add else { clear; add(Home); add(Settings); add(SettingsAi); add(route) }` |
| **设置子页**（15 个） | SettingsOther、SettingsRead、SettingsCover、SettingsTheme、SettingsBackup、SettingsAi、SettingsAiProviderEdit、SettingsAiModelEdit、SettingsAiSummary、SettingsAiPrompt、SettingsCustomTheme、SettingsThemeManage、SettingsDownloadCache、SettingsTranslation、SettingsPrivate | `clear; add(Home); add(Settings); add(route)`（**恒为 Home→Settings→子页 三层**） |
| **导入与阅读入口** | ImportLocal、ImportRemote、Cache、BookCacheManage、ReadBook、ReadManga | `if (currentRoute == Home \|\| currentRoute is BookInfo) add else { clear; add(Home); add(route) }` |
| **AudioPlay** | AudioPlay | 注释「播放器为单例语义：已在栈上（如通知栏再次进入）则替换」。先 `indexOfLast { it is MainRouteAudioPlay }`，有则截断到它并替换；否则同「导入与阅读入口」组 |
| **Search** | Search | `if (currentRoute == Home \|\| BookInfo \|\| ExploreShow \|\| BookSourceManage \|\| Search) add else { clear; add(Home); add(route) }` |
| **BookInfo** | BookInfo | `if (currentRoute == Home \|\| Search \|\| ExploreShow \|\| BookInfo \|\| Cache \|\| ReadBook \|\| ReadManga \|\| AiChat) add else { clear; add(Home); add(route) }` |
| **书籍知识/人物/事件**（10 个） | CharacterDetail、CharacterNetwork、CharacterList、VoiceCasting、CloudTtsEngines、TtsCache、KnowledgeList、KnowledgeDetail、EventList、EventDetail | 父页面是 BookInfo 或这 10 个之一或 ReadBook/ReadManga 时 add，否则 clear→Home→route |
| **ExploreShow** | ExploreShow | 父是 Home/BookInfo/Search/ExploreShow 时 add，否则 clear→Home→route |
| **RssSort / RssRead** | RssSort、RssRead | 父是 Home/同类/RssRead 时 add，否则 clear→Home→route |
| **首页直属子页** | RssFavorites、RuleSub、HighlightTagRule、DictRule、AllBookmark、MultiRoleRule、ReadRecord、About | `if (currentRoute == Home) add else { clear; add(Home); add(route) }` |
| **TxtTocRule / TxtTocRulePreview** | 两者 | 注释「既可以从首页进（管理模式），也可以是压在目录页/阅读页之上的子页（选择/应用模式）。后者必须压栈，否则返回时下层页面被清掉，选中的规则也就没有父页面可以回传」。父是 Home/Toc/TxtTocRulePreview/ReadBook/ReadManga 时 add，否则 clear→Home→route |
| **ReadRecordOverview** | ReadRecordOverview | 父是 Home/ReadRecord 时 add，否则 clear→Home→route |

结尾统一 `tracker?.onBackStackChanged(backStack)`（注释「同步栈快照：Activity 级叠层（全局朗读胶囊）据此立刻重算显隐」）。

#### 2.3.3 navigateBack（`:401-432`，逐字意译）

```
fun navigateBack(activity, backStack, tracker = null, fromRoute: NavKey? = null): Boolean {
    if (fromRoute != null && backStack.lastOrNull() != fromRoute) return false
    if (backNavigationInProgress) return false
    if (backStack.size > 1) {
        backNavigationInProgress = true
        backStack.removeLastOrNull()
        tracker?.onBackStackChanged(backStack)
        return true
    }
    activity.finish()
    return true
}
```

`onBackStackChanged()`（`:425-432`）：`delay(100)` 后把 `backNavigationInProgress` 复位（防连点）。
`resolveStartRoute(intent)`（`:433`）：先 `resolveRssStartRoute`，再 `resolveStartRoute(route, intent)`。

### 2.4 过渡时长（`ui/main/ModalOverlaySceneStrategy.kt:37-38`，逐字）

```
internal const val NAV_SLIDE_DURATION_MILLIS = 480
internal const val NAV_FADE_DURATION_MILLIS = 360
```

三档用途：

| 场景 | 时长 | 曲线 | 注释 |
| --- | --- | --- | --- |
| 普通压栈（slide） | **480ms** | `FastOutSlowInEasing` | 从 Start 侧滑入 |
| 阅读页 / 漫画页 | **600ms** | fadeIn togetherWith fadeOut | 注释「全屏书页（阅读/漫画）走普通 nav3 场景」 |
| 书籍详情页 | **300ms** | fadeIn togetherWith fadeOut | 注释「详情页更快一档：它是「打开一本书」的第二段，下面还压着阅读页」 |

**modal overlay 组（SourceLogin / ReadAloudPlayer / AudioPlay / SearchContent）的进出场都是 `EnterTransition.None togetherWith ExitTransition.None`** —— 它们自己演形变，场景级不能再滑一次。

### 2.5 主导航五项（`ui/main/MainDestination.kt`，全文 49 行）

```
sealed class MainDestination(val route: String, @StringRes val labelId: Int) {
    Home("home", R.string.home)
    Bookshelf("bookshelf", R.string.bookshelf)
    Explore("explore", R.string.discovery)     // ← 注意：标签资源是 discovery，不是 explore
    Rss("rss", R.string.rss)
    My("my", R.string.my)
}
val mainDestinations = persistentListOf<MainDestination>(Home, Bookshelf, Explore, Rss, My)
fun ordered(order: String): List<MainDestination> =
    order.split(',').map(String::trim).distinct().mapNotNull(byRoute::get)
        .let { it + mainDestinations.filterNot { d -> d in it } }   // 补齐缺项
```

### 2.6 主壳状态（`ui/main/MainContract.kt`，全文 60 行）

```
data class MainUiState(
    destinations = MainDestination.mainDestinations,
    defaultHomePage = "bookshelf",
    showBottomView = true,
    useFloatingBottomBar = false,
    useFloatingBottomBarLiquidGlass = false,
    labelVisibilityMode = "auto",
    navExtended = false,
    navIconHome / navIconBookshelf / navIconExplore / navIconRss / navIconMy = "",
    navIconHomeSelected / ...Selected 各 5 个 = "",
    deepPersonalizationActive = false,
    secondaryThemeColor = 0,
    secondaryThemeColorNight = 0,
)
```

方法：`customIconPath(destination)` / `selectedCustomIconPath(destination)`。
`sealed interface MainUiIntent { SetNavigationRailExpanded(expanded); HandlePreferenceClick(event) }`
`sealed interface MainEffect { OpenUrl / CopyUrl / StartActivity / ExitApp / NavigateToReadRecord / NavigateToHighlightTagRule / NavigateToAbout }`

### 2.7 主壳的导航出口（`ui/main/MainScreen.kt`，915 行，30 个回调）

```
onOpenSettings / onNavigateToChat / onNavigateToSearch / onNavigateToScopedSearch /
onNavigateToRemoteImport / onNavigateToLocalImport / onNavigateToCache / onNavigateToBookCacheManage /
onOpenBookshelfBook / onNavigateToBackupSettings / onNavigateToBookInfo / onNavigateToExploreShow /
onNavigateToSourceLogin / onNavigateToBookSourceManage / onNavigateToReplaceRules / onNavigateToBookSourceEdit /
onNavigateToRssSourceManage / onNavigateToRssSourceEdit / onNavigateToRssSort / onNavigateToRssRead /
onNavigateToRssFavorites / onNavigateToRuleSub / onNavigateToReadRecord / onNavigateToReadRecordOverview /
onNavigateToHighlightTagRule / onNavigateToDictRule / onNavigateToTxtTocRule / onNavigateToAllBookmark /
onNavigateToAbout / onMainDestinationChanged
```

**这 30 个就是「主壳能跳到哪」的完整清单，一个不多一个不少。**

另外三条 load-bearing 事实：
- 五个 tab 用 **HorizontalPager**（`rememberPagerState(initialPage = index) { destinations.size }`），`initialPage` 由 `destinations.indexOfFirst { it.route == mainUiState.defaultHomePage }` 决定，找不到用 0。
- **重复点当前 tab 回到顶部**：`if (destination == Bookshelf && pagerState.currentPage == index && pagerState.targetPage == index) { requestBookshelfScrollToTop(); return }`，否则 `pagerState.animateScrollToPage(index)`。
- rail 与底栏互斥：`if (useRail && mainUiState.showBottomView) { ... }`。

---

## 三、HDS 导航能力（有 SDK 证据，不许超用）

SDK 根：`D:\Program Files\Huawei\DevEco Studio\sdk\default\`，HDS 声明文件在 `hms/ets/api/`，原生导航在 `openharmony/ets/component/`。

### 3.1 import 入口（唯一正确写法）

```
import {
  HdsNavigation, HdsNavDestination,
  HdsNavigationTitleMode, HdsNavDestinationTitleMode,
  ScrollEffectType, BlurStrategy, TitleBarStyleOptions,
  HdsNavigationBackgroundStyle, HdsNavigationTitleBarStyle,
  SystemMaterialParams, hdsMaterial
} from '@kit.UIDesignKit';
```

`@kit.UIDesignKit.d.ts` 从 11 个 `@hms.hds.*` 模块 re-export，这是唯一入口。**不要直接 import `@hms.hds.xxx`**（能编过但不稳，且与 T1 的写法不一致）。

### 3.2 `HdsNavigation`（`@hms.hds.hdsBaseComponent.d.ets:2195-2509`）

接口签名：`export declare type HdsNavigationInterface = (pathInfos?: NavPathStack) => HdsNavigationAttribute;`（`:687`）

**注意它接的就是原生 `NavPathStack`**，不是自定义类型。所以 `pushPathByName` / `pop` / `getParamByName` 全部照原生 API 用。

完整方法面（去注释）：

```
titleBar(options?: HdsNavigationTitleBarOptions)
titleMode(value: HdsNavigationTitleMode)
toolbarConfiguration(value: Array<ToolbarItem> | CustomBuilder, options?: NavigationToolbarOptions)
hideToolBar(hide, animated?)
hideTitleBar(hide, animated?)
hideBackButton(value: boolean)
navBarWidth(value: Length)
navBarPosition(value: NavBarPosition)
mode(value: NavigationMode)
divider(style: NavigationDividerStyle | null)
hideNavBar(value: boolean)
navDestination(builder: NavDestinationBuilder)
navBarWidthRange(value: NavBarWidthRangeOptions)
minContentWidth(value: Dimension)
ignoreLayoutSafeArea(types?, edges?)
systemBarStyle(originalStyle: Optional<SystemBarStyle>, scrollEffectStyle: Optional<SystemBarStyle>)
recoverable(Optional<boolean>)
onNavBarStateChange(Callback<boolean>)
onNavigationModeChange(Callback<NavigationMode>)
dynamicHideTitleBar(value: DynamicHideParams)
bindToScrollable(scrollers: Array<Scroller>)
bindToNestedScrollable(scrollers: Array<NestedScrollInfo>)
enableDragBar(Optional<boolean>)
enableModeChangeAnimation(Optional<boolean>)
onTitleModeChange(Callback<HdsNavigationTitleMode>)
customNavContentTransition(delegate: CustomTransitionDelegate)
withTheme(value: WithThemeOptions)
splitPlaceholder(placeholder: ComponentContent)
enableVisibilityLifecycleWithContentCover(Optional<boolean>)
```

### 3.3 `HdsNavDestination`（`:2537-2867`）

```
titleBar / hideTitleBar / hideBackButton / mode(NavDestinationMode) / toolbarConfiguration /
hideToolBar / onShown / onHidden（各有 Callback<void> 与 Callback<VisibilityChangeReason> 两个重载）/
onReady(Callback<NavDestinationContext>) / onWillAppear / onWillDisappear / onWillShow / onWillHide /
ignoreLayoutSafeArea / systemBarStyle / recoverable / dynamicHideTitleBar / bindToScrollable /
bindToNestedScrollable / systemTransition(type: NavigationSystemTransitionType) /
customTransition(delegate: NavDestinationTransitionDelegate) / onBackPressed(Callback<void, boolean>) /
titleMode(HdsNavDestinationTitleMode) / onActive / onInactive / withTheme /
onResult(Optional<Callback<ESObject>>) / onNewParam(Optional<Callback<ESObject>>)
```

### 3.4 `navDestination` 的 builder 类型（`:698`，逐字）

```
export declare type NavDestinationBuilder = (name: string, pageInfos: Object) => void;
```

**两个参数：`name` 和 `pageInfos`（就是 push 时传的 param）。** 不是原生那个 `(name: string) => void`。

### 3.5 顶栏与滚动模糊（材质落点）

`HdsNavigationTitleBarOptions`（`:1980`）：

```
padding?: PaddingOptions              // { start?: LengthMetrics; end?: LengthMetrics }
style?: TitleBarStyleOptions
content?: TitleBarContentOptions
enableHoverMode?: boolean
avoidLayoutSafeArea?: boolean
enableComponentSafeArea?: boolean
```

`TitleBarStyleOptions`（`:1399`）：

```
scrollEffectOpts?: ScrollEffectOptions
originalStyle?: HdsNavigationTitleBarStyle
scrollEffectStyle?: HdsNavigationTitleBarStyle
blurStrategy?: BlurStrategy                // @default ADAPTIVE, @since 6.0.0(20)
thermoCtrl?: boolean                        // @since 6.1.0(23)
systemMaterialEffect?: SystemMaterialParams // @since 6.1.0(23)
```

`ScrollEffectOptions`（`:1304`）：

```
enableScrollEffect?: boolean               // @default true, 5.1.0(18)
scrollEffectType?: ScrollEffectType         // @default COMMON_BLUR, 5.1.0(18)
enableRefreshOffsetChange?: boolean        // @default true, 6.1.0(23)
blurEffectiveStartOffset?: LengthMetrics   // @default LengthMetrics.vp(0), 5.1.0(18)
```

`HdsNavigationBackgroundStyle`（`:1078`）：

```
backgroundColor?: ResourceColor
maskExtraHeight?: number   // @default 32,「Actual mask height equals title bar height add maskExtraHeight」
blurRadius?: number        // 只在 GRADIENT_BLUR 与 IMMERSIVE_GRADIENT_BLUR 下生效，取值 [0.0, 128.0]，@since 6.1.0(23)
```

`ScrollEffectType`（`:721`）：`COMMON_BLUR=0`(5.1.0(18)) / `GRADUAL_BLUR=1`(6.0.0(20)) / `GRADIENT_BLUR=2`(6.0.0(20)) / `IMMERSIVE_GRADIENT_BLUR=3`(6.1.0(23))
`BlurStrategy`（`:992`）：`ENABLE=0` / `DISABLE=1` / `ADAPTIVE=2`
`SystemMaterialParams`（`:1369`）：`materialType?: hdsMaterial.MaterialType`（默认 NONE）、`materialLevel?: hdsMaterial.MaterialLevel`（默认 ADAPTIVE）

`TitleBarContentOptions`（`:1860`）：

```
title?: HdsNavigationTitle              // { mainTitle: ResourceStr; subTitle?: ResourceStr; ... }
menu?: HdsNavigationMenuContentOptions  // { multiWindowEntryInAPPMenu?, value?: Array<HdsNavigationMenuItemOptions>, maxCount? }
backIcon?: HdsNavigationBackButtonItemOptions
stackBuilder?: CustomBuilder
stackBuilderComponent?: ComponentContent
stackBuilderContent?: BuilderType
bottomBuilder?: BottomBuilderParams
divider?: HdsNavigationDividerParams
```

### 3.6 原生导航过渡（`component/nav_destination.d.ts`）

`declare enum NavigationSystemTransitionType`（`:111`）：`DEFAULT=0` / `NONE=1` / `TITLE=2` / `CONTENT=3` / `FADE=4` / `EXPLODE=5`

`declare interface NavDestinationTransition`（`:531`）：

```
onTransitionEnd?: Callback<void>
duration?: number
curve?: Curve
delay?: number
event: Callback<void>     // 必填
```

`NavPathStack` 全部方法（`component/navigation.d.ts`，行号已核）：`:638/:651 pushPath`、`:679/:707 pushDestination`、`:723/:744 pushPathByName`、`:773/:808 pushDestinationByName`、`:821/:834 replacePath`、`:869 replacePathByName`、`:882 removeByIndexes`、`:947/:986 pop`、`:1002/:1019 popToName`、`:1032/:1047 popToIndex`、`:1063 moveToTop`、`:1076 moveIndexToTop`、`:1088 clear`、`:1099 getAllPathName`、`:1113 getParamByIndex`、`:1127 getParamByName`、`:1140 getIndexByName`、`:1155 getParent`、`:1167 size`、`:1190 setInterception`、`:1201 getPathStack`

`LaunchMode`（`:498`）：`STANDARD=0` / `MOVE_TO_TOP_SINGLETON=1` / `POP_TO_SINGLETON=2` / `NEW_INSTANCE=3`

### 3.7 关键限制（不许越界）

1. **`NavDestination` 侧没有 `systemMaterial` / `blurRadius` / `backgroundStyle`。** 材质只能挂在 `HdsNavigation` 的 `titleBar` 上。二级页想做材质顶栏，只能让 `HdsNavigation` 保持可见并换 `titleBar` 内容，不能给 `NavDestination` 单独加。
2. **`titleBar` 的材质尚未上机验证。** `docs/research/HDS-CAPABILITY.md` 第 7.6 节明确列「titleBar 材质」为未验项。本任务要用探针先验，**不许直接写进主壳然后声称有效**。
3. **`HdsTabs` 的悬浮底栏（T1 做的）与 `HdsNavigation` 能否共存尚未验证。** 两者都是容器级组件，嵌套顺序会影响安全区与手势。**这是本任务最大的未知**，见 5.2 与 6.1。

---

## 四、待办账本（MD3 有、本地没有 —— 全部要做，逐条销账）

| # | 事项 | MD3 位置 | 本地现状 | 本任务做不做 |
| --- | --- | --- | --- | --- |
| 1 | 导航栈（NavPathStack 包住主壳） | `MainActivity.kt:768-830` NavDisplay | 无 | **做** |
| 2 | 73 个路由类的清单 | `MainNavKey.kt:13-326` + `ui/rss/article/MainRouteRssSort.kt` + `ui/rss/read/MainRouteRssRead.kt` | 无 | **做（只建类型，不建页面）** |
| 3 | 51 个 deep link 字符串常量 | `MainNavKey.kt:335-387` | 无 | **做** |
| 4 | 15 组栈操作规则 | `MainNavigator.kt:48-400` | 无 | **做** |
| 5 | 返回键处理（含防连点 100ms） | `MainNavigator.kt:401-432` | 无 | **做** |
| 6 | 三档过渡时长（480/600/300） | `ModalOverlaySceneStrategy.kt:37-38` | 无 | **做** |
| 7 | 书籍详情页 | `ui/book/info/BookInfoScreen.kt`（2,479 行） | 无 | **做（骨架 + 四张动作卡 + 顶栏）** |
| 8 | 目录页 | `ui/book/toc/TocScreen.kt`（1,259 行） | 无 | **做（骨架 + 章节列表）** |
| 9 | 正文阅读页 | `ui/book/read/`（43,914 行） | 无 | **不做，归 T5** |
| 10 | 阅读设置面板 | `ui/book/read/sheet/`（44 个文件） | 无 | **不做，归 T6** |
| 11 | 搜索页 | `ui/book/search/`（3,022 行） | 无 | **不做，挂号** |
| 12 | 书源管理/编辑/调试 4 页 | `ui/book/source/`（3,613 行） | 无 | **不做，挂号** |
| 13 | 订阅 4 页 | `ui/rss/` | 无 | **不做，挂号** |
| 14 | 设置 15 子页 | `ui/config/`（14,454 行） | 无 | **不做，归 T8** |
| 15 | 首页双层信息流 | `ui/main/home/` + `ui/main/homepage/` | 无 | **不做，归 T7** |
| 16 | 朗读设置 7 页 | `ui/book/readaloud/`（15,823 行） | 无 | **不做，挂号** |
| 17 | 人物/知识/事件 9 页 | `ui/book/knowledge/`（4,568 行） | 无 | **不做，挂号** |
| 18 | 双栏/折叠屏场景（ListDetailScene） | `MainAdaptiveLayout.kt`（186 行） | 无 | **不做，归 T4** |
| 19 | 顶栏滚动模糊四档 | `ScrollEffectType` | 无 | **做（探针验，见 5.5）** |
| 20 | 顶栏材质 | `TitleBarStyleOptions.systemMaterialEffect` | 无，未验 | **做（探针验，见 5.5）** |
| 21 | 主壳 30 个导航回调 | `MainScreen.kt:131` 参数表 | 无 | **做（只接本任务涉及的那些，其余留空函数并注释「挂号」）** |
| 22 | 重复点当前 tab 回到顶部 | `MainScreen.kt` handleMainDestinationClick | 无 | **做** |
| 23 | 标签可见性四档（auto/selected/labeled/unlabeled） | `MainUiState.labelVisibilityMode` | 无（现在只有文字） | **不做，归 T1 续** |
| 24 | 导航图标 5 个 + 选中态 5 个 | `MainUiState.navIcon*` | 无（现在只有文字） | **不做，归 T1 续** |

---

## 五、实现规格

### 5.1 路由定义（新建 `entry/src/main/ets/router/Routes.ets`）

**三件事：路由名常量、22 个参数接口、路由名→是否需要清栈的分组。**

```ts
// 路由名：优先用 MD3 的 deep link 字符串（51 个），没有的用类名转 kebab
export class Routes {
  static readonly MAIN: string = 'main';
  static readonly SOURCE_LOGIN: string = 'source/login';
  static readonly WEB_VIEW: string = 'web/view';
  static readonly BOOK_SOURCE_MANAGE: string = 'source/book/manage';
  // …… 51 个逐字照抄 MainRouteConst（见 2.2）
  // 剩下 21 个没有 deep link 的，按类名转 kebab：
  static readonly BOOK_INFO_EDIT: string = 'book/info/edit';
  static readonly REPLACE_RULES: string = 'book/replace/rules';
  static readonly REPLACE_EDIT: string = 'book/replace/edit';
  static readonly READ_ALOUD_PLAYER: string = 'book/read/aloud/player';
  static readonly SETTINGS_AI_PROVIDER_EDIT: string = 'settings/ai/provider/edit';
  static readonly SETTINGS_AI_MODEL_EDIT: string = 'settings/ai/model/edit';
  static readonly SETTINGS_THEME_MANAGE: string = 'settings/theme/manage';
  static readonly HIGHLIGHT_TAG_RULE: string = 'book/highlight/tag/rule';
  static readonly DICT_RULE: string = 'book/dict/rule';
  static readonly TXT_TOC_RULE: string = 'book/txt/toc/rule';
  static readonly TXT_TOC_RULE_PREVIEW: string = 'book/txt/toc/rule/preview';
  static readonly ALL_BOOKMARK: string = 'book/bookmark/all';
  static readonly MULTI_ROLE_RULE: string = 'book/read/aloud/multi_role';
  static readonly VOICE_POOL: string = 'book/read/aloud/voice_pool';
  static readonly BGM_POOL: string = 'book/read/aloud/bgm_pool';
  static readonly VOICE_EFFECT: string = 'book/read/aloud/voice_effect';
  static readonly CAST_CAPSULE_STYLE: string = 'book/read/aloud/capsule_style';
  static readonly REGEX_CAST_RULE: string = 'book/read/aloud/regex_cast';
  static readonly MULTI_ROLE_RECOGNITION: string = 'book/read/aloud/recognition';
  static readonly BOOK_VOICE_CASTING: string = 'book/voice/casting';
  static readonly CLOUD_TTS_ENGINES: string = 'book/tts/cloud/engines';
}
```

参数接口（**每个字段名与默认值逐字照抄 2.1 的表**）：

```ts
export interface BookInfoParam {
  name?: string;          // 注意：MD3 里 name/author 没有默认值，但可以是 null
  author?: string;
  bookUrl: string;
  origin?: string;
  coverPath?: string;
  sharedCoverKey?: string;
  openRequestId?: number; // Kotlin Long → ArkTS number（见 5.1.1）
}

export interface TocParam {
  bookUrl: string;
  initialPage?: number;   // 默认 0
}

export interface ReadBookParam {
  bookUrl?: string;       // 可为空：空 = 最后读过的那本
  readAloud?: boolean;    // 默认 false
  inBookshelf?: boolean;  // 默认 true
  chapterChanged?: boolean; // 默认 false
  sharedCoverKey?: string;
}

export interface ReadMangaParam {
  bookUrl?: string;
  inBookshelf?: boolean;
  chapterChanged?: boolean;
  openRequestId?: number;
  sharedCoverKey?: string;
}

export interface SearchParam { key?: string; scopeRaw?: string; }
export interface SearchContentParam {
  bookUrl: string;
  searchWord?: string;
  searchResultIndex?: number;  // 默认 0
  autoFocus?: boolean;         // 默认 true
}
export interface ExploreShowParam { title?: string; sourceUrl: string; exploreUrl?: string; }
export interface CacheParam { groupId: number; }
export interface AiChatParam {
  bookUrl?: string; bookName?: string; bookAuthor?: string;
  chapterIndex?: number; chapterTitle?: string;
}
export interface TxtTocRuleParam { initialRule?: string; pickForBookUrl?: string; }
export interface TxtTocRulePreviewParam { bookUrl: string; currentTocRegex?: string; }
export interface BookUrlParam { bookUrl: string; }
export interface BookCharacterDetailParam { bookUrl: string; characterId?: string; }
export interface BookKnowledgeDetailParam { bookUrl: string; entryId?: string; }
export interface BookEventDetailParam { bookUrl: string; eventId?: string; }
export interface SourceUrlParam { sourceUrl?: string; }
export interface BookSourceManageParam { importUrl?: string; }
export interface SettingsAiProviderEditParam { providerId?: string; }
export interface SettingsAiModelEditParam { providerId?: string; modelProfileId?: string; }
export interface WebViewParam {
  title?: string; url: string; sourceOrigin?: string; sourceName?: string;
  sourceType?: number; sourceVerificationEnable?: boolean;
  refetchAfterSuccess?: boolean; html?: string;
}
export interface AudioPlayParam { bookUrl?: string; inBookshelf?: boolean; sharedCoverKey?: string; }
export interface CloudTtsEnginesParam { bookUrl?: string; }
```

**5.1.1 两个类型映射必须写明（写在文件头注释里）**

- **Kotlin `Long` → ArkTS `number`**。`MainRouteCache.groupId: Long`、`openRequestId: Long = 0L` 都映射成 `number`。ArkTS 没有 `Long`，超过 2^53 会丢精度；`groupId` 若真会超，用 `string` 并在注释里写明「待后端接入时确认」。
- **Kotlin `String?` → ArkTS `field?: string`**，`Boolean = true` 这种有默认值的 → `field?: boolean` 并在读取处用 `?? true` 兜底。**不要用 `field: boolean = true` 当接口字段**（接口不能带默认值）。

**5.1.2 不许自己发明参数名。** 表里没写的字段一个都不许加。将来后端接入要改字段，走「申报」流程（工作区根 `AGENTS.md` 第五节）。

### 5.2 主壳改造（`Index.ets`）

目标结构：

```
@Entry @Component struct Index {
  private pathStack: NavPathStack = new NavPathStack();
  @State currentIndex: number = 1;   // 默认落地书架，照抄 MainUiState.defaultHomePage = "bookshelf"

  build() {
    HdsNavigation(this.pathStack) {
      // T1 的成果：Stack { if (useHdsBar) hdsTabs() else compatTabs() }
    }
    .title('')
    .hideTitleBar(true)          // 一级页面不要标题栏：五个 tab 各有自己的顶栏
    .hideNavBar(true)            // 主壳是单栏，不启用 HdsNavigation 的 navBar
    .mode(NavigationMode.Stack)  // 手机 Stack；平板 Split 归 T4
    .navDestination(this.pageMap)
    .width('100%')
    .height('100%')
  }

  @Builder pageMap(name: string, param: Object) {
    // 按 Routes.XXX 分发到 HdsNavDestination
  }
}
```

**三个必须照做的点**：

1. **`hideNavBar(true)` 一定要给。** 不给的话 `HdsNavigation` 会尝试画自己的导航栏（宽窗口下自动 Split），把 T1 的悬浮底栏顶掉。
2. **`navDestination` 的 builder 是 `(name: string, pageInfos: Object) => void`**（3.4），两个参数。写成 `(name: string)` 会报参数个数不匹配。
3. **`pageMap` 里每个分支必须是 `HdsNavDestination`**（不是原生 `NavDestination`），否则 `onBackPressed` / `systemTransition` / `titleBar` 那套 HDS 方法都没有。

### 5.3 栈操作层（新建 `entry/src/main/ets/router/Navigator.ets`）

把 2.3 的规则**逐条翻译成 ArkTS**。骨架：

```ts
export class Navigator {
  static push(stack: NavPathStack, name: string, param: Object): void {
    const current: NavPathInfo | undefined = Navigator.top(stack);

    // 通用前置 2：同一路由不重复压
    if (current !== undefined && current.name === name) { return; }

    // 通用前置 3/4/5：ReadBook / ReadManga 的单例与复用逻辑
    // —— 见 2.3.1，逐条照抄，包括 while 截断

    // 按类型分派（15 组，见 2.3.2）
    if (name === Routes.SETTINGS || Navigator.isSettingsSubPage(name)) {
      Navigator.resetTo(stack, [Routes.MAIN, Routes.SETTINGS, name]);
      return;
    }
    // …… 其余组
  }

  static back(stack: NavPathStack): boolean {
    if (stack.size() > 1) { stack.pop(); return true; }
    return false;   // 调用方负责退出应用（见 5.4）
  }

  private static top(stack: NavPathStack): NavPathInfo | undefined {
    const all: Array<NavPathInfo> = stack.getPathStack();
    return all.length > 0 ? all[all.length - 1] : undefined;
  }

  private static resetTo(stack: NavPathStack, names: string[]): void {
    stack.clear();
    names.forEach((n: string) => { stack.pushPathByName(n, null); });
  }
}
```

**`resetTo` 的语义与 MD3 的 `clear(); add(...)` 一致** —— 不是「压到某个已存在的位置」，是「整栈重写」。

**五个必须照抄的细节**（漏一个行为就不对）：

| 细节 | 为什么 |
| --- | --- |
| 同一路由直接 return，不压 | 否则连点会压出十层一样的页 |
| ReadBook 从 BookInfo 回来要 `indexOfLast` 找已有会话并截断 | 否则每次从详情页进阅读都会新开一份，读一半的进度丢 |
| ReadManga 全局单例 | MD3 只允许一个漫画阅读实例 |
| AudioPlay 单例（`indexOfLast` 截断 + 替换） | 通知栏再次进入要回到同一个播放器 |
| 返回键防连点 100ms | 否则连按两下会一次退两层 |

### 5.4 返回键处理

```ts
// 在 Index 的 onBackPress 里
onBackPress(): boolean {
  if (this.pathStack.size() > 1) {
    this.pathStack.pop();
    return true;    // 拦截，不退应用
  }
  return false;     // 交给系统，退出应用
}
```

**100ms 防连点的实现**：`@State private backLock: boolean = false`，pop 前置 true，`setTimeout(() => { this.backLock = false; }, 100)`。**不许用 0ms 或省略** —— MD3 的 `delay(100)` 是实测值。

### 5.5 顶栏材质探针（先验再写）

新建 `entry/src/main/ets/pages/ProbeTitleBar.ets`，**验完必删**：

```ts
import { HdsNavigation, ScrollEffectType, BlurStrategy, TitleBarStyleOptions,
         HdsNavigationBackgroundStyle, SystemMaterialParams, hdsMaterial } from '@kit.UIDesignKit';

@Entry @Component struct ProbeTitleBar {
  private stack: NavPathStack = new NavPathStack();

  private titleOpts(): HdsNavigationTitleBarOptions {
    const style: TitleBarStyleOptions = {
      scrollEffectOpts: {
        enableScrollEffect: true,
        scrollEffectType: ScrollEffectType.IMMERSIVE_GRADIENT_BLUR
      },
      blurStrategy: BlurStrategy.ADAPTIVE,
      thermoCtrl: false,
      systemMaterialEffect: {
        materialType: hdsMaterial.MaterialType.IMMERSIVE,
        materialLevel: hdsMaterial.MaterialLevel.GENTLE
      } as SystemMaterialParams
    };
    const opts: HdsNavigationTitleBarOptions = {
      style: style,
      content: { title: { mainTitle: '顶栏材质探针' } }
    };
    return opts;
  }

  build() {
    HdsNavigation(this.stack) {
      // 长列表，能滚 200 项，顶上放几条彩色条做背景参照
      List() { /* ... */ }
    }
    .titleBar(this.titleOpts())
    .hideNavBar(true)
    .width('100%').height('100%')
  }
}
```

**四条纪律**（都是从 T1 探针踩出来的）：

1. **对象字面量不能直接塞进链式调用**，必须先声明带显式类型的 `const`（`10605038 arkts-no-untyped-obj-literals`）。
2. **不许用 `as object` 绕过类型检查**（`10605038`，且直接退回）。
3. **`NavPathStack` 必须显式声明类型**，不能 `new` 完不管。
4. **验完删文件 + 从 `main_pages.json` 移除注册**，判据 7 会查。

**判读口径**：有材质变化 → 记进 `docs/research/HDS-CAPABILITY.md` 7.6 并标「已验」；没有 → 同样记录「该参数组合在模拟器上无可视效果」，**不许写「不支持」**（T1 的 `barFloatingStyle` 就是这么误判过一次，根因是漏了 `barOverlap(true)`）。

### 5.6 详情页（新建 `entry/src/main/ets/pages/BookInfoPage.ets`）

**本任务只做骨架，不做全量**。MD3 的 `BookInfoScreen.kt` 有 2,479 行、20 个 @Composable、8 个 Sheet、3 个 Dialog。全量做要单开任务。

骨架必须有的（照 `BookInfoScreenContent` `:299-505`）：

```
HdsNavDestination() {
  Stack({ alignContent: Alignment.Bottom }) {
    // 1. 背景层 BookInfoBackdrop（封面模糊 + 取色）
    // 2. 内容层
    Refresh({ refreshing: this.isTocLoading }) {
      List() {
        ListItem() { /* BookInfoHeader：封面 + 书名 + 作者 + 来源 + 分组标签 */ }
        ListItem() { /* BookInfoActions：四张动作卡 */ }
        ListItem() { /* BookInfoSummary：简介 */ }
      }
    }
    // 3. 右下角「阅读」FAB
  }
}
.titleBar({ content: { title: { mainTitle: this.bookName } } })
.hideTitleBar(false)     // 详情页要顶栏（返回按钮）
```

**四张动作卡（`BookInfoActions` `:1390-1480`，逐字照抄文案与图标语义）**：

| # | 图标 | 文案 | 交互 |
| --- | --- | --- | --- |
| 1 | 三态：冲突 `Shuffle` / 已入架 `Outlined.Book` / 未入架 `BookmarkAdd` | 五分支：`click_to_remove` / `long_press_group` / `already_in_bookshelf` / `bookshelf_conflict_hint` / `add_to_bookshelf` | 点击 = 加/移除书架；**长按 = 打开分组选择** |
| 2 | `FormatListBulleted` | `view_toc` | 点击 → 压 `Routes.TOC` |
| 3 | `Code` | `change_origin` | 点击 → 换源 Sheet（本任务只做入口，Sheet 挂号） |
| 4 | `Timeline` | `read_record` | 点击 → 阅读记录 Sheet（本任务只做入口，Sheet 挂号） |

**加架后的两段提示（`LaunchedEffect(inBookshelf)` `:1403-1416`，load-bearing）**：

```
if (awaitingShelfAddition && inBookshelf) {
    awaitingShelfAddition = false
    showShelfRemoveHint = true;  delay(1000)
    showShelfRemoveHint = false; showLongPressGroupHint = true; delay(1000)
    showLongPressGroupHint = false
} else if (!inBookshelf) {
    awaitingShelfAddition = false; showShelfRemoveHint = false; showLongPressGroupHint = false
}
```

**注释原文**：「未入架但书架里已有同作品副本时，把书架按钮标成冲突态：点击会弹冲突 Sheet，提前告诉用户这一步要问「共存还是迁移」。已入架时按钮不高亮：可做的事情（副本 / 分组 / 删除）改由点击后的删除 Sheet 给出。」

**动作卡本体（`BookInfoActionCard` `:1495`）**：`GlassCard + Column(padding horizontal 8 / vertical 12, spacedBy 4, CenterHorizontally) { 图标; 文字 bodySmall maxLines 2 }`，带 `semantics(mergeDescendants = true) { role = Button; contentDescription = ... }`。

### 5.7 目录页（新建 `entry/src/main/ets/pages/CatalogPage.ets`）

本任务只做骨架：

```
HdsNavDestination() {
  List() {
    // 章节行：序号 + 标题 + 已读/未读标记 + 当前章高亮
  }
}
.titleBar({ content: { title: { mainTitle: '目录' } } })
.onBackPressed(() => { this.pathStack.pop(); return true; })
```

点击章节 → `Navigator.push(stack, Routes.READ_BOOK, { bookUrl, ... })`。正文页 T5 做，**现在先跳到一个明确标注「占位，T5 实现」的 `HdsNavDestination`**。

### 5.8 不许动的东西

- `theme/Tokens.ets` 不加新 token（T1 已经加过材质相关的，本任务不需要新的）
- 五个 tab 页的内容（BookshelfPage / DiscoverPage / HomePage / RssPage / MyPage）**一行不改** —— 本任务只改它们外面那层
- `mock/` 与 `model/` 不改（详情页/目录页用自己的 mock，放在各自页面文件内部或新建 `mock/MockBookInfo.ets`）

---

## 六、验收判据

**注意：判据 ≠ 行为边界。** 下表只判这些项，表外的事项（73 个路由的页面内容、Sheet、搜索页、书源页等）仍要做，只是本任务不单独出判据。

| # | 判据 | 怎么验 | 通过标准 |
| --- | --- | --- | --- |
| 1 | 编译通过 | `bash scripts/build.sh debug` | `BUILD SUCCESSFUL`，**0 个 ERROR**（WARN 允许） |
| 2 | 装上能起 | `hdc install -r` + `aa start -a EntryAbility -b io.legado.harmonyshell` | 进程不崩，首帧出得来，五个 tab 都在 |
| 3 | **栈能压能弹** | 书架点一本书 → 详情页 → 返回 | 回到书架，**书架滚动位置不丢** |
| 4 | 二级页有返回 | 详情页截图 | 左上角有返回按钮，点了能回去 |
| 5 | 系统返回键 | `hdc shell uitest uiInput keyEvent Back` | 在详情页时回书架，**不是退出应用**；在书架时退出应用 |
| 6 | 返回键防连点 | 详情页连按两次 Back | 只退一层（回到书架），不是直接退出 |
| 7 | 73 个路由名都在 | `grep -c "static readonly" router/Routes.ets` | `>= 73`，且逐个与 2.1/2.2 的表能对上 |
| 8 | 设置子页三层栈 | 从书架 → 我的 → 设置 → 阅读设置，看 `stack.getPathStack()` 打印 | 恰好 `[main, settings, settings/read]` 三层 |
| 9 | 五个 tab 仍能切 | 逐个点 | T1 的底栏没被 Navigation 包坏 |
| 10 | 重复点当前 tab 回到顶部 | 书架滚到中间 → 点「书架」tab | 回到顶部 |
| 11 | 顶栏材质探针 | 截图 | 记录「有效果」或「该参数组合无可视效果」，**不许写「不支持」** |
| 12 | 探针已清理 | `ls entry/src/main/ets/pages/` | 没有 `ProbeTitleBar.ets` |
| 13 | 待办账本销账 | 本文件第四节 | 1–8、19–22 项状态改成「已做，见 <文件:行号>」 |

**截图落盘 `docs/screenshots/`，命名 `t2-<描述>.jpeg`，1280x2832。截图前必须 `bash scripts/emu.sh claim` 排队。**

### 6.1 不构成通过的情况（明确排除）

- 「编译过了」不算通过 —— 判据 3、4、5、6 必须上机
- 「路由表写了 73 个名字」但 `pageMap` 里只分发 2 个 —— 判据 7 过、但要在汇报里写明「分发覆盖率 X/73」，**不许写「路由已完成」**
- 「栈能压能弹」但返回后书架滚回顶部 —— 判据 3 不过
- 「`HdsNavigation` 包上了」但 T1 的悬浮底栏消失或贴底 —— 判据 9 不过
- 用 `as object` / `@ts-ignore` / 关掉严格模式绕过类型检查 —— 直接退回
- 顶栏材质没上机就写「已实现」 —— 直接退回

---

## 七、汇报格式（做完按这个写）

```
## 改了什么
<逐文件，带行号>

## 为什么这么改
<每条对着 MD3 哪一处、哪个 SDK 证据>

## 什么没改
<明确列出没动的文件与原因>

## 什么没验
<明确列出没上机的部分、没测的设备档位>

## 待办账本销账
<24 项逐条：已做（文件:行号）/ 挂号（为什么）>

## 路由分发覆盖率
<pageMap 里实际分发了几条 / 73>

## 截图
<docs/screenshots/t2-*.jpeg 清单>
```

---

## 八、只有三条真红线

1. **不许加上游没有的装饰、图标、过渡、色位、语义。** 73 个路由一个不许少，一个不许自己发明；四张动作卡的文案与图标三态照 5.6 的表。
2. **不许伪造证据。** 顶栏材质没验就写没验；分发覆盖率 2/73 就写 2/73。
3. **MD3 与阅读器工程都只读，不 push。** 本工程已有自己的仓库（2026-11-30 建，<https://github.com/hbxs0571/Finislegado-HarmonyOS>），提交只推本工程，不许向两个上游仓推送。

---

## 九、已知会撞的坑

| 现象 | 根因与对策 |
| --- | --- |
| `HdsNavigation` 包上后 T1 悬浮底栏贴底/消失 | 少了 `.hideNavBar(true)`，或 `mode` 不是 `Stack`（宽窗口下 `Auto` 会 Split） |
| `navDestination` 报参数个数错 | builder 类型是 `(name: string, pageInfos: Object) => void`，两个参数 |
| `10605038 arkts-no-untyped-obj-literals` | 对象字面量不能直接进链式调用，先声明显式类型的 `const` |
| `10505001 Cannot find name 'HdsNavDestination'` | 从 `@kit.UIDesignKit` import，不要从 `@hms.hds.*` |
| `NavDestination` 里加 `systemMaterialEffect` 报字段不存在 | 正常，材质只挂 `HdsNavigation.titleBar`，`NavDestination` 侧零命中 |
| `pushPathByName` 第二个参数报类型错 | 用 5.1 的显式 interface，不要传裸对象字面量 |
| 返回后 tab 状态丢了 | `currentIndex` 要存在主壳，不能存在 tab 内部 |
| `stack.getPathStack()` 返回空 | `NavPathStack` 必须在 `@Entry` 组件里 `new` 一次并复用，不能在 build 里 new |
| 长按动作卡没反应 | `GlassCard` 的 `onLongClick` 与 `onClick` 要同时给，只给 `onClick` 时长按会被吞 |
| 详情页返回后书架滚动位置丢 | 书架页的 `Scroller` 要挂在主壳（或 `@Provide`）而不是页内局部变量 |

---

> 任务书版本：**v2**，2026-11-22 07:20。基准：`legado-with-MD3` HEAD `bba5c64df32bcc9d23ac2b3f2f717b00b0ea01b9`。
> v1（2026-11-22 06:25，基准为阅读器工程 `AppRoute` 19 值）已作废，不要照 v1 做。

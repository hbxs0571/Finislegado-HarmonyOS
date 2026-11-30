/**
 * 搜索二级页。
 *
 * 信息架构对齐上游
 * `legado-with-MD3/app/src/main/java/io/legado/app/ui/book/search/SearchScreen.kt`（1209 行）：
 * - 顶栏（:316-362）：返回 + 标题「搜索」+ 三个动作（设置 / 精确搜索 / 筛选）。
 * - 搜索框（:364-389）：胶囊输入框，非空时右侧出现清空按钮。
 * - 主体两态（:408-626）：未提交时是提示面板（书架命中 + 搜索历史），
 *   提交后是结果列表（列表 / 按书源分组两种布局）。
 * - 结果摘要浮条（:592-621）：结果数 + 搜索源进度。
 * - 结果页脚（:1062-1111）：加载中 / 空结果 / 还有更多。
 * - 浮层 8 个（:628-806、:834-917、:1119-1209）。
 *
 * 本轮只做一级界面：搜索是本地 mock 数据过滤，并发搜源、去重、换源、内容质检的执行逻辑
 * 一律走出口挂号（见 docs/notes/T10-SEARCH-IA-AUDIT.md）。
 *
 * 视觉语言照本项目的书架页与 ThemeConfigPage：
 * 真沉浸（ignoreLayoutSafeArea）+ 顶栏 IMMERSIVE_GRADIENT_BLUR 渐变模糊 + 玻璃圆按钮。
 */
import {
  HdsNavigation,
  HdsNavigationTitleBarOptions,
  HdsNavigationBackgroundStyle,
  HdsNavigationTitleBarStyle,
  HdsNavigationTitleMode,
  ScrollEffectOptions,
  ScrollEffectType,
  TitleBarContentOptions,
  TitleBarStyleOptions
} from '@kit.UIDesignKit';
import { LengthMetrics, uiMaterial } from '@kit.ArkUI';
import { ConfigurationConstant, common } from '@kit.AbilityKit';
import {
  BookShelfState,
  MatchMode,
  SearchBookView,
  SearchHistoryView,
  SearchLayout,
  SearchScopeView,
  SearchSourceView,
  SourceType,
  allScope
} from '../model/SearchView';
import { BookView } from '../model/BookView';
import { MOCK_SEARCH_HISTORY, MOCK_SEARCH_RESULTS, MOCK_SOURCES, MOCK_SOURCE_GROUPS } from '../mock/MockSearch';
import { MOCK_BOOKS } from '../mock/MockBooks';
import { SearchBookGridItem, SearchBookListItem } from '../components/SearchBookCard';
import { FontSize, Glass, MIN_TOUCH_TARGET, Radius, ShadowColor, Spacing } from '../theme/Tokens';

/** 顶栏圆按钮尺寸：与书架页 TOP_BAR_BUTTON 同值（上游 TopBarSeriesIconButtonSize = 36dp） */
const TOP_BAR_BUTTON: number = 36;
/** 顶栏图标尺寸：与书架页 TOP_BAR_ICON 同值（上游 TopBarSeriesIconSize = 20dp） */
const TOP_BAR_ICON: number = 20;

/** 搜索框高度：上游 SearchBar.kt 胶囊高 40dp 加上下各 8dp 外边距 */
const SEARCH_BAR_HEIGHT: number = 40;
/** 顶栏内容与状态栏之间的间距，vp。对齐书架页标题行的观感（那里标题在 154px）。 */
const TITLE_TOP_GAP: number = 51;

/** 当前打开的浮层标识。'none' 表示没有浮层。 */
type SearchOverlay =
  'none' | 'clear_history_confirm' | 'empty_scope_alert' | 'scope_sheet' | 'setting_sheet' |
    'quality_sheet' | 'preview_sheet' | 'conflict_sheet' | 'expanded_source_sheet';

@Component
export struct SearchPage {
  /** 返回上一级（书架页） */
  onBack?: () => void = undefined;
  /** 出口回调：所有导航统一走这里 */
  openExit?: (route: string) => void = undefined;
  /** 打开书籍详情：搜索结果的书不在书架里，要连书名与作者一起带过去 */
  onOpenBook?: (bookId: string, name: string, author: string) => void = undefined;

  @StorageProp('safeAreaTop') safeAreaTop: number = 0;

  // ---- 搜索框 ----
  /** 输入框里的即时文本（上游 query） */
  @State query: string = '';
  /** 已提交的搜索词（上游 committedQuery）：为空时展示提示面板 */
  @State committedQuery: string = '';

  // ---- 顶栏开关 ----
  /** 匹配模式：DEFAULT 模糊 / EXACT 精确（顶栏第二个动作，SearchScreen.kt:337-347） */
  @State matchMode: number = MatchMode.DEFAULT;
  /** 搜索范围（顶栏第三个动作，:348-359） */
  @State scope: SearchScopeView = allScope();
  /** 布局：0 列表 / 1 按书源分组（设置面板里改，:686-767） */
  @State layout: SearchLayout = 0;
  /** 搜索类型过滤：空数组表示「全部」；否则是 SourceType 的子集（:748-752） */
  @State sourceTypes: number[] = [];

  // ---- 数据 ----
  @State results: SearchBookView[] = [];
  @State history: SearchHistoryView[] = MOCK_SEARCH_HISTORY.slice();
  @State sources: SearchSourceView[] = MOCK_SOURCES.slice();

  // ---- 运行状态 ----
  /** 是否正在搜索（上游 isSearching） */
  @State isSearching: boolean = false;
  /** 是否还有更多结果（上游 hasMore） */
  @State hasMore: boolean = false;
  /** 已处理的搜索源数（摘要浮条用，上游 processedSources） */
  @State processedSources: number = 0;
  /** 参与搜索的源总数（摘要浮条用，上游 totalSources） */
  @State totalSources: number = 0;

  // ---- 浮层 ----
  @State activeOverlay: SearchOverlay = 'none';
  /** 半模态面板开关（与书架页同一条 sheet 通道） */
  @State sheetShow: boolean = false;
  /** 范围选择草稿（ScopeSelectSheet.kt:51-75 的四个本地状态） */
  @State draftIsAll: boolean = true;
  @State draftIsSourceScope: boolean = false;
  @State draftGroups: string[] = [];
  @State draftSourceUrls: string[] = [];
  /** 范围选择面板的 tab：0 分组 / 1 书源 */
  @State scopeTab: number = 0;
  /** 范围面板的过滤词 */
  @State scopeFilter: string = '';
  /** 预览浮层当前的书 */
  @State previewBook: SearchBookView | undefined = undefined;
  /** 「查看全部」浮层当前的源名与结果 */
  @State expandedSourceName: string = '';
  @State expandedSourceUrl: string = '';
  /** 内容质检的三个输入（:834-917） */
  @State qualityChapterSpec: string = '';
  @State qualityKeywords: string = '';
  @State qualitySkipHeadChars: string = '';

  private scroller: Scroller = new Scroller();
  /** 顶栏内容高度：状态栏避让 27 + 标题行 40 + 搜索框行（40 高 + 上下各 8 间距）。
   *  Scroll 起点在状态栏下沿，所以这里只补顶栏自身的内容高度。 */
  private topAreaHeight: number = 129;

  // ==================== 搜索逻辑（mock 过滤） ====================

  /**
   * 执行搜索。
   * 上游是真的并发搜所有书源（SearchViewModel.kt），这里只在 MOCK_SEARCH_RESULTS 里做
   * 书名/作者子串匹配，再按「搜索范围 / 搜索类型 / 匹配模式」三道过滤。
   * 匹配模式 EXACT 时要求书名或作者与查询完全相等（上游 MatchMode.EXACT 的语义）。
   */
  private doSearch(word: string): void {
    const trimmed: string = word.trim();
    if (trimmed.length === 0) {
      return;
    }
    this.committedQuery = trimmed;
    this.isSearching = true;
    this.processedSources = 0;
    this.totalSources = this.activeSources().length;

    // 本轮没有真实网络请求，用极短延时模拟「搜索中」这一帧，让加载态可被看见。
    setTimeout(() => {
      const matched: SearchBookView[] = [];
      for (const book of MOCK_SEARCH_RESULTS) {
        if (!this.matchesQuery(book, trimmed)) {
          continue;
        }
        if (!this.matchesType(book)) {
          continue;
        }
        if (!this.matchesScope(book)) {
          continue;
        }
        matched.push(book);
      }
      this.results = matched;
      this.processedSources = this.totalSources;
      this.isSearching = false;
      this.hasMore = false;
      this.pushHistory(trimmed);
    }, 220);
  }

  /** 书名或作者命中查询词。EXACT 要求完全相等。 */
  private matchesQuery(book: SearchBookView, word: string): boolean {
    if (this.matchMode === MatchMode.EXACT) {
      return book.name === word || book.author === word;
    }
    return book.name.includes(word) || book.author.includes(word);
  }

  /** 搜索类型过滤：空数组 = 全部。 */
  private matchesType(book: SearchBookView): boolean {
    if (this.sourceTypes.length === 0) {
      return true;
    }
    const source: SearchSourceView | undefined = this.sourceOf(book.origin);
    if (source === undefined) {
      return false;
    }
    return this.sourceTypes.includes(source.sourceType);
  }

  /** 搜索范围过滤：全部 / 分组 / 具体书源三选一。 */
  private matchesScope(book: SearchBookView): boolean {
    if (this.scope.isAll) {
      return true;
    }
    if (this.scope.isSourceScope) {
      return this.scope.sourceUrls.includes(book.origin);
    }
    const source: SearchSourceView | undefined = this.sourceOf(book.origin);
    if (source === undefined || source.groupName === undefined) {
      return false;
    }
    return this.scope.groupNames.includes(source.groupName);
  }

  private sourceOf(url: string): SearchSourceView | undefined {
    return this.sources.find((s: SearchSourceView) => s.url === url);
  }

  /** 参与搜索的源（只算启用的）。 */
  private activeSources(): SearchSourceView[] {
    return this.sources.filter((s: SearchSourceView) => s.enabled);
  }

  /** 把搜索词插到历史最前面（去重）。上游 SearchViewModel 的历史是持久化的。 */
  private pushHistory(word: string): void {
    const rest: SearchHistoryView[] = this.history.filter((h: SearchHistoryView) => h.word !== word);
    rest.unshift({ word: word, time: Date.now() });
    this.history = rest.slice(0, 30);
  }

  // ==================== 提示面板数据 ====================

  /** 书架命中的书：书名或作者含输入词（上游 visibleHints，:967-968）。 */
  private shelfHints(): BookView[] {
    const word: string = this.query.trim();
    if (word.length === 0) {
      return [];
    }
    return MOCK_BOOKS.filter((b: BookView) => b.title.includes(word) || b.author.includes(word));
  }

  // ==================== 结果分组 ====================

  /** 结果按来源分组后的源列表（保持结果里首次出现的顺序）。 */
  private resultOrigins(): string[] {
    const seen: string[] = [];
    for (const book of this.results) {
      if (!seen.includes(book.origin)) {
        seen.push(book.origin);
      }
    }
    return seen;
  }

  /** 某个来源下的结果。 */
  private resultsOfOrigin(origin: string): SearchBookView[] {
    return this.results.filter((b: SearchBookView) => b.origin === origin);
  }

  /** 来源显示名。 */
  private originLabel(origin: string): string {
    const source: SearchSourceView | undefined = this.sourceOf(origin);
    if (source !== undefined) {
      return source.name;
    }
    const first: SearchBookView | undefined = this.results.find((b: SearchBookView) => b.origin === origin);
    return first !== undefined && first.originName !== undefined ? first.originName : origin;
  }

  // ==================== 顶栏开关状态 ====================

  /** 设置动作是否处于激活态（上游 :325-336 checked 语义）。 */
  private settingChecked(): boolean {
    return this.layout === 1 || this.sourceTypes.length > 0;
  }

  /** 筛选动作是否处于激活态（上游 :348-359 checked = !isAllScope）。 */
  private scopeChecked(): boolean {
    return !this.scope.isAll;
  }

  /** 搜索范围的一句话描述（筛选按钮下方/浮层标题里用）。 */
  private scopeLabel(): string {
    if (this.scope.isAll) {
      return '全部书源';
    }
    if (this.scope.isSourceScope) {
      return `${this.scope.sourceUrls.length} 个书源`;
    }
    if (this.scope.groupNames.length === 1) {
      return this.scope.groupNames[0];
    }
    return `${this.scope.groupNames.length} 个分组`;
  }

  // ==================== 浮层 ====================

  private closeOverlay(): void {
    this.activeOverlay = 'none';
    this.sheetShow = false;
  }

  /** 底部面板类浮层（除对话框外的都走 bindSheet）。 */
  private isSheetOverlay(): boolean {
    return this.activeOverlay === 'scope_sheet' || this.activeOverlay === 'setting_sheet' ||
      this.activeOverlay === 'quality_sheet' || this.activeOverlay === 'preview_sheet' ||
      this.activeOverlay === 'conflict_sheet' || this.activeOverlay === 'expanded_source_sheet';
  }

  private openSheet(overlay: SearchOverlay): void {
    this.activeOverlay = overlay;
    this.sheetShow = true;
  }

  /** 范围选择面板：从当前范围灌草稿。 */
  private openScopeSheet(): void {
    this.draftIsAll = this.scope.isAll;
    this.draftIsSourceScope = this.scope.isSourceScope;
    this.draftGroups = this.scope.groupNames.slice();
    this.draftSourceUrls = this.scope.sourceUrls.slice();
    this.scopeTab = 0;
    this.scopeFilter = '';
    this.openSheet('scope_sheet');
  }

  /** 应用范围草稿（ScopeSelectSheet 的 endAction 对勾，:35-240）。 */
  private applyScopeDraft(): void {
    this.scope = {
      isAll: this.draftIsAll,
      groupNames: this.draftGroups.slice(),
      sourceUrls: this.draftSourceUrls.slice(),
      isSourceScope: this.draftIsSourceScope
    };
    this.closeOverlay();
    if (this.committedQuery.length > 0) {
      this.doSearch(this.committedQuery);
    }
  }

  /** 切「全部书源」：清空分组与书源两个集合（上游 isAll = 集合为空）。 */
  private toggleDraftAll(): void {
    this.draftIsAll = !this.draftIsAll;
    if (this.draftIsAll) {
      this.draftGroups = [];
      this.draftSourceUrls = [];
    }
  }

  /** 切某个分组：选分组就清空书源。 */
  private toggleDraftGroup(group: string): void {
    const next: string[] = this.draftGroups.filter((g: string) => g !== group);
    // 原来在集合里 → 去掉；不在 → 加上
    if (next.length === this.draftGroups.length) {
      next.push(group);
    }
    this.draftGroups = next;
    this.draftSourceUrls = [];
    this.draftIsSourceScope = false;
    this.draftIsAll = this.draftGroups.length === 0;
  }

  /** 切某个书源：选书源就清空分组。 */
  private toggleDraftSource(url: string): void {
    const next: string[] = this.draftSourceUrls.filter((u: string) => u !== url);
    if (next.length === this.draftSourceUrls.length) {
      next.push(url);
    }
    this.draftSourceUrls = next;
    this.draftGroups = [];
    this.draftIsSourceScope = true;
    this.draftIsAll = this.draftSourceUrls.length === 0;
  }

  /** 切搜索类型（设置面板里的四项）。 */
  private toggleSourceType(type: number): void {
    const next: number[] = this.sourceTypes.filter((t: number) => t !== type);
    if (next.length === this.sourceTypes.length) {
      next.push(type);
    }
    this.sourceTypes = next;
    if (this.committedQuery.length > 0) {
      this.doSearch(this.committedQuery);
    }
  }

  /** 书源 tab 过滤后的书源列表。 */
  private filteredSources(): SearchSourceView[] {
    const word: string = this.scopeFilter.trim();
    if (word.length === 0) {
      return this.sources;
    }
    return this.sources.filter((s: SearchSourceView) => s.name.includes(word) ||
      (s.groupName !== undefined && s.groupName.includes(word)));
  }

  // ==================== 构建 ====================

  build() {
    // 顶栏内容走 titleBarOptions().stackBuilder（系统材质区），
    // 玻璃与状态栏避让都由系统负责。
    // 外层 Stack 只用来叠对话框类浮层（它们必须盖在系统标题栏之上）。
    Stack({ alignContent: Alignment.Top }) {
      HdsNavigation() {
        Scroll(this.scroller) {
          Column() {
            // 顶部留白：让内容从系统标题栏下方开始。
            // 标题栏（TitleBar）是系统的，Scroll 起点已在状态栏之下，
            // 所以这里只补标题栏自身的内容高度。
            Row().width('100%').height(this.topAreaHeight);

            if (this.committedQuery.length === 0) {
              this.suggestionPanel();
            } else {
              this.resultBody();
            }

            // 底部留白
            Row().width('100%').height(Spacing.SCROLL_BOTTOM);
          }
          .width('100%')
        }
        .width('100%')
        .height('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .align(Alignment.Top)
      }
      .width('100%')
      .height('100%')
      .mode(NavigationMode.Stack)
      .hideBackButton(true)
      .hideToolBar(true)
      .titleMode(HdsNavigationTitleMode.FULL)
      .titleBar(this.titleBarOptions())
      .bindToScrollable([this.scroller])
      .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
      .width('100%')
      .height('100%')
      .backgroundColor($r('sys.color.background_primary'))
      // 底部面板类浮层统一走一条 sheet 通道（避免多个 bindSheet 打架）
      .bindSheet($$this.sheetShow, this.sheetBody(), {
        height: SheetSize.FIT_CONTENT,
        detents: [SheetSize.FIT_CONTENT, SheetSize.LARGE],
        showClose: false,
        dragBar: false,
        backgroundColor: this.sheetBackground(),
        onDisappear: () => {
          this.sheetShow = false;
          this.closeOverlay();
        }
      })

      // 对话框类浮层：自绘遮罩 + 居中卡片（对齐上游 AppAlertDialog）
      if (this.activeOverlay === 'clear_history_confirm' || this.activeOverlay === 'empty_scope_alert') {
        this.dialogLayer();
      }
    }
    .width('100%')
    .height('100%')
  }

  // ==================== 顶栏 ====================

  /** 顶栏：渐变模糊蒙版 + 内容走 stackBuilder（系统材质区）。 */
  private titleBarOptions(): HdsNavigationTitleBarOptions {
    const transparentBg: HdsNavigationBackgroundStyle = {
      backgroundColor: Color.Transparent,
      maskExtraHeight: 0
    };
    const transparentBar: HdsNavigationTitleBarStyle = {
      backgroundStyle: transparentBg
    };
    const scrollEffectBg: HdsNavigationBackgroundStyle = {
      backgroundColor: Color.Transparent,
      maskExtraHeight: 20,
      blurRadius: 13
    };
    const scrollEffectBar: HdsNavigationTitleBarStyle = {
      backgroundStyle: scrollEffectBg
    };
    const scrollEffect: ScrollEffectOptions = {
      enableScrollEffect: true,
      scrollEffectType: ScrollEffectType.IMMERSIVE_GRADIENT_BLUR
    };
    const style: TitleBarStyleOptions = {
      originalStyle: transparentBar,
      scrollEffectStyle: scrollEffectBar,
      scrollEffectOpts: scrollEffect
    };
    const content: TitleBarContentOptions = {
      // 顶栏内容放进 stackBuilder（系统认定的材质渲染区）。
      // 为什么不能放在 NavBarContent 的自绘 Stack 里：systemMaterial/uiMaterial 只在
      // HdsNavigation 标题栏的 stackBuilder、底栏等系统区域渲染，普通 Stack 里零显示
      // （本项目已有两轮实测，见 MyPage.ets 设置浮窗标题栏的注释）。
      stackBuilder: (): void => {
        this.titleStack();
      }
    };
    const options: HdsNavigationTitleBarOptions = {
      style: style,
      content: content
    };
    return options;
  }

  /**
   * 顶栏内容：标题行（返回 + 标题 + 三个动作）+ 搜索框行。
   * 放在 HdsNavigation 的 stackBuilder 里——这是系统认定的材质渲染区，
   * 按钮的 uiMaterial 玻璃与空间动效只有在这里才会渲染。
   */
  @Builder
  titleStack() {
    Column() {
      // 状态栏避让：顶栏内容在 stackBuilder 里是从状态栏下沿开始的，
      // 直接贴上去会和状态栏文字挤在一起。这里放一条真实高度的占位行把它推开。
      // （不用 padding：会压缩内容高度把搜索框压扁；不用 offset：挂在 stackBuilder
      //   根节点上实测零位移。）
      Row()
        .width('100%')
        .height(TITLE_TOP_GAP)

      // 标题行
      Row() {
        // 返回（上游 :318-323 navigationIcon）
        this.circleButton('sys.symbol.chevron_left', '返回', () => {
          if (this.onBack !== undefined) {
            this.onBack();
          }
        });
        Text('搜索')
          .fontSize(FontSize.TITLE_L)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
          .margin({ left: Spacing.S, right: Spacing.S })
        // 设置（:325-336）
        this.circleButton('sys.symbol.slider_horizontal_2', '搜索设置', () => {
          this.openSheet('setting_sheet');
        }, this.settingChecked());
        // 精确搜索（:337-347）
        this.circleButton(this.matchMode === MatchMode.EXACT ? 'sys.symbol.checkmark' : 'sys.symbol.scope',
          '精确搜索', () => {
            this.matchMode = this.matchMode === MatchMode.EXACT ? MatchMode.DEFAULT : MatchMode.EXACT;
            if (this.committedQuery.length > 0) {
              this.doSearch(this.committedQuery);
            }
          }, this.matchMode === MatchMode.EXACT);
        // 筛选（:348-359）
        this.circleButton('sys.symbol.funnel', `搜索范围：${this.scopeLabel()}`, () => {
          this.openScopeSheet();
        }, this.scopeChecked());
      }
      .width('100%')
      .height(MIN_TOUCH_TARGET)
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })

      // 搜索框行（:364-389）
      Row() {
        Row() {
          SymbolGlyph($r('sys.symbol.magnifyingglass'))
            .fontSize(16)
            .fontColor([$r('sys.color.font_tertiary')])
            .margin({ right: Spacing.S })
          TextInput({ text: $$this.query, placeholder: '搜索书名或作者' })
            .layoutWeight(1)
            .height(SEARCH_BAR_HEIGHT)
            .padding(0)
            .backgroundColor(Color.Transparent)
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.font_primary'))
            .placeholderColor($r('sys.color.font_tertiary'))
            .placeholderFont({ size: FontSize.BODY })
            .enterKeyType(EnterKeyType.Search)
            .onChange((value: string) => {
              this.query = value;
              // 清空输入框等于回到提示面板（上游 :364-389 trailingIcon 清空的语义）
              if (value.length === 0) {
                this.committedQuery = '';
                this.results = [];
              }
            })
            .onSubmit(() => {
              this.doSearch(this.query);
            })
          if (this.query.length > 0) {
            SymbolGlyph($r('sys.symbol.xmark_circle_fill'))
              .fontSize(16)
              .fontColor([$r('sys.color.font_tertiary')])
              .margin({ left: Spacing.S })
              .onClick(() => {
                this.query = '';
                this.committedQuery = '';
                this.results = [];
              })
              .accessibilityText('清空输入')
          }
        }
        .layoutWeight(1)
        .height(SEARCH_BAR_HEIGHT)
        .alignItems(VerticalAlign.Center)
        .padding({ left: Spacing.M, right: Spacing.M })
        .borderRadius(Radius.FULL)
        // 搜索框玻璃：与顶栏按钮同一份材质配方（THIN + 0% 白），
        // 但不挂 interactive / lightEffect —— 输入区需要稳定，按压形变会让光标与文字跟着抖。
        // 注意：systemMaterial 会接管 backgroundColor，官方建议不要同时设，故不再给底色。
        .systemMaterial(new uiMaterial.ImmersiveMaterial({
          style: uiMaterial.ImmersiveStyle.THIN,
          materialColor: Glass.MATERIAL_TINT
        }))
      }
      .width('100%')
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.S, bottom: Spacing.S })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 顶栏玻璃圆按钮。active 时用选中色（上游 TopBarAnimatedActionButton 的 checked）。 */
  @Builder
  circleButton(symbol: string, label: string, action: () => void, active: boolean = false) {
    Stack() {
      SymbolGlyph($r(symbol))
        .fontSize(TOP_BAR_ICON)
        .fontColor([active ? $r('sys.color.font_on_primary') : $r('sys.color.font_primary')])
    }
    .width(TOP_BAR_BUTTON)
    .height(TOP_BAR_BUTTON)
    .borderRadius(Radius.FULL)
    .backgroundColor(active ? $r('sys.color.brand') : Color.Transparent)
    .systemMaterial(new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.THIN,
      materialColor: Glass.MATERIAL_TINT,
      interactive: true,
      lightEffect: { color: Glass.LIGHT_COLOR }
    }))
    .alignContent(Alignment.Center)
    .margin({ left: Spacing.XS })
    .onClick(action)
    .accessibilityText(label)
  }

  // ==================== 提示面板 ====================

  /** 未提交时的提示面板：书架命中 + 搜索历史（上游 :956-1060）。 */
  @Builder
  suggestionPanel() {
    Column() {
      // 书架命中段
      if (this.shelfHints().length > 0) {
        this.sectionHeader('书架');
        ForEach(this.shelfHints(), (book: BookView) => {
          this.selectionRow(book.title, book.author, () => {
            this.query = book.title;
            this.doSearch(book.title);
          }, undefined);
        }, (book: BookView) => book.id)
      }

      // 搜索历史段
      Row() {
        Text('搜索历史')
          .fontSize(FontSize.BODY_S)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_secondary'))
          .layoutWeight(1)
        if (this.history.length > 0) {
          // 官方用垃圾桶图标而不是「清空」文字
          SymbolGlyph($r('sys.symbol.trash'))
            .fontSize(20)
            .fontColor([$r('sys.color.font_secondary')])
            .padding(Spacing.S)
            .onClick(() => {
              this.activeOverlay = 'clear_history_confirm';
            })
            .accessibilityText('清空搜索历史')
        }
      }
      .width('100%')
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.L, bottom: Spacing.S })

      if (this.history.length === 0) {
        // 上游 :1027-1042 search_empty
        Column() {
          Text('暂无搜索历史')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_tertiary'))
        }
        .width('100%')
        .padding({ top: Spacing.XXL, bottom: Spacing.XXL })
        .justifyContent(FlexAlign.Center)
      } else {
        // 官方是胶囊标签流式排列（Flex 换行），不是一个词占一整行
        Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(Spacing.S), cross: LengthMetrics.vp(Spacing.S) } }) {
          ForEach(this.history, (item: SearchHistoryView) => {
            Text(item.word)
              .fontSize(FontSize.BODY_S)
              .fontColor($r('sys.color.font_primary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .constraintSize({ maxWidth: '80%' })
              .padding({ left: Spacing.M, right: Spacing.M, top: Spacing.S, bottom: Spacing.S })
              .backgroundColor($r('sys.color.comp_background_secondary'))
              .borderRadius(Radius.FULL)
              .onClick(() => {
                this.query = item.word;
                this.doSearch(item.word);
              })
          }, (item: SearchHistoryView) => item.word)
        }
        .width('100%')
        .padding({ left: Spacing.PAGE, right: Spacing.PAGE, bottom: Spacing.S })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 段落标题。 */
  @Builder
  sectionHeader(title: string) {
    Text(title)
      .fontSize(FontSize.BODY_S)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('sys.color.font_secondary'))
      .width('100%')
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.L, bottom: Spacing.S })
  }

  /** 提示面板的一行（上游 SelectionItemCard：title + subtitle + 可选尾部按钮）。 */
  @Builder
  selectionRow(title: string, subtitle: string, onTap: () => void, onTrailing?: () => void) {
    Row() {
      Column() {
        Text(title)
          .fontSize(FontSize.BODY)
          .fontColor($r('sys.color.font_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        if (subtitle.length > 0) {
          Text(subtitle)
            .fontSize(FontSize.CAPTION)
            .fontColor($r('sys.color.font_tertiary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
            .margin({ top: 2 })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (onTrailing !== undefined) {
        SymbolGlyph($r('sys.symbol.xmark'))
          .fontSize(14)
          .fontColor([$r('sys.color.font_tertiary')])
          .padding(Spacing.S)
          .onClick(() => {
            if (onTrailing !== undefined) {
              onTrailing();
            }
          })
          .accessibilityText('删除')
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.M, bottom: Spacing.M })
    .onClick(onTap)
  }

  // ==================== 结果区 ====================

  /** 结果区（上游 :436-623）。 */
  @Builder
  resultBody() {
    Column() {
      // 摘要浮条（:592-621）
      this.summaryBar();

      if (this.results.length === 0 && !this.isSearching) {
        // 空结果：上游居中 SearchResultFooter
        Column() {
          Text('没有找到相关书籍')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_tertiary'))
        }
        .width('100%')
        .padding({ top: Spacing.XXL * 2 })
        .justifyContent(FlexAlign.Center)
      } else {
        if (this.layout === 1) {
          // 按书源分组布局（:459-540）
          ForEach(this.resultOrigins(), (origin: string) => {
            this.sourceSection(origin);
          }, (origin: string) => origin)
        } else {
          // 列表布局（:541-590）
          ForEach(this.results, (book: SearchBookView) => {
            SearchBookListItem({
              book: book,
              onOpen: (b: SearchBookView) => {
                this.openBookDetail(b);
              },
              onLongPress: (b: SearchBookView) => {
                this.previewBook = b;
                this.openSheet('preview_sheet');
              }
            })
          }, (book: SearchBookView) => book.key)
        }
      }

      // 页脚（:1062-1111）
      this.resultFooter();
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 结果摘要浮条：结果数 + 搜索源进度。 */
  @Builder
  summaryBar() {
    Row() {
      Text(this.isSearching ? '搜索中…' : `${this.results.length} 条结果`)
        .fontSize(FontSize.CAPTION)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_secondary'))
      Text(` · ${this.processedSources}/${this.totalSources} 源`)
        .fontSize(FontSize.CAPTION)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_tertiary'))
    }
    .padding({ left: Spacing.M, right: Spacing.M, top: Spacing.S, bottom: Spacing.S })
    .borderRadius(Radius.L)
    .backgroundColor($r('sys.color.comp_background_secondary'))
    .margin({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.S, bottom: Spacing.S })
  }

  /** 一个书源的结果段（上游 SearchSourceSection.kt:37-117）。 */
  @Builder
  sourceSection(origin: string) {
    Column() {
      // 标题行（上游 SearchSourceSection.kt:60-86）：
      // 源名 titleSmall Bold + 数量角标（TextCard，start 12dp）+ 右侧「查看全部」Tonal 按钮
      Row() {
        Text(this.originLabel(origin))
          .fontSize(FontSize.BODY_S)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .flexShrink(1)
        // 数量角标：上游 TextCard("${items.size}", padding start 12dp)
        Text(`${this.resultsOfOrigin(origin).length}`)
          .fontSize(FontSize.CAPTION)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_secondary'))
          .padding({ left: Spacing.S, right: Spacing.S, top: 2, bottom: 2 })
          .borderRadius(Radius.S)
          .backgroundColor($r('sys.color.comp_background_secondary'))
          .margin({ left: Spacing.M })
        Blank()
        // 查看全部（上游 SmallTonalButton + ArrowForward 图标）
        Row() {
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontSize(16)
            .fontColor([$r('sys.color.font_secondary')])
        }
        .width(32)
        .height(32)
        .borderRadius(Radius.FULL)
        .backgroundColor($r('sys.color.comp_background_secondary'))
        .justifyContent(FlexAlign.Center)
        .alignItems(VerticalAlign.Center)
        .accessibilityText('查看全部')
        .onClick(() => {
          this.expandedSourceUrl = origin;
          this.expandedSourceName = this.originLabel(origin);
          this.openSheet('expanded_source_sheet');
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.M, bottom: Spacing.M })

      // 横向滚动的网格卡（上游 LazyRow：spacedBy 12dp、卡片宽 100dp、自适应左右边距）
      Scroll() {
        Row({ space: Spacing.M }) {
          ForEach(this.resultsOfOrigin(origin), (book: SearchBookView) => {
            Column() {
              SearchBookGridItem({
                book: book,
                onOpen: (b: SearchBookView) => {
                  this.openBookDetail(b);
                },
                onLongPress: (b: SearchBookView) => {
                  this.previewBook = b;
                  this.openSheet('preview_sheet');
                }
              })
            }
            .width(100)
          }, (book: SearchBookView) => book.key)
        }
        .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      // Row 的内容宽度小于 Scroll 时默认居中，必须显式左对齐（上游 LazyRow 从左侧排起）
      .align(Alignment.Start)
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 结果页脚：加载中 / 空 / 还有更多（上游 :1062-1111）。 */
  @Builder
  resultFooter() {
    Column() {
      if (this.isSearching) {
        Row({ space: Spacing.S }) {
          LoadingProgress()
            .width(20)
            .height(20)
            .color($r('sys.color.brand'))
          Text('正在搜索…')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_tertiary'))
        }
      } else {
        if (this.results.length === 0) {
          Text('没有找到相关书籍')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_tertiary'))
        } else {
          if (this.hasMore) {
            Text('上滑加载更多')
              .fontSize(FontSize.BODY_S)
              .fontColor($r('sys.color.font_tertiary'))
          } else {
            Text('已经到底了')
              .fontSize(FontSize.BODY_S)
              .fontColor($r('sys.color.font_tertiary'))
          }
        }
      }
    }
    .width('100%')
    .padding({ top: Spacing.XL, bottom: Spacing.XL })
    .justifyContent(FlexAlign.Center)
  }

  /** 打开书籍详情：搜索结果的书不在书架里，按 id 找不到，靠书名 + 作者定位。 */
  private openBookDetail(book: SearchBookView): void {
    if (this.onOpenBook !== undefined) {
      this.onOpenBook(book.key, book.name, book.author);
      return;
    }
    if (this.openExit !== undefined) {
      this.openExit('BookDetail');
    } else {
      this.toast(`演示版：书籍详情未接入（${book.name}）`);
    }
  }

  private toast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message, duration: 2000 });
    } catch (e) {
      // 拿不到 UIContext 时不装作成功
    }
  }

  // ==================== 浮层内容 ====================

  /** 对话框层：清空历史确认 / 空范围提示（上游 AppAlertDialog）。 */
  @Builder
  dialogLayer() {
    Column() {
      Column() {
        Text(this.activeOverlay === 'clear_history_confirm' ? '提示' : '提示')
          .fontSize(FontSize.TITLE_S)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .width('100%')
        Text(this.dialogText())
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_secondary'))
          .width('100%')
          .margin({ top: Spacing.S })
        Row() {
          Blank()
          Text('取消')
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.font_secondary'))
            .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.S, bottom: Spacing.S })
            .onClick(() => {
              this.closeOverlay();
            })
          Text('确定')
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.brand'))
            .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.S, bottom: Spacing.S })
            .onClick(() => {
              this.confirmDialog();
            })
        }
        .width('100%')
        .margin({ top: Spacing.L })
      }
      .width('calc(100% - 64vp)')
      .constraintSize({ maxWidth: 400 })
      .padding(Spacing.XL)
      .borderRadius(Radius.XL)
      .backgroundColor($r('sys.color.comp_background_primary'))
      .shadow({ radius: 24, color: ShadowColor.LIGHT, offsetY: 8 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#66000000')
    .onClick(() => {
      this.closeOverlay();
    })
  }

  /** 对话框正文。 */
  private dialogText(): string {
    if (this.activeOverlay === 'clear_history_confirm') {
      // 上游 :628-641 sure_clear_search_history
      return '确定清空全部搜索历史？';
    }
    // 上游 :643-660 按 wasMatchMode 二选一
    return this.matchMode === MatchMode.EXACT
      ? '当前搜索范围下没有可用书源，是否关闭精确搜索后重试？'
      : '当前搜索范围下没有可用书源，是否切换到全部书源？';
  }

  /** 对话框确定。 */
  private confirmDialog(): void {
    if (this.activeOverlay === 'clear_history_confirm') {
      this.history = [];
      this.closeOverlay();
      return;
    }
    // 空范围提示的确定：关精确搜索 + 切全部书源（上游 ConfirmEmptyScopeAction）
    this.matchMode = MatchMode.DEFAULT;
    this.scope = allScope();
    this.closeOverlay();
    if (this.committedQuery.length > 0) {
      this.doSearch(this.committedQuery);
    }
  }

  /** 半模态浮窗外壳：标题行 + 内容。 */
  @Builder
  sheetBody() {
    Column() {
      Row() {
        Text(this.sheetTitle())
          .fontSize(FontSize.TITLE_S)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
        Stack() {
          SymbolGlyph($r('sys.symbol.xmark'))
            .fontSize(18)
            .fontColor([$r('sys.color.font_primary')])
        }
        .width(MIN_TOUCH_TARGET)
        .height(MIN_TOUCH_TARGET)
        .borderRadius(Radius.FULL)
        .systemMaterial(new uiMaterial.ImmersiveMaterial({
          style: uiMaterial.ImmersiveStyle.THIN,
          materialColor: Glass.MATERIAL_TINT,
          interactive: true,
          lightEffect: { color: Glass.LIGHT_COLOR }
        }))
        .alignContent(Alignment.Center)
        .onClick(() => {
          this.closeOverlay();
        })
        .accessibilityText('关闭')
      }
      .width('100%')
      .height(MIN_TOUCH_TARGET)
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.L, right: Spacing.PAGE })

      this.sheetContent();
    }
    .width('100%')
    // 不设 height('100%')：FIT_CONTENT 档位下面板高度由内容决定，
    // 写死 100% 会让面板高度算成 0，bindSheet 随即把自己关掉。
  }

  /** 浮窗标题。 */
  private sheetTitle(): string {
    if (this.activeOverlay === 'scope_sheet') {
      return '选择搜索范围';
    }
    if (this.activeOverlay === 'setting_sheet') {
      return '搜索设置';
    }
    if (this.activeOverlay === 'quality_sheet') {
      return '内容质检';
    }
    if (this.activeOverlay === 'preview_sheet') {
      return this.previewBook !== undefined ? this.previewBook.name : '书籍预览';
    }
    if (this.activeOverlay === 'conflict_sheet') {
      return '已在书架';
    }
    if (this.activeOverlay === 'expanded_source_sheet') {
      return this.expandedSourceName;
    }
    return '';
  }

  /** 浮窗内容分流。 */
  @Builder
  sheetContent() {
    if (this.activeOverlay === 'scope_sheet') {
      this.scopeSheetContent();
    } else if (this.activeOverlay === 'setting_sheet') {
      this.settingSheetContent();
    } else if (this.activeOverlay === 'quality_sheet') {
      this.qualitySheetContent();
    } else if (this.activeOverlay === 'preview_sheet') {
      this.previewSheetContent();
    } else if (this.activeOverlay === 'conflict_sheet') {
      this.conflictSheetContent();
    } else if (this.activeOverlay === 'expanded_source_sheet') {
      this.expandedSourceContent();
    }
  }

  /** 面板底色：跟着当前颜色模式走（与 ThemeConfigPage.sheetBackground 同口径）。 */
  private sheetBackground(): ResourceColor {
    const host = this.getUIContext().getHostContext();
    let isDark: boolean = true;
    if (host !== undefined) {
      const abilityCtx = host as common.UIAbilityContext;
      isDark = abilityCtx.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    }
    return isDark ? '#202020' : '#F1F3F5';
  }

  /** 范围选择面板内容（ScopeSelectSheet.kt:35-240）。 */
  @Builder
  scopeSheetContent() {
    Column() {
      // 过滤输入框
      Row() {
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(14)
          .fontColor([$r('sys.color.font_tertiary')])
          .margin({ right: Spacing.S })
        TextInput({ text: $$this.scopeFilter, placeholder: '筛选分组或书源' })
          .layoutWeight(1)
          .height(36)
          .padding(0)
          .backgroundColor(Color.Transparent)
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_primary'))
          .placeholderColor($r('sys.color.font_tertiary'))
      }
      .width('100%')
      .height(36)
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.M, right: Spacing.M })
      .borderRadius(Radius.FULL)
      .backgroundColor($r('sys.color.comp_background_tertiary'))
      .margin({ left: Spacing.L, right: Spacing.L, top: Spacing.S })

      // 「全部书源」
      this.checkRow('全部书源', '', this.draftIsAll, () => {
        this.toggleDraftAll();
      });

      // tab：分组 / 书源
      Row() {
        this.tabItem('分组', 0);
        this.tabItem('书源', 1);
      }
      .width('100%')
      .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.S })

      Scroll() {
        Column() {
          if (this.scopeTab === 0) {
            ForEach(MOCK_SOURCE_GROUPS, (group: string) => {
              this.checkRow(group, '', this.draftGroups.includes(group) && !this.draftIsSourceScope, () => {
                this.toggleDraftGroup(group);
              });
            }, (group: string) => group)
          } else {
            if (this.filteredSources().length === 0) {
              Column() {
                Text('没有匹配的书源')
                  .fontSize(FontSize.BODY_S)
                  .fontColor($r('sys.color.font_tertiary'))
              }
              .width('100%')
              .padding({ top: Spacing.XL, bottom: Spacing.XL })
              .justifyContent(FlexAlign.Center)
            } else {
              ForEach(this.filteredSources(), (source: SearchSourceView) => {
                this.checkRow(source.name, source.groupName !== undefined ? source.groupName : '',
                  this.draftSourceUrls.includes(source.url) && this.draftIsSourceScope, () => {
                    this.toggleDraftSource(source.url);
                  });
              }, (source: SearchSourceView) => source.url)
            }
          }
        }
        .width('100%')
      }
      .constraintSize({ maxHeight: 480 })
      .scrollBar(BarState.Off)
      .width('100%')
      .margin({ top: Spacing.S })

      // 确定（上游 endAction 对勾）
      Button('确定')
        .width('calc(100% - 32vp)')
        .height(MIN_TOUCH_TARGET)
        .borderRadius(Radius.FULL)
        .backgroundColor($r('sys.color.brand'))
        .fontColor($r('sys.color.font_on_primary'))
        .fontSize(FontSize.BODY)
        .margin({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.L })
        .onClick(() => {
          this.applyScopeDraft();
        })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 范围面板的 tab 项。 */
  @Builder
  tabItem(title: string, index: number) {
    Text(title)
      .fontSize(FontSize.BODY)
      .fontWeight(this.scopeTab === index ? FontWeight.Bold : FontWeight.Normal)
      .fontColor(this.scopeTab === index ? $r('sys.color.font_primary') : $r('sys.color.font_tertiary'))
      .padding({ left: Spacing.M, right: Spacing.M, top: Spacing.S, bottom: Spacing.S })
      .borderRadius(Radius.FULL)
      .backgroundColor(this.scopeTab === index ? $r('sys.color.comp_background_tertiary') : Color.Transparent)
      .margin({ right: Spacing.S })
      .onClick(() => {
        this.scopeTab = index;
      })
  }

  /** 带勾选框的一行（上游 SelectionItemCard + AppCheckbox）。 */
  @Builder
  checkRow(title: string, subtitle: string, checked: boolean, onTap: () => void) {
    Row() {
      Column() {
        Text(title)
          .fontSize(FontSize.BODY)
          .fontColor($r('sys.color.font_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        if (subtitle.length > 0) {
          Text(subtitle)
            .fontSize(FontSize.CAPTION)
            .fontColor($r('sys.color.font_tertiary'))
            .maxLines(1)
            .width('100%')
            .margin({ top: 2 })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (checked) {
        SymbolGlyph($r('sys.symbol.checkmark'))
          .fontSize(18)
          .fontColor([$r('sys.color.brand')])
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.M })
    .onClick(onTap)
  }

  /** 搜索设置面板（上游 :686-767）。 */
  @Builder
  settingSheetContent() {
    Column() {
      // 布局模式（:700-730 CompactDropdownSettingItem）
      Row() {
        SymbolGlyph($r(this.layout === 1 ? 'sys.symbol.square_grid_2x2' : 'sys.symbol.list_bullet'))
          .fontSize(20)
          .fontColor([$r('sys.color.font_secondary')])
          .margin({ right: Spacing.M })
        Column() {
          Text('布局模式')
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.font_primary'))
            .width('100%')
          Text(this.layout === 1 ? '按书源分组' : '列表')
            .fontSize(FontSize.CAPTION)
            .fontColor($r('sys.color.font_tertiary'))
            .width('100%')
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(16)
          .fontColor([$r('sys.color.font_tertiary')])
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.M })
      .onClick(() => {
        this.layout = this.layout === 1 ? 0 : 1;
      })

      Divider().strokeWidth(0.5).color($r('sys.color.comp_divider'))
        .margin({ left: Spacing.L, right: Spacing.L })

      // 内容质检（:731-747 CompactClickableSettingItem）
      Row() {
        Column() {
          Text('内容质检')
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.font_primary'))
            .width('100%')
          Text('按章节范围、关键词、跳过头部字符排除不合格的书源结果')
            .fontSize(FontSize.CAPTION)
            .fontColor($r('sys.color.font_tertiary'))
            .width('100%')
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(16)
          .fontColor([$r('sys.color.font_tertiary')])
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.M })
      .onClick(() => {
        this.activeOverlay = 'quality_sheet';
      })

      Divider().strokeWidth(0.5).color($r('sys.color.comp_divider'))
        .margin({ left: Spacing.L, right: Spacing.L })

      // 搜索类型（:748-752，顺序 小说 / 漫画 / 音频）
      Row() {
        SymbolGlyph($r('sys.symbol.square_grid_2x2'))
          .fontSize(20)
          .fontColor([$r('sys.color.font_secondary')])
          .margin({ right: Spacing.M })
        Text('搜索类型')
          .fontSize(FontSize.BODY)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.S })

      this.checkRow('全部', '', this.sourceTypes.length === 0, () => {
        this.sourceTypes = [];
        if (this.committedQuery.length > 0) {
          this.doSearch(this.committedQuery);
        }
      });
      this.checkRow('小说', '', this.sourceTypes.includes(SourceType.NOVEL), () => {
        this.toggleSourceType(SourceType.NOVEL);
      });
      this.checkRow('漫画', '', this.sourceTypes.includes(SourceType.MANGA), () => {
        this.toggleSourceType(SourceType.MANGA);
      });
      this.checkRow('音频', '', this.sourceTypes.includes(SourceType.AUDIO), () => {
        this.toggleSourceType(SourceType.AUDIO);
      });

      Row().width('100%').height(Spacing.L)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 内容质检面板（上游 :834-917）。本轮只有输入项，执行逻辑挂号。 */
  @Builder
  qualitySheetContent() {
    Column() {
      Text('章节范围')
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_secondary'))
        .width('100%')
        .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M })
      TextInput({ text: $$this.qualityChapterSpec, placeholder: '例如 1-10，留空表示全部章节' })
        .width('calc(100% - 32vp)')
        .height(MIN_TOUCH_TARGET)
        .margin({ left: Spacing.L, right: Spacing.L, top: Spacing.XS })
        .backgroundColor($r('sys.color.comp_background_tertiary'))
        .fontSize(FontSize.BODY_S)
        .borderRadius(Radius.S)

      Text('关键词')
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_secondary'))
        .width('100%')
        .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M })
      TextInput({ text: $$this.qualityKeywords, placeholder: '用逗号分隔，命中即排除' })
        .width('calc(100% - 32vp)')
        .height(MIN_TOUCH_TARGET)
        .margin({ left: Spacing.L, right: Spacing.L, top: Spacing.XS })
        .backgroundColor($r('sys.color.comp_background_tertiary'))
        .fontSize(FontSize.BODY_S)
        .borderRadius(Radius.S)

      Text('跳过头部字符')
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_secondary'))
        .width('100%')
        .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M })
      TextInput({ text: $$this.qualitySkipHeadChars, placeholder: '每个章节开头跳过的字符数' })
        .width('calc(100% - 32vp)')
        .height(MIN_TOUCH_TARGET)
        .margin({ left: Spacing.L, right: Spacing.L, top: Spacing.XS })
        .backgroundColor($r('sys.color.comp_background_tertiary'))
        .fontSize(FontSize.BODY_S)
        .borderRadius(Radius.S)

      Text('质检执行需要接入书源引擎，本轮挂号。')
        .fontSize(FontSize.CAPTION)
        .fontColor($r('sys.color.font_tertiary'))
        .width('100%')
        .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.L })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 书籍预览面板（上游 :781-793 SearchBookPreviewSheet）。 */
  @Builder
  previewSheetContent() {
    Column() {
      if (this.previewBook !== undefined) {
        SearchBookListItem({
          book: this.previewBook,
          onOpen: (b: SearchBookView) => {
            this.closeOverlay();
            this.openBookDetail(b);
          },
          onLongPress: () => {
          }
        })

        Row({ space: Spacing.S }) {
          Button('加入书架')
            .layoutWeight(1)
            .height(MIN_TOUCH_TARGET)
            .borderRadius(Radius.FULL)
            .backgroundColor($r('sys.color.brand'))
            .fontColor($r('sys.color.font_on_primary'))
            .fontSize(FontSize.BODY)
            .onClick(() => {
              this.addToShelf();
            })
          Button('打开详情')
            .layoutWeight(1)
            .height(MIN_TOUCH_TARGET)
            .borderRadius(Radius.FULL)
            .backgroundColor($r('sys.color.comp_background_tertiary'))
            .fontColor($r('sys.color.font_primary'))
            .fontSize(FontSize.BODY)
            .onClick(() => {
              if (this.previewBook !== undefined) {
                const b: SearchBookView = this.previewBook;
                this.closeOverlay();
                this.openBookDetail(b);
              }
            })
        }
        .width('100%')
        .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.S, bottom: Spacing.L })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 加入书架：已在架则弹冲突处理（上游 :795-806 BookshelfConflictSheet）。 */
  private addToShelf(): void {
    if (this.previewBook === undefined) {
      return;
    }
    if (this.previewBook.shelfState !== BookShelfState.NOT_IN_SHELF) {
      this.activeOverlay = 'conflict_sheet';
      return;
    }
    this.toast(`演示版：加入书架未接入（${this.previewBook.name}）`);
    this.closeOverlay();
  }

  /** 加入书架冲突面板（上游 :795-806）。 */
  @Builder
  conflictSheetContent() {
    Column() {
      Text('这本书已经在书架上了，请选择处理方式。')
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_secondary'))
        .width('100%')
        .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.S, bottom: Spacing.M })

      this.actionRow('打开已有的书', () => {
        this.closeOverlay();
        this.toast('演示版：打开已有书籍未接入');
      });
      this.actionRow('共存（新增一本）', () => {
        this.closeOverlay();
        this.toast('演示版：共存未接入');
      });
      this.actionRow('迁移（用这本替换）', () => {
        this.closeOverlay();
        this.toast('演示版：迁移未接入');
      });

      Row().width('100%').height(Spacing.L)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 一行动作（面板里用）。 */
  @Builder
  actionRow(title: string, action: () => void) {
    Text(title)
      .fontSize(FontSize.BODY)
      .fontColor($r('sys.color.font_primary'))
      .width('100%')
      .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.M })
      .onClick(action)
  }

  /** 「查看全部」面板（上游 :1119-1209 ExpandedSourceSheet）。 */
  @Builder
  expandedSourceContent() {
    Column() {
      ForEach(this.resultsOfOrigin(this.expandedSourceUrl), (book: SearchBookView) => {
        SearchBookListItem({
          book: book,
          onOpen: (b: SearchBookView) => {
            this.closeOverlay();
            this.openBookDetail(b);
          },
          onLongPress: (b: SearchBookView) => {
            this.previewBook = b;
            this.activeOverlay = 'preview_sheet';
          }
        })
      }, (book: SearchBookView) => book.key)

      Row().width('100%').height(Spacing.L)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

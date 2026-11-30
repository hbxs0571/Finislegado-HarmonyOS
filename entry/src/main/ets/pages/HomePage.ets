import { uiMaterial } from '@kit.ArkUI';
import { ConfigurationConstant, common } from '@kit.AbilityKit';
import {
  HdsNavigation,
  HdsNavigationTitleBarOptions,
  TitleBarContentOptions,
  TitleBarStyleOptions,
  HdsNavigationTitleBarStyle,
  HdsNavigationBackgroundStyle,
  HdsNavigationTitleMode,
  ScrollEffectOptions,
  ScrollEffectType
} from '@kit.UIDesignKit';
import {
  HomeSectionKey,
  HomeSectionOption,
  HomeModuleView,
  HOME_SECTIONS,
  HomeSourceSetView,
  HomeRecentBookView,
  HomeStatisticView,
  HomeGoalView,
  HomeBackupView,
  MAX_DAILY_READING_GOAL_MINUTES,
  DEFAULT_DAILY_READING_GOAL_MINUTES
} from '../model/HomeView';
import {
  MOCK_RECENT_BOOK,
  MOCK_HOME_STATISTIC,
  MOCK_HOME_GOAL,
  MOCK_HOME_BACKUP,
  MOCK_HOME_SOURCE_SETS
} from '../mock/MockHome';
import { RecentBookCard, StatisticCard, RecentBooksRow, HomeModuleBlock } from '../components/HomeCards';
import { GoalRing, GoalRingLabel } from '../components/GoalRing';
import { Glass, Spacing, Radius, FontSize, MIN_TOUCH_TARGET } from '../theme/Tokens';

/**
 * 首页。
 *
 * 信息架构照上游 `legado-with-MD3/.../ui/main/home/HomeScreen.kt`：
 *
 *   顶栏：标题「首页」+ 副标题（当前书源集名）+ 两个动作（看板设置 / 更多菜单）
 *   主体：① 看板区（六个可开关分区，纵向排列）
 *         ② 模块流区（按书源集横向分页，每页一组模块）
 *
 * 与本页上一版的差别：上一版只有一个纵向模块列表，没有看板、没有书源集分页、
 * 没有浮层、也没有 HdsNavigation 骨架。这一版按 FRONTEND-SPEC 补齐。
 *
 * 上游的横向分页（HorizontalPager）在 ArkUI 里用 Swiper 承载；分页标题跟随当前页
 * 变化，对应上游 `selectedSets[pagerState.currentPage]?.sourceName`（:418-420）。
 *
 * 本轮范围：一级界面 + mock 数据。上游的看板数据聚合、书源模块拉取、
 * WebDav 真实读写、目标持久化都留挂号（见页面底部 TODO）。
 */

/** 顶栏按钮尺寸：与书架页/搜索页同口径（上游 SeriesIconButton.kt:54-55） */
const TOP_BAR_BUTTON: number = 36;
const TOP_BAR_ICON: number = 20;

/** 首页的浮层类型。对齐上游 HomeDialog + HomeSheet（HomeContract.kt:99-109）。 */
type HomeOverlay =
  'none'
  | 'goal_dialog'
  | 'restore_dialog'
  | 'dashboard_sheet'
  | 'backup_sheet'
  | 'restore_sheet';

@Component
export struct HomePage {
  /** 看板各分区的开关：默认全开（上游 HomeDashboard.kt:44-45） */
  @State enabledSections: HomeSectionKey[] = HOME_SECTIONS.map((item: HomeSectionOption) => item.key);
  /** 当前书源集下标 */
  @State currentSetIndex: number = 0;
  /** 当前浮层 */
  @State activeOverlay: HomeOverlay = 'none';
  /** 底部面板开关（bindSheet 用） */
  @State sheetShow: boolean = false;
  /** 今日阅读目标：可编辑，初始取 mock */
  @State goalMinutes: number = MOCK_HOME_GOAL.goalMinutes;
  @State todayMinutes: number = MOCK_HOME_GOAL.minutes;
  /** 目标编辑对话框的输入值 */
  @State goalInput: string = `${MOCK_HOME_GOAL.goalMinutes}`;

  @State recentBook: HomeRecentBookView | undefined = MOCK_RECENT_BOOK;
  @State statistic: HomeStatisticView = MOCK_HOME_STATISTIC;
  @State backup: HomeBackupView = MOCK_HOME_BACKUP;
  @State sourceSets: HomeSourceSetView[] = MOCK_HOME_SOURCE_SETS;

  /** 真沉浸式下让开状态栏的高度（vp），由 Index 测得并发布。 */
  @StorageProp('safeAreaTop') safeAreaTop: number = 0;

  private scroller: Scroller = new Scroller();
  private sheetScroller: Scroller = new Scroller();

  /** 内容区起始偏移：首屏内容从标题栏下方开始，滚动时才穿过顶栏被模糊 */
  private topAreaHeight: number = 88;

  onScrollDelta?: (delta: number) => void = undefined;
  onReady?: (scroller: Scroller, onScrollDelta: (delta: number) => void) => void = undefined;

  /** 打开书籍详情（上游最近阅读卡 onClick） */
  onOpenBook?: (bookId: string, name: string, author: string) => void = undefined;

  /** 打开最近阅读那本书的详情。 */
  private openRecentBook(): void {
    const book: HomeRecentBookView | undefined = this.recentBook;
    if (book === undefined) {
      return;
    }
    if (this.onOpenBook !== undefined) {
      this.onOpenBook(book.bookId, book.name, book.author);
      return;
    }
    this.toast('演示版：书籍详情未接入（出口已挂号）');
  }

  aboutToAppear(): void {
    if (this.onReady !== undefined) {
      this.onReady(this.scroller, (delta: number) => {
        if (this.onScrollDelta !== undefined) {
          this.onScrollDelta(delta);
        }
      });
    }
  }

  // ── 派生状态 ───────────────────────────────────────────────

  /** 当前书源集名，顶栏副标题用（上游 :418-420） */
  private currentSourceName(): string {
    if (this.sourceSets.length === 0) {
      return '';
    }
    const index: number = Math.min(Math.max(this.currentSetIndex, 0), this.sourceSets.length - 1);
    return this.sourceSets[index].sourceName;
  }

  /** 某个看板分区是否开启 */
  private sectionOn(key: HomeSectionKey): boolean {
    return this.enabledSections.includes(key);
  }

  /** 是否有任何看板分区开着（决定看板区是否占位） */
  private hasDashboard(): boolean {
    return this.enabledSections.length > 0;
  }

  /** 总阅读时长文案：上游 `String.format("%.1f", millis / 3_600_000.0)` */
  private hoursText(): string {
    return this.statistic.hours.toFixed(1);
  }

  /** 目标完成比例 0..1 */
  private goalRatio(): number {
    if (this.goalMinutes <= 0) {
      return 0;
    }
    return Math.min(Math.max(this.todayMinutes / this.goalMinutes, 0), 1);
  }

  /** 备份状态文案：上游四态（:1180-1194） */
  private backupStatusText(): string {
    if (this.backup.loading) {
      return '正在加载';
    }
    if (this.backup.loadError) {
      return '加载失败';
    }
    if (this.backup.name !== undefined && this.backup.name.length > 0) {
      return `最近备份 ${this.backup.lastModify ?? ''}`;
    }
    return '暂无备份';
  }

  /** 目标输入是否合法：上游 `1..MAX_DAILY_READING_GOAL_MINUTES`（:1303-1359） */
  private goalInputValid(): boolean {
    const parsed: number = Number.parseInt(this.goalInput, 10);
    if (Number.isNaN(parsed)) {
      return false;
    }
    return parsed >= 1 && parsed <= MAX_DAILY_READING_GOAL_MINUTES;
  }

  // ── 浮层开关 ───────────────────────────────────────────────

  private openOverlay(overlay: HomeOverlay): void {
    this.activeOverlay = overlay;
  }

  private closeOverlay(): void {
    if (this.activeOverlay === 'goal_dialog') {
      this.goalInput = `${this.goalMinutes}`;
    }
    this.activeOverlay = 'none';
  }

  /** 底部面板是否开着（bindSheet 的唯一开关） */
  private syncSheet(): void {
    const open: boolean = this.activeOverlay === 'dashboard_sheet'
      || this.activeOverlay === 'backup_sheet'
      || this.activeOverlay === 'restore_sheet';
    if (this.sheetShow !== open) {
      this.sheetShow = open;
    }
  }

  /** 对话框是否开着（自绘遮罩） */
  private isDialog(): boolean {
    return this.activeOverlay === 'goal_dialog' || this.activeOverlay === 'restore_dialog';
  }

  // ── 动作 ───────────────────────────────────────────────────

  private toggleSection(key: HomeSectionKey): void {
    if (this.enabledSections.includes(key)) {
      // @State 数组必须整体替换，splice/push 不触发重建（FRONTEND-SPEC 8.3）
      this.enabledSections = this.enabledSections.filter((item: HomeSectionKey) => item !== key);
    } else {
      const next: HomeSectionKey[] = this.enabledSections.slice();
      next.push(key);
      this.enabledSections = next;
    }
  }

  private applyGoal(): void {
    if (!this.goalInputValid()) {
      return;
    }
    this.goalMinutes = Number.parseInt(this.goalInput, 10);
    this.closeOverlay();
  }

  private startBackup(destination: string): void {
    this.backup = {
      name: this.backup.name,
      lastModify: this.backup.lastModify,
      loading: false,
      loadError: false,
      actionRunning: true
    };
    this.closeOverlay();
    this.toast(`演示版：备份到 ${destination} 未接入（出口已挂号）`);
    // 演示：短暂置忙后复位，避免界面永远卡在「进行中」
    setTimeout(() => {
      this.backup = {
        name: this.backup.name,
        lastModify: this.backup.lastModify,
        loading: false,
        loadError: false,
        actionRunning: false
      };
    }, 600);
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: 1800 });
  }

  // ── 顶栏 ───────────────────────────────────────────────────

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

  /** 标题行纵向位置：状态栏下沿 → 首张卡片上沿之间垂直居中（与我的页同口径） */
  private titleRowOffsetY(): number {
    const cardTop: number = this.topAreaHeight + Spacing.L;
    const avail: number = cardTop - this.safeAreaTop;
    return this.safeAreaTop + (avail - MIN_TOUCH_TARGET) / 2;
  }

  /**
   * 顶栏内容。必须放在 stackBuilder 里 —— uiMaterial/systemMaterial 只在
   * 系统认定的区域（标题栏 stackBuilder、底栏）渲染（MyPage.ets:162-165 的实验结论）。
   */
  @Builder
  titleStack() {
    Column() {
      Row() {
        Column({ space: 2 }) {
          Text('首页')
            .fontSize(FontSize.TITLE_L)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(1)
          // 副标题：当前书源集名（上游 currentPageSourceName）
          if (this.currentSourceName().length > 0) {
            Text(this.currentSourceName())
              .fontSize(FontSize.CAPTION)
              .fontColor($r('sys.color.font_secondary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        // 看板设置（上游 R.string.homepage_module_manage）
        this.circleButton($r('sys.symbol.square_grid_2x2'), '看板设置', () => {
          this.openOverlay('dashboard_sheet');
          this.syncSheet();
        })

        // 更多菜单（上游 showPageMenu）
        Stack() {
          SymbolGlyph($r('sys.symbol.more'))
            .fontSize(TOP_BAR_ICON)
            .fontColor([$r('sys.color.font_primary')])
        }
        .width(TOP_BAR_BUTTON)
        .height(TOP_BAR_BUTTON)
        .alignContent(Alignment.Center)
        .borderRadius(Radius.FULL)
        .systemMaterial(new uiMaterial.ImmersiveMaterial({
          style: uiMaterial.ImmersiveStyle.THIN,
          materialColor: Glass.MATERIAL_TINT,
          interactive: true,
          lightEffect: { color: Glass.LIGHT_COLOR }
        }))
        .margin({ left: Spacing.S })
        .bindMenu(this.pageMenu(), {
          onDisappear: () => {
          }
        })
        .accessibilityText('更多')
      }
      .height(MIN_TOUCH_TARGET)
      .alignItems(VerticalAlign.Center)
      .width('100%')
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
      .offset({ y: this.titleRowOffsetY() })
    }
    .width('100%')
    // 高度与 HDS 给 stackBuilder 的容器（MINI 56vp = 196px）一致，撑高会垂直居中并上溢
    .height(56)
  }

  /** 顶栏玻璃圆按钮 */
  @Builder
  circleButton(symbol: Resource, label: string, action: () => void) {
    Stack() {
      SymbolGlyph(symbol)
        .fontSize(TOP_BAR_ICON)
        .fontColor([$r('sys.color.font_primary')])
    }
    .width(TOP_BAR_BUTTON)
    .height(TOP_BAR_BUTTON)
    .alignContent(Alignment.Center)
    .borderRadius(Radius.FULL)
    .systemMaterial(new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.THIN,
      materialColor: Glass.MATERIAL_TINT,
      interactive: true,
      lightEffect: { color: Glass.LIGHT_COLOR }
    }))
    .margin({ left: Spacing.S })
    .onClick(action)
    .accessibilityText(label)
  }

  /**
   * 更多菜单：第一项「首页看板设置」，分隔线，然后每个书源集一项
   * （上游 :459-483 的 RoundDropdownMenu）。
   */
  @Builder
  pageMenu() {
    Menu() {
      MenuItem({ content: '首页看板设置' })
        .onClick(() => {
          this.openOverlay('dashboard_sheet');
          this.syncSheet();
        })
      MenuItem({ content: '分隔线' })
        .enabled(false)
      ForEach(this.sourceSets, (set: HomeSourceSetView, index: number) => {
        MenuItem({
          content: set.sourceName,
          // 当前页打勾：MenuItemOptions 只有 startIcon/endIcon（ResourceStr）与
          // symbolStartIcon/symbolEndIcon（SymbolGlyphModifier），没有直接的 symbol 资源字段
          labelInfo: index === this.currentSetIndex ? '✓' : undefined
        })
          .onClick(() => {
            this.currentSetIndex = index;
          })
      }, (set: HomeSourceSetView) => set.sourceUrl)
    }
  }

  // ── 主体 ───────────────────────────────────────────────────

  build() {
    Stack({ alignContent: Alignment.Top }) {
      HdsNavigation() {
        Scroll(this.scroller) {
          Column({ space: Spacing.M }) {
            // ① 看板区
            if (this.hasDashboard()) {
              this.dashboard()
            }

            // ② 模块流区：按书源集横向分页
            if (this.sourceSets.length === 0) {
              Column() {
                Text('未选择书源集')
                  .fontSize(FontSize.BODY)
                  .fontColor($r('sys.color.font_secondary'))
              }
              .width('100%')
              .height(200)
              .justifyContent(FlexAlign.Center)
            } else {
              Swiper(this.swiperController) {
                ForEach(this.sourceSets, (set: HomeSourceSetView) => {
                  Column({ space: Spacing.XL }) {
                    ForEach(set.modules, (module: HomeModuleView) => {
                      HomeModuleBlock({
                        module: module,
                        onShowAll: () => {
                          this.toast(`演示版：${module.title} 的查看全部未接入（出口已挂号）`);
                        }
                      })
                    }, (module: HomeModuleView) => module.id)
                  }
                  .width('100%')
                  .alignItems(HorizontalAlign.Start)
                }, (set: HomeSourceSetView) => set.sourceUrl)
              }
              .index(this.currentSetIndex)
              .indicator(false)
              .loop(false)
              .onChange((index: number) => {
                this.currentSetIndex = index;
              })
              // 高度交给内容：Swiper 默认整屏高，会把上方看板挤出视口
              .constraintSize({ minHeight: 200 })
            }

            Blank().height(Spacing.SCROLL_BOTTOM)
          }
          .padding({ left: 0, right: 0, top: Spacing.L, bottom: 0 })
        }
        .width('100%')
        .height('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .align(Alignment.Top)
        // 用 onWillScroll 而非 onDidScroll：只有它带 scrollSource，
        // 能把 EdgeEffect.Spring 的回弹（EDGE_EFFECT）挡掉，否则回弹会把页签栏又唤回来。
        .onWillScroll((xOffset: number, yOffset: number, scrollState: ScrollState, scrollSource: ScrollSource) => {
          if (scrollSource === ScrollSource.EDGE_EFFECT) {
            return;
          }
          if (this.onScrollDelta !== undefined) {
            this.onScrollDelta(yOffset);
          }
        })
        .contentStartOffset(this.topAreaHeight)
      }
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

      // 对话框层（自绘遮罩 + 居中卡）
      if (this.isDialog()) {
        this.dialogLayer()
      }
    }
    .width('100%')
    .height('100%')
  }

  private swiperController: SwiperController = new SwiperController();

  /** 看板区：六个分区按开关顺序纵向排列 */
  @Builder
  dashboard() {
    // 卡片间距 8vp、左右留白 16vp，全部由这一层统一给（对齐「我的」页 MyPage.ets:110 的口径）：
    // 卡片自己不再写 margin —— 之前卡片各写 margin、这一层又是 space 12vp，两种口径混用，
    // 导致今日目标卡 / WebDav 卡贴边（用户 m17248）。
    Column({ space: Spacing.S }) {
      // 最近阅读
      if (this.sectionOn('recent_book')) {
        RecentBookCard({
          book: this.recentBook,
          onOpen: () => {
            this.openRecentBook();
          }
        })
      }

      // 总阅读本数 / 总阅读时长（两列并排）
      if (this.sectionOn('total_read_books') || this.sectionOn('total_read_time')) {
        Row({ space: Spacing.M }) {
          if (this.sectionOn('total_read_books')) {
            StatisticCard({
              symbol: $r('sys.symbol.book'),
              title: '总阅读本数',
              value: `${this.statistic.books}`,
              unit: '本'
            })
              .layoutWeight(1)
          }
          if (this.sectionOn('total_read_time')) {
            StatisticCard({
              symbol: $r('sys.symbol.clock'),
              title: '总阅读时长',
              value: this.hoursText(),
              unit: '小时'
            })
              .layoutWeight(1)
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
      }

      // 最近书籍（只有封面）—— 横向滚动列表自己带左右留白，这里不能重复加
      if (this.sectionOn('recent_books') && this.recentBooks().length > 0) {
        RecentBooksRow({ books: this.recentBooks() })
      }

      // 今日阅读目标
      if (this.sectionOn('daily_goal')) {
        this.goalCard()
      }

      // WebDav 备份
      if (this.sectionOn('webdav_backup')) {
        this.backupCard()
      }
    }
    .width('100%')
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
  }

  /** 最近书籍：取书架里最近读过的几本（mock 阶段直接给固定集合） */
  private recentBooks() {
    return this.sourceSets.length > 0 && this.sourceSets[0].modules.length > 0
      ? this.sourceSets[0].modules[0].books
      : [];
  }

  /** 今日阅读目标卡：上游 ReadingGoalCard（:1047-1117） */
  @Builder
  goalCard() {
    Column({ space: Spacing.S }) {
      Row({ space: Spacing.S }) {
        SymbolGlyph($r('sys.symbol.dart_target'))
          .fontSize(18)
          .fontColor([$r('sys.color.brand')])
        Text('今日阅读目标')
          .fontSize(FontSize.BODY)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
        // 编辑按钮（上游 MediumTonalButton(Edit)）
        Row({ space: 2 }) {
          SymbolGlyph($r('sys.symbol.square_and_pencil'))
            .fontSize(16)
            .fontColor([$r('sys.color.brand')])
          Text('编辑')
            .fontSize(FontSize.CAPTION)
            .fontColor($r('sys.color.brand'))
        }
        .padding({ left: Spacing.M, right: Spacing.M, top: Spacing.XS, bottom: Spacing.XS })
        .backgroundColor($r('sys.color.comp_background_secondary'))
        .borderRadius(Radius.FULL)
        .onClick(() => {
          this.goalInput = `${this.goalMinutes}`;
          this.openOverlay('goal_dialog');
        })
        .accessibilityText('编辑今日阅读目标')
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      // 半圆进度 + 中央文字
      // Stack 没有 justifyContent，水平居中靠 alignContent：Alignment.Bottom 即「下边居中」
      Stack({ alignContent: Alignment.Bottom }) {
        GoalRing({ ratio: this.goalRatio(), ringWidth: 240, strokeWidth: 8 })
        GoalRingLabel({ text: `今日 ${this.todayMinutes}/${this.goalMinutes}`, unit: '分钟' })
          .margin({ bottom: 8 })
      }
      .width('100%')
    }
    .width('100%')
    .padding(Spacing.L)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor('#14FFFFFF')
    .borderRadius(Radius.L)
    .border({ width: 0.5, color: '#1AFFFFFF' })
  }

  /** WebDav 备份卡：上游 WebDavBackupCard（:1170-1272） */
  @Builder
  backupCard() {
    Column({ space: Spacing.M }) {
      Row({ space: Spacing.S }) {
        SymbolGlyph($r('sys.symbol.icloud'))
          .fontSize(18)
          .fontColor([$r('sys.color.brand')])
        Column({ space: 2 }) {
          Text('WebDav 备份')
            .fontSize(FontSize.BODY)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
          Text(this.backupStatusText())
            .fontSize(FontSize.CAPTION)
            .fontColor(this.backup.loadError
              ? $r('sys.color.warning')
              : $r('sys.color.font_secondary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        if (this.backup.loading || this.backup.actionRunning) {
          LoadingProgress()
            .width(24)
            .height(24)
            .color($r('sys.color.brand'))
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      // 加载失败 → 整宽「重试」；否则三个动作按钮
      if (this.backup.loadError && !this.backup.loading) {
        Row() {
          Text('重试')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.brand'))
        }
        .width('100%')
        .height(MIN_TOUCH_TARGET)
        .justifyContent(FlexAlign.Center)
        .backgroundColor($r('sys.color.comp_background_secondary'))
        .borderRadius(Radius.FULL)
        .onClick(() => {
          this.toast('演示版：重新加载备份信息未接入（出口已挂号）');
        })
        .accessibilityText('重试加载备份信息')
      } else {
        // 三个动作合成一整个胶囊（用户 m17248）：外层一个圆角容器，
        // 里面三等分，段与段之间用 0.5vp 竖分隔线断开；每段自己可点。
        Row() {
          this.backupAction($r('sys.symbol.arrow_up_to_line'), '备份', () => {
            this.openOverlay('backup_sheet');
            this.syncSheet();
          })
          Divider()
            .vertical(true)
            .strokeWidth(0.5)
            .height(Spacing.M)
            .color($r('sys.color.comp_divider'))
          this.backupAction($r('sys.symbol.arrow_down_to_line'), '恢复', () => {
            this.openOverlay('restore_sheet');
            this.syncSheet();
          })
          Divider()
            .vertical(true)
            .strokeWidth(0.5)
            .height(Spacing.M)
            .color($r('sys.color.comp_divider'))
          this.backupAction($r('sys.symbol.gearshape'), '设置', () => {
            this.toast('演示版：WebDav 设置未接入（出口已挂号）');
          })
        }
        .width('100%')
        .height(MIN_TOUCH_TARGET)
        .backgroundColor($r('sys.color.comp_background_secondary'))
        .borderRadius(Radius.FULL)
      }
    }
    .width('100%')
    .padding(Spacing.L)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor('#14FFFFFF')
    .borderRadius(Radius.L)
    .border({ width: 0.5, color: '#1AFFFFFF' })
  }

  /** 备份卡的动作小按钮：整组一个胶囊里的等分一段（上游 SmallTonalButton，三等分） */
  @Builder
  backupAction(symbol: Resource, label: string, action: () => void) {
    Row({ space: Spacing.XS }) {
      SymbolGlyph(symbol)
        .fontSize(16)
        .fontColor([$r('sys.color.brand')])
      Text(label)
        .fontSize(FontSize.CAPTION)
        .fontColor($r('sys.color.brand'))
    }
    .layoutWeight(1)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .opacity(this.backup.actionRunning ? 0.4 : 1)
    .enabled(!this.backup.actionRunning)
    .onClick(action)
    .accessibilityText(label)
  }

  // ── 浮层 ───────────────────────────────────────────────────

  /** 对话框层：遮罩 + 居中卡（FRONTEND-SPEC 4.4） */
  @Builder
  dialogLayer() {
    Column() {
      Column() {
        Column({ space: Spacing.L }) {
          if (this.activeOverlay === 'goal_dialog') {
            this.goalDialogContent()
          } else if (this.activeOverlay === 'restore_dialog') {
            this.restoreDialogContent()
          }
        }
        .width('100%')
        .padding(Spacing.XL)
        .alignItems(HorizontalAlign.Start)
        .backgroundColor($r('sys.color.comp_background_primary'))
        .borderRadius(Radius.XL)
      }
      .width('calc(100% - 64vp)')
      .constraintSize({ maxWidth: 400 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor('#00000066')
    .onClick(() => {
      this.closeOverlay();
    })
  }

  /** 设置今日阅读目标（上游 HomeDialogs 的 SetReadingGoal） */
  @Builder
  goalDialogContent() {
    Text('今日阅读目标')
      .fontSize(FontSize.TITLE_S)
      .fontWeight(FontWeight.Bold)
      .fontColor($r('sys.color.font_primary'))

    Column({ space: Spacing.XS }) {
      TextInput({ text: $$this.goalInput, placeholder: '目标分钟数' })
        .type(InputType.Number)
        .height(MIN_TOUCH_TARGET + 8)
        .onChange((value: string) => {
          // 只留数字（上游 filter(Char::isDigit)）
          this.goalInput = value.replace(/[^0-9]/g, '');
        })
      Text(`范围 1 - ${MAX_DAILY_READING_GOAL_MINUTES} 分钟`)
        .fontSize(FontSize.CAPTION)
        .fontColor($r('sys.color.font_tertiary'))
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)

    Row({ space: Spacing.M }) {
      Blank()
      Text('取消')
        .fontSize(FontSize.BODY)
        .fontColor($r('sys.color.font_secondary'))
        .height(MIN_TOUCH_TARGET)
        .padding({ left: Spacing.M, right: Spacing.M })
        .onClick(() => {
          this.closeOverlay();
        })
      Text('确定')
        .fontSize(FontSize.BODY)
        .fontColor($r('sys.color.font_on_primary'))
        .height(MIN_TOUCH_TARGET)
        .padding({ left: Spacing.L, right: Spacing.L })
        .backgroundColor($r('sys.color.brand'))
        .borderRadius(Radius.FULL)
        .enabled(this.goalInputValid())
        .opacity(this.goalInputValid() ? 1 : 0.4)
        .onClick(() => {
          this.applyGoal();
        })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  /** 恢复确认（上游 HomeDialogs 的 ConfirmRestore） */
  @Builder
  restoreDialogContent() {
    Text('恢复备份')
      .fontSize(FontSize.TITLE_S)
      .fontWeight(FontWeight.Bold)
      .fontColor($r('sys.color.font_primary'))

    Text(`将从「${this.backup.name ?? '最近备份'}」恢复书架，当前数据会被覆盖。`)
      .fontSize(FontSize.BODY_S)
      .fontColor($r('sys.color.font_secondary'))

    Row({ space: Spacing.M }) {
      Blank()
      Text('取消')
        .fontSize(FontSize.BODY)
        .fontColor($r('sys.color.font_secondary'))
        .height(MIN_TOUCH_TARGET)
        .padding({ left: Spacing.M, right: Spacing.M })
        .onClick(() => {
          this.closeOverlay();
        })
      Text('恢复')
        .fontSize(FontSize.BODY)
        .fontColor($r('sys.color.font_on_primary'))
        .height(MIN_TOUCH_TARGET)
        .padding({ left: Spacing.L, right: Spacing.L })
        .backgroundColor($r('sys.color.brand'))
        .borderRadius(Radius.FULL)
        .onClick(() => {
          this.closeOverlay();
          this.toast('演示版：恢复备份未接入（出口已挂号）');
        })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  /** 面板底壳：标题 + 玻璃圆关闭 + 内容 */
  @Builder
  sheetBody() {
    Column() {
      Row() {
        Text(this.sheetTitle())
          .fontSize(FontSize.TITLE_S)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
        Row() {
          SymbolGlyph($r('sys.symbol.xmark'))
            .fontSize(TOP_BAR_ICON)
            .fontColor([$r('sys.color.font_primary')])
        }
        .width(MIN_TOUCH_TARGET)
        .height(MIN_TOUCH_TARGET)
        .justifyContent(FlexAlign.Center)
        .borderRadius(Radius.FULL)
        .systemMaterial(new uiMaterial.ImmersiveMaterial({
          style: uiMaterial.ImmersiveStyle.THIN,
          materialColor: Glass.MATERIAL_TINT,
          interactive: true,
          lightEffect: { color: Glass.LIGHT_COLOR }
        }))
        .onClick(() => {
          this.sheetShow = false;
          this.closeOverlay();
        })
        .accessibilityText('关闭')
      }
      .width('100%')
      .height(56)
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.L, right: Spacing.PAGE })

      if (this.activeOverlay === 'dashboard_sheet') {
        this.dashboardSheetContent()
      } else if (this.activeOverlay === 'backup_sheet') {
        this.backupSheetContent()
      } else if (this.activeOverlay === 'restore_sheet') {
        this.restoreSheetContent()
      }
    }
    .width('100%')
  }

  private sheetTitle(): string {
    if (this.activeOverlay === 'dashboard_sheet') {
      return '首页看板设置';
    }
    if (this.activeOverlay === 'backup_sheet') {
      return '备份到';
    }
    if (this.activeOverlay === 'restore_sheet') {
      return '从何处恢复';
    }
    return '';
  }

  /** 看板设置：六个分区逐个开关（上游 HomeDashboardSettingsSheet，:1274-1301） */
  @Builder
  dashboardSheetContent() {
    Column({ space: Spacing.XS }) {
      ForEach(HOME_SECTIONS, (section: HomeSectionOption, index: number) => {
        Column() {
          Row() {
            Text(section.title)
              .fontSize(FontSize.BODY)
              .fontColor($r('sys.color.font_primary'))
              .layoutWeight(1)
            Toggle({ type: ToggleType.Switch, isOn: this.sectionOn(section.key) })
              .onChange(() => {
                this.toggleSection(section.key);
              })
          }
          .width('calc(100% - 8vp)')
          .height(56)
          .padding({ left: Spacing.L - Spacing.XS, right: Spacing.L - Spacing.XS })
          .alignItems(VerticalAlign.Center)

          if (index < HOME_SECTIONS.length - 1) {
            Divider()
              .strokeWidth(0.5)
              .color($r('sys.color.comp_divider'))
              .margin({ left: Spacing.L, right: Spacing.L })
          }
        }
        .width('100%')
      }, (section: HomeSectionOption) => section.key)
    }
    .width('100%')
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, bottom: Spacing.XL })
  }

  /** 备份目标：本地 / 网络 / 两者（上游 BackupOptionSheet） */
  @Builder
  backupSheetContent() {
    Column({ space: Spacing.S }) {
      this.sheetOption('本地', '保存到本机文件', () => {
        this.startBackup('本地');
      })
      this.sheetOption('网络', '上传到 WebDav', () => {
        this.startBackup('WebDav');
      })
      this.sheetOption('两者', '本地与 WebDav 各存一份', () => {
        this.startBackup('本地与 WebDav');
      })
    }
    .width('100%')
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, bottom: Spacing.XL })
  }

  /** 恢复来源：本地 / 网络（上游 RestoreOptionSheet） */
  @Builder
  restoreSheetContent() {
    Column({ space: Spacing.S }) {
      this.sheetOption('本地', '从本机文件恢复', () => {
        this.openOverlay('restore_dialog');
      })
      this.sheetOption('网络', '从 WebDav 下载恢复', () => {
        this.openOverlay('restore_dialog');
      })
    }
    .width('100%')
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, bottom: Spacing.XL })
  }

  /** 面板里的一个选项行 */
  @Builder
  sheetOption(title: string, desc: string, action: () => void) {
    Column({ space: 2 }) {
      Text(title)
        .fontSize(FontSize.BODY)
        .fontColor($r('sys.color.font_primary'))
      Text(desc)
        .fontSize(FontSize.CAPTION)
        .fontColor($r('sys.color.font_secondary'))
    }
    .width('100%')
    .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.M })
    .alignItems(HorizontalAlign.Start)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(Radius.M)
    .onClick(action)
    .accessibilityGroup(true)
    .accessibilityText(`${title}，${desc}`)
  }

  /** 面板底色：跟着当前颜色模式走（与我的页同口径） */
  private sheetBackground(): ResourceColor {
    const host = this.getUIContext().getHostContext();
    let isDark: boolean = true;
    if (host !== undefined) {
      const abilityCtx = host as common.UIAbilityContext;
      isDark = abilityCtx.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    }
    return isDark ? '#202020' : '#F1F3F5';
  }
}

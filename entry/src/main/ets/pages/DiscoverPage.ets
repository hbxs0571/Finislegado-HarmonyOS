import { uiMaterial, LengthMetrics } from '@kit.ArkUI';
import {
  HdsNavigation,
  HdsNavigationBackgroundStyle,
  HdsNavigationTitleBarOptions,
  HdsNavigationTitleBarStyle,
  HdsNavigationTitleMode,
  ScrollEffectOptions,
  ScrollEffectType,
  TitleBarContentOptions,
  TitleBarStyleOptions
} from '@kit.UIDesignKit';
import { ExploreKindView, ExploreSourceView } from '../model/DiscoverView';
import { BookView } from '../model/BookView';
import { MOCK_EXPLORE_SOURCES } from '../mock/MockDiscover';
import { BookCover } from '../components/BookCover';
import { EmptyState } from '../components/EmptyState';
import { Glass, Spacing, Radius, FontSize, Motion, MIN_TOUCH_TARGET } from '../theme/Tokens';

/**
 * 发现页（上游叫「探索」）。
 *
 * 信息架构照上游 `legado-with-MD3/app/src/main/java/io/legado/app/ui/main/explore/ExploreScreen.kt`：
 * 一个纵向列表，每行是一个书源；点一下展开该源的分类网格，长按弹菜单
 * （置顶 / 编辑 / 搜索 / 登录 / 刷新 / 删除）。顶栏有分组下拉与搜索。
 *
 * 呈现方式按用户 2026-11-26 的要求改过（IA 不变）：书源从「纵向卡片列表」
 * 改成顶栏里一排横向玻璃胶囊（与顶栏按钮同层、同一份材质、高度比按钮小一点），
 * 选中某个源之后正文直接纵向铺开它的每个分类，每个分类放前 6 本书。
 *
 * 骨架按 `docs/FRONTEND-SPEC.md`：HdsNavigation + 沉浸渐变模糊顶栏，
 * 顶栏内容放在 stackBuilder 里（只有那里 uiMaterial 的玻璃才会渲染）。
 */

/** 顶栏按钮尺寸，对齐上游 SeriesIconButton.kt:54-55 的 TopBar 档 */
const TOP_BAR_BUTTON: number = 36;
const TOP_BAR_ICON: number = 20;
/** 顶栏内容与状态栏之间的间距（vp），与 SearchPage.ets 的 TITLE_TOP_GAP 同值 */
const TITLE_TOP_GAP: number = 51;
/** 搜索框高度（vp），与 SearchPage.ets 的 SEARCH_BAR_HEIGHT 同值 */
const SEARCH_BAR_HEIGHT: number = 40;
/**
 * 搜索框与上方内容之间的间距（vp）。用 Spacing.XL：标题行的副标题会溢出 40vp 的行框，
 * 间距太小搜索框会贴上去。
 */
const SEARCH_ROW_GAP: number = Spacing.XL;
/**
 * 折叠态下搜索框到上方胶囊行的间距（vp）。
 * 展开态是 SEARCH_ROW_GAP(24)，折叠后用户要求收到 12。
 * 上移量见 SEARCH_FOLLOW_SHIFT（定义在 COLLAPSE_DISTANCE 之后，因为要用到它）。
 */
const SEARCH_ROW_GAP_COLLAPSED: number = 12;
/**
 * 搜索态顶栏在 base 之上多出的高度（vp）。
 * 上间距 24 + 胶囊 40 = 64，减 12 是实测补偿：stackBuilder 容器只有 56vp 高，
 * 内容早已溢出，实际落位比算式小。实测胶囊底边到下方内容 16vp，与上方 24vp 视觉一致。
 */
const SEARCH_BLOCK_EXTRA: number = 52;

/**
 * 书源胶囊高度（vp）。比顶栏圆按钮的 36 小一点点——用户明确要求
 * 「纵向高度应该会比搜索按钮小一点点」，胶囊是次级控件，不该跟主按钮等高。
 */
const PILL_HEIGHT: number = 32;
/** 书源胶囊之间的间距 */
const PILL_GAP: number = Spacing.S;
/**
 * 书源胶囊行与标题行之间的间距（vp）。
 * 用户要求「胶囊到右上角按钮 18」：按钮 36vp 在 40vp 的标题行里垂直居中，
 * 按钮底边在行内 38vp 处，所以胶囊顶边落在 40 + 16 = 56vp 时，
 * 按钮底边到胶囊顶边正好 18vp。
 */
const PILL_ROW_GAP: number = 16;
/**
 * 书源胶囊到下方正文之间的间距（vp）。用户要求 12。
 * 注意内容区 Column 自带 space: Spacing.XL（24vp）的段间距，所以算基准高度时
 * 要按「Spacing.XL - PILL_TO_CONTENT_GAP」扣掉多出来的部分，见 topAreaHeight()。
 */
const PILL_TO_CONTENT_GAP: number = 12;

/**
 * 折叠行程（vp）：内容区上滑多少距离，顶栏走完「展开 → 折叠」。
 *
 * 折叠后胶囊行的中心要与右上角搜索按钮的中心对齐：
 * 展开时胶囊顶边 = TITLE_TOP_GAP + MIN_TOUCH_TARGET + PILL_ROW_GAP = 51 + 40 + 16 = 107，
 * 胶囊中心 = 107 + 16 = 123；搜索按钮中心 = 51 + 20 = 71。
 * 两者相差 52，就是胶囊行要上移的距离。
 */
const COLLAPSE_DISTANCE: number = 52;

/**
 * 折叠完成时搜索框整块的上移量（vp）。
 * 只补「跟随胶囊」的那段 52；间距从 24 收到 12 由占位行自身收缩完成，
 * 不再重复加到这里（加了会多移 12，间距反而变小到 0）。
 */
const SEARCH_FOLLOW_SHIFT: number = COLLAPSE_DISTANCE;

/**
 * 胶囊行右端渐隐遮罩的宽度（vp）。
 *
 * 折叠后胶囊行会钻到搜索按钮下面，右端用一段渐变擦掉，
 * 看起来就是「胶囊滑进按钮背后消失」。
 */
const PILL_FADE_WIDTH: number = 40;

/** 分类里每行默认放几本书（窄屏兜底；真实列数由内容区宽度动态算出） */
const BOOK_COLUMNS: number = 3;

/** 分类里书本卡片的基准宽度（vp）。只用来算「一行能放几列」，实际列宽会等分填满整行 */
const BOOK_CELL_WIDTH: number = 100;
/** 书本卡片之间的间距 */
const BOOK_GAP: number = Spacing.M;

/**
 * 分类与分类之间的间距（vp）。用户要求收到 8（原 24）。
 */
const SECTION_GAP: number = Spacing.S;

/**
 * 分类标题行与书卡之间的间距（vp）。用户要求 2（原 12）。
 * 比分类之间的 8 更紧：标题属于它下面那排书，离自己的书近、离上一个分类远才分得清归属。
 */
const KIND_TITLE_GAP: number = 2;

type ExploreOverlay = 'none' | 'delete_confirm';

@Component
export
struct DiscoverPage {
  @State sources: ExploreSourceView[] = MOCK_EXPLORE_SOURCES;
  /** 当前选中的分组，空串表示「全部」（上游 `selectedGroup.ifEmpty { all }`） */
  @State selectedGroup: string = '';
  /** 当前选中的书源 id（上游 `expandedId` 的等价物：一次只铺开一个源的分类） */
  @State selectedSourceId: string = '';
  /** 顶栏搜索框是否展开（上游 `isSearch`） */
  @State isSearch: boolean = false;
  @State searchKey: string = '';
  /** 长按菜单当前挂在哪一颗胶囊上，空串表示没开 */
  @State menuSourceId: string = '';
  /** 顶栏分组下拉是否展开 */
  @State groupMenuShow: boolean = false;
  @State activeOverlay: ExploreOverlay = 'none';
  /** 待删除的书源 id，删除确认用 */
  @State pendingDeleteId: string = '';
  /**
   * 顶栏折叠进度 0..1。
   *
   * 0 = 展开态（标题 + 副标题 + 两个按钮一行，胶囊行在下面）；
   * 1 = 折叠态（标题与分组按钮消失，胶囊行上移与搜索按钮同排）。
   * 由内容区滚动位置驱动，见 syncCollapse()。
   */
  @State collapseProgress: number = 0;
  /** 真沉浸式下让开状态栏的高度（vp），由 Index 测得并发布。 */
  @StorageProp('safeAreaTop') safeAreaTop: number = 0;
  /**
   * 内容区实际可用宽度（vp），由 Scroll 内 Column 的 onAreaChange 实测。
   * 用来按屏幕宽度动态算一行放几本书：窄屏 3 列、阔折叠屏自动多放几本。
   * 折叠/展开导致窗口尺寸变化时 onAreaChange 会重报，列数随之更新。
   */
  @State contentWidth: number = 0;

  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    // 默认选中第一个可用书源，否则正文一片空白、看不出这一页是干什么的
    if (this.selectedSourceId.length === 0) {
      const list: ExploreSourceView[] = this.visibleSources();
      if (list.length > 0) {
        this.selectedSourceId = list[0].id;
      }
    }
    if (this.onReady !== undefined) {
      this.onReady(this.scroller, (delta: number) => {
        if (this.onScrollDelta !== undefined) {
          this.onScrollDelta(delta);
        }
      });
    }
  }

  /**
   * 顶栏（stackBuilder 内）占的内容高度。顶栏是自绘叠层，不占内容流，
   * 所以内容顶部要留同样高度的空白把它让开。
   * 结构：状态栏间距 + 标题行 + 书源胶囊行；搜索态再多一行搜索框。
   */
  private topAreaHeight(): number {
    // 内容区 Column 有 space: SECTION_GAP 的段间距，顶部留白 Row 与第一个分类块之间
    // 已经被它撑开了，所以这里要把它扣掉，否则胶囊到正文会是 PILL_TO_CONTENT_GAP + SECTION_GAP。
    // 注意扣的必须与 Column 的 space 同值，否则正文起点会整体偏移。
    const base: number = TITLE_TOP_GAP + MIN_TOUCH_TARGET + PILL_ROW_GAP + PILL_HEIGHT
      + PILL_TO_CONTENT_GAP - SECTION_GAP;
    // 搜索态：base + 上间距 + 胶囊 + 到内容的间距，用实测校准过的 SEARCH_BLOCK_EXTRA
    return this.isSearch ? base + SEARCH_BLOCK_EXTRA : base;
  }

  /**
   * 切换搜索栏：走 animateTo，让顶栏占位高度与搜索框一起补间，
   * 而不是硬切一帧出现（用户 m20163）。
   */
  private toggleSearch(): void {
    this.getUIContext().animateTo({
      duration: Motion.SHORT,
      curve: Curve.FastOutSlowIn
    }, () => {
      this.isSearch = !this.isSearch;
      if (!this.isSearch) {
        this.searchKey = '';
      }
    });
  }

  /**
   * 按内容区当前滚动位置更新折叠进度。
   *
   * 不用 onDidScroll 的增量参数：那是单帧位移，累加会因回弹/惯性抖动。
   * 直接读 scroller 的绝对偏移，映射到 [0, COLLAPSE_DISTANCE] → [0, 1]，
   * 往回滚就自然展开，不需要另判方向。
   */
  private syncCollapse(): void {
    const offset: OffsetResult = this.scroller.currentOffset();
    let progress: number = offset.yOffset / COLLAPSE_DISTANCE;
    if (progress < 0) {
      progress = 0;
    }
    if (progress > 1) {
      progress = 1;
    }
    // 变化太小就不刷新状态，避免每帧重建顶栏
    if (Math.abs(progress - this.collapseProgress) < 0.02) {
      return;
    }
    this.collapseProgress = progress;
  }

  /** 滚动增量回调：主壳据此驱动底部页签栏的隐藏/显示 */
  onScrollDelta?: (delta: number) => void = undefined;

  /** 就绪回调：把滚动控制器与滚动增量回调一起交给主壳（与书架页同一模式） */
  onReady?: (scroller: Scroller, onScrollDelta: (delta: number) => void) => void = undefined;

  /** 打开书籍详情：发现页的书来自 MOCK_BOOKS 切片，id 可直接用 */
  onOpenBook?: (bookId: string, name: string, author: string) => void = undefined;

  /** 打开书籍详情（上游 BookCell onClick）。 */
  private openBookDetail(book: BookView): void {
    if (this.onOpenBook !== undefined) {
      this.onOpenBook(book.id, book.title, book.author);
      return;
    }
    this.toast(`演示版：《${book.title}》的详情页未接入（出口已挂号）`);
  }

  /** 全部分组名（含「全部」这一项，用空串表示） */
  private groupNames(): string[] {
    const names: string[] = [''];
    for (const source of this.sources) {
      if (!names.includes(source.groupName)) {
        names.push(source.groupName);
      }
    }
    return names;
  }

  private groupLabel(name: string): string {
    return name.length === 0 ? '全部' : name;
  }

  /** 分组过滤 + 搜索过滤后的书源列表（上游 buildExploreListItems 的过滤部分） */
  private visibleSources(): ExploreSourceView[] {
    const key: string = this.searchKey.trim();
    return this.sources.filter((source: ExploreSourceView) => {
      if (this.selectedGroup.length > 0 && source.groupName !== this.selectedGroup) {
        return false;
      }
      if (key.length > 0 && !source.name.includes(key)) {
        return false;
      }
      return true;
    });
  }

  /** 当前选中的书源；选中的源被过滤掉时退回第一个 */
  private currentSource(): ExploreSourceView | undefined {
    const list: ExploreSourceView[] = this.visibleSources();
    for (const source of list) {
      if (source.id === this.selectedSourceId) {
        return source;
      }
    }
    return list.length > 0 ? list[0] : undefined;
  }

  /** 顶栏副标题：当前分组名（上游 subtitle = selectedGroup.ifEmpty { all }） */
  private subtitle(): string {
    return this.groupLabel(this.selectedGroup);
  }

  /**
   * 按内容区实际宽度算一行放几本书。
   * contentWidth 还没测出来时（首帧）退回默认 3 列，避免第一帧闪一下。
   * 公式与订阅页 `repeat(auto-fit, 100vp)` 同口径：能放下几个 100vp + 间距就放几个。
   */
  private columnCount(): number {
    if (this.contentWidth <= 0) {
      return BOOK_COLUMNS;
    }
    const count: number = Math.floor((this.contentWidth + BOOK_GAP) / (BOOK_CELL_WIDTH + BOOK_GAP));
    return Math.max(1, count);
  }

  /**
   * 等分列宽：把整行宽度减去间距后平分给每一列。
   * 这样窄屏是 3 本各约 100vp，阔折叠屏自动多放几本且仍然占满整行、右侧不留空白。
   */
  private cellWidth(): number {
    if (this.contentWidth <= 0) {
      return BOOK_CELL_WIDTH;
    }
    const columns: number = this.columnCount();
    return (this.contentWidth - (columns - 1) * BOOK_GAP) / columns;
  }

  /** 按当前屏宽算出的列数，把书切成若干行 */
  private bookRows(kind: ExploreKindView): BookView[][] {
    const columns: number = this.columnCount();
    const rows: BookView[][] = [];
    for (let i = 0; i < kind.books.length; i += columns) {
      rows.push(kind.books.slice(i, i + columns));
    }
    return rows;
  }

  /** 补齐空位，保证同一行的卡片等宽 */
  private placeholders(count: number): number[] {
    const rest: number[] = [];
    for (let i = count; i < this.columnCount(); i++) {
      rest.push(i);
    }
    return rest;
  }

  private closeOverlay(): void {
    this.activeOverlay = 'none';
    this.pendingDeleteId = '';
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: 2000 });
  }

  /** 长按菜单里的动作：除删除外都还没接引擎，如实说没接 */
  private runSourceAction(source: ExploreSourceView, action: string): void {
    this.menuSourceId = '';
    if (action === 'delete') {
      this.pendingDeleteId = source.id;
      this.activeOverlay = 'delete_confirm';
      return;
    }
    this.toast(`演示版：${source.name} 的「${action}」未接入（出口已挂号）`);
  }

  private confirmDelete(): void {
    const id: string = this.pendingDeleteId;
    this.sources = this.sources.filter((source: ExploreSourceView) => source.id !== id);
    if (this.selectedSourceId === id) {
      this.selectedSourceId = '';
    }
    this.closeOverlay();
    // 删完补选一个，避免正文空着
    const list: ExploreSourceView[] = this.visibleSources();
    if (this.selectedSourceId.length === 0 && list.length > 0) {
      this.selectedSourceId = list[0].id;
    }
  }

  /**
   * 顶栏配置：与书架页/我的页同款的沉浸渐变模糊。
   * FULL 模式给 392px，装得下「状态栏 + 标题行 + 胶囊行 + 搜索行」。
   */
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

  /** 标题行纵向位置：在「状态栏下沿 → 首张卡片上沿」这段里垂直居中 */
  private titleRowOffsetY(): number {
    // 用非搜索态的基准高度：搜索框展开时标题不该跟着往下跑
    const base: number = TITLE_TOP_GAP + MIN_TOUCH_TARGET + PILL_ROW_GAP + PILL_HEIGHT
      + PILL_TO_CONTENT_GAP - Spacing.XL;
    const cardTop: number = base + Spacing.L;
    const avail: number = cardTop - this.safeAreaTop;
    return this.safeAreaTop + (avail - MIN_TOUCH_TARGET) / 2;
  }

  /**
   * 顶栏内容：标题 + 副标题 + 搜索按钮 + 分组下拉；下面是书源胶囊行；搜索态再多一行搜索框。
   * 胶囊与搜索框都必须留在这里——uiMaterial 的 systemMaterial 只在系统认定的材质区
   * （HdsNavigation 的 stackBuilder）渲染，放进内容流里完全不生效（见 FRONTEND-SPEC 三节）。
   *
   * 折叠：标题行与胶囊行放在同一个 Stack 里，胶囊行在下、标题行在上（后声明的盖前面）。
   * 内容区上滑时 collapseProgress 从 0 走到 1：标题列与分组按钮淡出，
   * 胶囊行上移 52vp 钻到搜索按钮同一排、并从按钮背后穿过。
   */
  @Builder
  titleStack() {
    Column() {
      // 状态栏避让：stackBuilder 的内容从状态栏下沿开始，用真实占位行推开。
      // （不用 padding：会压缩内容高度把搜索框压扁；不用 offset：挂在根节点上实测零位移。）
      Row()
        .width('100%')
        .height(TITLE_TOP_GAP)

      Stack({ alignContent: Alignment.TopStart }) {
        // 书源胶囊行：展开态在标题行下方（y=56 = 40 + 16），
        // 折叠态上移到 y=4，让胶囊中心（4 + 16 = 20）与搜索按钮中心重合。
        // @Builder 返回 void 不能链式挂属性，外面包一层 Column 承载位移。
        Column() {
          this.pillRow()
        }
        .width('100%')
        .height(PILL_HEIGHT)
        .offset({ y: MIN_TOUCH_TARGET + PILL_ROW_GAP - COLLAPSE_DISTANCE * this.collapseProgress })

        // 标题行：后声明 → 盖在胶囊行之上，折叠时胶囊从搜索按钮背后穿过
        Row() {
          Column({ space: 2 }) {
            Text('发现')
              .fontSize(FontSize.TITLE_L)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('sys.color.font_primary'))
            Text(this.subtitle())
              .fontSize(FontSize.CAPTION)
              .fontColor($r('sys.color.font_secondary'))
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          .opacity(1 - this.collapseProgress)

          this.circleButton($r('sys.symbol.magnifyingglass'), '搜索', (): void => {
            this.toggleSearch();
          }, this.isSearch)

          // 分组按钮：折叠时连同它的占位一起收掉，搜索按钮才会滑到它的位置。
          // 外层容器宽度随 collapseProgress 收到 0，内层按钮保持 36vp 被裁掉，
          // 直接把按钮宽度压小会让它变形（圆角与图标一起被挤扁）。
          Row() {
            Row() {
              SymbolGlyph($r('sys.symbol.line_3_horizontal'))
                .fontSize(TOP_BAR_ICON)
                .fontColor([$r('sys.color.font_primary')])
            }
            .width(TOP_BAR_BUTTON)
            .height(TOP_BAR_BUTTON)
            .justifyContent(FlexAlign.Center)
            .borderRadius(Radius.FULL)
            .systemMaterial(new uiMaterial.ImmersiveMaterial({
              style: uiMaterial.ImmersiveStyle.THIN,
              materialColor: Glass.MATERIAL_TINT,
              interactive: true,
              lightEffect: { color: Glass.LIGHT_COLOR }
            }))
            .margin({ left: Spacing.S })
            // 折叠后按钮已淡出，不再接收点击（否则会点到看不见的按钮）
            .opacity(1 - this.collapseProgress)
            .enabled(this.collapseProgress < 0.5)
            .onClick(() => {
              // bindMenu 首参不支持 $$ 双向绑定（运行期报 "$$this is not defined"），
              // 用普通布尔 + onDisappear 复位，与书架页溢出菜单同一写法
              this.groupMenuShow = !this.groupMenuShow;
            })
            .bindMenu(this.groupMenuShow, this.groupMenu(), {
              onDisappear: () => {
                this.groupMenuShow = false;
              }
            })
            .accessibilityText('选择分组')
          }
          .width((TOP_BAR_BUTTON + Spacing.S) * (1 - this.collapseProgress))
          .height(TOP_BAR_BUTTON)
          .clip(true)
        }
        .width('100%')
        .height(MIN_TOUCH_TARGET)
        .alignItems(VerticalAlign.Center)
        .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
        // 折叠后胶囊行会上移钻到这一行下面，必须让兄弟节点（胶囊行）也能命中，
        // 否则整条标题行把胶囊的横向拖拽全吃掉（实测拖不动）。
        // Transparent = 自身不阻塞兄弟，子节点（两个按钮）照常响应。
        .hitTestBehavior(HitTestMode.Transparent)
      }
      .width('100%')
      // Stack 固定占「标题行 + 胶囊行间距 + 胶囊行」三段的完整高度，
      // 折叠时只靠 offset 移动胶囊，不改布局，避免顶栏整体跳动
      .height(MIN_TOUCH_TARGET + PILL_ROW_GAP + PILL_HEIGHT)

      if (this.isSearch) {
        // 搜索框与上方内容之间的间距用真实占位行，不用 padding：
        // stackBuilder 容器只有 56vp 高，内容早已溢出，padding 会被压缩掉（实测只剩 11px）。
        // 整块（间距行 + 搜索框）随折叠上移：间距行逐步收 12，搜索框跟着胶囊上移。
        Column() {
          Row()
            .width('100%')
            .height(SEARCH_ROW_GAP - (SEARCH_ROW_GAP - SEARCH_ROW_GAP_COLLAPSED) * this.collapseProgress)
          this.searchRow()
        }
        .width('100%')
        // offset 的 y 正值是「向下」，上移必须写负值
        .offset({ y: -SEARCH_FOLLOW_SHIFT * this.collapseProgress })
        // 出现时淡入 + 从上方 8vp 落下。位移只取 8vp：整块下滑会和顶栏占位高度的
        // 补间撞在一起，看起来像被拽下来。折叠跟手位移仍由上面的 offset 逐帧驱动，
        // 不加 animateTo（套上去会滞后）。
        .transition(TransitionEffect.OPACITY
          .combine(TransitionEffect.translate({ y: -8 }))
          .animation({ duration: Motion.SHORT, curve: Curve.FastOutSlowIn }))
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /**
   * 书源胶囊行：横向可滚，一颗胶囊一个源。
   *
   * 折叠后右侧让出「两个圆按钮 + 间距 + 页面留白」的宽度，
   * 让胶囊行的右边界正好停在搜索按钮左边缘；右端再用官方通用属性
   * fadingEdge 做渐隐，胶囊就自然「消失进」搜索按钮背后。
   * 用 fadingEdge 而不是自绘渐变遮罩：遮罩是叠一层不透明色，
   * 会把背后的模糊书封也一起盖成死色，出现硬边色块（实测过，已弃）。
   */
  @Builder
  pillRow() {
    Row() {
      Scroll() {
        Row({ space: PILL_GAP }) {
          ForEach(this.visibleSources(), (source: ExploreSourceView) => {
            this.sourcePill(source)
          }, (source: ExploreSourceView) => `pill-${source.id}`)
        }
        .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
        .alignItems(VerticalAlign.Center)
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      // 渐隐只在右端（内容溢出的一侧）生效，正好对上官方「胶囊被藏到按钮后面」的观感
      .fadingEdge(true, { fadingEdgeLength: LengthMetrics.vp(PILL_FADE_WIDTH) })
      .layoutWeight(1)
      .height(PILL_HEIGHT)
      .align(Alignment.Start)

      // 折叠时逐步让出的右侧空间，展开态为 0。
      // 折叠后只剩搜索按钮（分组按钮已收掉），让位宽度 = 页面留白 + 一个按钮，
      // 胶囊行右边界正好停在搜索按钮左边缘。
      Row()
        .width((Spacing.PAGE + TOP_BAR_BUTTON) * this.collapseProgress)
        .height(PILL_HEIGHT)
    }
    .width('100%')
    .height(PILL_HEIGHT)
    .alignItems(VerticalAlign.Center)
  }

  /**
   * 一颗书源胶囊：玻璃 + 空间动效，配方与顶栏圆按钮完全相同，
   * 只是高度取 PILL_HEIGHT（32，比按钮的 36 小一点）。
   * 点选中、长按弹菜单（对齐上游 combinedClickable）。
   */
  @Builder
  sourcePill(source: ExploreSourceView) {
    Row() {
      Text(source.name)
        .fontSize(FontSize.BODY_S)
        .fontWeight(this.isSelectedSource(source) ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(this.pillTextColor(source))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .height(PILL_HEIGHT)
    .padding({ left: Spacing.M, right: Spacing.M })
    .borderRadius(Radius.FULL)
    // 选中态：纯白实底（用户要求）。此时不挂 systemMaterial——白底上玻璃没有意义，
    // 而且 systemMaterial 会接管 backgroundColor，两者同时设白底不生效。
    .backgroundColor(this.isSelectedSource(source) ? Color.White : Color.Transparent)
    .systemMaterial(this.isSelectedSource(source) ? undefined : new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.THIN,
      materialColor: Glass.MATERIAL_TINT,
      interactive: true,
      lightEffect: { color: Glass.LIGHT_COLOR }
    }))
    .gesture(
      GestureGroup(GestureMode.Exclusive,
        LongPressGesture({ repeat: false })
          .onAction(() => {
            this.menuSourceId = source.id;
          }),
        TapGesture()
          .onAction(() => {
            this.selectedSourceId = source.id;
          })
      )
    )
    .bindMenu(this.menuSourceId === source.id, this.sourceMenu(source), {
      onDisappear: () => {
        this.menuSourceId = '';
      }
    })
    .accessibilityText(`${source.name}${this.isSelectedSource(source) ? '，已选中' : ''}`)
  }

  private isSelectedSource(source: ExploreSourceView): boolean {
    const current: ExploreSourceView | undefined = this.currentSource();
    return current !== undefined && current.id === source.id;
  }

  private pillTextColor(source: ExploreSourceView): ResourceColor {
    if (!source.enabled) {
      return $r('sys.color.font_tertiary');
    }
    // 选中态胶囊背景是纯白，文字必须反转成黑色才看得清（用户要求）。
    // 未选中用系统前景色——深色主题下是白字压在玻璃上，与选中态的白底黑字对比明确。
    return this.isSelectedSource(source) ? Color.Black : $r('sys.color.font_primary');
  }

  /** 搜索栏：与顶栏按钮同一份玻璃配方（THIN + 0% 白），不挂空间动效 */
  @Builder
  searchRow() {
    // 外层只负责左右留白：玻璃挂在内层。
    // 不能把 width('100%') 和 margin 放在同一层——在 stackBuilder 里会算出超过屏幕的宽度。
    Row() {
      Row() {
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(16)
          .fontColor([$r('sys.color.font_tertiary')])
          .margin({ right: Spacing.S })
        TextInput({ placeholder: '搜索书源', text: this.searchKey })
          .layoutWeight(1)
          .height(SEARCH_BAR_HEIGHT)
          .padding(0)
          .backgroundColor(Color.Transparent)
          .fontSize(FontSize.BODY)
          .fontColor($r('sys.color.font_primary'))
          .placeholderColor($r('sys.color.font_tertiary'))
          .placeholderFont({ size: FontSize.BODY })
          .onChange((value: string) => {
            this.searchKey = value;
          })
        if (this.searchKey.length > 0) {
          SymbolGlyph($r('sys.symbol.xmark_circle_fill'))
            .fontSize(16)
            .fontColor([$r('sys.color.font_tertiary')])
            .margin({ left: Spacing.S })
            .onClick(() => {
              this.searchKey = '';
            })
            .accessibilityText('清空搜索')
        }
      }
      .layoutWeight(1)
      .height(SEARCH_BAR_HEIGHT)
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.M, right: Spacing.M })
      .borderRadius(Radius.FULL)
      // 玻璃：与顶栏圆按钮同配方（THIN + 0% 白），但不挂 interactive / lightEffect ——
      // 输入区需要稳定，按压形变会让光标与文字跟着抖。
      // systemMaterial 会接管 backgroundColor，官方建议不要同时设，故不再给底色。
      .systemMaterial(new uiMaterial.ImmersiveMaterial({
        style: uiMaterial.ImmersiveStyle.THIN,
        materialColor: Glass.MATERIAL_TINT
      }))
    }
    .width('100%')
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: 0, bottom: Spacing.S })
  }

  /** 分组下拉菜单：第一项「全部」，其余每个分组一项，当前项打勾 */
  @Builder
  groupMenu() {
    Menu() {
      ForEach(this.groupNames(), (name: string) => {
        MenuItem({
          content: this.groupLabel(name),
          labelInfo: this.selectedGroup === name ? '✓' : undefined
        })
          .onClick(() => {
            this.selectedGroup = name;
            this.groupMenuShow = false;
            // 换分组后原来选中的源可能不在新分组里，退回第一个
            const list: ExploreSourceView[] = this.visibleSources();
            let stillVisible: boolean = false;
            for (const source of list) {
              if (source.id === this.selectedSourceId) {
                stillVisible = true;
              }
            }
            if (!stillVisible) {
              this.selectedSourceId = list.length > 0 ? list[0].id : '';
            }
          })
      }, (name: string) => `group-${name}`)
    }
  }

  /** 顶栏玻璃圆按钮：36×36，材质与书架页同配方（THIN + 0% 白 + 空间动效） */
  @Builder
  circleButton(symbol: Resource, label: string, action: () => void, active: boolean = false) {
    Row() {
      SymbolGlyph(symbol)
        .fontSize(TOP_BAR_ICON)
        .fontColor([active ? $r('sys.color.font_on_primary') : $r('sys.color.font_primary')])
    }
    .width(TOP_BAR_BUTTON)
    .height(TOP_BAR_BUTTON)
    .justifyContent(FlexAlign.Center)
    .borderRadius(Radius.FULL)
    .backgroundColor(active ? $r('sys.color.brand') : Color.Transparent)
    .systemMaterial(new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.THIN,
      materialColor: Glass.MATERIAL_TINT,
      interactive: true,
      lightEffect: { color: Glass.LIGHT_COLOR }
    }))
    .onClick(action)
    .accessibilityText(label)
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      HdsNavigation() {
        Scroll(this.scroller) {
          Column({ space: SECTION_GAP }) {
            // 顶部留白：让开顶栏（顶栏是自绘叠层，不占内容流）。
            // 搜索栏在顶栏里，搜索态时 topAreaHeight() 会自动多算一行。
            Row().width('100%').height(this.topAreaHeight())

            if (this.currentSource() === undefined) {
              Column() {
                EmptyState({
                  title: this.searchKey.length > 0 ? '没有匹配的书源' : '这个分组还没有书源',
                  description: this.searchKey.length > 0
                    ? '换个关键词试试'
                    : '书源可在「我的 - 书源管理」中添加'
                })
              }
              .width('100%')
              .height(240)
              .justifyContent(FlexAlign.Center)
            } else {
              // 正文：把当前书源的每个分类纵向铺开，每个分类放前 6 本
              ForEach((this.currentSource() as ExploreSourceView).kinds, (kind: ExploreKindView) => {
                this.kindBlock(kind, this.currentSource() as ExploreSourceView)
              }, (kind: ExploreKindView) => kind.id)
            }

            Row().width('100%').height(Spacing.SCROLL_BOTTOM)
          }
          .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
        }
        .width('100%')
        .height('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .align(Alignment.Top)
        // 实测内容区宽度，扣掉 Column 左右 padding 后就是书卡可用的整行宽度。
        // 折叠屏展开/折叠导致窗口变宽时这里会重报，列数随之更新。
        .onAreaChange((_oldValue: Area, newValue: Area) => {
          const measured: number = newValue.width as number - Spacing.PAGE * 2;
          if (measured > 0 && Math.abs(measured - this.contentWidth) > 0.5) {
            this.contentWidth = measured;
          }
        })
        // 用 onWillScroll 而非 onDidScroll：只有它带 scrollSource，
        // 能把 EdgeEffect.Spring 的回弹（EDGE_EFFECT）挡掉，否则回弹会把页签栏又唤回来。
        // 折叠进度 syncCollapse() 读的是绝对偏移、天然幂等，回弹时照常调用即可。
        .onWillScroll((xOffset: number, yOffset: number, scrollState: ScrollState, scrollSource: ScrollSource) => {
          this.syncCollapse();
          if (scrollSource === ScrollSource.EDGE_EFFECT) {
            return;
          }
          if (this.onScrollDelta !== undefined) {
            this.onScrollDelta(yOffset);
          }
        })
        .contentStartOffset(0)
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

      if (this.activeOverlay === 'delete_confirm') {
        this.dialogLayer()
      }
    }
    .width('100%')
    .height('100%')
  }

  /** 一个分类区块：标题行 + 前 3 本书（3 列 1 行） */
  @Builder
  kindBlock(kind: ExploreKindView, source: ExploreSourceView) {
    // 标题行与书卡之间的间距：只有一个书卡行，space 只作用在这一处
    Column({ space: KIND_TITLE_GAP }) {
      Row() {
        Text(kind.name)
          .fontSize(FontSize.BODY)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .maxLines(1)
        Blank()
        // 右侧只放一个箭头（用户要求去掉「查看全部」文字）
        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(16)
          .fontColor([$r('sys.color.font_tertiary')])
          .constraintSize({ minHeight: MIN_TOUCH_TARGET })
          .onClick(() => {
            this.toast(`演示版：${source.name} / ${kind.name} 的书单未接入（出口已挂号）`);
          })
          .accessibilityText(`查看 ${kind.name} 全部`)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      ForEach(this.bookRows(kind), (row: BookView[], rowIndex: number) => {
        Row({ space: BOOK_GAP }) {
          ForEach(row, (book: BookView) => {
            this.bookCell(book)
          }, (book: BookView) => `${kind.id}-${book.id}`)
          // 补齐空位，保证同一行的卡片等宽（最后一行不足 3 本时）
          ForEach(this.placeholders(row.length), (placeholder: number) => {
            Column().layoutWeight(1)
          }, (placeholder: number) => `${kind.id}-ph-${placeholder}`)
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
      }, (row: BookView[], rowIndex: number) => `${kind.id}-row-${rowIndex}`)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 一本书：封面 + 书名（与书架网格卡同一套封面组件） */
  @Builder
  bookCell(book: BookView) {
    Column({ space: Spacing.S }) {
      BookCover({
        title: book.title,
        bookId: book.id,
        coverUri: book.coverUri ?? '',
        coverWidth: this.cellWidth(),
        isLocked: book.isLocked
      })
      Text(book.title)
        .fontSize(FontSize.CAPTION)
        .fontColor($r('sys.color.font_primary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .lineHeight(16)
        .width('100%')
    }
    .width(this.cellWidth())
    .alignItems(HorizontalAlign.Start)
    .onClick(() => {
      this.openBookDetail(book);
    })
    .accessibilityGroup(true)
    .accessibilityText(`${book.title}，${book.author}`)
  }

  /** 长按菜单：置顶 / 编辑 / 搜索 / 登录（仅有登录地址时）/ 刷新 / 删除 */
  @Builder
  sourceMenu(source: ExploreSourceView) {
    Menu() {
      MenuItem({ content: '置顶' })
        .onClick(() => {
          this.runSourceAction(source, '置顶');
        })
      MenuItem({ content: '编辑' })
        .onClick(() => {
          this.runSourceAction(source, '编辑');
        })
      MenuItem({ content: '搜索' })
        .onClick(() => {
          this.runSourceAction(source, '搜索');
        })
      if (source.hasLoginUrl) {
        MenuItem({ content: '登录' })
          .onClick(() => {
            this.runSourceAction(source, '登录');
          })
      }
      MenuItem({ content: '刷新' })
        .onClick(() => {
          this.runSourceAction(source, '刷新');
        })
      MenuItem({ content: '删除' })
        .onClick(() => {
          this.runSourceAction(source, '删除');
        })
    }
  }

  /** 删除确认：自绘遮罩 + 居中卡片（对齐 FRONTEND-SPEC 4.4） */
  @Builder
  dialogLayer() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#00000066')
        .onClick(() => {
          this.closeOverlay();
        })

      Column({ space: Spacing.L }) {
        Text('删除书源')
          .fontSize(FontSize.TITLE_S)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
        Text('删除后该源的分类与入口都会消失，此操作不可恢复。')
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_secondary'))
        Row() {
          Blank()
          Text('取消')
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.font_secondary'))
            .constraintSize({ minHeight: MIN_TOUCH_TARGET })
            .padding({ left: Spacing.M, right: Spacing.M })
            .onClick(() => {
              this.closeOverlay();
            })
          Text('删除')
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.warning'))
            .constraintSize({ minHeight: MIN_TOUCH_TARGET })
            .padding({ left: Spacing.M, right: Spacing.M })
            .margin({ left: Spacing.S })
            .onClick(() => {
              this.confirmDelete();
            })
        }
        .width('100%')
      }
      .width('calc(100% - 64vp)')
      .constraintSize({ maxWidth: 400 })
      .alignItems(HorizontalAlign.Start)
      .padding(Spacing.XL)
      .backgroundColor($r('sys.color.comp_background_primary'))
      .borderRadius(Radius.XL)
    }
    .width('100%')
    .height('100%')
    .alignContent(Alignment.Center)
  }
}

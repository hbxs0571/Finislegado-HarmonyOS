import { HomePage } from './HomePage';
import { BookshelfPage } from './BookshelfPage';
import { DiscoverPage } from './DiscoverPage';
import { RssPage } from './RssPage';
import { MyPage } from './MyPage';
import { Spacing, Palette, Motion, BottomBar } from '../theme/Tokens';
import { MaterialRuntime } from '../theme/MaterialRuntime';
import {
  HdsTabs,
  HdsTabsController,
  HdsTabsFloatingStyle,
  HdsAnimationMode,
  SystemMaterialParams
} from '@kit.UIDesignKit';
import { SymbolGlyphModifier, window } from '@kit.ArkUI';
import { ThemeConfigPage } from './ThemeConfigPage';
import { SearchPage } from './SearchPage';
import { ReadRecordPage } from './ReadRecordPage';
import { BookInfoPage } from './BookInfoPage';
import { BookInfoParam } from '../model/BookInfoView';

/**
 * 主壳。
 *
 * 五项主导航与上游逐字一致：首页 / 书架 / 发现 / 订阅 / 我的
 * （上游 MainDestination.kt 的 home/bookshelf/explore/rss/my）。
 * 默认落在书架，也对齐上游 DEFAULT_HOME_PAGE_DEFAULT='bookshelf'。
 *
 * 底栏有两条实现路径，二选一（不是同一棵树切属性）：
 * - HDS 悬浮胶囊栏（设备 API >= 23）：HdsTabs + barFloatingStyle + 系统材质
 * - 平铺栏（其他设备）：原生 Tabs + 不透明实色底
 * 两条路径的五个页面、顺序、默认落地页完全一致。
 *
 * 为什么还不引 Navigation：T2 落地后，整棵 HdsTabs 子树的挂载点会挪进
 * NavDestination("home") 的 builder 内，子树代码不动。
 */
@Entry
@Component
struct Index {
  @State currentIndex: number = 1;
  /** 底栏显隐。本任务只留入口，不接业务触发（见账本 D5）。 */
  @State bottomBarHidden: boolean = false;
  /** 滚动驱动的页签栏显隐态：true = 已隐藏（HDS applyHideAnimation 生效中） */
  private tabBarHidden: boolean = false;
  /** 浮层驱动的页签栏显隐态：书架页浮层打开时为 true（与滚动显隐相互独立） */
  private tabBarOverlayHidden: boolean = false;
  /** 系统导航条高度（vp）。取不到时为 0，由 bottomMargin() 回落。 */
  @State navBarHeight: number = 0;
  /** 状态栏高度（vp）。真沉浸式下 Tabs 要向上顶这么多才能铺到状态栏下。 */
  @State safeAreaTopVp: number = 0;
  /** 整块屏幕高度（vp）。Tabs 顶上去后要靠它把底部补回来，否则底部会空一条。 */
  @State screenHeightVp: number = 0;

  private hdsTabsController: HdsTabsController = new HdsTabsController();
  /** 滚动增量累加器：各页 onWillScroll 给的是单帧增量，累到阈值才判方向 */
  private tabBarScrollAccum: number = 0;
  /** 平铺栏（降级路径）的控制器：bindTabsToScrollable 需要它 */
  private plainTabsController: TabsController = new TabsController();
  /**
   * 五个 tab 页的主滚动控制器。
   * 底部页签栏「上滑隐藏、下滑显示」靠它们：HDS 走 bindScroller(index, scroller)，
   * 降级路径走 UIContext.bindTabsToScrollable(controller, scroller)。
   */
  private tabScrollers: (Scroller | null)[] = [null, null, null, null, null];
  /** 各页的滚动增量上报函数（HDS 页签栏显隐的驱动源） */
  private tabScrollHandlers: ((d: number) => void)[] = [
    (d: number) => {
      this.handleTabBarScroll(d);
    },
    (d: number) => {
      this.handleTabBarScroll(d);
    },
    (d: number) => {
      this.handleTabBarScroll(d);
    },
    (d: number) => {
      this.handleTabBarScroll(d);
    },
    (d: number) => {
      this.handleTabBarScroll(d);
    }
  ];
  /**
   * 全局二级页路由栈。
   * 二级页挂在这一层（而不是各 tab 页内部），才能盖住底栏与整块内容区 ——
   * 这是「二级界面不该露出底部导航栏」的通用做法，以后新增二级页只需往栈里 push。
   */
  private navStack: NavPathStack = new NavPathStack();

  private readonly TABS: TabItem[] = [
    { title: '首页', index: 0 },
    { title: '书架', index: 1 },
    { title: '发现', index: 2 },
    { title: '订阅', index: 3 },
    { title: '我的', index: 4 }
  ];

  /**
   * 栏项图标：走系统符号，不再用 rawfile 里的 SVG。
   *
   * 为什么换掉 SVG：`icons/tab_*.svg` 里把描边写死成 `stroke="black"`，
   * Image 渲染时不会跟着选中态换色，于是五个图标永远带黑描边。
   * 官方底栏是**实心填充**图标、选中只换颜色不换形态，所以这里五个全取
   * 填充版（`*_fill`），选中/未选中只差 fontColor，由 SymbolGlyphModifier 交给系统着色。
   *
   * `$r` 的实参必须是字面量，所以符号单独成数组，不塞进 TABS 里。
   */
  private readonly TAB_SYMBOLS: Resource[] = [
    $r('sys.symbol.house_fill'),
    $r('sys.symbol.bookshelf'),
    $r('sys.symbol.discover_fill'),
    $r('sys.symbol.dot_radiowaves_message_fill'),
    $r('sys.symbol.person_crop_circle_fill')
  ];

  /** 书架页的滚顶入口。重复点书架 tab 时用；未挂载时为 null。 */
  private bookshelfRef: BookshelfPage | null = null;

  aboutToAppear(): void {
    this.measureNavBar();
  }

  /**
   * 取系统安全区尺寸（真沉浸式下页面要自己避让）。
   *
   * - 导航条（手势条）高度 → 底栏胶囊距屏幕底边的距离。
   * - 状态栏高度 → 发布到 AppStorage 的 safeAreaTop，各页顶栏按它下移；
   *   书架页的顶栏玻璃反过来要用它把自己垫到屏幕最上边，玻璃一直盖到状态栏下。
   *
   * 取不到就保持 0，各页回落成「不额外让」——宁可标题离状态栏近一点，也不压字。
   */
  private async measureNavBar(): Promise<void> {
    try {
      const uiCtx = this.getUIContext();
      const ctx = uiCtx.getHostContext();
      if (ctx === undefined) {
        return;
      }
      const win = await window.getLastWindow(ctx);
      const navArea = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
      this.navBarHeight = uiCtx.px2vp(navArea.bottomRect.height);
      const sysArea = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      const topVp = uiCtx.px2vp(sysArea.topRect.height);
      AppStorage.setOrCreate('safeAreaTop', topVp);
      this.safeAreaTopVp = topVp;
      // 底部页签栏占用高度（vp）：底部面板类浮层要按它抬起来，否则会被页签栏压住
      AppStorage.setOrCreate('tabBarHeight', BottomBar.FLOATING_HEIGHT + uiCtx.px2vp(navArea.bottomRect.height));
      // 只算手势条本身的高度：浮层盖住页签栏后，面板内容仍要让开这一条，否则最后一行压在手势条上
      AppStorage.setOrCreate('navIndicatorHeight', uiCtx.px2vp(navArea.bottomRect.height));
      // 窗口已 setWindowLayoutFullScreen(true)，windowRect 就是整块屏幕
      const props = win.getWindowProperties();
      this.screenHeightVp = uiCtx.px2vp(props.windowRect.height);
      console.info(`[Index] systemBars navBottomPx=${navArea.bottomRect.height} topPx=${sysArea.topRect.height} topVp=${topVp} winPx=${props.windowRect.height} winVp=${this.screenHeightVp}`);
    } catch (e) {
      console.warn('[Index] measureNavBar failed: ' + JSON.stringify(e));
      // 取不到也要放行，各页回落成「不额外让」
    }
  }

  /** 胶囊距屏幕底边：优先系统导航条实际高度，取不到才回落 8。 */
  private bottomMargin(): number {
    return this.navBarHeight > 0 ? this.navBarHeight : BottomBar.BOTTOM_MARGIN_FALLBACK;
  }

  build() {
    // 主壳外面包一层 Navigation：五个 tab 是它的根内容，二级页作为 NavDestination 压在上面。
    Navigation(this.navStack) {
      Column() {
        if (MaterialRuntime.useFloatingTabs()) {
          this.hdsTabs()
        } else {
          this.plainTabs()
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Palette.BACKGROUND)
      // 系统栏那条色差已由 EntryAbility 里 statusBarColor/navigationBarColor
      // 显式给成与页面底色同色解决；这里只把绘制区域扩到系统栏下面，布局位置不动。
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    }
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)          // 标题栏由各页自己的 HdsNavigation 负责，这里不重复
    .hideToolBar(true)
    .navDestination(this.secondLevelPage)
    .width('100%')
    .height('100%')
    .backgroundColor(Palette.BACKGROUND)
    .onAppear(() => {
      // 把路由栈交给各页：二级页入口统一走它，不再各页自己条件渲染浮层
      AppStorage.setOrCreate('navStack', this.navStack);
    })
  }

  /**
   * 二级页出口。
   * 目前有外观页与搜索页；以后新增二级页在这里加一个分支即可，
   * 页面内不需要再关心底栏或层级问题。
   */
  @Builder
  secondLevelPage(name: string, param: Object) {
    if (name === 'ThemeConfig') {
      NavDestination() {
        ThemeConfigPage({
          onBack: () => {
            this.navStack.pop();
          }
        })
          .width('100%')
          .height('100%')
      }
      .hideTitleBar(true)
      .backgroundColor(Color.Transparent)
    } else if (name === 'Search') {
      NavDestination() {
        SearchPage({
          onBack: () => {
            this.navStack.pop();
          },
          onOpenBook: (bookId: string, bookName: string, bookAuthor: string) => {
            this.openBookInfo(bookId, bookName, bookAuthor);
          }
        })
          .width('100%')
          .height('100%')
      }
      .hideTitleBar(true)
      .backgroundColor(Color.Transparent)
    } else if (name === 'ReadRecord') {
      NavDestination() {
        ReadRecordPage({
          onBack: () => {
            this.navStack.pop();
          }
        })
          .width('100%')
          .height('100%')
      }
      .hideTitleBar(true)
      .backgroundColor(Color.Transparent)
    } else if (name === 'BookInfo') {
      NavDestination() {
        BookInfoPage({
          bookId: (param as BookInfoParam).bookId,
          bookName: (param as BookInfoParam).name,
          bookAuthor: (param as BookInfoParam).author,
          onBack: () => {
            this.navStack.pop();
          }
        })
          .width('100%')
          .height('100%')
      }
      .hideTitleBar(true)
      .backgroundColor(Color.Transparent)
    }
  }

  /** HDS 悬浮胶囊栏。 */
  @Builder
  hdsTabs() {
    HdsTabs({
      barPosition: BarPosition.End,
      index: this.currentIndex,
      controller: this.hdsTabsController
    }) {
      TabContent() { HomePage({ onReady: (sc: Scroller, onDelta: (d: number) => void) => { this.bindTabScroller(0, sc, onDelta); }, onScrollDelta: (d: number) => { this.handleTabBarScroll(d); }, onOpenBook: (id: string, n: string, a: string) => { this.openBookInfo(id, n, a); } }) }
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
        .tabBar(this.bottomTabBarStyle(0))

      TabContent() { this.bookshelfContent() }
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
        .tabBar(this.bottomTabBarStyle(1))

      TabContent() { DiscoverPage({ onReady: (sc: Scroller, onDelta: (d: number) => void) => { this.bindTabScroller(2, sc, onDelta); }, onScrollDelta: (d: number) => { this.handleTabBarScroll(d); }, onOpenBook: (id: string, n: string, a: string) => { this.openBookInfo(id, n, a); } }) }
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
        .tabBar(this.bottomTabBarStyle(2))

      TabContent() { RssPage({ onReady: (sc: Scroller, onDelta: (d: number) => void) => { this.bindTabScroller(3, sc, onDelta); }, onScrollDelta: (d: number) => { this.handleTabBarScroll(d); } }) }
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
        .tabBar(this.bottomTabBarStyle(3))

      TabContent() { MyPage({ onReady: (sc: Scroller, onDelta: (d: number) => void) => { this.bindTabScroller(4, sc, onDelta); }, onScrollDelta: (d: number) => { this.handleTabBarScroll(d); }, openExit: (route: string) => { this.openSecondLevel(route); } }) }
        .height('100%')
        .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
        .tabBar(this.bottomTabBarStyle(4))
    }
    .key(this.tabsKey())
    .barBackgroundColor(Color.Transparent)   // 悬浮样式必须透明，材质才有可透出的内容
    .barMode(BarMode.Fixed)
    .barHeight(this.bottomBarHidden ? 0 : BottomBar.FLOATING_HEIGHT)
    .barOverlap(true)                        // 胶囊出现的前提，缺它不出
    .clip(true)                              // 不加圆角：屏幕圆角由系统裁
    .barFloatingStyle(this.floatingStyle())
    .scrollable(false)
    .animationDuration(Motion.TAB_SWITCH)
    .onTabBarClick((index: number) => this.onTabBarClick(index))
    .onChange((index: number) => {
      this.currentIndex = index;
    })
    .width('100%')
    .height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }

  /** 平铺栏（降级路径）。 */
  @Builder
  plainTabs() {
    Tabs({ barPosition: BarPosition.End, index: this.currentIndex, controller: this.plainTabsController }) {
      TabContent() { HomePage({ onReady: (sc: Scroller, onDelta: (d: number) => void) => { this.bindTabScroller(0, sc, onDelta); }, onScrollDelta: (d: number) => { this.handleTabBarScroll(d); }, onOpenBook: (id: string, n: string, a: string) => { this.openBookInfo(id, n, a); } }) }
        .tabBar(this.plainBarItem(0))
      TabContent() { this.bookshelfContent() }
        .tabBar(this.plainBarItem(1))
      TabContent() { DiscoverPage({ onReady: (sc: Scroller, onDelta: (d: number) => void) => { this.bindTabScroller(2, sc, onDelta); }, onScrollDelta: (d: number) => { this.handleTabBarScroll(d); }, onOpenBook: (id: string, n: string, a: string) => { this.openBookInfo(id, n, a); } }) }
        .tabBar(this.plainBarItem(2))
      TabContent() { RssPage({ onReady: (sc: Scroller, onDelta: (d: number) => void) => { this.bindTabScroller(3, sc, onDelta); }, onScrollDelta: (d: number) => { this.handleTabBarScroll(d); } }) }
        .tabBar(this.plainBarItem(3))
      TabContent() { MyPage({ onReady: (sc: Scroller, onDelta: (d: number) => void) => { this.bindTabScroller(4, sc, onDelta); }, onScrollDelta: (d: number) => { this.handleTabBarScroll(d); }, openExit: (route: string) => { this.openSecondLevel(route); } }) }
        .tabBar(this.plainBarItem(4))
    }
    .key(this.tabsKey())
    .barMode(BarMode.Fixed)
    .barHeight(this.bottomBarHidden ? 0 : BottomBar.FLAT_HEIGHT)
    .barBackgroundColor(Palette.SURFACE)
    .scrollable(false)
    .animationDuration(Motion.TAB_SWITCH)
    .onTabBarClick((index: number) => this.onTabBarClick(index))
    .onChange((index: number) => {
      this.currentIndex = index;
    })
    .width('100%')
    .height('100%')
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }

  /**
   * 书架页内容。
   * 用 @Builder 包一层是为了拿 bookshelfRef：重复点书架 tab 时要调它的滚顶入口。
   */
  @Builder
  bookshelfContent() {
    BookshelfPage({
      onReady: (ref: BookshelfPage) => {
        this.bookshelfRef = ref;
        ref.onScrollDelta = (delta: number) => {
          this.handleTabBarScroll(delta);
        };
        ref.onOverlayChange = (open: boolean) => {
          this.setTabBarOverlayHidden(open);
        };
        this.bindTabScroller(1, ref.getScroller(), (delta: number) => {
          this.handleTabBarScroll(delta);
        });
      },
      // 出口接到二级页栈上：搜索页已实现，其余目标仍是挂号
      openExit: (route: string) => {
        this.openSecondLevel(route);
      },
      onOpenBook: (bookId: string, name: string, author: string) => {
        this.openBookInfo(bookId, name, author);
      }
    })
  }

  /**
   * 二级页统一出口：已实现的压栈，未实现的弹挂号提示。
   * 页签栏三处（我的页 / 设置浮窗 / 卡片）都走这里，避免每处各写一遍判断。
   */
  private openSecondLevel(route: string): void {
    if (route === 'Search' || route === 'ReadRecord' || route === 'ThemeConfig') {
      this.navStack.pushPathByName(route, null);
      return;
    }
    this.getUIContext().getPromptAction().showToast({
      message: `演示版：${route} 未接入（出口已挂号）`,
      duration: 2000
    });
  }

  /**
   * 书籍详情页出口：要带书籍 id，所以不能走 openSecondLevel 的无参压栈。
   * 四处入口（书架书卡、搜索页、发现页、首页）都汇聚到这里。
   */
  private openBookInfo(bookId: string, name: string, author: string): void {
    const param: BookInfoParam = { bookId: bookId, name: name, author: author };
    this.navStack.pushPathByName('BookInfo', param);
  }

  /**
   * 浮层打开时把悬浮页签栏收起来。
   *
   * 底部面板类浮层（分组管理、导入导出、日志…）是贴着屏幕底边的全屏覆盖层，
   * 而悬浮页签栏在 Tabs 层、位于书架页之外，页面内部无论怎么加 padding 都让不开它。
   * 上游 AppModalBottomSheet 是 ModalBottomSheet 全屏 scrim，同样会把底部导航盖住，
   * 所以这里按同一语义处理：浮层期间隐藏页签栏，关掉再恢复。
   *
   * 用 CLICK_ANIMATION（不是 SCROLL_ANIMATION）：这是点击触发的显隐，不是滚动。
   */
  private setTabBarOverlayHidden(hidden: boolean): void {
    if (!MaterialRuntime.useFloatingTabs()) {
      return;
    }
    // 滚动驱动的隐藏态独立于浮层，不互相覆盖
    if (hidden === this.tabBarOverlayHidden) {
      return;
    }
    this.tabBarOverlayHidden = hidden;
    try {
      if (hidden) {
        this.hdsTabsController.applyHideAnimation(HdsAnimationMode.CLICK_ANIMATION);
      } else if (!this.tabBarHidden) {
        this.hdsTabsController.applyShowAnimation(HdsAnimationMode.CLICK_ANIMATION);
      }
    } catch (e) {
      console.error(`[TabHide] overlay applyAnimation failed: ${JSON.stringify(e)}`);
    }
  }

  /**
   * 把一个 tab 页的滚动控制器绑到底部页签栏上，实现「上滑隐藏、下滑显示」。
   *
   * 官方三条路都试过，只有第三条对 HdsTabs 有效：
   * 1. `HdsTabsController.bindScroller(index, scroller)` —— 只负责「分割线跟手渐变」
   *    （HdsTabs.md:437），实测绑上后页签栏不隐藏（h1/h2/h3 截图）。
   * 2. `UIContext.bindTabsToScrollable(controller, scroller)`（UIContext.d.ts:5442，@since 13）
   *    —— 对普通 Tabs 有效，对 HdsTabs 实测不隐藏（h4 截图）。
   * 3. **`HdsTabsController.applyHideAnimation(mode)` / `applyShowAnimation(mode)`**
   *    （hdsBaseComponent.d.ets:5845/5854，@since 6.1.0(23)）—— HDS 的页签栏显隐是显式 API，
   *    由开发者在滚动回调里按方向驱动。这条路才真正生效。
   *
   * 因此这里只做记录；真正的隐藏/显示由各页 onScrollFrame 回调进 handleTabBarScroll()。
   */
  private bindTabScroller(index: number, scroller: Scroller, onDelta: (d: number) => void): void {
    this.tabScrollers[index] = scroller;
    this.tabScrollHandlers[index] = onDelta;
    if (MaterialRuntime.useFloatingTabs()) {
      try {
        // 顺带绑上，拿分割线的跟手渐变（不负责显隐）
        this.hdsTabsController.bindScroller(index, scroller);
      } catch (e) {
        console.error(`[TabHide] bindScroller failed index=${index}: ${JSON.stringify(e)}`);
      }
      return;
    }
    setTimeout(() => {
      try {
        this.getUIContext().bindTabsToScrollable(this.plainTabsController, scroller);
      } catch (e) {
        console.error(`[TabHide] bindTabsToScrollable failed index=${index}: ${JSON.stringify(e)}`);
      }
    }, 100);
  }

  /**
   * 滚动方向驱动的页签栏显隐（HDS 路径）。
   *
   * 对齐官方「上滑隐藏、下滑显示」语义：offset > 0 表示内容往上滚（看后面的内容），
   * 此时隐藏页签栏把屏幕让给内容；offset < 0 表示往回滚，重新显示。
   * 用一个阈值过滤掉手指抖动的微小位移，避免页签栏高频闪烁。
   *
   * 入参来自各页 `onWillScroll` 的 yOffset（单帧位移）。回弹已在调用方按
   * `scrollSource === ScrollSource.EDGE_EFFECT` 过滤掉，不经过这里。
   */
  private handleTabBarScroll(offset: number): void {
    if (!MaterialRuntime.useFloatingTabs()) {
      return;
    }
    // 单帧位移很小（实测一次滑动只有 1.14~1.43vp/帧），
    // 所以不能拿单帧值和阈值比，必须先累加成一段位移再判方向。
    this.tabBarScrollAccum += offset;
    if (Math.abs(this.tabBarScrollAccum) < TAB_BAR_HIDE_THRESHOLD) {
      return;
    }
    const shouldHide: boolean = this.tabBarScrollAccum > 0;
    this.tabBarScrollAccum = 0;
    if (shouldHide === this.tabBarHidden) {
      return;
    }
    this.tabBarHidden = shouldHide;
    try {
      if (shouldHide) {
        this.hdsTabsController.applyHideAnimation(HdsAnimationMode.SCROLL_ANIMATION);
      } else {
        this.hdsTabsController.applyShowAnimation(HdsAnimationMode.SCROLL_ANIMATION);
      }
    } catch (e) {
      console.error(`[TabHide] applyAnimation failed: ${JSON.stringify(e)}`);
    }
  }

  /**
   * 栏项点击（两条路径共用）。
   * 系统自己会处理切页并触发 onChange；这里只处理"重复点当前 tab"：
   * 上游 MainScreen.kt:250-263 的行为是只有书架滚回顶部，其余四页什么都不做。
   */
  private onTabBarClick(index: number): void {
    if (index === this.currentIndex && index === 1 && this.bookshelfRef !== null) {
      this.bookshelfRef.scrollToTop();
    }
  }

  /**
   * 胶囊栏的栏项。
   *
   * 选中/未选中两种颜色都由 iconStyle / labelStyle 的两个字段交给系统切换，
   * 本函数不读 this.currentIndex —— 切 tab 时栏项不会被重建。
   */
  /**
   * 栏项的符号描述。
   *
   * 常态与选中态用**同一个**填充符号，只差颜色 —— 对齐官方底栏（实心图标、
   * 选中变品牌色）。不用 iconStyle 的 selectedColor/unselectedColor 来上色，
   * 因为 TabBarSymbol 的 SymbolGlyphModifier 自带 fontColor，会盖掉 iconStyle。
   */
  private tabSymbol(index: number): TabBarSymbol {
    const normal: SymbolGlyphModifier =
      new SymbolGlyphModifier(this.TAB_SYMBOLS[index]).fontColor([Palette.TEXT_SECONDARY]);
    const selected: SymbolGlyphModifier =
      new SymbolGlyphModifier(this.TAB_SYMBOLS[index]).fontColor([Palette.ACCENT]);
    const symbol: TabBarSymbol = { normal: normal, selected: selected };
    return symbol;
  }

  private bottomTabBarStyle(index: number): BottomTabBarStyle {
    const tab: TabItem = this.TABS[index];
    return BottomTabBarStyle.of(this.tabSymbol(index), tab.title)
      .labelStyle({
        font: { size: BottomBar.LABEL_SIZE },
        selectedColor: Palette.ACCENT,
        unselectedColor: Palette.TEXT_SECONDARY
      })
      .padding({ left: Spacing.XS, right: Spacing.XS, top: 0, bottom: 0 })
      .layoutMode(LayoutMode.VERTICAL)
      .verticalAlign(VerticalAlign.Center);
  }

  /** 平铺栏的栏项：保留原来的纯文字形态（降级路径视觉效果与现状一致）。 */
  @Builder
  plainBarItem(index: number) {
    Column({ space: Spacing.XS }) {
      Text(this.TABS[index].title)
        .fontSize(BottomBar.LABEL_SIZE)
        .fontColor(this.currentIndex === index ? Palette.ACCENT : Palette.TEXT_SECONDARY)
        .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .accessibilityText(this.TABS[index].title)
    .accessibilitySelected(this.currentIndex === index)
  }

  /**
   * 页签数或顺序变了要整棵重建。
   * 本任务五项压死，但它绑住「可见页签 id 串」——
   * 将来接 showHome / showDiscovery / showRss 时这里自动生效。
   */
  private tabsKey(): string {
    return 'tabs_' + this.TABS.map((t: TabItem) => t.index).join('_');
  }

  /** 悬浮栏几何与材质。必须返回带类型常量，不能写成内联字面量。 */
  private floatingStyle(): HdsTabsFloatingStyle {
    const mat: SystemMaterialParams = {
      materialType: MaterialRuntime.materialType(),
      materialLevel: MaterialRuntime.materialLevel()
    };
    const style: HdsTabsFloatingStyle = {
      systemMaterialEffect: mat,
      barSideMargin: Spacing.L,               // 16
      barBottomMargin: this.bottomMargin(),
      gradientMask: {
        maskColor: Color.Transparent,
        maskHeight: BottomBar.GRADIENT_MASK
      },
      thermoCtrl: true,
      barOpacity: this.bottomBarHidden ? 0 : 1
    };
    return style;
  }

  /**
   * 切到某个 tab（程序化切页入口，留给空态"去书架"之类用）。
   *
   * 走控制器不直接改 @State：直接改 index 会跳过原生内容滑移动画。
   */
  private selectTab(index: number): void {
    if (index === this.currentIndex) {
      this.onTabBarClick(index);
      return;
    }
    this.hdsTabsController.changeIndex(index);
  }
}

/** 底部导航项的数据形状。 */
/**
 * 页签栏显隐的滚动阈值（vp）。
 *
 * 手指抖动常在 ±3vp 内，取 8vp 过滤掉这类微小位移，避免页签栏高频闪烁；
 * 同时 8vp 又不至于让用户滑了一小段还没反应。
 */
const TAB_BAR_HIDE_THRESHOLD: number = 8;

interface TabItem {
  title: string;
  index: number;
}
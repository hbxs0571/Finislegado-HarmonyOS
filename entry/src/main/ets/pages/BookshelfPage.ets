import { BookView, BookGroupView, ShelfLayout, GridStyle, GroupStyle, SORT_OPTIONS, SortOption, BUILTIN_GROUP, CardDensity } from '../model/BookView';
import { MOCK_BOOKS, MOCK_GROUPS } from '../mock/MockBooks';
import { BookCard } from '../components/BookCard';
import { BookRow } from '../components/BookRow';
import { GroupTabs } from '../components/GroupTabs';
import { EmptyState } from '../components/EmptyState';
import { Spacing, Radius, FontSize, Motion, MIN_TOUCH_TARGET, ShadowColor, Glass } from '../theme/Tokens';
import { uiMaterial } from '@kit.ArkUI';
// SwiperController 是 component/swiper.d.ts 的全局声明（同 Scroller），不从 kit 导出，直接用。
import {
  HdsNavigation, HdsNavigationTitleBarOptions, TitleBarContentOptions, TitleBarStyleOptions,
  HdsNavigationTitleBarStyle, HdsNavigationBackgroundStyle,
  HdsNavigationTitleMode, ScrollEffectOptions, ScrollEffectType, BottomBuilderParams
} from '@kit.UIDesignKit';

/**
 * 书架页。
 *
 * T10 重建：对齐上游 BookshelfScreen.kt（1872行）的一级界面。
 * 顶栏(标题+副标题+搜索+更多) / 搜索栏(条件展开) / 分组条(文本tab+指示条+未读角标+展开)
 * / 内容区五态 / 编辑模式浮条 / 12浮层+1加载阻塞态。
 *
 * 现阶段数据来自 mock/MockBooks.ets，不接后端。
 * 所有出口统一走 openExit（任务书 3.9）。
 */

/** 新建分组的哨兵 id。不能用 -1：那是 BUILTIN_GROUP.ALL 的值，会被当成内置「全部」分组。 */
const NEW_GROUP_ID: number = -100;

/** 顶栏动作按钮尺寸与图标（上游 SeriesIconButton.kt:54-55，带容器样式的 36dp / 20dp）。 */
const TOP_BAR_BUTTON: number = 36;
const TOP_BAR_ICON: number = 20;

/** 编辑态动作按钮之间的水平间隙（vp）。
 *  6 个 36vp 玻璃圆球 + 5×4vp = 236vp，加上左侧「× 36 + 间隙 8 + 已选择 N 项」后
 *  正好塞进 365vp 屏宽；用 Spacing.S(8) 会溢出到屏幕外（用户 m18325 要求玻璃圆球）。 */
const ACTION_BUTTON_GAP: number = 4;

/** 网格书卡之间的上下行距（用户 m17221「书卡之间的上下间距改成8」）。
 *  shelfGridPlaceholder() 的扣减必须与 Grid.rowsGap 同值，否则书卡起点会整体偏移。 */
const ROW_GAP: number = 8;

/** 浮层类型（上游 BookshelfOverlay 12个 + 加载阻塞态） */
type OverlayType =
  | 'none'
  | 'config_sheet'        // 布局面板
  | 'group_manage_sheet'  // 分组管理
  | 'private_password'    // 私密密码
  | 'group_edit_sheet'    // 分组编辑
  | 'group_select_sheet'  // 分组选择
  | 'source_input_dialog' // 添加网址
  | 'import_sheet'        // 导入文件
  | 'export_sheet'        // 导出文件
  | 'app_log_sheet'       // 日志
  | 'batch_download'      // 批量缓存确认
  | 'delete_confirm'      // 删除确认
  | 'loading_block';      // 加载阻塞态

@Component
export struct BookshelfPage {
  /** 就绪回调：把本页实例交给主壳 */
  onReady?: (ref: BookshelfPage) => void = undefined;
  /** 出口回调：所有导航统一走这里（任务书 3.9 openExit） */
  openExit?: (route: string) => void = undefined;
  /**
   * 打开书籍详情。
   * 单独给一个回调而不是复用 openExit('BookDetail')：详情页要带书籍 id，
   * 而 openExit 只传 route 名，主壳拿不到是哪一本。
   */
  onOpenBook?: (bookId: string, name: string, author: string) => void = undefined;
  /**
   * 浮层显隐回调：底部面板浮层是全屏覆盖层，要盖住主壳的悬浮页签栏
   * （上游 AppModalBottomSheet 是 ModalBottomSheet 全屏 scrim，同样盖住底部导航）。
   * 页签栏在 Index.ets 里，本页够不到，所以只上报开关，由主壳去 hide/show。
   */
  onOverlayChange?: (open: boolean) => void = undefined;

  @State books: BookView[] = MOCK_BOOKS;
  @State groups: BookGroupView[] = MOCK_GROUPS;
  @State selectedGroupId: number = BUILTIN_GROUP.ALL;
  @State sortValue: number = -1;
  @State layout: ShelfLayout = 'grid';
  @State gridStyle: GridStyle = 0;
  @State groupStyle: GroupStyle = 0;
  @State cardDensity: CardDensity = 'comfortable';
  @State contentWidth: number = 360;
  @State isSearch: boolean = false;
  @State searchKey: string = '';
  @State isEditMode: boolean = false;
  @State selectedIds: Set<string> = new Set();
  /**
   * 是否已设应用密码（上游 uiState.privateAccess.hasPassword）。
   * 上游 BookshelfScreen.kt:646 用它决定编辑态要不要显示「私密」动作按钮——
   * 没密码时这个按钮根本不出现，而不是点了再提示。
   * 当前没有密码存储，按上游默认「未设密码」处理；接入后端时改这里即可。
   */
  @State hasAppPassword: boolean = false;
  // 浮层一开一关要通知主壳收起/恢复悬浮页签栏，页签栏在 Tabs 层、页面内部让不开
  @State @Watch('onActiveOverlayChange') activeOverlay: OverlayType = 'none';
  @State isLoading: boolean = false;
  @State loadingText: string = '';
  @State isInFolderRoot: boolean = false;
  /** M5 下拉刷新中（Refresh 组件用 $$ 双向绑定） */
  @State isRefreshing: boolean = false;
  /** 下拉过程中 Refresh 的实时下拉偏移（px），用于自绘指示器跟随手势 */
  @State refreshDragOffset: number = 0;
  /**
   * 书架各底部面板共用的半模态开关（上游 AppModalBottomSheet 全部走这一条通道）。
   * 内容由 activeOverlay 分流，见 sheetOverlay()。
   * 布局面板（config_sheet）也走这条通道 —— 同一节点上两个 bindSheet 只有最后一个生效。
   */
  @State sheetOverlayShow: boolean = false;
  /** 私密密码输入框内容（上游 PrivatePassword） */
  @State passwordInput: string = '';
  /** 添加书籍网址输入框内容（上游 SourceInputDialog） */
  @State sourceUrlInput: string = '';
  /** 删除确认里的「删除源文件」复选框（上游 DeleteBooksConfirmDialog，每次打开重置为 false） */
  @State deleteOriginal: boolean = false;
  /** 分组选择用的位掩码（上游 selectedGroupId 是 Long 位掩码，这里同构用 number） */
  @State groupSelectMask: number = 0;
  /** 分组管理里正在编辑的分组 id：0 = 非编辑态，-1 = 新建 */
  @State editingGroupId: number = 0;
  /** 分组编辑表单字段（上游 GroupEditContent） */
  @State editingGroupName: string = '';
  @State editingGroupPrivate: boolean = false;
  @State editingGroupRefresh: boolean = true;
  /** 日志条目（上游 AppLogSheet；本地没有日志源，只展示本页产生的真实记录） */
  @State logEntries: string[] = [];
  /** M7 拖拽中的条目下标，用于给原卡片画虚线边框 */
  @State draggingIndex: number = -1;
  /** 溢出菜单显示开关（titleBar 的菜单按钮拿不到 bindMenu 宿主，靠锚点 + 双向绑定弹） */
  @State overflowMenuShow: boolean = false;
  /**
   * 内容区避开 titleBar 的上内边距估算值。
   * 分组栏已从 bottomBuilder 移进 stackBuilder，紧贴标题行，
   * HdsNavigation 为 titleBar 分配的总高到分隔线约 112vp（实测 y≈528px，
   * 状态栏占 137px，比例 3.5px/vp）。占位项再留约 8vp 间隙即可，
   * 故取 88vp（+Spacing.S 后占位约 96vp ≈ 336px，书卡顶 y≈557px）。
   * titleBar 不是本页子组件，拿不到实测高度，只能用固定估算值。
   */

  /**
   * 状态栏安全区高度（vp），由 Index 在 aboutToAppear 里从窗口 AvoidArea 测得并发布。
   *
   * 真沉浸式下页面铺到屏幕最上边，系统状态栏浮在内容之上：
   * - 顶栏玻璃要**盖到**状态栏区域（这正是官方那种「书卡在状态栏后面滚」的前提）；
   * - 但标题文字与圆按钮必须**让开**状态栏，否则会被时间/电量图标压住。
   * 所以这个值只加在标题行的内边距上，不加在玻璃层上。
   */
  @StorageProp('safeAreaTop') safeAreaTop: number = 0;

  /**
   * 下拉跟手位移（vp）。Refresh 下拉（overscroll）时 onOffsetChange 给出偏移，
   * 施加到「内层 HdsNavigation 整体」的 translate 上，带动 bottomBuilder 里的
   * 分组栏跟书卡一起下移；上滑浏览时 offset=0，分组栏限位不动。
   * 对齐官方 HomePage：refreshPullOffset + 整层 HdsNavigation translate。
   */
  @State pullOffset: number = 0;

  private scroller: Scroller = new Scroller();

  /**
   * 左右滑切分组：用 ArkUI 原生 Swiper 承载内容流。
   * SDK swiper.d.ts:917-919 原文说明 Swiper 通过内置 PanGesture 实现跟手翻页，
   * 自带松手提交/回弹与相邻页缓存，观感与上游 HorizontalPager 一致，
   * 比手搓 PanGesture（三页并排 + 处理书卡点击/纵向滚动冲突）可靠得多。
   */
  private swiperController: SwiperController = new SwiperController();

  /** 当前分组在 groups 中的索引，与 Swiper.index 双向同步 */
  @State selectedGroupIndex: number = 0;

  /**
   * 每个分组页独立的滚动控制器。
   * 一个 Scroller 只能同时绑一个 Grid/List，分页后必须每页一个，
   * 否则所有页共用同一个控制器会串页（滚动位置互相干扰）。
   */
  private pageScrollers: Map<number, Scroller> = new Map();

  /** 取（惰性创建）某个分组页的滚动控制器 */
  private scrollerFor(index: number): Scroller {
    let s: Scroller | undefined = this.pageScrollers.get(index);
    if (s === undefined) {
      s = new Scroller();
      this.pageScrollers.set(index, s);
    }
    return s;
  }

  aboutToAppear(): void {
    if (this.onReady !== undefined) {
      this.onReady(this);
    }
  }

  scrollToTop(): void {
    // 重复点书架 tab 回到顶部：滚当前分组页的滚动控制器。
    this.scrollerFor(this.selectedGroupIndex).scrollTo({ xOffset: 0, yOffset: 0 });
  }

  /** 把当前分组页的滚动控制器交给主壳（底部页签栏分割线跟手渐变要用）。
   *  分页后每页独立 scroller，这里返回当前页的；页签栏显隐另走 onScrollDelta，不依赖它。 */
  getScroller(): Scroller {
    return this.scrollerFor(this.selectedGroupIndex);
  }

  /** 滚动增量回调：主壳据此驱动底部页签栏的隐藏/显示 */
  onScrollDelta?: (delta: number) => void = undefined;

  /** 当前可见书籍的 id 集合，用于把选择集裁到可见范围内 */
  private visibleIds(): Set<string> {
    const ids = new Set<string>();
    for (const book of this.visibleBooks()) {
      ids.add(book.id);
    }
    return ids;
  }

  /** 选择集裁到可见范围后的数量。
   *  上游 BookshelfViewModel.kt:433-439 用 selectedBookUrls.intersect(visibleBookUrls)，
   *  切换分组后原来选中的书不再可见，选择数随之下降，不会出现「已选 24 本 · 共 2 本」这种矛盾。
   */
  private selectedVisibleCount(): number {
    const visible = this.visibleIds();
    let count = 0;
    for (const id of this.selectedIds) {
      if (visible.has(id)) {
        count++;
      }
    }
    return count;
  }

  /** 选择集裁到可见范围后是否为空（动作按钮的可用性判断用这个，不用原始 selectedIds.size） */
  private hasVisibleSelection(): boolean {
    return this.selectedVisibleCount() > 0;
  }

  /** 按指定分组与排序算出要显示的书。
   *  groupId 默认当前分组：visibleIds /「共 N 本」/ 全选等调用点仍按当前组取数，不用改。
   *  Swiper 分页时每页必须传自己的 groupId（相邻缓存页不能用当前组，否则显示重复内容）。
   */
  private visibleBooks(groupId: number = this.selectedGroupId): BookView[] {
    let list: BookView[] = this.books;

    // 搜索筛选
    if (this.isSearch && this.searchKey.length > 0) {
      list = list.filter((book: BookView) =>
        book.title.includes(this.searchKey) || book.author.includes(this.searchKey)
      );
    }

    // 分组筛选（内置组由属性推导，用户组由 groupIds 判断）
    if (groupId === BUILTIN_GROUP.READING) {
      list = list.filter((book: BookView) => book.readState === 'reading');
    } else if (groupId === BUILTIN_GROUP.UNREAD) {
      list = list.filter((book: BookView) => book.readState === 'unread');
    } else if (groupId === BUILTIN_GROUP.LOCAL) {
      list = list.filter((book: BookView) => book.isLocal);
    } else if (groupId === BUILTIN_GROUP.READ_FINISHED) {
      list = list.filter((book: BookView) => book.readState === 'finished');
    } else if (groupId > 0) {
      list = list.filter((book: BookView) => book.groupIds.includes(groupId));
    }

    // 排序
    const sorted: BookView[] = list.slice();
    if (this.sortValue === 0) {
      sorted.sort((a: BookView, b: BookView) => b.lastReadAt - a.lastReadAt);
    } else if (this.sortValue === 1) {
      sorted.sort((a: BookView, b: BookView) => b.lastUpdateTime - a.lastUpdateTime);
    } else if (this.sortValue === 2) {
      sorted.sort((a: BookView, b: BookView) => a.title.localeCompare(b.title));
    } else if (this.sortValue === 5) {
      sorted.sort((a: BookView, b: BookView) => a.author.localeCompare(b.author));
    }
    return sorted;
  }

  /** 网格列数 */
  private gridColumns(): number {
    return 3;
  }

  build() {
    // 双层 HdsNavigation（对齐官方 HomePage 的架构，用户 m04613「不计代价」选定）：
    // - 外层固定视口：标题行 + 两个玻璃圆按钮走 stackBuilder，下拉时限位不动。
    // - 内层放进 Refresh 内容流：分组栏走它的 bottomBuilder（系统层玻璃，完整不裁）。
    //   Refresh 下拉 overscroll 时带动整层 HdsNavigation 跟手下移，分组栏随之一起下移；
    //   上滑浏览时内层 Grid/List 自己滚，Refresh 不触发，分组栏限位不动。
    // 单层时分组栏在系统标题栏层，普通 translate 驱动不了（实测），故用双层。
    HdsNavigation() {
      // 外层再包一层 Stack：Refresh 之外放自绘刷新指示器。
      // 关键：指示器必须在 Refresh 外面。放里面会跟着刷新位移整体下移
      // （实测位移 349px 后落到分组栏下方、压在书卡上，用户 m07138 报「怎么从分组栏拉出来了」）。
      Stack({ alignContent: Alignment.Top }) {
      Refresh({
        refreshing: $$this.isRefreshing,
        offset: 64,
        builder: (): void => {
          this.emptyRefreshArea();
        }
      }) {
        // 内层 HdsNavigation：整层随 Refresh 下拉位移，bottomBuilder 的分组栏一起跟手。
        HdsNavigation() {
          Stack({ alignContent: Alignment.Top }) {
            // 内容区：加载阻塞态优先；搜索无结果只判当前组（搜索态禁用横滑，只显示当前组）。
            // 其余用 Swiper 分页，每个分组一页，跟手左右滑切换（对齐上游 HorizontalPager）。
            if (this.isLoading) {
              this.loadingBlock()
            } else if (this.isSearch && this.searchKey.length > 0 && this.visibleBooks().length === 0) {
              this.searchNoResult()
            } else {
              Swiper(this.swiperController) {
                ForEach(this.groups, (group: BookGroupView, pageIndex: number) => {
                  Column() {
                    if (this.visibleBooks(group.groupId).length === 0) {
                      this.emptyState()
                    } else if (this.layout === 'grid') {
                      this.gridContent(group.groupId, this.scrollerFor(pageIndex))
                    } else {
                      this.listContent(group.groupId, this.scrollerFor(pageIndex))
                    }
                  }
                  .width('100%')
                  .height('100%')
                }, (group: BookGroupView) => group.groupId.toString())
              }
              .index(this.selectedGroupIndex)
              .loop(false) // 第一组右滑 / 最后一组左滑停住，不循环
              .cachedCount(1) // 只缓存左右相邻一页，与上游 beyondViewportPageCount=0 观感接近
              .indicator(false) // 官方分页指示靠分组条，不要 Swiper 自带圆点
              // 编辑态与搜索输入态禁用横滑，避免误触切页
              .disableSwipe(this.isEditMode || this.isSearch)
              .onChange((index: number) => {
                // 手势翻页完成后同步选中分组（分组条高亮随之更新，对齐上游 settledPage 同步）
                this.selectedGroupIndex = index;
                if (index >= 0 && index < this.groups.length) {
                  this.selectedGroupId = this.groups[index].groupId;
                }
              })
              .width('100%')
              .height('100%')
            }

            // M10 编辑摘要条已按鸿蒙官方编辑态收掉（用户 m18218）：
            // 官方的编辑态顶栏就是「× 已选择 N 项 + 动作按钮」，不再另挂一条浮动摘要，
            // 否则「已选择 N 项」和「已选 N 本」两处重复，且浮条会压在书卡上。

            // 两种自绘形态：
            // 1. 加载阻塞态——居中、不可取消（上游 BookshelfScreen.kt:1575-1602 Dialog(onDismissRequest = {})）
            // 2. 居中对话框——上游 AppAlertDialog，屏幕中心不受手势条/页签栏影响
            // 底部面板（上游 AppModalBottomSheet）不走这里，改由 bindSheet 系统半模态承载，
            // 安全区与手势条避让交给系统，不再自绘凑间距。
            if (this.activeOverlay === 'loading_block') {
              Column()
                .width('100%')
                .height('100%')
                .backgroundColor('#00000066')
                .justifyContent(FlexAlign.Center)
              Column() {
                this.loadingBlock()
              }
              .width('100%')
              .height('100%')
              .justifyContent(FlexAlign.Center)
            } else if (this.isDialogOverlay()) {
              Column()
                .width('100%')
                .height('100%')
                .backgroundColor('#00000066')
                .onClick(() => {
                  this.closeOverlay();
                })
              Column() {
                this.dialogOverlay()
              }
              .width('100%')
              .height('100%')
              .justifyContent(FlexAlign.Center)
            }
          }
          .width('100%')
          .height('100%')
          .onAreaChange((oldArea: Area, newArea: Area) => {
            const width = Number(newArea.width);
            if (width > 0) {
              this.contentWidth = width;
            }
          })
        }
        .mode(NavigationMode.Stack)
        .hideBackButton(true)
        .hideToolBar(true)
        .titleMode(HdsNavigationTitleMode.MINI)
        // 内层标题栏只放了分组栏（bottomBuilder），标题行由外层负责。
        .titleBar(this.innerTitleBarOptions())
        // 内层顶栏的位置跟着「标题行」走：标题行在「状态栏下沿→书卡上沿」居中后（m08958/m08991）
        // 按钮整体下移，若仍用固定值会让按钮和分组栏贴在一起（用户 m09015）。
        // 这里让「按钮底 → 托盘顶」恒为 65px、托盘顶 = 内层 Column 顶 + 4vp，于是内层顶栏的 margin 由公式推得。
        .margin({ top: 0 })
        // 内层标题栏分组栏响应 Grid/List 滚动；MINI 下保持显示（限位）。
        // 分页后每页独立 scroller，绑当前分组页的那个；selectedGroupIndex 变化时 build 重建会重新绑定。
        .bindToScrollable([this.scrollerFor(this.selectedGroupIndex)])
        .width('100%')
        .height('100%')
        // 内层也要真沉浸式：书卡滚动到顶时要能透到状态栏后面（对齐发现页等单层页面的效果）。
        // 不加这一条，内层 Navigation 的绘制区从它自己的顶边开始，书卡最高只能到内层顶，
        // 上面 38px（margin.top）+ 状态栏区一律露出外层黑底 —— 用户 m16922 报的「透不过状态栏」。
        .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP])
        // 探针：内层不裁切，看书卡能不能画到状态栏后面（确认裁切者身份）
        .clip(false)
        .backgroundColor($r('sys.color.background_primary'))
      }
      .pullToRefresh(!this.isEditMode && this.refreshEnabled())
      // 刷新阈值与稳态悬空位移同源：实测稳态位移(px) ≈ refreshOffset(vp) × 3.5。
      // 取 56vp → 约 196px，正好等于外层顶栏高（137~332），刷新时分组栏回到顶栏下沿，
      // 不会像 100vp 那样悬在很远的地方（用户 m07090）。
      // 沉浸式下顶栏整体又长了一截（状态栏高度），阈值同步加，保持「回到顶栏下沿」。
      .refreshOffset(56)
      .onOffsetChange((offset: number) => {
        this.refreshDragOffset = offset;
      })
      .onRefreshing(() => {
        this.doRefresh();
      })
      .width('100%')
      .height('100%')
      // 探针：Refresh 也要能伸进状态栏，否则内层内容滚到顶就被 Refresh 的边界裁住。
      .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP])

        // 自绘刷新指示器：放 Refresh 之外（不随刷新位移），位置钉在外层顶栏下沿。
        // 本机 1vp = 3.5px，顶栏底 332px → 56vp；高度 56vp，圆心大约在 332+98=430px 处。
        // 刷新中不透明；下拉未松手时按偏移淡入，给出「正在拉」的反馈。
        if (this.isRefreshing || this.refreshDragOffset > 40) {
          Row() {
            LoadingProgress()
              .width(44)
              .height(44)
              .color($r('sys.color.font_primary'))
              .opacity(this.isRefreshing ? 1 : Math.min((this.refreshDragOffset - 40) / 120, 1))
          }
          .width('100%')
          .height(56)
          .justifyContent(FlexAlign.Center)
          // 指示器落在刷新稳态腾出来的空档里：下拉到底后内层下移 196px，
          // 分组栏让到 536px 以下，332~536px 是空档；指示器居中放在约 400px 处。
          // 注意这个坐标系的 0 点被安全区修正到 137px，所以 75vp ≈ 绝对 400px。
          .position({ x: 0, y: 75 })
          .hitTestBehavior(HitTestMode.None)
        }
      }
      .width('100%')
      .height('100%')
    }
    // 外层标题栏只有标题行 + 两个玻璃圆按钮，固定不动。
    .mode(NavigationMode.Stack)
    .hideBackButton(true)
    .hideToolBar(true)
    .titleMode(HdsNavigationTitleMode.FULL)
    .titleBar(this.outerTitleBarOptions())
    // 外层承载渐变模糊：必须把模糊层与滚动容器绑定，模糊才会随滚动触发（官方要求同层绑定）。
    // 之前 bindToScrollable 只挂在内层，导致「有模糊的层无滚动源」，IMMERSIVE/GRADIENT 全档无效。
    // 分页后绑当前分组页的 scroller，标题行模糊才随当前页书卡滚动响应。
    .bindToScrollable([this.scrollerFor(this.selectedGroupIndex)])
    .width('100%')
    .height('100%')
    // 真沉浸式：让本页布局扩到状态栏/手势条之下（API 20+ 通用属性）。
    // 官方《安全区域》文档：系统避让区是"页面容器的固有 safeAreaPadding"，
    // 要由**子组件**用 ignoreLayoutSafeArea 伸进去——加在 Index 的根 Column 上不生效。
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
    .backgroundColor($r('sys.color.background_primary'))
    // 书架各底部面板（上游 AppModalBottomSheet）共用这一条半模态通道。
    // 为什么共用：ArkUI 同一个节点上多个 bindSheet 会打架 —— 实测只有**最后挂的那个**生效，
    // 所以「布局设置」原先单独挂的 bindSheet 永远弹不出来（点菜单项毫无反应）。
    // 现在 config_sheet 也走这一条通道，由 sheetOverlay() 内部分发。
    // 系统半模态自带安全区与手势条避让 —— SheetOptions 里根本没有安全区字段（common.d.ts:11753），
    // 之前自绘遮罩贴底就只能靠手凑 padding，永远差一截。
    .bindSheet($$this.sheetOverlayShow, this.sheetOverlay(), {
      // 高度跟内容走，不让面板撑满半屏留一大片空白（上游各 Sheet 也是 wrapContent）
      height: SheetSize.FIT_CONTENT,
      detents: [SheetSize.FIT_CONTENT, SheetSize.LARGE],
      showClose: false,
      dragBar: false,
      backgroundColor: $r('sys.color.comp_background_primary'),
      onDisappear: () => {
        this.sheetOverlayShow = false;
        this.closeOverlay();
      }
    })
  }

  /**
   * 外层 HdsNavigation 顶栏配置：只有标题行 + 两个玻璃圆按钮（stackBuilder），
   * 下拉时固定在视口顶部不动。玻璃由三块自绘控件各自承担 uiMaterial。
   *
   * 标题固定「书架」，不随分组切换变化——对齐上游 BookshelfViewModel.buildTitle 默认态。
   * 副标题默认不显示，仅编辑态/搜索态显示——对齐上游 subtitle 默认返回 null。
   */
  private outerTitleBarOptions(): HdsNavigationTitleBarOptions {
    // titleBar 不挂整块 systemMaterialEffect：玻璃由三块自绘控件各自承担。
    const transparentBg: HdsNavigationBackgroundStyle = {
      backgroundColor: Color.Transparent,
      maskExtraHeight: 0
    };
    const transparentBar: HdsNavigationTitleBarStyle = {
      backgroundStyle: transparentBg
    };
    // 滚动渐变模糊：IMMERSIVE_GRADIENT_BLUR + blurRadius 数值化控强度（6.1.0(23) 起）。
    // GRADIENT_BLUR 在模拟器与真机上实测全档位均无模糊效果，按用户指令改用 IMMERSIVE 模式再验。
    // blurRadius SDK 范围 [0.0, 128.0]，仅 GRADIENT_BLUR / IMMERSIVE_GRADIENT_BLUR 生效。
    // 外层蒙版只覆盖标题行自身（maskExtraHeight 0），不再往下拖到分组栏。
    // 分组栏与其下方书卡的模糊交给内层 titleBar——分组栏是内层自己的 content，
    // 绘制在蒙版之上所以保持清晰；蒙版从分组栏底继续往下盖住书卡顶部。
    const scrollEffectBg: HdsNavigationBackgroundStyle = {
      backgroundColor: Color.Transparent,
      maskExtraHeight: 0,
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

  /**
   * 内层 HdsNavigation 顶栏配置：只承载渐变模糊蒙版。
   * 分组栏已上移到外层 stackBuilder（与标题行同层），所以这里不再有 bottomBuilder。
   * 内层整层仍在 Refresh 内容流里，蒙版随下拉位移，盖住书卡顶部。
   */
  private innerTitleBarOptions(): HdsNavigationTitleBarOptions {
    const transparentBg: HdsNavigationBackgroundStyle = {
      backgroundColor: Color.Transparent,
      maskExtraHeight: 0
    };
    const transparentBar: HdsNavigationTitleBarStyle = {
      backgroundStyle: transparentBg
    };
    // 内层承载「顶栏下方书卡」的渐变模糊：
    // 蒙版从内层 titleBar 底继续往下延伸 maskExtraHeight，盖住书卡顶部。
    // 内层已有 bindToScrollable([this.scroller])，符合官方「模糊层与滚动源同层」要求。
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
    const bottom: BottomBuilderParams = {
      builder: (): void => {
        this.groupBarBuilder();
      },
      // 容器高度要装得下「让位占位行 + 分组栏本身」：
      // margin.top 归零后这段让位搬进了 groupBarBuilder()，容器若仍按原值只给 56vp，
      // 占位行会把分组栏挤到容器外，分组栏被压成一条弧线（实测只剩 21px）。
      // 编辑态分组栏整条收掉（用户 m18218），容器只留让位行那一截。
      height: this.isEditMode
        ? this.groupBarMarginTop()
        : (this.isSearch ? 104 : 56) + this.groupBarMarginTop()
    };
    const content: TitleBarContentOptions = {
      bottomBuilder: bottom
    };
    const options: HdsNavigationTitleBarOptions = {
      style: style,
      content: content
    };
    return options;
  }

  /** 首行书卡上沿（相对页面顶部，vp）：
   * 恒在「托盘底」下方 GAP_TRAY_TO_BOOK(17.1vp ≈ 60px)。
   * 全链路（标题行 → 分组栏 → 书卡）都从 titleRowOffsetY 推出来，任一处调整都不会互相压住。
   */
  private shelfContentStart(): number {
    const GAP_BTN_TO_TRAY: number = 18.6;
    const TRAY_HEIGHT: number = 48;
    const GAP_TRAY_TO_BOOK: number = 17.1;
    // 编辑态分组栏整条收掉（用户 m18218：官方编辑态隐藏原顶栏与分组栏），
    // 书卡直接跟到标题行下方，不再为托盘留 TRAY_HEIGHT + GAP_TRAY_TO_BOOK 那一段，
    // 否则顶栏下面会空出一大块（书卡停在原来的托盘位置）。
    const GAP_BTN_TO_BOOK: number = 16;
    const base: number = this.isEditMode
      ? this.titleRowOffsetY() + MIN_TOUCH_TARGET + GAP_BTN_TO_BOOK
      : this.titleRowOffsetY() + MIN_TOUCH_TARGET + GAP_BTN_TO_TRAY + TRAY_HEIGHT + GAP_TRAY_TO_BOOK;
    return base + this.topExtraRowHeight();
  }

  /** 顶栏动态多出来的行高（vp）：只有搜索筛选栏。
   *  编辑摘要条已按官方编辑态收掉（用户 m18218），不再为它预留一行。
   */
  private topExtraRowHeight(): number {
    const SEARCH_BAR_ROW: number = 56;
    return this.isSearch ? SEARCH_BAR_ROW : 0;
  }

  /**
   * 切换搜索筛选栏：走 animateTo，让顶栏占位高度与搜索框一起补间，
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

  /** Grid 顶部占位项高度：内容从内层 Navigation 顶算起，还要扣掉 Grid 的 rowsGap，书卡才落到 shelfContentStart。 */
  private shelfGridPlaceholder(): number {
    // 内层 margin.top 归零后（m16922 修沉浸式），Grid 的坐标系整体上移了 groupBarMarginTop 那一段，
    // 占位里原来那笔扣减必须同步去掉，否则书卡整体上移压到分组栏（用户 m17181）。
    return this.shelfContentStart() - ROW_GAP;
  }

  /** List 的内容起始偏移（相对内层 Navigation 顶）：List 没有 rowsGap，直接是书卡上沿减去内层起点。 */
  private shelfListOffset(): number {
    return this.shelfContentStart();
  }

  /** 分组栏所在内层顶栏的 margin.top：
   * 让「标题行按钮底 → 托盘顶」恒为 GAP_BTN_TO_TRAY(18.6vp ≈ 65px)，
   * 再扣掉内层 MINI 标题区(56vp)与「内层 Column 顶 → 托盘顶」的 4vp 间隙。
   * 标题行位置一变（titleRowOffsetY），分组栏自动跟着走，不会再贴上按钮（用户 m09015）。
   */
  private groupBarMarginTop(): number {
    const GAP_BTN_TO_TRAY: number = 18.6;
    const TRAY_PAD_IN_COLUMN: number = 4;
    const INNER_TITLE_BAR: number = 56;
    return this.titleRowOffsetY() + MIN_TOUCH_TARGET + GAP_BTN_TO_TRAY - TRAY_PAD_IN_COLUMN - INNER_TITLE_BAR;
  }

  /** 标题行纵向位置：在「状态栏下沿 → 卡片上沿」这段里垂直居中（用户 m08958/m08991）。
   *  基准取「我的」页同值（topAreaHeight 88 + Spacing.L 16 = 104vp），两页标题行因此绝对等高；
   *  书架页自己的书卡上沿由 shelfContentStart() 从这个位置往下推，不会与这里形成循环依赖。
   */
  private titleRowOffsetY(): number {
    const TITLE_BASE_CARD_TOP: number = 104;
    const avail: number = TITLE_BASE_CARD_TOP - this.safeAreaTop;
    return this.safeAreaTop + (avail - MIN_TOUCH_TARGET) / 2;
  }

  /** 当前分组名（编辑摘要条上的分组胶囊用） */
  private currentGroupName(): string {
    const group: BookGroupView | undefined =
      this.groups.find((g: BookGroupView) => g.groupId === this.selectedGroupId);
    return group !== undefined ? group.groupName : '';
  }

  /** 标题行：标题 + 条件副标题 + 自绘搜索/更多玻璃圆按钮 */
  @Builder
  titleStack() {
    Column() {
      Row() {
        // 编辑态 navigationIcon 变关闭按钮（上游 BookshelfScreen.kt:1347-1355）
        // 与右侧搜索按钮同为带容器的顶栏按钮，共用同一份玻璃配方
        if (this.isEditMode) {
          Row() {
            SymbolGlyph($r('sys.symbol.xmark'))
              .fontSize(20)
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
          .margin({ right: Spacing.S })
          .onClick(() => {
            this.exitEditMode();
          })
          .accessibilityText('取消选择')
        }

        Column() {
          // 标题：默认固定「书架」，不随分组切换变化；加载中显示「加载中…」
          // 编辑态按鸿蒙官方书架的做法整条换掉（用户 m18218 给的官方截图）：
          // 原「书架」标题让位给「已选择 N 项」，字号降到 CAPTION——
          // 编辑态顶栏要塞下关闭按钮 + 6 个动作按钮（共 7×36vp），
          // 365vp 屏宽下只剩约 74vp 给文字，TITLE_L(28fp) 会被压成一个字。
          if (this.isEditMode) {
            // 字号自适应：6 个 36vp 玻璃圆球 + 关闭按钮把顶栏吃到只剩约 50vp，
            // 固定字号必然被 Ellipsis 成「已选择 0...」。用 minFontSize/maxFontSize 让文字
            // 自己缩到放得下（上游 AdaptiveAnimatedText 的自适应思路，BookshelfScreen.kt:1356）。
            Text(`已选择 ${this.selectedVisibleCount()} 项`)
              .maxFontSize(FontSize.TITLE_S)
              .minFontSize(FontSize.CAPTION - 2)
              .heightAdaptivePolicy(TextHeightAdaptivePolicy.MAX_LINES_FIRST)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('sys.color.font_primary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          } else {
            Text(this.isLoading ? '加载中…' : '书架')
              .fontSize(FontSize.TITLE_L)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('sys.color.font_primary'))
              .maxLines(1)
          }

          // 副标题：对齐上游 subtitle 默认 null，仅搜索态显示。
          if (this.isSearch && !this.isEditMode) {
            Text(`共 ${this.visibleBooks().length} 本`)
              .fontSize(FontSize.CAPTION)
              .fontColor($r('sys.color.font_tertiary'))
              .maxLines(1)
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        // 标题与右侧动作按钮之间留一点呼吸（用户 m18349 截图里两者贴在一起）。
        .padding({ right: Spacing.S })

      // 搜索圆按钮：自绘容器 + 独立系统材质
      // 编辑态隐藏（用户 m18218：官方编辑态把原有顶栏按钮全收掉，只留动作按钮）
      if (!this.isEditMode) {
        Row() {
          SymbolGlyph($r('sys.symbol.magnifyingglass'))
            .fontSize(20)
            .fontColor([$r('sys.color.font_primary')])
        }
        .width(TOP_BAR_BUTTON)
        .height(TOP_BAR_BUTTON)
        .justifyContent(FlexAlign.Center)
        .borderRadius(Radius.FULL)
        .systemMaterial(new uiMaterial.ImmersiveMaterial({
          style: uiMaterial.ImmersiveStyle.THIN,
          materialColor: Glass.MATERIAL_TINT,
          // 空间动效：按压形变 + 触点光感，保留 THIN + 0% 白的定稿透度
          interactive: true,
          lightEffect: { color: Glass.LIGHT_COLOR }
        }))
        .margin({ right: Spacing.S })
        // 上游 BookshelfScreen.kt:569-582：配置项 bookshelfSearchActionDirectToSearch 默认 true，
        // 于是短按 = 跳转搜索二级页，长按 = 切换搜索筛选态（两个分支互换）。
        // 这里用互斥手势组实现：长按不会连带触发短按。
        .gesture(
          GestureGroup(GestureMode.Exclusive,
            LongPressGesture({ repeat: false })
              .onAction(() => {
                this.toggleSearch();
              }),
            TapGesture()
              .onAction(() => {
                this.openRoute('Search');
              })
          )
        )
        .accessibilityText('搜索（长按切换筛选）')
      }

      // 编辑态动作按钮（上游 BookshelfScreen.kt:609-681 全部在 topBar 的 actions 里）
      // 顺序与可见性逐条对齐：全选 / 反选 / 缓存 / 分组 / 私密（仅 hasPassword）/ 删除
      if (this.isEditMode) {
        this.topActionButton('checkmark_square', '全选', () => {
          this.selectedIds = new Set(this.visibleBooks().map((b: BookView) => b.id));
        })
        this.topActionButton('square_dashed', '反选', () => {
          const newIds = new Set<string>();
          for (const book of this.visibleBooks()) {
            if (!this.selectedIds.has(book.id)) {
              newIds.add(book.id);
            }
          }
          this.selectedIds = newIds;
        })
        this.topActionButton('arrow_down_to_line', '缓存', () => {
          if (this.hasVisibleSelection()) {
            this.activeOverlay = 'batch_download';
          }
        })
        this.topActionButton('folder', '分组', () => {
          if (this.hasVisibleSelection()) {
            this.openGroupSelect();
          }
        })
        // 上游 :646 —— 私密按钮只在已有应用密码时出现
        if (this.hasAppPassword) {
          this.topActionButton('lock', '私密', () => {
            if (this.hasVisibleSelection()) {
              this.activeOverlay = 'private_password';
            }
          })
        }
        this.topActionButton('trash', '删除', () => {
          if (this.hasVisibleSelection()) {
            this.activeOverlay = 'delete_confirm';
          }
        })
      }

      // 更多圆按钮：编辑态不显示（上游 :683 `if (!isEditMode)`）
      if (!this.isEditMode) {
        Row() {
          SymbolGlyph($r('sys.symbol.ellipsis_circle'))
            .fontSize(20)
            .fontColor([$r('sys.color.font_primary')])
        }
        .width(TOP_BAR_BUTTON)
        .height(TOP_BAR_BUTTON)
        .justifyContent(FlexAlign.Center)
        .borderRadius(Radius.FULL)
        .systemMaterial(new uiMaterial.ImmersiveMaterial({
          style: uiMaterial.ImmersiveStyle.THIN,
          materialColor: Glass.MATERIAL_TINT,
          // 空间动效：按压形变 + 触点光感，保留 THIN + 0% 白的定稿透度
          interactive: true,
          lightEffect: { color: Glass.LIGHT_COLOR }
        }))
        .margin({ right: Spacing.PAGE })
        // bindMenu 首参不支持 $$ 双向绑定（运行期报 "$$this is not defined"），用普通布尔 + onDisappear 复位
        .bindMenu(this.overflowMenuShow, this.overflowMenu(), {
          onDisappear: () => {
            this.overflowMenuShow = false;
          }
        })
        .onClick(() => {
          this.overflowMenuShow = true;
        })
        .accessibilityText('更多')
      }
    }
    .alignItems(VerticalAlign.Center)
    .width('100%')
    .height(MIN_TOUCH_TARGET)
    // 真沉浸式（FULL 模式）：titleBar 的内容区从屏幕最顶（y=0）开始排，
    // 所以标题行自己要往下让开状态栏那一条，否则标题会被系统时间/电量压住。
    // 编辑态最右是动作按钮（自己不带 margin），右边距要由容器补；
    // 默认态的更多按钮自带 Spacing.PAGE，这里不能再加一遍。
    .padding({ left: Spacing.PAGE, right: this.isEditMode ? Spacing.PAGE : 0 })
    // 用位移而不是 padding 让开状态栏：padding 会挤压容器内空间，
    // 圆按钮（40vp）在剩下的 60px 里居中会上下各溢出 40px、顶到状态栏图标；
    // offset 只整体平移，容器内的布局关系不变。
    // 位置口径与「我的」页对齐：在「状态栏下沿 → 首行书卡上沿」这段里垂直居中（用户 m08991）。
    .offset({ y: this.titleRowOffsetY() })
    }
    .width('100%')
    // 高度与 HDS 给 stackBuilder 的容器（MINI 56vp = 196px）保持一致，不做「撑高」：
    // 撑高会让它在 196px 的容器里垂直居中、上溢 68px，标题反而压到状态栏。
    // 标题行自己的顶部让位靠下面的 padding 实现，超出部分允许溢出容器（父不裁剪）。
    .height(56)
  }

  /** 分组栏（在 bottomBuilder 里）：搜索栏 + 分组托盘，整块挂 uiMaterial 玻璃 */
  @Builder
  groupBarBuilder() {
    Column() {
      // 顶栏让位：这段原本是内层 Navigation 的 margin.top，为了让书卡能滚到状态栏后面，
      // margin 归零（否则整个滚动视口被推下去，书卡最高只能到内层顶 —— 用户 m16922），
      // 让位改在这里做，分组栏位置保持不变。
      Row()
        .width('100%')
        .height(this.groupBarMarginTop())
      // 编辑态整条分组栏收掉（用户 m18218：官方编辑态隐藏原顶栏与分组栏）。
      // 只留上面的让位行，书卡起点不动，避免进出编辑态时书卡整体跳一段。
      if (!this.isEditMode) {
        if (this.isSearch) {
          // 整块包一层 Column 才能挂 transition（@Builder 返回 void，不能链式挂属性）。
          // 出现时淡入 + 从上方 8vp 落下：位移只取 8vp，整块下滑会和顶栏占位高度的
          // 补间撞在一起，看起来像被拽下来。
          Column() {
            this.searchBar()
          }
          .width('100%')
          .transition(TransitionEffect.OPACITY
            .combine(TransitionEffect.translate({ y: -8 }))
            .animation({ duration: Motion.SHORT, curve: Curve.FastOutSlowIn }))
        }
        GroupTabs({
          groups: this.groups,
          selectedGroupId: this.selectedGroupId,
          onSelect: (groupId: number) => {
            // 点分组条 → 带动画跳到对应 Swiper 页（对齐上游 pagerState.scrollToPage）。
            // onChange 会再把 index 同步回 selectedGroupId，值相同不会循环。
            const idx: number = this.groups.findIndex((g: BookGroupView) => g.groupId === groupId);
            this.selectedGroupId = groupId;
            if (idx >= 0) {
              this.selectedGroupIndex = idx;
              this.swiperController.changeIndex(idx, true);
            }
          },
          onExpand: () => {
            // 上游 GroupManageSheet 是底部面板，不是二级页，只开浮层
            this.activeOverlay = 'group_manage_sheet';
          }
        })
      }
    }
    .width('100%')
  }

  /** 搜索栏 */
  @Builder
  searchBar() {
    Row({ space: Spacing.S }) {
      TextInput({ placeholder: '搜索书名或作者', text: this.searchKey })
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_primary'))
        .placeholderColor($r('sys.color.font_tertiary'))
        .layoutWeight(1)
        .borderRadius(Radius.FULL)
        .backgroundColor($r('sys.color.background_secondary'))
        .onChange((value: string) => {
          this.searchKey = value;
        })

      Row() {
        SymbolGlyph($r('sys.symbol.xmark'))
          .fontSize(18)
          .fontColor([$r('sys.color.font_secondary')])
      }
      .width(MIN_TOUCH_TARGET)
      .height(MIN_TOUCH_TARGET)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.isSearch = false;
        this.searchKey = '';
      })
      .accessibilityText('关闭搜索')
    }
    .width('100%')
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.S, bottom: Spacing.S })
  }

  /** 空状态 */
  @Builder
  emptyState() {
    Column() {
      EmptyState({
        title: '书架还没有书',
        description: '去发现里找一本，或者从本地导入',
        actionLabel: '去发现',
        onAction: () => {
          if (this.openExit !== undefined) {
            this.openExit('Discover');
          }
        }
      })
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  /** 搜索无结果 */
  @Builder
  searchNoResult() {
    Column() {
      EmptyState({
        title: '没有找到匹配的书',
        description: `没有书名或作者包含「${this.searchKey}」`,
        actionLabel: '全局搜索',
        onAction: () => {
          if (this.openExit !== undefined) {
            this.openExit('Search');
          }
        }
      })
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  /** 加载阻塞态（上游 :1575-1602） */
  @Builder
  loadingBlock() {
    Column() {
      Column({ space: Spacing.M }) {
        Text(this.loadingText.length > 0 ? this.loadingText : '正在加载…')
          .fontSize(FontSize.BODY)
          .fontColor($r('sys.color.font_primary'))

        LoadingProgress()
          .width(32)
          .height(32)
          .color($r('sys.color.brand'))
      }
      .padding(Spacing.XL)
      .backgroundColor($r('sys.color.background_secondary'))
      .borderRadius(Radius.L)
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  /** 网格内容（分页：groupId 决定本页数据，scroller 是本页独立的滚动控制器） */
  @Builder
  gridContent(groupId: number, scroller: Scroller) {
    Grid(scroller) {
      // 首项占位：把内容起点推到顶栏下方，滚动时又能滚到顶栏后面透出来。
      // 用 padding 达不到这个效果（padding 区会被裁掉），所以用一格跨列的空白项。
      GridItem() {
      }
      .height(this.shelfGridPlaceholder())
      .columnStart(0)
      .columnEnd(2)

      ForEach(this.visibleBooks(groupId), (book: BookView, index: number) => {
        GridItem() {
          BookCard({
            book: book,
            cardWidth: this.cardWidth(this.contentWidth),
            gridStyle: this.gridStyle,
            isSelected: this.isEditMode && this.selectedIds.has(book.id),
            isEditMode: this.isEditMode,
          })
        }
        // M7：拖起的原卡片画虚线边框（不伪装半透明）
        .border(this.draggingIndex === index
          ? { width: 1, style: BorderStyle.Dashed, color: $r('sys.color.brand') }
          : { width: 0, style: BorderStyle.Solid, color: Color.Transparent })
        .onClick(() => {
          if (this.canReorder()) {
            return; // 排序模式不进详情，避免拖完松手误触
          }
          if (this.isEditMode) {
            this.toggleSelection(book.id);
          } else {
            this.openBookDetail(book.id);
          }
        })
      }, (book: BookView) => book.id)
    }
    .columnsTemplate(this.columnsTemplate())
    .columnsGap(Spacing.M)
    .rowsGap(ROW_GAP)
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, bottom: Spacing.XXL })
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    // 边缘回弹：Grid 的 edgeEffect 默认是 EdgeEffect.None（Grid.md:472），滚到顶/底是硬停。
    // 官方书架是弹簧回弹，故设 Spring；alwaysEnabled 让不满一屏时也能回弹（Refresh.md:674 官方示例写法）。
    .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
    // 用 onWillScroll 而非 onDidScroll：只有它带 scrollSource，能把
    // EdgeEffect.Spring 的回弹（EDGE_EFFECT）挡掉，否则回弹会把页签栏又唤回来。
    // Grid/List 的 onWillScroll 回调是 3 参形式（common.d.ts:25652 OnWillScrollCallback）。
    .onWillScroll((scrollOffset: number, scrollState: ScrollState, scrollSource: ScrollSource) => {
      if (scrollSource === ScrollSource.EDGE_EFFECT) {
        return;
      }
      if (this.onScrollDelta !== undefined) {
        this.onScrollDelta(scrollOffset);
      }
    })
    // M7：仅手动排序模式允许拖拽，拖起的预览 + 落点真移动
    .editMode(this.canReorder())
    .onItemDragStart((event: ItemDragInfo, itemIndex: number) => {
      // 第 0 项是顶部占位，真实书序号要减 1
      const realIndex: number = itemIndex - 1;
      this.draggingIndex = realIndex;
      const book: BookView | undefined = this.books[realIndex];
      return this.dragBuilder(book !== undefined ? book : this.books[0]);
    })
    .onItemDrop((event: ItemDragInfo, itemIndex: number, insertIndex: number, isSuccess: boolean) => {
      this.draggingIndex = -1;
      if (!isSuccess || itemIndex === insertIndex) {
        return;
      }
      // 第 0 项是顶部占位，落点序号同样要减 1
      const from: number = itemIndex - 1;
      const to: number = insertIndex - 1;
      const next: BookView[] = this.books.slice();
      if (from < 0 || from >= next.length || to < 0 || to > next.length) {
        return;
      }
      const moved: BookView = next.splice(from, 1)[0];
      next.splice(to, 0, moved);
      this.books = next;
    })
  }

  /** 列表内容（分页：groupId 决定本页数据，scroller 是本页独立的滚动控制器） */
  @Builder
  listContent(groupId: number, scroller: Scroller) {
    List({ scroller: scroller }) {
      ForEach(this.visibleBooks(groupId), (book: BookView, index: number) => {
        ListItem() {
          BookRow({
            book: book,
            density: this.cardDensity,
            isSelected: this.isEditMode && this.selectedIds.has(book.id),
            isEditMode: this.isEditMode,
            showDivider: index < this.visibleBooks(groupId).length - 1,
          })
        }
        .border(this.draggingIndex === index
          ? { width: 1, style: BorderStyle.Dashed, color: $r('sys.color.brand') }
          : { width: 0, style: BorderStyle.Solid, color: Color.Transparent })
        .onClick(() => {
          if (this.canReorder()) {
            return;
          }
          if (this.isEditMode) {
            this.toggleSelection(book.id);
          } else {
            this.openBookDetail(book.id);
          }
        })
      }, (book: BookView) => book.id)
    }
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, bottom: Spacing.XXL })
    // 列表用系统的内容起始偏移：滚动时书行能从顶栏后面穿过去，而不是被裁在顶栏下方
    .contentStartOffset(this.shelfListOffset())
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    // 同网格：列表滚到顶/底要有弹簧回弹，默认 EdgeEffect.None 是硬停
    .edgeEffect(EdgeEffect.Spring, { alwaysEnabled: true })
    // 用 onWillScroll 而非 onDidScroll：只有它带 scrollSource，能把
    // EdgeEffect.Spring 的回弹（EDGE_EFFECT）挡掉，否则回弹会把页签栏又唤回来。
    .onWillScroll((scrollOffset: number, scrollState: ScrollState, scrollSource: ScrollSource) => {
      if (scrollSource === ScrollSource.EDGE_EFFECT) {
        return;
      }
      if (this.onScrollDelta !== undefined) {
        this.onScrollDelta(scrollOffset);
      }
    })
    .editMode(this.canReorder())
    .onItemDragStart((event: ItemDragInfo, itemIndex: number) => {
      this.draggingIndex = itemIndex;
      const book: BookView | undefined = this.books[itemIndex];
      return this.dragBuilder(book !== undefined ? book : this.books[0]);
    })
    .onItemDrop((event: ItemDragInfo, itemIndex: number, insertIndex: number, isSuccess: boolean) => {
      this.draggingIndex = -1;
      if (!isSuccess || itemIndex === insertIndex) {
        return;
      }
      const next: BookView[] = this.books.slice();
      if (itemIndex < 0 || itemIndex >= next.length || insertIndex < 0 || insertIndex > next.length) {
        return;
      }
      const moved: BookView = next.splice(itemIndex, 1)[0];
      next.splice(insertIndex, 0, moved);
      this.books = next;
    })
  }

  /** M7 拖拽判定：上游 canReorderBooks = isEditMode && !isSearch && 排序===3 && 选中分组 */
  private canReorder(): boolean {
    return this.isEditMode && !this.isSearch && this.sortValue === 3;
  }

  /** M7 拖拽预览：一个带书名的窄卡 */
  @Builder
  dragBuilder(book: BookView) {
    Column() {
      Text(book.title)
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width(160)
    .padding(Spacing.M)
    .backgroundColor($r('sys.color.background_secondary'))
    .borderRadius(Radius.S)
    .shadow({ radius: 8, color: ShadowColor.LIGHT, offsetX: 0, offsetY: 4 })
  }

  /** 打开分组选择：掩码从选中书籍的现有分组算起（上游 selectedGroupId 初值） */
  private openGroupSelect(): void {
    let mask: number = 0;
    for (const book of this.books) {
      if (this.selectedIds.has(book.id)) {
        for (const groupId of book.groupIds) {
          mask = mask | groupId;
        }
      }
    }
    this.groupSelectMask = mask;
    this.activeOverlay = 'group_select_sheet';
  }

  /** 顶栏动作按钮（上游 TopBarActionButton，TopBarButton.kt:333）
   *  尺寸对齐上游 SeriesIconButton.kt:54-55：带容器样式下 36dp 按钮 / 20dp 图标。
   *  玻璃配方与搜索/更多/关闭按钮完全一致（THIN + MATERIAL_TINT 0% 白 + interactive + lightEffect），
   *  用户 m18325 要求这 5 个动作按钮也要玻璃与空间动效。
   *  间距用 Spacing.XS(4) 而非 Spacing.S(8)：6 个 36vp 圆球 + 5×4vp 间隙 = 236vp，
   *  加左侧「× + 已选择 N 项」后正好塞进 365vp 屏宽，8vp 间隙会溢出。
   */
  @Builder
  topActionButton(symbol: string, label: string, action: () => void) {
    Row() {
      SymbolGlyph($r(`sys.symbol.${symbol}`))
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
    .margin({ left: ACTION_BUTTON_GAP })
    .onClick(action)
    .accessibilityText(label)
  }

  /** 布局面板（配置面板）——唯一功能完整的浮层 */
  @Builder
  configSheet() {
    Column() {
      // 标题
      Row() {
        Text('书架设置')
          .fontSize(FontSize.TITLE_S)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
        Blank()
        Row() {
          SymbolGlyph($r('sys.symbol.xmark'))
            .fontSize(20)
            .fontColor([$r('sys.color.font_primary')])
        }
        .width(MIN_TOUCH_TARGET)
        .height(MIN_TOUCH_TARGET)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.activeOverlay = 'none';
        })
      }
      .width('100%')
      .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.L, bottom: Spacing.S })

      Scroll() {
        Column({ space: Spacing.M }) {
          // 分组样式
          this.configSectionHeader('分组')
          this.configDropdown('分组样式', ['标签', '隐藏标签', '文件夹'], this.groupStyle, (index: number) => {
            this.groupStyle = index as GroupStyle;
          })

          // 排序
          this.configSectionHeader('排序')
          this.configDropdown('排序方式', SORT_OPTIONS.map((o: SortOption) => o.label), this.sortValue + 1, (index: number) => {
            const picked = SORT_OPTIONS[index];
            if (picked !== undefined) {
              this.sortValue = picked.value;
            }
          })

          // 布局
          this.configSectionHeader('布局')
          this.configDropdown('布局模式', ['网格', '列表'], this.layout === 'grid' ? 0 : 1, (index: number) => {
            this.layout = index === 0 ? 'grid' : 'list';
          })
          this.configDropdown('网格样式', ['标准', '紧凑'], this.gridStyle, (index: number) => {
            this.gridStyle = index as GridStyle;
          })
        }
        .padding({ left: Spacing.L, right: Spacing.L, bottom: Spacing.XL })
      }
      // FIT_CONTENT 下不能用 layoutWeight(1)：会撑满整屏，内容被顶到中间、上方留一大片空白
      // （项目既有教训，见 FRONTEND-SPEC 浮层一节）。改成限高。
      .constraintSize({ maxHeight: 560 })
    }
    .width('100%')
  }

  /** 配置面板分组标题 */
  @Builder
  configSectionHeader(title: string) {
    Text(title)
      .fontSize(FontSize.CAPTION)
      .fontColor($r('sys.color.font_tertiary'))
      .width('100%')
      .margin({ top: Spacing.S })
  }

  /** 配置面板下拉项 */
  @Builder
  configDropdown(label: string, options: string[], selectedIndex: number, onChange: (index: number) => void) {
    Row() {
      Text(label)
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_primary'))
        .layoutWeight(1)
      Select(options.map((option: string) => {
        const item: SelectOption = { value: option };
        return item;
      }))
        .selected(selectedIndex < 0 ? 0 : selectedIndex)
        .value(selectedIndex >= 0 && selectedIndex < options.length ? options[selectedIndex] : options[0])
        .font({ size: FontSize.BODY_S })
        .fontColor($r('sys.color.font_secondary'))
        .onSelect((index: number) => {
          onChange(index);
        })
    }
    .width('100%')
    .height(MIN_TOUCH_TARGET)
    .padding({ left: Spacing.M, right: Spacing.M })
  }

  /**
   * 该浮层是否为「居中对话框」形态（上游 AppAlertDialog）。
   * 其余非 loading 的都是底部面板（上游 AppModalBottomSheet）。
   */
  private isDialogOverlay(): boolean {
    return this.activeOverlay === 'private_password'
      || this.activeOverlay === 'source_input_dialog'
      || this.activeOverlay === 'batch_download'
      || this.activeOverlay === 'delete_confirm';
  }

  /**
   * 该浮层是否为「底部面板」形态（上游 AppModalBottomSheet），走 bindSheet 半模态通道。
   */
  private isBottomSheetOverlay(): boolean {
    return this.activeOverlay !== 'none'
      && this.activeOverlay !== 'loading_block'
      && !this.isDialogOverlay();
  }

  /**
   * 浮层显隐同步：
   * 1. 底部面板由系统半模态承载，这里同步 bindSheet 的开关（不写这一句面板不会弹）；
   * 2. 半模态会盖住主壳的悬浮页签栏，但仍要把页签栏收起来——
   *    否则面板退出动效期间页签栏会浮在面板之上（上游 ModalBottomSheet 也是盖住底部导航）。
   */
  private onActiveOverlayChange(): void {
    const isBottomSheet: boolean = this.isBottomSheetOverlay();
    if (this.sheetOverlayShow !== isBottomSheet) {
      this.sheetOverlayShow = isBottomSheet;
    }
    if (this.onOverlayChange === undefined) {
      return;
    }
    this.onOverlayChange(isBottomSheet);
  }

  /** 关闭浮层并复位它自己的临时状态（上游每次打开都从初始值起步） */
  private closeOverlay(): void {
    if (this.activeOverlay === 'private_password') {
      this.passwordInput = '';
    } else if (this.activeOverlay === 'source_input_dialog') {
      this.sourceUrlInput = '';
    } else if (this.activeOverlay === 'delete_confirm') {
      this.deleteOriginal = false;
    } else if (this.activeOverlay === 'group_edit_sheet') {
      this.editingGroupId = 0;
    }
    this.activeOverlay = 'none';
  }

  /** 对话框形态的浮层内容（上游 AppAlertDialog） */
  @Builder
  dialogOverlay() {
    Column() {
      if (this.activeOverlay === 'private_password') {
        this.privatePasswordDialog()
      } else if (this.activeOverlay === 'source_input_dialog') {
        this.sourceInputDialog()
      } else if (this.activeOverlay === 'batch_download') {
        this.batchDownloadDialog()
      } else if (this.activeOverlay === 'delete_confirm') {
        this.deleteConfirmDialog()
      }
    }
    .width('calc(100% - 64vp)')
    .constraintSize({ maxWidth: 400 })
    .backgroundColor($r('sys.color.comp_background_primary'))
    .borderRadius(Radius.XL)
    .padding(Spacing.XL)
  }

  /**
   * 底部面板形态的浮层内容（上游 AppModalBottomSheet）。
   *
   * 外壳（背景色、顶部圆角、拖拽关闭、手势条避让）全部由 bindSheet 的系统半模态提供，
   * 这里只放内容本身——自绘外壳会与系统容器叠成两层，且拿不到安全区。
   */
  @Builder
  sheetOverlay() {
    Column() {
      if (this.activeOverlay === 'config_sheet') {
        this.configSheet()
      } else if (this.activeOverlay === 'group_manage_sheet') {
        this.groupManageSheet()
      } else if (this.activeOverlay === 'group_edit_sheet') {
        this.groupEditSheet()
      } else if (this.activeOverlay === 'group_select_sheet') {
        this.groupSelectSheet()
      } else if (this.activeOverlay === 'import_sheet') {
        this.importSheet()
      } else if (this.activeOverlay === 'export_sheet') {
        this.exportSheet()
      } else if (this.activeOverlay === 'app_log_sheet') {
        this.appLogSheet()
      }
    }
    .width('100%')
  }

  /** 面板通用头部：标题 + 可选左右动作 + 关闭（上游 AppModalBottomSheet 的 title/startAction/endAction） */
  @Builder
  sheetHeader(title: string) {
    Row() {
      Text(title)
        .fontSize(FontSize.TITLE_S)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
        .layoutWeight(1)
      Row() {
        SymbolGlyph($r('sys.symbol.xmark'))
          .fontSize(20)
          .fontColor([$r('sys.color.font_primary')])
      }
      .width(MIN_TOUCH_TARGET)
      .height(MIN_TOUCH_TARGET)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.closeOverlay();
      })
      .accessibilityText('关闭')
    }
    .width('100%')
    .height(56)
    .padding({ left: Spacing.L, right: Spacing.S })
  }

  /** 对话框通用按钮行：取消 + 确定（确定可用 enabled 关掉） */
  @Builder
  dialogActions(confirmLabel: string, confirmEnabled: boolean, onConfirm: () => void) {
    Row({ space: Spacing.S }) {
      Blank()
      Button('取消')
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_primary'))
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.closeOverlay();
        })
      Button(confirmLabel)
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_on_primary'))
        .backgroundColor($r('sys.color.brand'))
        .enabled(confirmEnabled)
        .opacity(confirmEnabled ? 1 : 0.4)
        .onClick(onConfirm)
    }
    .width('100%')
    .margin({ top: Spacing.L })
  }

  /** 私密密码（上游 BookshelfScreen.kt:1435-1458 PrivatePassword） */
  @Builder
  privatePasswordDialog() {
    Column({ space: Spacing.M }) {
      Text('输入私密密码')
        .fontSize(FontSize.TITLE_S)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
        .width('100%')
      TextInput({ placeholder: '密码', text: this.passwordInput })
        .type(InputType.Password)
        .fontSize(FontSize.BODY_S)
        .onChange((value: string) => {
          this.passwordInput = value;
        })
        .width('100%')
      this.dialogActions('确定', this.passwordInput.length > 0, () => {
        // 演示数据没有真实密码校验，只走解锁流程
        this.passwordInput = '';
        this.closeOverlay();
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 添加书籍网址（上游 BookshelfScreen.kt:1483-1491 SourceInputDialog，maxLines=5） */
  @Builder
  sourceInputDialog() {
    Column({ space: Spacing.M }) {
      Text('添加书籍网址')
        .fontSize(FontSize.TITLE_S)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
        .width('100%')
      TextArea({ placeholder: '输入书籍详情页网址，每行一个', text: this.sourceUrlInput })
        .fontSize(FontSize.BODY_S)
        .height(120)
        .onChange((value: string) => {
          this.sourceUrlInput = value;
        })
        .width('100%')
      this.dialogActions('确定', this.sourceUrlInput.trim().length > 0, () => {
        // 上游 onConfirm 里 `if (text.isNotBlank())` 才继续；这里没有后端，只关掉
        this.sourceUrlInput = '';
        this.closeOverlay();
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 批量缓存确认（上游 BookshelfScreen.kt:1526-1538，标题「缓存」正文「是否确认开始缓存？」） */
  @Builder
  batchDownloadDialog() {
    Column({ space: Spacing.M }) {
      Text('缓存')
        .fontSize(FontSize.TITLE_S)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
        .width('100%')
      Text('是否确认开始缓存？')
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_secondary'))
        .width('100%')
      this.dialogActions('确定', this.hasVisibleSelection(), () => {
        this.closeOverlay();
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 删除确认（上游 BookshelfScreen.kt:1540-1573，仅含本地书时显示「删除源文件」） */
  @Builder
  deleteConfirmDialog() {
    Column({ space: Spacing.M }) {
      Text('删除选中书籍')
        .fontSize(FontSize.TITLE_S)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
        .width('100%')
      Text(`已选 ${this.selectedVisibleCount()} 本，删除后不可恢复。`)
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_secondary'))
        .width('100%')
      // hasLocalBook：上游只有选中项里含本地书时才给这个复选框
      if (this.hasSelectedLocalBook()) {
        Row({ space: Spacing.S }) {
          Checkbox({ name: 'deleteOriginal' })
            .select(this.deleteOriginal)
            .onChange((value: boolean) => {
              this.deleteOriginal = value;
            })
          Text('删除源文件')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_primary'))
        }
        .width('100%')
      }
      this.dialogActions('删除', this.hasVisibleSelection(), () => {
        const ids: Set<string> = this.selectedIds;
        this.books = this.books.filter((book: BookView) => !ids.has(book.id));
        this.selectedIds = new Set<string>();
        this.isEditMode = false;
        this.deleteOriginal = false;
        this.closeOverlay();
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 选中项里是否含本地书（上游 hasLocalBook） */
  private hasSelectedLocalBook(): boolean {
    return this.books.some((book: BookView) => book.isLocal && this.selectedIds.has(book.id));
  }

  /** 分组管理（上游 GroupManageSheet.kt:86：非编辑态网格 + 加号菜单，编辑态显示分组编辑） */
  @Builder
  groupManageSheet() {
    Column() {
      this.sheetHeader('分组管理')
      Scroll() {
        Column({ space: Spacing.S }) {
          ForEach(this.groups, (group: BookGroupView) => {
            Row({ space: Spacing.M }) {
              Text(group.groupName)
                .fontSize(FontSize.BODY_S)
                .fontColor($r('sys.color.font_primary'))
                .layoutWeight(1)
              Text(`${group.bookCount}`)
                .fontSize(FontSize.CAPTION)
                .fontColor($r('sys.color.font_tertiary'))
              // 内置分组不可编辑（上游 GroupManageGridItem 只有 groupId > 0 才能进编辑）
              if (group.isUserGroup) {
                Row() {
                  SymbolGlyph($r('sys.symbol.slider_horizontal_2'))
                    .fontSize(18)
                    .fontColor([$r('sys.color.font_secondary')])
                }
                .width(MIN_TOUCH_TARGET)
                .height(MIN_TOUCH_TARGET)
                .justifyContent(FlexAlign.Center)
                .onClick(() => {
                  this.openGroupEdit(group.groupId);
                })
                .accessibilityText('编辑分组')
              }
            }
            .width('100%')
            .height(56)
            .padding({ left: Spacing.L, right: Spacing.S })
            .backgroundColor($r('sys.color.comp_background_list_card'))
            .borderRadius(Radius.M)
          }, (group: BookGroupView) => `${group.groupId}`)

          // 新建分组（上游非编辑态 endAction 的加号）
          Row({ space: Spacing.S }) {
            SymbolGlyph($r('sys.symbol.plus'))
              .fontSize(18)
              .fontColor([$r('sys.color.brand')])
            Text('新建分组')
              .fontSize(FontSize.BODY_S)
              .fontColor($r('sys.color.brand'))
          }
          .width('100%')
          .height(56)
          .justifyContent(FlexAlign.Center)
          .borderRadius(Radius.M)
          .onClick(() => {
            this.openGroupEdit(NEW_GROUP_ID);
          })
        }
        .padding({ left: Spacing.L, right: Spacing.L, bottom: Spacing.XL })
      }
      // 半模态是 FIT_CONTENT 档位，Scroll 不能给 layoutWeight(1)——那会把面板撑满整屏、内容下方留一片空白。
      // 改用内容上限，对齐上游 GroupManageSheet 的可滚区域（BookInfoSheets.kt:109 heightIn(max = 560.dp)）。
      .constraintSize({ maxHeight: 560 })
    }
    .width('100%')
  }

  /** 打开分组编辑：groupId = -1 表示新建 */
  private openGroupEdit(groupId: number): void {
    this.editingGroupId = groupId;
    const group: BookGroupView | undefined = this.groups.find((g: BookGroupView) => g.groupId === groupId);
    this.editingGroupName = group !== undefined ? group.groupName : '';
    this.editingGroupPrivate = group !== undefined ? group.isPrivate : false;
    this.editingGroupRefresh = true;
    this.activeOverlay = 'group_edit_sheet';
  }

  /** 分组编辑（上游 GroupEditSheet.kt:97 GroupEditContent） */
  @Builder
  groupEditSheet() {
    Column() {
      this.sheetHeader(this.editingGroupId === NEW_GROUP_ID ? '新建分组' : '分组编辑')
      // 表单内容固定四行，不用 Scroll：Scroll 加 layoutWeight(1) 会把面板撑到 80% 上限，
      // 中间留一大片空白。这里让面板高度跟着内容走，自然贴底。
      Column({ space: Spacing.M }) {
        // 分组名
        Row({ space: Spacing.M }) {
          Text('分组名')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_primary'))
            .width(80)
          // 用 $$ 双向绑定：TextInput 的 text 只在创建时生效，普通传参时切换分组会残留上一次的值
          TextInput({ text: $$this.editingGroupName, placeholder: '请输入分组名' })
            .fontSize(FontSize.BODY_S)
            .layoutWeight(1)
        }
        .width('100%')
        .height(MIN_TOUCH_TARGET)

        // 自动刷新
        Row() {
          Text('自动刷新')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_primary'))
            .layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.editingGroupRefresh })
            .onChange((value: boolean) => {
              this.editingGroupRefresh = value;
            })
        }
        .width('100%')
        .height(MIN_TOUCH_TARGET)

        // 私密分组：上游 canSetPrivate = group == null || group.groupId > 0
        if (this.editingGroupId === NEW_GROUP_ID || this.editingGroupId > 0) {
          Row() {
            Text('私密分组')
              .fontSize(FontSize.BODY_S)
              .fontColor($r('sys.color.font_primary'))
              .layoutWeight(1)
            Toggle({ type: ToggleType.Switch, isOn: this.editingGroupPrivate })
              .onChange((value: boolean) => {
                this.editingGroupPrivate = value;
              })
          }
          .width('100%')
          .height(MIN_TOUCH_TARGET)
        }

        // 保存
        Button(this.editingGroupId === NEW_GROUP_ID ? '创建' : '保存')
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_on_primary'))
          .backgroundColor($r('sys.color.brand'))
          .enabled(this.editingGroupName.trim().length > 0)
          .opacity(this.editingGroupName.trim().length > 0 ? 1 : 0.4)
          .width('100%')
          .margin({ top: Spacing.M })
          .onClick(() => {
            this.saveGroupEdit();
          })
      }
      .padding({ left: Spacing.L, right: Spacing.L, bottom: Spacing.XL })
    }
    .width('100%')
  }

  /** 保存分组编辑：新建就 push 一条，编辑就就地替换 */
  private saveGroupEdit(): void {
    const name: string = this.editingGroupName.trim();
    if (name.length === 0) {
      return;
    }
    if (this.editingGroupId === NEW_GROUP_ID) {
      let maxId: number = 0;
      for (const group of this.groups) {
        if (group.groupId > maxId) {
          maxId = group.groupId;
        }
      }
      const created: BookGroupView = {
        groupId: maxId + 1,
        groupName: name,
        bookCount: 0,
        unreadCount: 0,
        isUserGroup: true,
        isPrivate: this.editingGroupPrivate
      };
      this.groups = this.groups.concat([created]);
    } else {
      this.groups = this.groups.map((group: BookGroupView) => {
        if (group.groupId !== this.editingGroupId) {
          return group;
        }
        return {
          groupId: group.groupId,
          groupName: name,
          bookCount: group.bookCount,
          unreadCount: group.unreadCount,
          isUserGroup: group.isUserGroup,
          isPrivate: this.editingGroupPrivate
        };
      });
    }
    this.editingGroupId = 0;
    this.activeOverlay = 'group_manage_sheet';
  }

  /**
   * 分组选择（上游 BookshelfScreen.kt:1471-1481 + BookInfoSheets.kt:109）。
   * 只列 groupId > 0 的用户分组；selectedGroupId 是位掩码，点一下取反。
   */
  @Builder
  groupSelectSheet() {
    Column() {
      this.sheetHeader('选择分组')
      Scroll() {
        Column({ space: Spacing.S }) {
          ForEach(this.userGroups(), (group: BookGroupView) => {
            Row({ space: Spacing.S }) {
              Checkbox({ name: `g${group.groupId}` })
                .select((this.groupSelectMask & group.groupId) !== 0)
                .onChange(() => {
                  this.toggleGroupMask(group.groupId);
                })
              Text(group.groupName)
                .fontSize(FontSize.BODY_S)
                .fontColor($r('sys.color.font_primary'))
                .layoutWeight(1)
              Text(`${group.bookCount}`)
                .fontSize(FontSize.CAPTION)
                .fontColor($r('sys.color.font_tertiary'))
            }
            .width('100%')
            .height(56)
            .padding({ left: Spacing.L, right: Spacing.L })
            .backgroundColor($r('sys.color.comp_background_list_card'))
            .borderRadius(Radius.M)
            .onClick(() => {
              this.toggleGroupMask(group.groupId);
            })
          }, (group: BookGroupView) => `${group.groupId}`)

          if (this.userGroups().length === 0) {
            Text('还没有自建分组')
              .fontSize(FontSize.BODY_S)
              .fontColor($r('sys.color.font_tertiary'))
              .margin({ top: Spacing.XL })
          }
        }
        .padding({ left: Spacing.L, right: Spacing.L, bottom: Spacing.XL })
      }
      // 同上：FIT_CONTENT 档位下不能给 layoutWeight，只用内容上限
      .constraintSize({ maxHeight: 560 })

      // 确认（上游 endAction 的对勾）
      Button('确定')
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_on_primary'))
        .backgroundColor($r('sys.color.brand'))
        .width('100%')
        .margin({ left: Spacing.L, right: Spacing.L, bottom: Spacing.XL })
        .onClick(() => {
          this.applyGroupMask();
          this.closeOverlay();
        })
    }
    .width('100%')
    .padding({ left: Spacing.L, right: Spacing.L })
  }

  /** 用户自建分组（上游 groups.filter { it.groupId > 0 }） */
  private userGroups(): BookGroupView[] {
    return this.groups.filter((group: BookGroupView) => group.groupId > 0);
  }

  /** 位掩码取反：上游 `selectedGroupId ± group.groupId` */
  private toggleGroupMask(groupId: number): void {
    if ((this.groupSelectMask & groupId) !== 0) {
      this.groupSelectMask = this.groupSelectMask & ~groupId;
    } else {
      this.groupSelectMask = this.groupSelectMask | groupId;
    }
  }

  /** 把掩码写回选中书籍的 groupIds（上游 AddToGroup/RemoveFromGroup） */
  private applyGroupMask(): void {
    const mask: number = this.groupSelectMask;
    const ids: Set<string> = this.selectedIds;
    this.books = this.books.map((book: BookView) => {
      if (!ids.has(book.id)) {
        return book;
      }
      const kept: number[] = book.groupIds.filter((groupId: number) => (mask & groupId) !== 0);
      const added: number[] = [];
      for (const group of this.userGroups()) {
        if ((mask & group.groupId) !== 0 && !kept.includes(group.groupId)) {
          added.push(group.groupId);
        }
      }
      return {
        id: book.id,
        title: book.title,
        author: book.author,
        coverUri: book.coverUri,
        progress: book.progress,
        latestChapterTitle: book.latestChapterTitle,
        newChapterCount: book.newChapterCount,
        unreadCount: book.unreadCount,
        waitingUpdateCount: book.waitingUpdateCount,
        totalChapterCount: book.totalChapterCount,
        lastReadAt: book.lastReadAt,
        lastUpdateTime: book.lastUpdateTime,
        isLocal: book.isLocal,
        isManga: book.isManga,
        isAudio: book.isAudio,
        readState: book.readState,
        groupIds: kept.concat(added),
        intro: book.intro,
        tags: book.tags,
        isLocked: book.isLocked
      };
    });
    this.groupSelectMask = 0;
  }

  /** 导入书单（上游 BookshelfScreen.kt:1493-1505 → FilePickerSheet，allowExtensions=["json","txt"]） */
  @Builder
  importSheet() {
    Column() {
      this.sheetHeader('导入书单')
      Column({ space: Spacing.S }) {
        this.pickerOption('folder', '从文件选择', '支持 .json / .txt 书单文件', () => {
          this.openAddLocal();
        })
        this.pickerOption('square_and_pencil', '手动输入', '粘贴书单内容或网址', () => {
          this.closeOverlay();
          this.activeOverlay = 'source_input_dialog';
        })
      }
      .padding({ left: Spacing.L, right: Spacing.L, bottom: Spacing.XL })
    }
    .width('100%')
  }

  /** 导出书单（上游 BookshelfScreen.kt:1507-1519 → 系统文件夹选择 / 上传网址） */
  @Builder
  exportSheet() {
    Column() {
      this.sheetHeader('导出书单')
      Column({ space: Spacing.S }) {
        this.pickerOption('folder', '保存到本地', '导出为 bookshelf.json', () => {
          this.getUIContext().getPromptAction().showToast({
            message: '导出为 bookshelf.json（演示：未接文件系统）', duration: 1500
          });
          this.closeOverlay();
        })
        this.pickerOption('arrow_up_circle', '上传到网址', '把书单上传到指定地址', () => {
          this.closeOverlay();
          this.activeOverlay = 'source_input_dialog';
        })
      }
      .padding({ left: Spacing.L, right: Spacing.L, bottom: Spacing.XL })
    }
    .width('100%')
  }

  /** 文件选择类面板里的一个选项（上游 FilePickerSheet 的 option） */
  @Builder
  pickerOption(symbol: string, title: string, desc: string, action: () => void) {
    Row({ space: Spacing.M }) {
      Row() {
        SymbolGlyph($r(`sys.symbol.${symbol}`))
          .fontSize(20)
          .fontColor([$r('sys.color.font_primary')])
      }
      .width(MIN_TOUCH_TARGET)
      .height(MIN_TOUCH_TARGET)
      .justifyContent(FlexAlign.Center)
      Column({ space: Spacing.XS }) {
        Text(title)
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_primary'))
        Text(desc)
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.font_tertiary'))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ left: Spacing.S, right: Spacing.L, top: Spacing.S, bottom: Spacing.S })
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(Radius.M)
    .onClick(action)
  }

  /** 日志（上游 BookshelfScreen.kt:1521-1524 → AppLogSheet，endAction = 清除日志） */
  @Builder
  appLogSheet() {
    Column() {
      Row() {
        Text('日志')
          .fontSize(FontSize.TITLE_S)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
        // 上游 endAction 是清除日志按钮
        Button('清除')
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.brand'))
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.logEntries = [];
          })
        Row() {
          SymbolGlyph($r('sys.symbol.xmark'))
            .fontSize(20)
            .fontColor([$r('sys.color.font_primary')])
        }
        .width(MIN_TOUCH_TARGET)
        .height(MIN_TOUCH_TARGET)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.closeOverlay();
        })
        .accessibilityText('关闭')
      }
      .width('100%')
      .height(56)
      .padding({ left: Spacing.L, right: Spacing.S })

      if (this.logEntries.length === 0) {
        // 上游空态文案 no_logs
        Column() {
          Text('暂无日志')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_tertiary'))
        }
        .width('100%')
        .height(200)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: Spacing.S }) {
            ForEach(this.logEntries, (entry: string) => {
              Text(entry)
                .fontSize(FontSize.CAPTION)
                .fontColor($r('sys.color.font_secondary'))
                .width('100%')
            }, (entry: string, index: number) => `${index}-${entry}`)
          }
          .padding({ left: Spacing.L, right: Spacing.L, bottom: Spacing.XL })
        }
        // 同上：FIT_CONTENT 档位下不能给 layoutWeight，只用内容上限
        .constraintSize({ maxHeight: 480 })
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 260 })
  }

  // --- 交互方法 ---

  /**
   * 零高刷新区域：只为隐掉系统默认指示器（它会画在 Refresh 顶部，
   * 被外层固定顶栏整块盖住）。本身不占布局高度，刷新稳态位移随之接近 0，
   * 内容不会悬空下移一大段。
   */
  @Builder
  emptyRefreshArea() {
    Column()
      .width('100%')
      .height(1)
  }

  /**
   * M5 下拉刷新门控：上游 enabled=(当前组.enableRefresh??true)&&!isEditMode。
   * mock 数据没有 enableRefresh 字段，用 isPrivate 替代一个「关刷新」样本，
   * 这样门控能被真实验证（私密组下拉时不转圈、给 toast，不静默失效）。
   */
  private refreshEnabled(): boolean {
    const group: BookGroupView | undefined = this.groups.find(
      (g: BookGroupView) => g.groupId === this.selectedGroupId
    );
    if (group !== undefined && group.isPrivate) {
      return false;
    }
    return true;
  }

  /**
   * M5 下拉刷新回调：1.2s 后停转圈，不谎报新书。
   * 数据来自 mock，没有真实后端更新，所以只做「转圈→停」的真实时序，
   * 不改 books，也不弹「发现 N 本新书」这类假结果。
   */
  private doRefresh(): void {
    if (this.isEditMode || !this.refreshEnabled()) {
      this.isRefreshing = false;
      this.getUIContext().getPromptAction().showToast({
        message: '该分组已关闭下拉刷新', duration: 1500
      });
      return;
    }
    setTimeout(() => {
      this.isRefreshing = false;
    }, 1200);
  }

  /**
   * 11 项溢出菜单（任务书 2.5.2 B 表 / 3.2）。
   * 顺序与上游逐项对齐：远程书籍/添加本地/更新目录/布局设置/分组管理/
   * 添加书籍网址/选择模式/书架管理/导出书单/导入书单/日志。
   */
  private overflowMenu(): MenuElement[] {
    const items: MenuElement[] = [
      { value: '远程书籍', action: () => { this.openRoute('Search'); } },
      { value: '添加本地', action: () => { this.openAddLocal(); } },
      {
        value: '更新目录',
        action: () => {
          this.getUIContext().getPromptAction().showToast({
            message: '更新目录（演示：未接后端）', duration: 1500
          });
        }
      },
      { value: '布局设置', action: () => { this.activeOverlay = 'config_sheet'; } },
      { value: '分组管理', action: () => { this.activeOverlay = 'group_manage_sheet'; } },
      { value: '添加书籍网址', action: () => { this.activeOverlay = 'source_input_dialog'; } },
      { value: '选择模式', action: () => { this.isEditMode = true; } },
      { value: '书架管理', action: () => { this.openRoute('Cache'); } },
      { value: '导出书单', action: () => { this.activeOverlay = 'export_sheet'; } },
      { value: '导入书单', action: () => { this.activeOverlay = 'import_sheet'; } },
      { value: '日志', action: () => { this.activeOverlay = 'app_log_sheet'; } }
    ];
    return items;
  }

  /** 出口统一走 openExit；未接导航栈时给真话 toast（任务书 3.9）。 */
  private openRoute(route: string): void {
    if (this.openExit !== undefined) {
      this.openExit(route);
    } else {
      this.getUIContext().getPromptAction().showToast({
        message: '演示版：目标页未接入（出口已挂号）', duration: 1500
      });
    }
  }

  private toggleSelection(bookId: string): void {
    const newIds = new Set<string>(this.selectedIds);
    if (newIds.has(bookId)) {
      newIds.delete(bookId);
    } else {
      newIds.add(bookId);
    }
    this.selectedIds = newIds;
  }

  private exitEditMode(): void {
    this.isEditMode = false;
    this.selectedIds = new Set();
  }

  private openBookDetail(bookId: string): void {
    // 详情页除了 id 还要书名与作者：搜索 / 发现页的书 id 与书架不通用，
    // 只带 id 会显示成别的书，所以这里把书架里那一本的 name/author 一起带过去。
    let name = '';
    let author = '';
    for (let i = 0; i < this.books.length; i++) {
      if (this.books[i].id === bookId) {
        name = this.books[i].title;
        author = this.books[i].author;
        break;
      }
    }
    if (this.onOpenBook !== undefined) {
      this.onOpenBook(bookId, name, author);
      return;
    }
    if (this.openExit !== undefined) {
      this.openExit('BookDetail');
    }
  }

  private openAddLocal(): void {
    if (this.openExit !== undefined) {
      this.openExit('AddLocal');
    }
  }

  private columnsTemplate(): string {
    let template = '';
    for (let i = 0; i < this.gridColumns(); i++) {
      template += i === 0 ? '1fr' : ' 1fr';
    }
    return template;
  }

  private cardWidth(parentWidth: number): number {
    const usable = parentWidth - Spacing.PAGE * 2 - Spacing.M * (this.gridColumns() - 1);
    return Math.max(0, Math.floor(usable / this.gridColumns()));
  }
}

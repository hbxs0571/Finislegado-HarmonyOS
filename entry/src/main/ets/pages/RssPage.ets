import { uiMaterial } from '@kit.ArkUI';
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
import { RssSourceView } from '../model/RssView';
import { MOCK_RSS_SOURCES } from '../mock/MockRss';
import { EmptyState } from '../components/EmptyState';
import { Glass, Spacing, Radius, FontSize, Motion, MIN_TOUCH_TARGET } from '../theme/Tokens';

/**
 * 订阅页（RSS）。
 *
 * 信息架构照上游 `legado-with-MD3/app/src/main/java/io/legado/app/ui/main/rss/RssScreen.kt`：
 * 一级界面是一个**订阅源网格**（自适应列宽 72dp），顶部一条跨满整行的两个入口
 * （规则订阅 / 收藏），每个源长按弹菜单（置顶 / 编辑 / 登录 / 停用 / 删除）。
 * 点进某个源看文章列表属于二级界面（上游 RssReadScreen），本轮不做。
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
 * 搜索框与标题行之间的间距（vp）。用 Spacing.XL：标题行的副标题会溢出 40vp 的行框，
 * 间距太小搜索框会贴上去。
 */
const SEARCH_ROW_GAP: number = Spacing.XL;
/**
 * 搜索态顶栏在 base 之上多出的高度（vp）。
 * 上间距 24 + 胶囊 40 = 64，减 12 是实测补偿：stackBuilder 容器只有 56vp 高，
 * 内容早已溢出，实际落位比算式小。校准目标为「胶囊底边到下方内容 24vp」。
 */
const SEARCH_BLOCK_EXTRA: number = 52;
/** 入口胶囊高度（vp）。用户 m16910 从 64 改成 48。 */
const PILL_HEIGHT: number = 48;
/** 标题行到入口胶囊行之间的间距（vp） */
const PILL_ROW_GAP: number = 16;
/** 入口胶囊行到下方网格之间的间距（vp） */
const PILL_TO_CONTENT_GAP: number = 12;
/**
 * 顶栏入口胶囊之间的间距（vp）。用户定 12。
 */
const PILL_GAP: number = Spacing.M;
/** 网格最小列宽，对齐上游 GridCells.Adaptive(minSize = 72.dp) */
const GRID_MIN_COLUMN: number = 72;

type RssOverlay = 'none' | 'delete_confirm';

@Component
export
struct RssPage {
  @State sources: RssSourceView[] = MOCK_RSS_SOURCES;
  /** 当前选中的分组，空串表示「全部」（上游 `state.group.ifEmpty { all }`） */
  @State selectedGroup: string = '';
  /** 顶栏搜索框是否展开（上游 `isSearch`） */
  @State isSearch: boolean = false;
  @State searchKey: string = '';
  /** 顶栏分组下拉是否展开 */
  @State groupMenuShow: boolean = false;
  /** 长按菜单当前挂在哪一格，空串表示没开 */
  @State menuSourceId: string = '';
  @State activeOverlay: RssOverlay = 'none';
  @State pendingDeleteId: string = '';
  /** 真沉浸式下让开状态栏的高度（vp），由 Index 测得并发布。 */
  @StorageProp('safeAreaTop') safeAreaTop: number = 0;

  private scroller: Scroller = new Scroller();
  /**
   * 顶栏（stackBuilder 内）占的内容高度。顶栏是自绘叠层，不占内容流，
   * 所以内容顶部要留同样高度的空白把它让开。
   * 结构：状态栏间距 + 标题行 + 入口胶囊行；搜索态再多一行搜索框。
   */
  private topAreaHeight(): number {
    // 内容区 Column 有 space: Spacing.M 的段间距，顶部留白 Row 与下方网格之间
    // 已经被它撑开了，所以这里要把它扣掉，否则胶囊到网格会是 PILL_TO_CONTENT_GAP + Spacing.M。
    // 注意扣的必须与 Column 的 space 同值，否则正文起点会整体偏移。
    const base: number = TITLE_TOP_GAP + MIN_TOUCH_TARGET + PILL_ROW_GAP + PILL_HEIGHT
      + PILL_TO_CONTENT_GAP - Spacing.M;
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

  /** 滚动增量回调：主壳据此驱动底部页签栏的隐藏/显示 */
  onScrollDelta?: (delta: number) => void = undefined;

  /** 就绪回调：把滚动控制器与滚动增量回调一起交给主壳（与书架页同一模式） */
  onReady?: (scroller: Scroller, onScrollDelta: (delta: number) => void) => void = undefined;

  aboutToAppear(): void {
    if (this.onReady !== undefined) {
      this.onReady(this.scroller, (delta: number) => {
        if (this.onScrollDelta !== undefined) {
          this.onScrollDelta(delta);
        }
      });
    }
  }

  /** 全部分组名（第一项用空串表示「全部」） */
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

  /** 分组 + 搜索过滤后的订阅源（上游列表的过滤部分） */
  private visibleSources(): RssSourceView[] {
    const key: string = this.searchKey.trim();
    return this.sources.filter((source: RssSourceView) => {
      if (this.selectedGroup.length > 0 && source.groupName !== this.selectedGroup) {
        return false;
      }
      if (key.length > 0 && !source.name.includes(key)) {
        return false;
      }
      return true;
    });
  }

  /** 顶栏副标题：当前分组名（上游 subtitle = state.group.ifEmpty { all }） */
  private subtitle(): string {
    return this.groupLabel(this.selectedGroup);
  }

  private closeOverlay(): void {
    this.activeOverlay = 'none';
    this.pendingDeleteId = '';
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: 2000 });
  }

  /** 长按菜单里的动作：除删除外都还没接引擎，如实说没接 */
  private runSourceAction(source: RssSourceView, action: string): void {
    this.menuSourceId = '';
    if (action === '删除') {
      this.pendingDeleteId = source.id;
      this.activeOverlay = 'delete_confirm';
      return;
    }
    this.toast(`演示版：${source.name} 的「${action}」未接入（出口已挂号）`);
  }

  private confirmDelete(): void {
    const id: string = this.pendingDeleteId;
    this.sources = this.sources.filter((source: RssSourceView) => source.id !== id);
    this.closeOverlay();
  }

  /**
   * 顶栏配置：与书架页/我的页同款的沉浸渐变模糊。
   * FULL 模式给 392px，装得下「状态栏 + 标题行 + 搜索行」。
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

  /** 标题行纵向位置：在「状态栏下沿 → 内容上沿」这段里垂直居中 */
  private titleRowOffsetY(): number {
    // 用非搜索态的基准高度：搜索框展开时标题不该跟着往下跑
    const base: number = TITLE_TOP_GAP + MIN_TOUCH_TARGET + PILL_ROW_GAP + PILL_HEIGHT
      + PILL_TO_CONTENT_GAP - Spacing.M;
    const cardTop: number = base + Spacing.L;
    const avail: number = cardTop - this.safeAreaTop;
    return this.safeAreaTop + (avail - MIN_TOUCH_TARGET) / 2;
  }

  /**
   * 顶栏内容：标题 + 副标题 + 搜索按钮 + 分组下拉；搜索态多一行搜索框。
   * 搜索框必须留在这里——uiMaterial 的 systemMaterial 只在系统认定的材质区
   * （HdsNavigation 的 stackBuilder）渲染，放进内容流里完全不生效（见 FRONTEND-SPEC 三节）。
   * 结构照 SearchPage.ets 的 titleStack()：顶部占位行推开状态栏，标题行 + 搜索框行。
   */
  @Builder
  titleStack() {
    Column() {
      // 状态栏避让：stackBuilder 的内容从状态栏下沿开始，用真实占位行推开。
      // （不用 padding：会压缩内容高度把搜索框压扁；不用 offset：挂在根节点上实测零位移。）
      Row()
        .width('100%')
        .height(TITLE_TOP_GAP)

      Row() {
        Column({ space: 2 }) {
          Text('订阅')
            .fontSize(FontSize.TITLE_L)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('sys.color.font_primary'))
          Text(this.subtitle())
            .fontSize(FontSize.CAPTION)
            .fontColor($r('sys.color.font_secondary'))
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        this.circleButton($r('sys.symbol.magnifyingglass'), '搜索订阅源', (): void => {
          this.toggleSearch();
        }, this.isSearch)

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
        .onClick(() => {
          this.groupMenuShow = !this.groupMenuShow;
        })
        .bindMenu(this.groupMenuShow, this.groupMenu(), {
          onDisappear: () => {
            this.groupMenuShow = false;
          }
        })
        .accessibilityText('订阅源管理')
      }
      .width('100%')
      .height(MIN_TOUCH_TARGET)
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })

      // 标题行到入口胶囊行的间距用真实占位行：stackBuilder 容器只有 56vp 高，
      // 内容早已溢出，padding / margin 都会被压缩掉（与搜索框行同一处理）。
      Row()
        .width('100%')
        .height(PILL_ROW_GAP)

      // 两个入口（规则订阅 / 收藏）：与顶栏圆按钮同一份玻璃配方（THIN + 0% 白 + 空间动效），
      // 做成胶囊横向并排。必须留在 stackBuilder 里——systemMaterial 只在系统认定的
      // 材质区渲染，放内容流里完全不生效（见 FRONTEND-SPEC 三节）。
      // 整组与标题行同宽（左右各 Spacing.PAGE 留白），两颗平分剩余宽度 → 尺寸永远一致；
      // 间距 PILL_GAP（用户 m16848：等宽、高 32、胶囊之间 16；m16858 改为 12）。
      Row({ space: PILL_GAP }) {
        this.entryPill($r('sys.symbol.dot_radiowaves_message_fill'), '规则订阅', (): void => {
          this.toast('演示版：规则订阅未接入（出口已挂号）');
        })
        this.entryPill($r('sys.symbol.star'), '收藏', (): void => {
          this.toast('演示版：订阅收藏未接入（出口已挂号）');
        })
      }
      .width('100%')
      .height(PILL_HEIGHT)
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })

      if (this.isSearch) {
        // 搜索框与副标题之间的间距用真实占位行，不用 padding：
        // stackBuilder 容器只有 56vp 高，内容早已溢出，padding 会被压缩掉（实测只剩 11px）。
        // 整块包一层 Column 才能挂 transition（@Builder 返回 void，不能链式挂属性）。
        Column() {
          Row()
            .width('100%')
            .height(SEARCH_ROW_GAP)
          this.searchRow()
        }
        .width('100%')
        // 出现时淡入 + 从上方 8vp 落下，消失时反向。位移只取 8vp：
        // 整块下滑会和顶栏占位高度的补间撞在一起，看起来像被拽下来。
        .transition(TransitionEffect.OPACITY
          .combine(TransitionEffect.translate({ y: -8 }))
          .animation({ duration: Motion.SHORT, curve: Curve.FastOutSlowIn }))
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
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
        TextInput({ placeholder: '搜索订阅源', text: this.searchKey })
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

  /**
   * 顶栏下拉菜单：第一项「订阅源管理」，分隔线，然后「全部」与各分组。
   * 对齐上游 RssScreen.kt:163-198 的 dropDownMenuContent。
   */
  @Builder
  groupMenu() {
    Menu() {
      MenuItem({ content: '订阅源管理' })
        .onClick(() => {
          this.groupMenuShow = false;
          this.toast('演示版：订阅源管理未接入（出口已挂号）');
        })
      MenuItem({ content: '——' })
        .enabled(false)
      ForEach(this.groupNames(), (name: string) => {
        MenuItem({
          content: this.groupLabel(name),
          labelInfo: this.selectedGroup === name ? '✓' : undefined
        })
          .onClick(() => {
            this.selectedGroup = name;
            this.groupMenuShow = false;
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
          Column({ space: Spacing.M }) {
            // 顶部留白：让开顶栏（顶栏是自绘叠层，不占内容流）。
            // 搜索栏在顶栏里，搜索态时 topAreaHeight() 会自动多算一行。
            Row().width('100%').height(this.topAreaHeight())

            if (this.visibleSources().length === 0) {
              Column() {
                EmptyState({
                  title: this.searchKey.length > 0 ? '没有匹配的订阅源' : '这个分组还没有订阅源',
                  description: this.searchKey.length > 0
                    ? '换个关键词试试'
                    : '在「订阅源管理」里添加'
                })
              }
              .width('100%')
              .height(240)
              .justifyContent(FlexAlign.Center)
            } else {
              // 自适应列宽网格：上游 GridCells.Adaptive(minSize = 72.dp)
              Grid() {
                ForEach(this.visibleSources(), (source: RssSourceView) => {
                  GridItem() {
                    this.sourceCell(source)
                  }
                }, (source: RssSourceView) => source.id)
              }
              .columnsTemplate(`repeat(auto-fit, ${GRID_MIN_COLUMN}vp)`)
              .columnsGap(Spacing.M)
              .rowsGap(Spacing.M)
              .width('100%')
              .layoutWeight(1)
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

  /**
   * 顶栏入口胶囊（规则订阅 / 收藏）：玻璃 + 空间动效，
   * 配方与顶栏圆按钮完全相同，高度取 PILL_HEIGHT（32，比按钮的 36 小一点）。
   * layoutWeight(1) 让两颗胶囊平分整行宽度（与标题行同宽），尺寸永远一致（用户 m16798/m16848）。
   */
  @Builder
  entryPill(symbol: Resource, label: string, action: () => void) {
    Row({ space: Spacing.S }) {
      SymbolGlyph(symbol)
        .fontSize(16)
        .fontColor([$r('sys.color.brand')])
      Text(label)
        .fontSize(FontSize.BODY_S)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
        .maxLines(1)
    }
    .layoutWeight(1)
    .height(PILL_HEIGHT)
    .padding({ left: Spacing.M, right: Spacing.M })
    .borderRadius(Radius.FULL)
    .justifyContent(FlexAlign.Center)
    // 玻璃：THIN + 0% 白，与顶栏按钮同配方；空间动效（按压形变 + 触点光感）一起挂上。
    // systemMaterial 会接管 backgroundColor，官方建议不要同时设，故不再给底色。
    .systemMaterial(new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.THIN,
      materialColor: Glass.MATERIAL_TINT,
      interactive: true,
      lightEffect: { color: Glass.LIGHT_COLOR }
    }))
    .onClick(action)
    .accessibilityText(label)
  }

  /** 一个订阅源格子：图标 + 名称 + 未读角标（上游 RssSourceGridItem） */
  @Builder
  sourceCell(source: RssSourceView) {
    Column({ space: Spacing.S }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        Column() {
          Text(source.name.substring(0, 1))
            .fontSize(FontSize.TITLE_S)
            .fontColor(Color.White)
        }
        .width(48)
        .height(48)
        .backgroundColor(source.enabled
          ? $r('sys.color.brand')
          : $r('sys.color.font_tertiary'))
        .borderRadius(Radius.M)
        .justifyContent(FlexAlign.Center)

        if (source.unreadCount > 0) {
          Text(`${source.unreadCount}`)
            .fontSize(10)
            .fontColor(Color.White)
            .padding({ left: 5, right: 5, top: 1, bottom: 1 })
            .backgroundColor($r('sys.color.warning'))
            .borderRadius(999)
            .margin({ top: -4, right: -4 })
        }
      }

      Text(source.name)
        .fontSize(FontSize.CAPTION)
        .fontColor(source.enabled
          ? $r('sys.color.font_primary')
          : $r('sys.color.font_tertiary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
        .width('100%')
    }
    .width('100%')
    .padding({ top: Spacing.M, bottom: Spacing.M, left: Spacing.S, right: Spacing.S })
    // 点与长按互斥：长按弹菜单，单击提示二级界面未接入（对齐上游 combinedClickable）
    .gesture(
      GestureGroup(GestureMode.Exclusive,
        LongPressGesture({ repeat: false })
          .onAction(() => {
            this.menuSourceId = source.id;
          }),
        TapGesture()
          .onAction(() => {
            this.toast(`演示版：${source.name} 的文章列表未接入（出口已挂号）`);
          })
      )
    )
    .bindMenu(this.menuSourceId === source.id, this.sourceMenu(source), {
      onDisappear: () => {
        this.menuSourceId = '';
      }
    })
    .accessibilityGroup(true)
    .accessibilityText(source.unreadCount > 0
      ? `${source.name}，${source.unreadCount} 条未读`
      : source.name)
  }

  /** 长按菜单：置顶 / 编辑 / 登录（仅有登录地址时）/ 停用 / 删除 */
  @Builder
  sourceMenu(source: RssSourceView) {
    Menu() {
      MenuItem({ content: '置顶' })
        .onClick(() => {
          this.runSourceAction(source, '置顶');
        })
      MenuItem({ content: '编辑' })
        .onClick(() => {
          this.runSourceAction(source, '编辑');
        })
      if (source.hasLoginUrl) {
        MenuItem({ content: '登录' })
          .onClick(() => {
            this.runSourceAction(source, '登录');
          })
      }
      MenuItem({ content: source.enabled ? '停用' : '启用' })
        .onClick(() => {
          const id: string = source.id;
          const nextEnabled: boolean = !source.enabled;
          this.sources = this.sources.map((item: RssSourceView) => {
            if (item.id !== id) {
              return item;
            }
            // 字段逐个重建：ArkTS 不支持对象展开
            const updated: RssSourceView = {
              id: item.id,
              name: item.name,
              groupName: item.groupName,
              hasLoginUrl: item.hasLoginUrl,
              enabled: nextEnabled,
              unreadCount: item.unreadCount,
              updatedAt: item.updatedAt
            };
            return updated;
          });
          this.menuSourceId = '';
        })
      MenuItem({ content: '删除' })
        .onClick(() => {
          this.runSourceAction(source, '删除');
        })
    }
  }

  /** 删除确认对话框（上游 RssScreen.kt:288-299 同款） */
  @Builder
  dialogLayer() {
    Column() {
      Column({ space: Spacing.L }) {
        Text('确定删除')
          .fontSize(FontSize.TITLE_S)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
        Text('删除后该订阅源与其文章都会消失，不可恢复。')
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_secondary'))
        Row({ space: Spacing.M }) {
          Blank()
          Button('取消')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_primary'))
            .backgroundColor(Color.Transparent)
            .height(MIN_TOUCH_TARGET)
            .onClick(() => {
              this.closeOverlay();
            })
          Button('确定')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_on_primary'))
            .backgroundColor($r('sys.color.brand'))
            .height(MIN_TOUCH_TARGET)
            .onClick(() => {
              this.confirmDelete();
            })
        }
        .width('100%')
      }
      .width('calc(100% - 64vp)')
      .constraintSize({ maxWidth: 400 })
      .padding(Spacing.XL)
      .backgroundColor($r('sys.color.comp_background_primary'))
      .borderRadius(Radius.XL)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#00000066')
    .onClick(() => {
      this.closeOverlay();
    })
  }
}

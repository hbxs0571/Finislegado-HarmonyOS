import { BookGroupView, BUILTIN_GROUP } from '../model/BookView';
import { Spacing, FontSize, Radius, Glass } from '../theme/Tokens';
import { uiMaterial, LengthMetrics } from '@kit.ArkUI';

/**
 * 分组切换条：液态玻璃胶囊托盘。
 *
 * 形态对齐官方阅读器书架页顶部的分组条：
 * 整条是**一个**玻璃胶囊托盘，选中的 tab 是托盘内部的**高亮胶囊**，
 * 托盘与高亮胶囊都带材质，所以书籍能从上下两侧透出来。
 *
 * 与上一版的差别：
 * - 上一版是「一排文本 tab + 选中下方一条 20×3 指示条」，条本身没有底色，
 *   观感是一行散落的文字；官方是一整条胶囊。
 * - 上一版的未读角标、展开按钮保留。
 *
 * 玻璃用通用组件属性 systemMaterial()（uiMaterial.ImmersiveMaterial，@since 26.0.0）：
 * 托盘是一枚独立的圆角容器，单独挂材质，不依赖 HdsNavigation titleBar 的整块材质，
 * 因此它是三个独立玻璃形状（搜索圆按钮 / 更多圆按钮 / 分组托盘）中的一个。
 * materialColor 给一点半透明白，保证纯黑底上也有轮廓（系统材质靠折射背后内容成像）。
 */
@Component
export struct GroupTabs {
  @Prop groups: BookGroupView[];
  /** 选中分组变化（点分组条 / 手势翻页都会改）：把选中项滚到可见。 */
  @Prop @Watch('onSelectedGroupChange') selectedGroupId: number = BUILTIN_GROUP.ALL;
  /** 托盘整体不透明度：顶栏下压时用，避免玻璃在纯色页底上发灰。 */
  @Prop trayOpacity: number = 1;
  onSelect?: (groupId: number) => void;
  onExpand?: () => void;

  /** 分组条自身的横向滚动控制器，用来把选中胶囊滚到可视中间。 */
  private tabsScroller: Scroller = new Scroller();

  aboutToAppear(): void {
    // 父组件 build() 因 @State selectedGroupIndex/selectedGroupId 变化重建时，
    // 本组件会被重新创建，@Watch 不会在首次赋值时触发；首次渲染必须在这里补滚一次，
    // 否则切到屏幕外的分组（第 5 组及以后）后高亮胶囊停在可见区外。
    this.scrollSelectedIntoView();
  }

  /** 选中分组变化时把对应胶囊滚到中间（ScrollAlign.CENTER，@since 10）。 */
  private onSelectedGroupChange(): void {
    this.scrollSelectedIntoView();
  }

  private scrollSelectedIntoView(): void {
    const idx: number = this.groups.findIndex((g: BookGroupView) => g.groupId === this.selectedGroupId);
    if (idx >= 0) {
      // List 布局未稳定时 scrollToIndex 会失效，延后到下一帧再滚。
      setTimeout(() => {
        this.tabsScroller.scrollToIndex(idx, false, ScrollAlign.CENTER);
      }, 100);
    }
  }

  build() {
    // 外层只负责左右留白，让胶囊不贴屏边
    Row() {
      Row() {
        // 分组 tab 区域（水平 List）：
        // 用 List 而非 Scroll+Row，是因为 SDK scroll.d.ts 注释明确 scrollToIndex 的
        // align 参数只对 List/Grid/WaterFlow 有效；Scroll 里只有一个 Row 子组件，
        // scrollToIndex(idx) 只会认到 index 0，横滑切页后选中分组滚不进可见区
        // （实测 swipe5/swipe6：切到「已读」「文学」后可见区没有一个高亮胶囊）。
        List({ scroller: this.tabsScroller, space: 2 }) {
          ForEach(this.groups, (group: BookGroupView) => {
            ListItem() {
              this.groupTab(group)
            }
          }, (group: BookGroupView) => group.groupId.toString())
        }
        .listDirection(Axis.Horizontal)
        .alignListItem(ListItemAlign.Center)
        // 两端内边距 2vp：托盘自己 padding 4，加起来 6，正好让选中胶囊的圆角
        // 与托盘圆角**同心**（托盘高 48 → 半径 24；胶囊高 36 → 半径 18，
        // 圆心同在 x=24/y=24），贴边时两条弧线平行，不会被切出缺口。
        .padding({ left: 2, right: 2 })
        .scrollBar(BarState.Off)
        // 官方滚动组件通用属性 fadingEdge（API 14+）：内容滚到视口边缘时渐隐淡出，
        // 替代直切硬边。长度 16vp 只糊掉贴边那一小截，不影响中间项清晰度。
        .fadingEdge(true, { fadingEdgeLength: LengthMetrics.vp(16) })
        .layoutWeight(1)
        .height(40)

        // 展开按钮（分组管理入口）
        Row() {
          SymbolGlyph($r('sys.symbol.chevron_down'))
            .fontSize(16)
            .fontColor([$r('sys.color.font_secondary')])
        }
        .width(32)
        .height(32)
        .justifyContent(FlexAlign.Center)
        .margin({ right: Spacing.XS })
        .onClick(() => {
          if (this.onExpand !== undefined) {
            this.onExpand();
          }
        })
        .accessibilityText('分组管理')
      }
      .padding(4)
      .borderRadius(Radius.FULL)
      // 这里不挂 clip(true)：系统材质（ImmersiveMaterial.applyShadow 默认 true）自带
      // 一圈外部投影/高光，硬裁会把投影切掉，托盘上下边缘就会露出生硬的黑边
      // （用户 m07325 报「上下有黑边」即此）。
      // 内容溢出由 Scroll 视口自己裁剪，圆角区的贴边问题已由「同心内边距 +
      // fadingEdge 渐隐」解决，不再需要托盘这层裁剪。
      // 托盘自己挂系统材质，成一枚独立玻璃胶囊（不依赖 titleBar 的整块材质）。
      .systemMaterial(new uiMaterial.ImmersiveMaterial({
        style: uiMaterial.ImmersiveStyle.THIN,
        materialColor: Glass.MATERIAL_TINT,
        // 空间动效：按压形变 + 触点光感，保留 THIN + 0% 白的定稿透度
        interactive: true,
        lightEffect: { color: Glass.LIGHT_COLOR }
      }))
      .opacity(this.trayOpacity)
    }
    .width('100%')
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.XS, bottom: Spacing.XS })
  }

  /** 单个分组 tab：选中时是一枚高亮胶囊，未选中只有文字 */
  @Builder
  groupTab(group: BookGroupView) {
    Row() {
      Text(group.groupName)
        .fontSize(FontSize.BODY_S)
        .fontColor(this.selectedGroupId === group.groupId ? $r('sys.color.font_primary') : $r('sys.color.font_secondary'))
        .fontWeight(this.selectedGroupId === group.groupId ? FontWeight.Medium : FontWeight.Normal)

      Text(` ${group.bookCount}`)
        .fontSize(FontSize.CAPTION)
        .fontColor(this.selectedGroupId === group.groupId ? $r('sys.color.font_secondary') : $r('sys.color.font_tertiary'))

      // 未读角标：有未读书时显示小圆点
      if (group.unreadCount > 0) {
        Text(`${group.unreadCount}`)
          .fontSize(10)
          .fontColor(Color.White)
          .padding({ left: 3, right: 3, top: 1, bottom: 1 })
          .backgroundColor($r('sys.color.warning'))
          .borderRadius(999)
          .margin({ left: 4 })
      }
    }
    .height(36)
    .padding({ left: Spacing.M, right: Spacing.M })
    .alignItems(VerticalAlign.Center)
    // 选中态是托盘内部更亮的一枚胶囊：官方用的是「同色更亮一档」，
    // 不是品牌蓝实心（那会在托盘里抢眼，和整体玻璃层脱节）
    .backgroundColor(this.selectedGroupId === group.groupId
      ? Glass.FILL_STRONG
      : Color.Transparent)
    .borderRadius(Radius.FULL)
    .onClick(() => {
      if (this.onSelect !== undefined) {
        this.onSelect(group.groupId);
      }
    })
    .accessibilityGroup(true)
    .accessibilityText(`${group.groupName}，${group.bookCount} 本${group.unreadCount > 0 ? `，${group.unreadCount} 本未读` : ''}`)
    .accessibilitySelected(this.selectedGroupId === group.groupId)
  }
}

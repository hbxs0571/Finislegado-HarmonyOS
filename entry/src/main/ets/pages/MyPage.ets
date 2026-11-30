import { BrowseHistoryItem, MyPageGroup, MyPageItem, WebServiceState } from '../model/SettingsView';
import { MOCK_BROWSE_HISTORY, MOCK_MY_PAGE_GROUPS } from '../mock/MockSettings';
import { BookCover } from '../components/BookCover';
import { Spacing, Radius, FontSize, MIN_TOUCH_TARGET, Glass } from '../theme/Tokens';
import { uiMaterial } from '@kit.ArkUI';
import { ConfigurationConstant, common } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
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

/**
 * 「我的」页。
 *
 * 上游这里叫「我的」，是全局功能入口的聚合页，不是用户资料页。
 *
 * 本版按官方阅读器「我的」页的三种卡片形态重排（用户 m01561/m01562 定案）：
 * - 组1 Web 服务 → **用户卡片**形态：上排头像位+名称+开关，中缝分隔线，
 *   下排「文案 + › + 打开」；关闭时是站位文案，开启后只把文案换成具体地址（不套底框）。
 * - 组2 规则（5 项）→ **网格卡**：4 列，标题「规则」在卡片内左上角加粗。
 * - 组3 其它（8 项）→ **行列表卡**：一张整卡，行间分隔线从图标右侧开始，不显示组标题。
 *
 * 三种卡片统一：圆角 12、底色 comp_background_list_card、卡片间距 8。
 * 顶栏走 HdsNavigation（用户 m08228：换成书架页同款渐变模糊）。
 */

/**
 * 设置浮窗的一行：标题 + 可选描述 + 目标路由。
 * 条目内容与顺序对齐上游 ConfigNavScreen.kt:60-103 的导航列表，
 * 文案取自 values-zh-rCN/strings.xml（外观/高级/阅读界面/朗读设置/…/实验室）。
 */
interface SettingsSheetEntry {
  title: string;
  desc?: string;
  route: string;
}

/** 设置浮窗条目（只列一级入口，各分组的二级页本轮仍走 openExit 挂号） */
const SETTINGS_SHEET_ENTRIES: SettingsSheetEntry[] = [
  { title: '外观', route: 'ThemeConfig' },
  { title: '高级', route: 'OtherConfig' },
  { title: '阅读界面', route: 'ReadConfig' },
  { title: '朗读设置', desc: '管理角色声音池、背景音乐池与角色配音分配', route: 'ReadAloudConfig' },
  { title: '封面设置', route: 'CoverConfig' },
  { title: '下载与缓存', route: 'DownloadCacheConfig' },
  { title: '备份与恢复', route: 'BackupRestore' },
  { title: 'AI 设置', route: 'AiConfig' },
  { title: '翻译设置', route: 'TranslationConfig' },
  { title: '隐私', route: 'PrivateConfig' },
  { title: '实验室', route: 'LabConfig' }
];

@Component
export struct MyPage {
  /** 出口回调：所有导航统一走这里（任务书 3.9 openExit） */
  openExit?: (route: string) => void = undefined;
  @State groups: MyPageGroup[] = MOCK_MY_PAGE_GROUPS;
  /** 浏览历史卡片的数据（用户 m08331：从「其它」组把阅读记录迁出成独立卡片） */
  @State history: BrowseHistoryItem[] = MOCK_BROWSE_HISTORY;
  @State webServiceState: WebServiceState = 'off';
  @State webServiceAddress: string = '192.168.1.100:1122';
  /** 真沉浸式下让开状态栏的高度（vp），由 Index 测得并发布。 */
  @StorageProp('safeAreaTop') safeAreaTop: number = 0;
  /** 顶栏占位高度（vp）：标题实际占「状态栏 38.86 + 标题行 56」≈95vp，留一点呼吸 → 88vp。 */
  @State topAreaHeight: number = 88;
  /** 设置浮窗开关：右上角齿轮点开半模态（用户 m09171） */
  @State settingsSheetShow: boolean = false;
  /** 外观二级页：设置浮窗里点「外观」进入 */
  private scroller: Scroller = new Scroller();

  /** 滚动增量回调：主壳据此驱动底部页签栏的隐藏/显示 */
  onScrollDelta?: (delta: number) => void = undefined;
  // 设置浮窗内容区的滚动源：渐变模糊必须与模糊层同层绑定才会随滚动触发
  private sheetScroller: Scroller = new Scroller();

  /** 取证用：打印本应用当前的沉浸光感材质配置（MaterialState 决定 sheet 内能否渲染材质） */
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
    try {
      const info: uiMaterial.MaterialInfo = uiMaterial.getMaterialInfo();
      console.info(`[MyPage] materialInfo state=${info.state} type=${info.type}`);
    } catch (e) {
      console.error(`[MyPage] getMaterialInfo failed: ${JSON.stringify(e)}`);
    }
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      HdsNavigation() {
        Scroll(this.scroller) {
          // 卡片间距 8vp（=28px）：对着用户 m08138 给的官方截图量出来的
          // （1320px 宽截图里三张卡的间隙都是 28px 左右，除以 3.5 得 8vp）
          Column({ space: Spacing.S }) {
            ForEach(this.groups, (group: MyPageGroup) => {
              if (group.id === 'g1') {
                this.webServiceCard(group)
              } else if (group.id === 'g2') {
                this.gridCard(group)
                // 浏览历史卡固定在「规则」与「其它」之间（用户 m08331）
                this.historyCard()
              } else {
                this.rowListCard(group)
              }
            }, (group: MyPageGroup) => group.id)
          }
          // 内容区左右 16、底部 120（让「退出」越过悬浮胶囊栏）
          .padding({
            left: Spacing.PAGE,
            right: Spacing.PAGE,
            top: Spacing.L,
            bottom: Spacing.SCROLL_BOTTOM
          })
        }
        .width('100%')
        .height('100%')
        .scrollBar(BarState.Off)
        // 边缘回弹：Scroll 的 edgeEffect 默认是 EdgeEffect.None（Scroll.md:159），
        // 不显式设置时滚到顶/底是硬停的。官方列表是弹簧回弹，故设 Spring；
        // alwaysEnabled 在 Scroll 上默认已是 true（内容不满一屏也能拖出回弹）。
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
        // 起始偏移：首屏内容从标题栏下方开始，滚动时才穿过顶栏被模糊
        .contentStartOffset(this.topAreaHeight)
      }
      .mode(NavigationMode.Stack)
      .hideBackButton(true)
      .hideToolBar(true)
      .titleMode(HdsNavigationTitleMode.FULL)
      .titleBar(this.titleBarOptions())
      // 模糊层与滚动源必须同层绑定，渐变模糊才会随滚动触发（官方要求）
      .bindToScrollable([this.scroller])
      // 真沉浸式：让本页布局扩到状态栏/手势条之下
      .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
      .width('100%')
      .height('100%')
      .backgroundColor($r('sys.color.background_primary'))
      // 设置浮窗用系统的半模态（真浮窗：从底部浮起、系统下拉关闭手势、系统拖动条、系统弹入动画）。
      // 关键：浮窗内容里再套一层 HdsNavigation —— 实测 uiMaterial/systemMaterial 只在系统认定的
      // 区域（HdsNavigation 标题栏的 stackBuilder / 底栏等）里渲染，直接放在 sheet 内容里或普通
      // Stack 里都完全不渲染（两次实验：半透明红材质零显示）。套进 titleBar 后 X 按钮才拿得到
      // 真玻璃与沉浸光感（用户 m09350 要的按压形变 + 触点光感）。
      .bindSheet($$this.settingsSheetShow, this.settingsSheet(), {
        height: SheetSize.LARGE,
        detents: [SheetSize.LARGE],
        showClose: false,
        dragBar: true,
        // 面板底色：深色下用中性深灰（对齐官方设置浮窗的色调）。
        // 不用 sys.color.comp_background_primary —— 实测它取到 (32,34,36)，蓝通道比红通道高 4，
        // 观感偏蓝；comp_background_gray 在深色下是纯黑 (0,0,0)，又太暗。
        // 卡片色 comp_background_list_card 是半透明叠色，会随这层底板一起变亮/变暗。
        // 浅色模式必须换浅底，否则切到浅色后整块浮窗还是黑的。
        backgroundColor: this.sheetBackground(),
        onDisappear: () => {
          this.settingsSheetShow = false;
        }
      })
    .width('100%')
    .height('100%')

    }
  }

  /**
   * 顶栏配置：与书架页同款的沉浸渐变模糊（IMMERSIVE_GRADIENT_BLUR + blurRadius 13）。
   * FULL 模式给 392px，装得下「状态栏 136 + 标题行 196」；MINI 固定 56vp 装不下。
   */
  private titleBarOptions(): HdsNavigationTitleBarOptions {
    const transparentBg: HdsNavigationBackgroundStyle = {
      backgroundColor: Color.Transparent,
      maskExtraHeight: 0
    };
    const transparentBar: HdsNavigationTitleBarStyle = {
      backgroundStyle: transparentBg
    };
    // 蒙版从标题栏底再往下延伸 20vp，盖住滚到顶栏下方的卡片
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

  /**
   * 标题行纵向位置：在「状态栏下沿 → 首张卡片上沿」这段里垂直居中（用户 m08958）。
   * 只挪标题行，卡片位置不动。
   *   cardTop      = topAreaHeight + Spacing.L   （Scroll 起始偏移 + 内容顶部 padding，即卡片上沿）
   *   avail        = cardTop - safeAreaTop         （可用来居中的那段高度）
   *   offsetY      = safeAreaTop + (avail - MIN_TOUCH_TARGET) / 2
   */
  private titleRowOffsetY(): number {
    const cardTop: number = this.topAreaHeight + Spacing.L;
    const avail: number = cardTop - this.safeAreaTop;
    return this.safeAreaTop + (avail - MIN_TOUCH_TARGET) / 2;
  }

  /**
   * 设置浮窗内容：一级入口列表，点击后关窗并走 openExit（用户 m09171）。
   * 形态对齐官方设置页（用户 m09251）：大标题 + 右上角玻璃圆关闭按钮 + 整块圆角卡片装各行，
   * 行右侧一律 chevron（用户 m09256：这些都是跳转二级界面，不用开关）。
   */
  /**
   * 设置浮窗的标题栏：与「我的」页同款 HdsNavigation 标题栏。
   * 之所以套一层 HdsNavigation 而不是页面内自绘 Row —— 实测 uiMaterial/systemMaterial
   * 只在系统认定的区域（标题栏 stackBuilder、底栏等）里渲染；
   * 直接放在普通 Stack/Column 里或 bindSheet 内容里都完全不渲染（两次实验：半透明红材质零显示）。
   * 套进 titleBar 后 X 按钮才拿得到真玻璃与沉浸光感（用户 m09350 要的按压形变 + 触点光感）。
   */
  private sheetTitleBarOptions(): HdsNavigationTitleBarOptions {
    const transparentBg: HdsNavigationBackgroundStyle = {
      backgroundColor: Color.Transparent,
      maskExtraHeight: 0
    };
    const transparentBar: HdsNavigationTitleBarStyle = {
      backgroundStyle: transparentBg
    };
    // 与「我的」页同款的沉浸渐变模糊：初始态完全透明，内容滚到标题栏下面才渐强模糊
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
        this.sheetTitleStack();
      }
    };
    const options: HdsNavigationTitleBarOptions = {
      style: style,
      content: content
    };
    return options;
  }

  @Builder
  sheetTitleStack() {
    Column() {
      Row() {
        Text('设置')
          .fontSize(FontSize.TITLE)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)

        // 关闭按钮：与「我的」页设置按钮同款玻璃圆（同样挂在标题栏里，材质才渲染）
        Stack() {
          SymbolGlyph($r('sys.symbol.xmark'))
            .fontSize(20)
            .fontColor([$r('sys.color.font_primary')])
        }
        .width(MIN_TOUCH_TARGET)
        .height(MIN_TOUCH_TARGET)
        .alignContent(Alignment.Center)
        .borderRadius(Radius.FULL)
        .systemMaterial(new uiMaterial.ImmersiveMaterial({
          style: uiMaterial.ImmersiveStyle.THIN,
          materialColor: Glass.MATERIAL_TINT,
          interactive: true,
          lightEffect: { color: Glass.LIGHT_COLOR }
        }))
        .onClick(() => {
          this.settingsSheetShow = false;
        })
        .accessibilityText('关闭')
      }
      .height(MIN_TOUCH_TARGET)
      .alignItems(VerticalAlign.Center)
      .width('100%')
      .padding({ left: Spacing.L, right: Spacing.PAGE })
      // 面板顶部留白：系统拖动条在面板最上沿，标题不要贴着它
      .offset({ y: Spacing.L })
    }
    .width('100%')
    .height(56)
  }

  /** 浮窗面板底色：跟着当前颜色模式走（深色中性深灰 / 浅色浅灰） */
  private sheetBackground(): ResourceColor {
    const host = this.getUIContext().getHostContext();
    let isDark: boolean = true;
    if (host !== undefined) {
      // Context 基类没有 config，颜色模式在 UIAbilityContext 上
      const abilityCtx = host as common.UIAbilityContext;
      isDark = abilityCtx.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    }
    return isDark ? '#202020' : '#F1F3F5';
  }


  @Builder
  settingsSheet() {
    HdsNavigation() {
      Scroll(this.sheetScroller) {
        Column() {
          // 整块卡片：所有入口行装在一起，圆角裁切，按压高亮铺满行内宽
          Column() {
            ForEach(SETTINGS_SHEET_ENTRIES, (entry: SettingsSheetEntry, index: number) => {
              Column() {
                // 行间分隔线：画在本行上方（首行不加），两端留出卡片内边距。
                // 放上方而不是下方——放下方时首行的线就永远画不出来，外观与高级之间会缺一道。
                if (index > 0) {
                  Divider()
                    .strokeWidth(0.5)
                    .color($r('sys.color.comp_divider'))
                    .margin({ left: Spacing.S, right: Spacing.S })
                }

                // 行本体：按压态用官方 Button 的 stateEffect（与「其它」组同款）
                Button({ type: ButtonType.Normal, stateEffect: true }) {
                  Row() {
                    Column({ space: Spacing.XS }) {
                      Text(entry.title)
                        .fontSize(FontSize.BODY)
                        .fontColor($r('sys.color.font_primary'))
                        .width('100%')
                      if (entry.desc !== undefined) {
                        Text(entry.desc)
                          .fontSize(FontSize.CAPTION)
                          .fontColor($r('sys.color.font_tertiary'))
                          .width('100%')
                      }
                    }
                    .alignItems(HorizontalAlign.Start)
                    .layoutWeight(1)

                    SymbolGlyph($r('sys.symbol.chevron_right'))
                      .fontSize(16)
                      .fontColor([$r('sys.color.font_tertiary')])
                  }
                  .width('100%')
                  .padding({ left: Spacing.XS, right: Spacing.XS, top: Spacing.M, bottom: Spacing.M })
                }
                // 按压态：宽度先减 8vp（左右各留 4vp），四圆角；
                // 内层 padding 同步补 4，文字绝对位置不变。width('100%') 配 margin 会溢出，改用 calc。
                .width('calc(100% - 8vp)')
                .padding(0)
                .borderRadius(Radius.S)
                .backgroundColor(Color.Transparent)
                .onClick(() => {
                  this.settingsSheetShow = false;
                  if (entry.route === 'ThemeConfig') {
                    // 二级页统一压到主壳的全局路由栈上：这样它盖得住底栏，
                    // 不用每个页面自己开浮层（其余分组仍挂号）
                    const stack: NavPathStack | undefined = AppStorage.get<NavPathStack>('navStack');
                    if (stack !== undefined) {
                      stack.pushPath({ name: 'ThemeConfig' });
                      return;
                    }
                  }
                  if (this.openExit !== undefined) {
                    this.openExit(entry.route);
                  }
                  this.toast('演示版：目标页未接入（出口已挂号）');
                })

              }
              .width('100%')
            }, (entry: SettingsSheetEntry) => entry.route)
          }
          .width('100%')
          // 上下各留 4vp：与按压块左右留白同宽，首行/末行的高亮块与卡片同心
          .padding({ top: Spacing.XS, bottom: Spacing.XS })
          .backgroundColor($r('sys.color.comp_background_list_card'))
          .borderRadius(Radius.M)
          .clip(true)
        }
        .width('100%')
        .padding({ left: Spacing.L, right: Spacing.L, bottom: Spacing.XL })
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
      // 起始偏移：首屏卡片从标题栏下方开始（标题行 40 + 间距 16 + 状态栏）
      .contentStartOffset(Spacing.L + MIN_TOUCH_TARGET + Spacing.L)
    }
    .mode(NavigationMode.Stack)
    .hideBackButton(true)
    .hideToolBar(true)
    .titleMode(HdsNavigationTitleMode.MINI)
    .titleBar(this.sheetTitleBarOptions())
    // 模糊层与滚动源必须同层绑定，渐变模糊才会随滚动触发（官方要求）
    .bindToScrollable([this.sheetScroller])
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Transparent)
    .zIndex(20)
    .transition(TransitionEffect.OPACITY.animation({ duration: 200 }))
  }


  @Builder
  titleStack() {
    Column() {
      Row() {
        Text('我的')
          .fontSize(FontSize.TITLE_L)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
        // 设置入口：从「其它」组迁到右上角，做成书架页同款玻璃圆按钮（用户 m08285）
        Stack() {
          SymbolGlyph($r('sys.symbol.gearshape'))
            .fontSize(20)
            .fontColor([$r('sys.color.font_primary')])
        }
        .width(MIN_TOUCH_TARGET)
        .height(MIN_TOUCH_TARGET)
        .alignContent(Alignment.Center)
        .borderRadius(Radius.FULL)
        .systemMaterial(new uiMaterial.ImmersiveMaterial({
          style: uiMaterial.ImmersiveStyle.THIN,
          materialColor: Glass.MATERIAL_TINT,
          interactive: true,
          lightEffect: { color: Glass.LIGHT_COLOR }
        }))
        .onClick(() => {
          // 点齿轮打开设置浮窗，不再直接跳二级页（用户 m09171）
          this.settingsSheetShow = true;
        })
        .accessibilityText('设置')
      }
      .alignItems(VerticalAlign.Center)
      .width('100%')
      .height(MIN_TOUCH_TARGET)
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
      // FULL 模式下 titleBar 内容区从 y=0 开始排，标题行自己往下让开状态栏那一条
      .offset({ y: this.titleRowOffsetY() })
    }
    .width('100%')
    // 高度与 HDS 给 stackBuilder 的容器（MINI 56vp = 196px）一致，撑高会在容器里垂直居中、上溢
    .height(56)
  }

  /**
   * 组1：Web 服务卡片。
   * 上排名称+状态+开关，中缝一条分隔线，下排「文案 + › + 打开」（用户 m08138 定案）：
   * - 开启后不套淡蓝底框，只把站位文案换成具体地址，后面同样跟一个 ›
   * - 「打开」按钮纵向压扁（36 → 32vp，左右 padding 16 → 12）
   * 高度不再写死 120vp：加了分隔线后内容更高，按内容自适应；开/关两态行数一致，切换不会变形。
   */
  @Builder
  webServiceCard(group: MyPageGroup) {
    Column() {
      // 第一排：头像位 + 名称/状态 + 开关
      Row() {
        Stack() {
          Circle()
            .width(44)
            .height(44)
            .fill($r('sys.color.comp_emphasize_tertiary'))

          SymbolGlyph($r('sys.symbol.website'))
            .fontSize(22)
            .fontColor([$r('sys.color.brand')])
        }
        .width(44)
        .height(44)

        Column() {
          Text('Web 服务')
            .fontSize(FontSize.BODY)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(1)

          Text(this.webServiceState === 'on' ? '已开启 · 局域网可访问' : '功能未开启')
            .fontSize(FontSize.CAPTION)
            .fontColor($r('sys.color.font_tertiary'))
            .maxLines(1)
            .margin({ top: 2 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ left: Spacing.M })

        Toggle({ type: ToggleType.Switch, isOn: this.webServiceState === 'on' })
          .onChange((isOn: boolean) => {
            this.webServiceState = isOn ? 'on' : 'off';
          })
          .selectedColor($r('sys.color.brand'))
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      // 卡片 padding 收到 4vp 后，上排补回 12vp，图标/名称/toggle 的绝对位置不变
      .padding({ left: Spacing.L - Spacing.XS, right: Spacing.L - Spacing.XS })

      // 中缝分隔线：官方卡片上下两段之间有一条横线断开
      // 下边距 0，让第二排在「分隔线→卡片底」这段里精确居中（用户 m08422）
      Divider()
        .strokeWidth(0.5)
        .color($r('sys.color.comp_divider'))
        .margin({ top: Spacing.M, bottom: 0, left: Spacing.L - Spacing.XS, right: Spacing.L - Spacing.XS })

      // 第二排：文案 + › + 打开按钮（开/关结构一致，只是文案与配色不同）
      Row() {
        // 文案区同样用 Button 拿系统按压态：官方会员行按下时正是只有这块高亮，右侧按钮不高亮
        Button({ type: ButtonType.Normal, stateEffect: this.webServiceState === 'on' }) {
          Row({ space: Spacing.XS }) {
            Text(this.webServiceState === 'on' ? this.webServiceAddress : '开启后可在局域网内访问')
              .fontSize(FontSize.BODY_S)
              .fontColor(this.webServiceState === 'on' ? $r('sys.color.font_primary') : $r('sys.color.font_tertiary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)

            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(14)
              .fontColor([$r('sys.color.font_tertiary')])
          }
          .width('100%')
          .height('100%')
          .alignItems(VerticalAlign.Center)
        }
        .layoutWeight(1)
        .height(44)
        .padding({ left: Spacing.XS, right: Spacing.XS })
        .borderRadius(Radius.S)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          if (this.webServiceState === 'on') {
            this.copyAddress();
          }
        })
        .accessibilityText(this.webServiceState === 'on'
          ? `服务地址 ${this.webServiceAddress}，点击复制`
          : 'Web 服务未开启')

        Button({ type: ButtonType.Normal, stateEffect: this.webServiceState === 'on' }) {
          Text('打开')
            .fontSize(FontSize.CAPTION)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.webServiceState === 'on' ? Color.White : $r('sys.color.font_tertiary'))
        }
        .height(28)
        .padding({ left: Spacing.M, right: Spacing.M })
        .borderRadius(Radius.FULL)
        .backgroundColor(this.webServiceState === 'on'
          ? $r('sys.color.brand')
          : $r('sys.color.comp_emphasize_tertiary'))
        .enabled(this.webServiceState === 'on')
        .margin({ left: Spacing.M })
        .onClick(() => {
          if (this.webServiceState === 'on') {
            this.openBrowser();
          }
        })
        .accessibilityText(this.webServiceState === 'on' ? '在浏览器打开 Web 服务地址' : 'Web 服务未开启，打开不可用')
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      // 第二排四周都只留 4vp（所有卡片统一口径）；卡片 padding 已收到 4vp，
      // 这里只需补「分隔线→地址块」的 4vp。
      .padding({ top: Spacing.XS, bottom: 0 })
    }
    .width('100%')
    // 左右改 8vp：让第二排的按压块贴着「距卡片边框 8vp」的口径；
    // 上排（图标行）自己补 8vp 内边距把内容退回原来的 16vp 位置。
    .padding({ left: Spacing.XS, right: Spacing.XS, top: Spacing.L, bottom: Spacing.XS })
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(Radius.M)
    .onClick(() => {
      if (this.openExit !== undefined) {
        this.openExit('WebServiceSetting');
      }
    })
  }

  /**
   * 组2：网格卡。4 列（用户 m08138 要求与官方一致，3 列太空），
   * 组标题「规则」搬进卡片左上角加粗，不再单独占卡片外一行。
   */
  @Builder
  gridCard(group: MyPageGroup) {
    Column() {
      if (group.title.length > 0) {
        Text(group.title)
          .fontSize(FontSize.BODY)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .width('100%')
          .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M })
      }

      Grid() {
        ForEach(group.items, (item: MyPageItem) => {
          GridItem() {
            this.gridCell(item)
          }
        }, (item: MyPageItem) => item.id)
      }
      .columnsTemplate('1fr 1fr 1fr 1fr')
      // 格子横向间距与「格子到卡片左右边框的距离」取同一值（Spacing.S）→ 四列分布均匀
      // （用户 m08796：横向到边框间距一致）。纵向留 4vp 细缝，按压块之间不连成一片。
      .columnsGap(Spacing.XS)
      .rowsGap(Spacing.XS)
      .width('100%')
      .padding({ left: Spacing.XS, right: Spacing.XS, top: Spacing.XS, bottom: Spacing.XS })
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(Radius.M)
  }

  /**
   * 阅读记录卡：用户 m08331 要求把它从「其它」组迁出成独立卡片，
   * 放在「规则」与「其它」之间，版式仿官方（标题行带 ›，每条记录一行：
   * 小封面 + 书名 + 免费角标 + 读至第X章）。
   * 卡片名用「阅读记录」（用户 m08365 明确），不叫浏览历史。
   */
  @Builder
  historyCard() {
    Column() {
      // 标题行可点但**不给按压态**：官方浏览历史的标题行同样可点、无高亮（用户 m08704）。
      // 早前用 Button 包过，会把这一行撑高（Button 的内容尺寸约束与 Row 不同）。
      Row() {
        Text('阅读记录')
          .fontSize(FontSize.BODY)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)

        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(16)
          .fontColor([$r('sys.color.font_tertiary')])
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.S })
      .onClick(() => {
        if (this.openExit !== undefined) {
          this.openExit('ReadRecord');
        } else {
          this.toast('演示版：目标页未接入（出口已挂号）');
        }
      })

      ForEach(this.history, (item: BrowseHistoryItem, index: number) => {
        if (index > 0) {
          Divider()
            .strokeWidth(0.5)
            .color($r('sys.color.comp_divider'))
            // 分隔线从封面右侧起，与行列表卡同一口径
            .margin({ left: Spacing.L + 44 + Spacing.M, right: Spacing.L })
        }
        this.historyRow(item)
      }, (item: BrowseHistoryItem) => item.id)
    }
    .width('100%')
    // 卡片边缘留白与按压块左右一致（4vp），首/末行的按压高亮块才能与卡片同心
    .padding({ top: Spacing.XS, bottom: Spacing.XS })
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(Radius.M)
  }

  /** 阅读记录的一行：5:7 小封面 + 书名 + 免费角标 + 读至章节。
   *  双击/单点都要有按压态（用户 m08704：书籍卡片应该有按压态）。 */
  @Builder
  historyRow(item: BrowseHistoryItem) {
    Button({ type: ButtonType.Normal, stateEffect: true }) {
      Row() {
        BookCover({ title: item.bookTitle, bookId: item.id, coverWidth: 44, cornerRadius: 4 })

        Column({ space: Spacing.XS }) {
          Text(item.bookTitle)
            .fontSize(FontSize.BODY)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(1)

          Row({ space: Spacing.XS }) {
            Text(item.badge)
              .fontSize(10)
              .fontColor(Color.White)
              .backgroundColor($r('sys.color.warning'))
              .borderRadius(4)
              .padding({ left: Spacing.XS, right: Spacing.XS, top: 1, bottom: 1 })

            Text(item.progress)
              .fontSize(FontSize.CAPTION)
              .fontColor($r('sys.color.font_secondary'))
              .maxLines(1)
          }
          .alignItems(VerticalAlign.Center)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ left: Spacing.M })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('calc(100% - 8vp)')
    // 按压底四圆角、左右各离卡片边 4vp（用户 m09778：所有卡片统一 4vp 留白）；
    // 上下方向仍是整行，紧贴两条分隔线之间。内层 padding 同步补 4，内容绝对位置不变。
    .padding({ left: Spacing.L - Spacing.XS, right: Spacing.L - Spacing.XS, top: Spacing.S, bottom: Spacing.S })
    .borderRadius(Radius.S)
    .backgroundColor(Color.Transparent)
    .onClick(() => {
      if (this.openExit !== undefined) {
        this.openExit('BookDetail');
      }
      this.toast('演示版：目标页未接入（出口已挂号）');
    })
    .accessibilityGroup(true)
    .accessibilityText(`${item.bookTitle}，${item.progress}`)
  }

  /** 网格卡里的一个格子：图标在上、标题在下 */
  @Builder
  gridCell(item: MyPageItem) {
    // 全部用 Button 机制：按压态由系统 stateEffect 提供。
  // 之前误判「按压底左右各内缩 12px」，实为在圆角段（格子顶部 15px 处）取样，量到的收窄是圆角本身；
  // 格子中部实测与 GridItem 同宽（112..376），所以列间距设 0 就能做到左右贴合。
  Button({ type: ButtonType.Normal, stateEffect: true }) {
    Column({ space: Spacing.XS }) {
      SymbolGlyph($r(`sys.symbol.${item.iconSymbol}`))
        .fontSize(28)
        .fontColor([$r('sys.color.font_secondary')])

      Text(item.title)
        .fontSize(FontSize.CAPTION)
        .fontColor($r('sys.color.font_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
  .width('100%')
  .height(56)
  .padding(0)
  .borderRadius(Radius.M)
  .backgroundColor(Color.Transparent)
  .onClick(() => {
    this.navigate(item.id);
  })
  .accessibilityGroup(true)
  .accessibilityText(item.title)
  }

  /** 组3：行列表卡。一张整卡，行间分隔线从图标右侧开始。组标题不显示（用户 m08138）。 */
  @Builder
  rowListCard(group: MyPageGroup) {
    Column() {
      ForEach(group.items, (item: MyPageItem, index: number) => {
        this.rowItem(item, index === group.items.length - 1)
      }, (item: MyPageItem) => item.id)
    }
    .width('100%')
    // 上下各留 4vp：与行按压块的左右留白同宽，首行/末行按住时高亮块与卡片同心
    .padding({ top: Spacing.XS, bottom: Spacing.XS })
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(Radius.M)
  }

  /** 行列表卡里的一行。分隔线左端缩进到图标之后，与官方一致。 */
  @Builder
  rowItem(item: MyPageItem, isLast: boolean) {
    Column() {
      // 行也用 Button 拿系统按压态（官方列表行按下同样有叠色反馈）
      Button({ type: ButtonType.Normal, stateEffect: true }) {
        Row() {
          SymbolGlyph($r(`sys.symbol.${item.iconSymbol}`))
            .fontSize(22)
            .fontColor([$r('sys.color.font_secondary')])
            .margin({ right: Spacing.M })

          Text(item.title)
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(1)
            .layoutWeight(1)

          if (item.trailing === 'chevron') {
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(16)
              .fontColor([$r('sys.color.font_tertiary')])
          }
        }
        .width('100%')
        .height('100%')
        .alignItems(VerticalAlign.Center)
      }
      .width('calc(100% - 8vp)')
      .height(56)
      // 按压底四圆角、左右各离卡片边 4vp（用户 m09778：所有卡片统一 4vp 留白）；
      // 上下整行贴住两条分隔线之间。内层 padding 同步补 4，文字/图标绝对位置不变。
      // 注意：width('100%') 配 margin 会溢出吃掉 margin，必须用 calc 把宽度先减掉 8vp。
      .borderRadius(Radius.S)
      .padding({ left: Spacing.L - Spacing.XS, right: Spacing.L - Spacing.XS })
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        this.navigate(item.id);
      })

      // 分隔线：左端从图标右侧起（padding left = 16 + 图标 22 + 间距 12 = 50）
      if (!isLast) {
        Divider()
          .strokeWidth(0.5)
          .color($r('sys.color.comp_divider'))
          .margin({ left: 50, right: Spacing.L })
      }
    }
    .width('100%')
  }

  /** 14 行（含网格格子）的路由分派：退出行不走 openExit */
  private navigate(id: string): void {
    if (this.openExit === undefined) {
      return;
    }
    switch (id) {
      case 'web_service': this.openExit('WebServiceSetting'); break;
      case 'book_source': this.openExit('BookSourceList'); break;
      case 'replace_rule': this.openExit('ReplaceRuleList'); break;
      case 'txt_toc_rule': this.openExit('TxtTocRuleList'); break;
      case 'dict_rule': this.openExit('DictRuleList'); break;
      case 'tag_rule': this.openExit('HighlightTagRuleList'); break;
      case 'ai_chat': this.openExit('AiChat'); break;
      case 'settings': this.openExit('Settings'); break;
      case 'bookmark': this.openExit('AllBookmark'); break;
      case 'read_record': this.openExit('ReadRecord'); break;
      case 'cache_manage': this.openExit('BookCacheManage'); break;
      case 'file_manage': this.openExit('FileManage'); break;
      case 'about': this.openExit('About'); break;
      case 'exit': this.toast('演示版不退出应用'); break;
      default: break;
    }
  }

  /** 复制服务地址到剪贴板 */
  private copyAddress(): void {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, `http://${this.webServiceAddress}`);
      pasteboard.getSystemPasteboard().setData(data).then(() => {
        this.toast('地址已复制');
      }).catch((err: Error) => {
        console.warn('[MyPage] copyAddress failed: ' + JSON.stringify(err));
        this.toast('复制失败');
      });
    } catch (e) {
      console.warn('[MyPage] copyAddress threw: ' + JSON.stringify(e));
      this.toast('复制失败');
    }
  }

  /** 用浏览器打开服务地址（走出口，交给上层接 Web 容器） */
  private openBrowser(): void {
    if (this.openExit !== undefined) {
      this.openExit('OpenUrl');
      return;
    }
    this.toast('演示版：目标页未接入（出口已挂号）');
  }

  private toast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message, duration: 1500 });
    } catch (e) {
      console.warn('[MyPage] toast failed: ' + JSON.stringify(e));
    }
  }
}
/**
 * 外观（主题设置）二级页。
 *
 * 信息架构对齐上游 `legado-with-MD3/app/src/main/java/io/legado/app/ui/config/themeConfig/ThemeConfigScreen.kt`
 * （六组：主题模式 / 主界面 / 书籍详情页 / 护眼模式 / 模糊效果 / 容器设置，含各项说明文案）。
 * 设计语言照本项目的书架页、我的页与设置浮窗：
 * - HdsNavigation FULL 模式 + ignoreLayoutSafeArea 真沉浸（标题行让开状态栏）
 * - 顶栏 IMMERSIVE_GRADIENT_BLUR 渐变模糊（blurRadius 13、maskExtraHeight 20）
 * - 分组卡片圆角 Radius.M、组名在卡片内左上角（同「我的」页规则卡）
 * - 行用 Button 的 stateEffect 拿系统按压态，按压块四周留 4vp（calc(100% - 8vp) + 卡片 4vp padding）
 *
 * 本轮只做一级界面：开关与滑块真实可用（本地状态），选择器与跳转项一律走 openExit 挂号。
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
import { uiMaterial } from '@kit.ArkUI';
import { ConfigurationConstant, common } from '@kit.AbilityKit';
import { Spacing, Radius, FontSize, MIN_TOUCH_TARGET, Glass } from '../theme/Tokens';

/**
 * 一行设置的形态。对齐上游 legado-with-MD3 的三类交互：
 * - switch / slider：设置项自带控件（上游 SwitchSettingItem / SliderSettingItem）
 * - dropdown：点行弹出选择菜单（上游 DropdownListSettingItem，ListSettingItem.kt:19-87）
 * - sheet：点行打开半模态浮窗（上游 ThemeConfigSheet，ThemeConfigContract.kt:18-26）
 * - time：点行打开时间选择对话框（上游 ThemeConfigDialog.TimePicker，TimePickerDialog.kt:37-69）
 * - color：点行打开颜色选择浮窗（上游 ColorPickerSheet.kt:51-163）
 */
interface ThemeRowSpec {
  title: string;
  desc?: string;
  kind: string;
  /** 状态键：开关、滑块、下拉、时间、颜色都靠它读写本地状态 */
  key: string;
  /** sheet 行打开哪个浮窗 */
  route?: string;
  /** dropdown 行的候选项（显示文案与取值相同） */
  options?: string[];
  min?: number;
  max?: number;
  step?: number;
}

const DARK_MODE_OPTIONS: string[] = ['跟随系统', '浅色', '深色'];

/** 主题风格候选：对齐上游 R.array.composeEngine（Material Design / Miuix） */
const ENGINE_OPTIONS: string[] = ['Material Design', 'Miuix'];

/** 导航布局候选：对齐上游 R.array.tabletInterface */
const TABLET_INTERFACE_OPTIONS: string[] = ['自动', '侧栏导航（空间足够时）', '横向窗口使用侧栏', '底部导航'];

/** 多栏布局候选：对齐上游 R.array.multi_pane_layout_entries（values/multi_pane.xml:8-13） */
const MULTI_PANE_OPTIONS: string[] = ['自动（宽窗口）', '横屏开启（宽窗口）', '始终开启（空间足够时）', '关闭'];

/** 封面背景候选：对齐上游 R.array.book_info_background_blur_entries */
const COVER_BG_OPTIONS: string[] = ['关闭模糊封面', '开启模糊封面', '不显示背景封面'];

/** 顶栏按钮风格：对齐上游 R.array.top_bar_button_style */
const TOP_BAR_STYLE_OPTIONS: string[] = ['普通', '填充', '描边', '半透明', '液态玻璃'];

/** 导航标签模式：对齐上游 R.array.label_vis_mode */
const LABEL_VIS_OPTIONS: string[] = ['自动', '选中时显示', '常驻', '不显示'];

/** 默认主页候选：对齐上游 visibleItems 的 label */
const HOME_OPTIONS: string[] = ['书架', '发现', '订阅', '我的'];

/** 字体排序：对齐上游 FontSort 枚举（FontSelectGrid.kt:139-146） */
const FONT_SORT_OPTIONS: string[] = ['名称升序', '名称降序', '大小升序', '大小降序', '时间升序', '时间降序'];

/** mock 字体列表（真实实现应扫描用户选择的字体文件夹） */
const MOCK_FONTS: string[] = ['思源宋体', '思源黑体', '汉仪旗黑', '方正悠黑', '霞鹜文楷', '站酷快乐体'];

/** 调色板：上游 ColorPalette(rows=8, hueColumns=12) 的等价物，取 8×12 的色相/明度网格 */
const COLOR_PALETTE_ROWS: string[][] = [
  ['#FF0000', '#FF3300', '#FF6600', '#FF9900', '#FFCC00', '#FFFF00', '#CCFF00', '#99FF00', '#66FF00', '#33FF00', '#00FF00', '#00FF33'],
  ['#00FF66', '#00FF99', '#00FFCC', '#00FFFF', '#00CCFF', '#0099FF', '#0066FF', '#0033FF', '#0000FF', '#3300FF', '#6600FF', '#9900FF'],
  ['#CC00FF', '#FF00FF', '#FF00CC', '#FF0099', '#FF0066', '#FF0033', '#8B0000', '#8B4500', '#8B8B00', '#458B00', '#008B00', '#008B45'],
  ['#008B8B', '#00458B', '#00008B', '#45008B', '#8B008B', '#8B0045', '#FFFFFF', '#E0E0E0', '#C0C0C0', '#A0A0A0', '#808080', '#606060'],
  ['#404040', '#202020', '#000000', '#FFE4E1', '#FFDAB9', '#FFFACD', '#F0FFF0', '#E0FFFF', '#F0F8FF', '#E6E6FA', '#FFE4E6', '#F5F5F5'],
  ['#800000', '#804000', '#808000', '#408000', '#008000', '#008040', '#008080', '#004080', '#000080', '#400080', '#800080', '#800040'],
  ['#FF9999', '#FFCC99', '#FFFF99', '#CCFF99', '#99FF99', '#99FFCC', '#99FFFF', '#99CCFF', '#9999FF', '#CC99FF', '#FF99FF', '#FF99CC'],
  ['#660000', '#663300', '#666600', '#336600', '#006600', '#006633', '#006666', '#003366', '#000066', '#330066', '#660066', '#660033']
];

const G_THEME: ThemeRowSpec[] = [
  { title: '纯黑深色模式', kind: 'switch', key: 'pureBlack' },
  { title: '主题风格', kind: 'dropdown', key: 'engine', options: ENGINE_OPTIONS },
  { title: '自定义主题色', desc: '为控件使用自定义主题配色', kind: 'switch', key: 'customColor' },
  { title: '字体设置', kind: 'sheet', key: 'fontSetting', route: 'Font' },
  { title: '字体大小', kind: 'slider', key: 'fontScale', min: 80, max: 140, step: 5 },
  { title: '主题管理', desc: '管理、导入导出完整主题包', kind: 'nav', key: 'themeManage', route: 'ThemeManage' },
  { title: '背景图片', desc: '日间/夜间背景图与背景虚化', kind: 'sheet', key: 'backgroundImage', route: 'BackgroundImageApp' }
];

const G_MAIN: ThemeRowSpec[] = [
  { title: '首页与导航', desc: '配置首页、发现、订阅、默认主页和导航栏图标', kind: 'sheet', key: 'mainNav', route: 'MainNavigation' },
  { title: '显示状态栏', kind: 'switch', key: 'showStatusBar' },
  { title: '启用滑动时动画', kind: 'switch', key: 'swipeAnimation' },
  { title: '顶栏与底栏', desc: '配置顶栏按钮与底部导航栏', kind: 'sheet', key: 'topBottomBar', route: 'TopBottomBar' },
  { title: '导航布局', kind: 'dropdown', key: 'tabletInterface', options: TABLET_INTERFACE_OPTIONS },
  { title: '多栏布局', kind: 'dropdown', key: 'multiPane', options: MULTI_PANE_OPTIONS }
];

const G_BOOK_INFO: ThemeRowSpec[] = [
  { title: '界面颜色跟随封面取色', desc: '仅在显示背景封面时生效', kind: 'switch', key: 'followCoverColor' },
  { title: '网络封面背景设置', kind: 'dropdown', key: 'networkCoverBg', options: COVER_BG_OPTIONS },
  { title: '默认封面背景设置', kind: 'dropdown', key: 'defaultCoverBg', options: COVER_BG_OPTIONS },
  {
    title: '无关联规则时按作者搜索',
    desc: '书源未配置关联书籍规则时，用当前书源搜索作者名，把作者的其它作品显示为关联书籍',
    kind: 'switch',
    key: 'authorSearchFallback'
  }
];

const G_EYE: ThemeRowSpec[] = [
  { title: '启用护眼模式', desc: '使用暖色调降低蓝光', kind: 'switch', key: 'eyeProtection' },
  { title: '深色模式时自动开启', desc: '跟随阅读界面的深色/浅色模式自动切换', kind: 'switch', key: 'eyeAutoNight' },
  { title: '色温', kind: 'slider', key: 'colorTemperature', min: 0, max: 100, step: 1 },
  { title: '定时开启', desc: '仅在设定的时间段内生效', kind: 'switch', key: 'eyeSchedule' },
  { title: '开始时间', kind: 'time', key: 'eyeStartTime' },
  { title: '结束时间', kind: 'time', key: 'eyeEndTime' }
];

const G_BLUR: ThemeRowSpec[] = [
  { title: '启用控件模糊', kind: 'switch', key: 'blurEnabled' },
  { title: '启用渐变模糊', kind: 'switch', key: 'progressiveBlur' }
];

const G_CONTAINER: ThemeRowSpec[] = [
  { title: '容器背景图', desc: '大容器和项目分别使用独立的日间/夜间图片', kind: 'switch', key: 'containerBgImage' },
  { title: '大容器背景图片', kind: 'sheet', key: 'largeContainerBg', route: 'BackgroundImageLarge' },
  { title: '项目背景图片', kind: 'sheet', key: 'itemBg', route: 'BackgroundImageItem' },
  { title: '容器背景不透明度', kind: 'slider', key: 'containerOpacity', min: 0, max: 100, step: 1 },
  { title: '关闭设置分组圆角', desc: '让设置分组使用直角外轮廓', kind: 'switch', key: 'disableGroupRadius' },
  { title: '覆盖卡片圆角', desc: '关闭时保留各卡片的默认值', kind: 'switch', key: 'overrideCardRadius' },
  { title: '卡片圆角', kind: 'slider', key: 'cardRadius', min: 0, max: 40, step: 1 },
  { title: '覆盖卡片边框', desc: '关闭时保留各卡片的默认值', kind: 'switch', key: 'overrideCardBorder' },
  { title: '边框粗细', kind: 'slider', key: 'cardBorderWidth', min: 0, max: 5, step: 1 },
  { title: '日间卡片边框颜色', kind: 'color', key: 'borderColorDay' },
  { title: '夜间卡片边框颜色', kind: 'color', key: 'borderColorNight' },
  { title: '显示分隔线', kind: 'switch', key: 'showDivider' },
  { title: '分割线粗细', kind: 'slider', key: 'dividerWidth', min: 0, max: 5, step: 1 },
  { title: '分割线长度', kind: 'slider', key: 'dividerLength', min: 30, max: 100, step: 1 },
  { title: '分隔线颜色', kind: 'color', key: 'dividerColor' }
];

@Component
export struct ThemeConfigPage {
  /** 返回上一级（我的页） */
  onBack?: () => void = undefined;
  /** 出口回调：所有导航统一走这里 */
  openExit?: (route: string) => void = undefined;

  @StorageProp('safeAreaTop') safeAreaTop: number = 0;

  // ---- 主题模式 ----
  // 主题模式三选：独立成顶部的玻璃条（用户 m10061/m10075），不再放在主题模式卡里
  /** 深色模式条当前选择：0 跟随系统 / 1 浅色 / 2 深色 */
  @StorageLink('themeModeIndex') themeModeIndex: number = 0;
  @State pureBlack: boolean = true;
  @State customColor: boolean = false;
  @State fontScale: number = 100;
  /** 主题风格：对齐上游 R.array.composeEngine */
  @State engine: string = 'Material Design';

  // ---- 主界面 ----
  @State showStatusBar: boolean = true;
  @State swipeAnimation: boolean = true;
  /** 导航布局：对齐上游 R.array.tabletInterface */
  @State tabletInterface: string = '自动';
  /** 多栏布局：对齐上游 R.array.multi_pane_layout_entries */
  @State multiPane: string = '自动（宽窗口）';

  // ---- 书籍详情页 ----
  @State followCoverColor: boolean = true;
  @State authorSearchFallback: boolean = false;
  /** 网络封面背景：对齐上游 R.array.book_info_background_blur_entries */
  @State networkCoverBg: string = '关闭模糊封面';
  /** 默认封面背景：同上 */
  @State defaultCoverBg: string = '不显示背景封面';

  // ---- 护眼模式 ----
  @State eyeProtection: boolean = false;
  @State eyeAutoNight: boolean = false;
  @State colorTemperature: number = 50;
  @State eyeSchedule: boolean = false;
  /** 定时开启的起止时间，格式 HH:mm（对齐上游 TimePickerDialog.kt:16-17） */
  @State eyeStartTime: string = '22:00';
  @State eyeEndTime: string = '07:00';

  // ---- 模糊效果 ----
  @State blurEnabled: boolean = true;
  @State progressiveBlur: boolean = true;

  // ---- 容器设置 ----
  @State containerBgImage: boolean = false;
  @State containerOpacity: number = 100;
  @State disableGroupRadius: boolean = false;
  @State overrideCardRadius: boolean = false;
  @State cardRadius: number = 12;
  @State overrideCardBorder: boolean = false;
  @State cardBorderWidth: number = 1;
  @State showDivider: boolean = true;
  @State dividerWidth: number = 1;
  @State dividerLength: number = 100;
  /** 三个颜色项：ARGB 整数，0 表示未选择（对齐上游 theme.itemDividerColor != 0 判定） */
  @State borderColorDay: number = 0;
  @State borderColorNight: number = 0;
  @State dividerColor: number = 0;

  // ---- 浮层状态：按上游 ThemeConfigContract 的三类形态分流 ----
  /** 当前打开的半模态浮窗标识（Font / BackgroundImageApp / MainNavigation / TopBottomBar / ...） */
  @State activeSheet: string = '';
  @State sheetShow: boolean = false;
  /** 当前打开的下拉菜单：行 key 与候选项（菜单挂在行按钮的 bindMenu 上） */
  @State activeDropdownKey: string = '';
  @State activeDropdownOptions: string[] = [];
  @State dropdownShow: boolean = false;

  /** 当前打开的颜色选择浮窗对应的颜色项 key */
  @State activeColorKey: string = '';
  /** 颜色浮窗里的十六进制输入缓冲（#AARRGGBB 大写，对齐上游 asHexColorString） */
  @State colorHexInput: string = '';

  // ---- 浮窗内部状态（对齐上游各 Sheet 的字段）----
  /** 背景图片浮窗：日间/夜间是否已有图（mock 无真实图片，用「已选/未选」占位） */
  @State bgImageDay: boolean = false;
  @State bgImageNight: boolean = false;
  /** App 型浮窗的背景虚化、容器型浮窗的透明度（上游 BackgroundImageManageSheet.kt:100-136） */
  @State bgBlurDay: number = 0;
  @State bgBlurNight: number = 0;
  @State bgOpacityDay: number = 100;
  @State bgOpacityNight: number = 100;
  /** 首页与导航浮窗：默认主页、导航标签模式（上游 MainNavigationSettingsSheet.kt:87-195） */
  @State defaultHome: string = '书架';
  @State labelVisMode: string = '自动';
  /** 顶栏与底栏浮窗：对齐上游 TopBottomBarSettingsSheet.kt:36-176 */
  @State useFlexibleTopBar: boolean = true;
  @State topBarButtonStyle: string = '普通';
  @State mergeTopBarActions: boolean = false;
  @State showBottomNav: boolean = true;
  @State floatingBottomBar: boolean = true;
  @State liquidGlass: boolean = true;
  @State lensRadius: number = 24;
  @State topBarBlurRadius: number = 24;
  @State bottomBarBlurRadius: number = 8;
  @State topBarBlurAlpha: number = 73;
  @State bottomBarBlurAlpha: number = 40;
  /** 字体浮窗：搜索词与排序（上游 FontSelectGrid.kt:99-168） */
  @State fontQuery: string = '';
  @State fontSortIndex: number = 0;

  /** 内容起始偏移：首屏内容从标题栏下方开始 */
  private topAreaHeight: number = 88;
  private scroller: Scroller = new Scroller();

  /**
   * 标题行纵向位置：在「状态栏下沿 → 首个卡片上沿」之间垂直居中。
   * 与「我的」页同一口径：cardTop = topAreaHeight + Spacing.L，返回按钮高 40vp。
   */
  private titleRowOffsetY(): number {
    const cardTop: number = this.topAreaHeight + Spacing.L;
    const avail: number = cardTop - this.safeAreaTop;
    return this.safeAreaTop + (avail - MIN_TOUCH_TARGET) / 2;
  }

  build() {
    HdsNavigation() {
      Scroll(this.scroller) {
        Column() {
          // 「主题模式」作为画布上的分组标题（用户要求：不画卡片，直接放画布上，位于三选条上方）
          Text('主题模式')
            .fontSize(FontSize.BODY)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('sys.color.font_primary'))
            .width('100%')
            .textAlign(TextAlign.Center)
            .margin({ bottom: Spacing.S })
          // 主题模式三选条：与卡片同一画布，随内容一起滚动
          this.darkModeBar();
          // 这张卡片不再重复组名（组名已经上移到三选条上方）
          this.groupCard('主题模式', G_THEME, false);
          this.groupCard('主界面', G_MAIN);
          this.groupCard('书籍详情页', G_BOOK_INFO);
          this.groupCard('护眼模式', G_EYE);
          this.groupCard('模糊效果', G_BLUR);
          this.groupCard('容器设置', G_CONTAINER);
          this.resetRow();
        }
        .width('100%')
        .padding({ left: Spacing.L, right: Spacing.L, top: 0, bottom: Spacing.XXL })
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
      .contentStartOffset(this.topAreaHeight + Spacing.L)
    }
    .mode(NavigationMode.Stack)
    .hideBackButton(true)
    .hideToolBar(true)
    .titleMode(HdsNavigationTitleMode.FULL)
    .titleBar(this.titleBarOptions())
    // 模糊层与滚动源必须同层绑定，渐变模糊才会随滚动触发（官方要求）
    .bindToScrollable([this.scroller])
    // 真沉浸式：布局扩到状态栏/手势条之下
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_primary'))
    // 半模态浮窗：与我的页设置浮窗同款形态，标题自绘（上游各 Sheet 都用 AppModalBottomSheet）
    .bindSheet($$this.sheetShow, this.sheetBody(), {
      height: SheetSize.MEDIUM,
      detents: [SheetSize.MEDIUM, SheetSize.LARGE],
      showClose: false,
      dragBar: true,
      backgroundColor: this.sheetBackground(),
      onDisappear: () => {
        this.sheetShow = false;
      }
    })
  }

  /** 浮窗外壳：标题 + 内容（关闭按钮对齐我的页设置浮窗的自绘玻璃圆） */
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
        .alignContent(Alignment.Center)
        .borderRadius(Radius.FULL)
        .systemMaterial(new uiMaterial.ImmersiveMaterial({
          style: uiMaterial.ImmersiveStyle.THIN,
          materialColor: Glass.MATERIAL_TINT,
          interactive: true,
          lightEffect: { color: Glass.LIGHT_COLOR }
        }))
        .onClick(() => {
          this.sheetShow = false;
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
    .height('100%')
  }

  /** 浮窗面板底色：跟着当前颜色模式走 */
  private sheetBackground(): ResourceColor {
    const host = this.getUIContext().getHostContext();
    let isDark: boolean = true;
    if (host !== undefined) {
      const abilityCtx = host as common.UIAbilityContext;
      isDark = abilityCtx.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    }
    return isDark ? '#202020' : '#F1F3F5';
  }

  /** 顶栏：与我的页同款沉浸渐变模糊 */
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

  /** 标题行：返回玻璃圆 + 页面名 */
  @Builder
  titleStack() {
    Column() {
      Row() {
        // 返回：与「我的」页设置按钮同款玻璃圆，只是换成左箭头
        Stack() {
          SymbolGlyph($r('sys.symbol.chevron_left'))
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
          this.back();
        })
        .accessibilityText('返回')

        Text('外观')
          .fontSize(FontSize.TITLE_L)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
          .margin({ left: Spacing.M })
      }
      .alignItems(VerticalAlign.Center)
      .width('100%')
      .height(MIN_TOUCH_TARGET)
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
      // FULL 模式下 titleBar 内容区从 y=0 开始排，标题行自己往下让开状态栏
      .offset({ y: this.titleRowOffsetY() })
    }
    .width('100%')
    // 高度与 HDS 给 stackBuilder 的容器一致，撑高会在 196px 容器里垂直居中、上溢
    .height(56)
  }

  /**
   * 主题模式条：像书架页分组栏那样的玻璃胶囊托盘，里面固定三个选项（不滚动）。
   * 玻璃参数与顶栏的玻璃圆按钮同一套（THIN + 0% 白 + interactive + lightEffect）。
   */
  @Builder
  darkModeBar() {
    // 内容区挂材质的绕法（实测有效）：用 Toggle(Button 型) 当「看不见的画布」，
    // 它属于按钮与选择类组件，页面内全部区域都能生效；材质画在承载层上，内容叠在它上面。
    // 五条缺一不可：matchParent 尺寸、与外壳一致的圆角、显式透明底色、
    // 不参与交互/无障碍、systemMaterial 走 attributeModifier 放在所有样式之后。
    Stack() {
      Toggle({ type: ToggleType.Button, isOn: false })
        .width(LayoutPolicy.matchParent)
        .height(LayoutPolicy.matchParent)
        .borderRadius(Radius.FULL)
        .backgroundColor(Color.Transparent)
        .enabled(false)
        .focusable(false)
        .accessibilityLevel('no')
        .hitTestBehavior(HitTestMode.None)
        .attributeModifier({
          applyNormalAttribute: (instance: ToggleAttribute): void => {
            instance.systemMaterial(new uiMaterial.ImmersiveMaterial({
              style: uiMaterial.ImmersiveStyle.THIN,
              materialColor: Glass.MATERIAL_TINT,
              interactive: true,
              lightEffect: { color: Glass.LIGHT_COLOR }
            }));
          }
        })
      Row() {
        ForEach(DARK_MODE_OPTIONS, (opt: string, index: number) => {
          Text(opt)
            .fontSize(FontSize.BODY_S)
            .fontColor(index === this.themeModeIndex ? $r('sys.color.font_primary') : $r('sys.color.font_secondary'))
            .fontWeight(index === this.themeModeIndex ? FontWeight.Medium : FontWeight.Normal)
            .textAlign(TextAlign.Center)
            .height(36)
            .layoutWeight(1)
            .borderRadius(Radius.FULL)
            .backgroundColor(index === this.themeModeIndex ? $r('sys.color.comp_emphasize_secondary') : Color.Transparent)
            .onClick(() => {
              this.applyThemeMode(index);
            })
        }, (opt: string) => opt)
      }
      .width('100%')
      .padding(4)
    }
    .width('100%')
    .height(44)
    .margin({ bottom: Spacing.S })
  }

  /**
   * 深色模式条的实际作用：改应用级颜色模式。
   * 走 ApplicationContext.setColorMode（API 11+，主线程调用），
   * 系统据此重新解析 sys.color.* 资源，整个应用（含五个 tab 与所有浮层）一起换。
   * 0=跟随系统（COLOR_MODE_NOT_SET）／1=浅色／2=深色。
   */
  private applyThemeMode(index: number): void {
    this.themeModeIndex = index;
    let mode: ConfigurationConstant.ColorMode = ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
    if (index === 1) {
      mode = ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT;
    } else if (index === 2) {
      mode = ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    }
    try {
      const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
      ctx.getApplicationContext().setColorMode(mode);
    } catch (e) {
      // 拿不到上下文时不装作成功
      this.toast('切换主题模式失败');
    }
  }

  /** 一组：卡片内左上角组名 + 各行 */
  @Builder
  groupCard(title: string, rows: ThemeRowSpec[], showTitle: boolean = true) {
    Column() {
      if (showTitle) {
        Text(title)
          .fontSize(FontSize.BODY)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .width('100%')
          .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.S })
      }

      ForEach(rows, (row: ThemeRowSpec, index: number) => {
        Column() {
          // 分隔线画在本行上方（首行不加），两端留出按压块的位置
          if (index > 0) {
            Divider()
              .strokeWidth(0.5)
              .color($r('sys.color.comp_divider'))
              .margin({ left: Spacing.L, right: Spacing.L })
          }
          if (row.kind === 'slider') {
            this.sliderRow(row);
          } else {
            this.tapRow(row);
          }
        }
        .width('100%')
      }, (row: ThemeRowSpec) => row.key)
    }
    .width('100%')
    // 上下 4vp：与按压块左右留白同宽，首/末行按住时高亮块与卡片同心
    .padding({ top: Spacing.XS, bottom: Spacing.XS })
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(Radius.M)
    .clip(true)
    // 卡间距 8vp：与「我的」页 Column({ space: Spacing.S }) 的卡间距一致
    .margin({ bottom: Spacing.S })
  }

  /** 开关行 / 下拉行 / 浮窗行 / 时间行 / 颜色行：整行可点，按压态用系统 stateEffect */
  @Builder
  tapRow(row: ThemeRowSpec) {
    Button({ type: ButtonType.Normal, stateEffect: true }) {
      Row() {
        Column() {
          Text(row.title)
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.font_primary'))
            .width('100%')

          if (row.desc !== undefined) {
            Text(row.desc)
              .fontSize(FontSize.CAPTION)
              .fontColor($r('sys.color.font_tertiary'))
              .width('100%')
              .margin({ top: 2 })
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        if (row.kind === 'switch') {
          Toggle({ type: ToggleType.Switch, isOn: this.isSwitchOn(row.key) })
            .selectedColor($r('sys.color.brand'))
            .onChange((isOn: boolean) => {
              this.setSwitch(row.key, isOn);
            })
        } else {
          // 颜色行右侧多一个圆形色块（对齐上游 ThemeConfigScreen.kt:715-729）
          if (row.kind === 'color') {
            Stack()
              .width(28)
              .height(28)
              .borderRadius(Radius.FULL)
              .backgroundColor(this.colorOf(row.key))
              .border({ width: 1, color: $r('sys.color.comp_divider') })
              .margin({ right: Spacing.XS })
          } else {
            if (this.rowValueText(row).length > 0) {
              Text(this.rowValueText(row))
                .fontSize(FontSize.BODY_S)
                .fontColor($r('sys.color.font_tertiary'))
                .maxLines(1)
            }
          }
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontSize(16)
            .fontColor([$r('sys.color.font_tertiary')])
            .margin({ left: Spacing.XS })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('calc(100% - 8vp)')
    // 按压块四圆角、左右各离卡片边 4vp；内层 padding 补足 4vp，文字绝对位置不变
    .padding({ left: Spacing.L - Spacing.XS, right: Spacing.L - Spacing.XS, top: Spacing.M, bottom: Spacing.M })
    .borderRadius(Radius.S)
    .backgroundColor(Color.Transparent)
    // 下拉行：点行由 onRowClick 把 dropdownShow 置真，菜单随 isShow 弹出；
    // 关闭时（点外部/选中）由 onDisappear 复位，否则下次点同一行不会再弹
    .bindMenu(this.dropdownShow && this.activeDropdownKey === row.key, this.dropdownMenuFor(row), {
      onDisappear: () => {
        this.dropdownShow = false;
      }
    })
    .onClick(() => {
      this.onRowClick(row);
    })
  }

  /**
   * 行点击分流：按上游 ThemeConfigContract 的形态分类走不同出口。
   * dropdown→弹出选择菜单；sheet→打开半模态浮窗；time→时间选择对话框；color→颜色选择浮窗。
   */
  private onRowClick(row: ThemeRowSpec): void {
    if (row.kind === 'dropdown') {
      this.showDropdown(row);
    } else if (row.kind === 'sheet') {
      this.activeSheet = row.route !== undefined ? row.route : '';
      this.sheetShow = this.activeSheet.length > 0;
    } else if (row.kind === 'time') {
      this.openTimePicker(row.key);
    } else if (row.kind === 'color') {
      // 颜色浮窗与其它浮窗共用一条 sheet 通道，避免两个 bindSheet 打架
      this.activeColorKey = row.key;
      const c: number = this.colorOf(row.key);
      this.colorHexInput = c === 0 ? '' : this.hexOf(c);
      this.activeSheet = 'ColorPicker';
      this.sheetShow = true;
    } else if (row.kind === 'nav' && row.route !== undefined) {
      this.exit(row.route);
    }
  }

  /** 下拉行右侧显示的当前值；颜色行与开关行不显示文本 */
  private rowValueText(row: ThemeRowSpec): string {
    if (row.kind === 'dropdown') {
      return this.dropdownValue(row.key);
    }
    if (row.kind === 'time') {
      return this.timeValue(row.key);
    }
    if (row.kind === 'color') {
      const c: number = this.colorOf(row.key);
      return c === 0 ? '点击选择' : this.hexOf(c);
    }
    return '';
  }

  /** 滑块行：标题 + 当前值在上一排，滑块单独占下一排（滑块自身不该触发整行点击） */
  @Builder
  sliderRow(row: ThemeRowSpec) {
    Column() {
      Row() {
        Column() {
          Text(row.title)
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.font_primary'))
            .width('100%')

          if (row.desc !== undefined) {
            Text(row.desc)
              .fontSize(FontSize.CAPTION)
              .fontColor($r('sys.color.font_tertiary'))
              .width('100%')
              .margin({ top: 2 })
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text(`${Math.round(this.sliderValue(row.key))}`)
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_tertiary'))
          .maxLines(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Slider({
        value: this.sliderValue(row.key),
        min: row.min,
        max: row.max,
        step: row.step,
        style: SliderStyle.OutSet
      })
        .width('100%')
        .showTips(false)
        .onChange((value: number) => {
          this.setSlider(row.key, value);
        })
        .margin({ top: Spacing.XS })
    }
    .width('100%')
    .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.M })
  }

  /** 底部「恢复默认」：整张卡一行 */
  @Builder
  resetRow() {
    Column() {
      Button({ type: ButtonType.Normal, stateEffect: true }) {
        Column() {
          Text('恢复默认主题配置')
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.warning'))
            .width('100%')
          Text('恢复外观页设置，不影响已保存主题和封面')
            .fontSize(FontSize.CAPTION)
            .fontColor($r('sys.color.font_tertiary'))
            .width('100%')
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start)
      }
      .width('calc(100% - 8vp)')
      .padding({ left: Spacing.L - Spacing.XS, right: Spacing.L - Spacing.XS, top: Spacing.M, bottom: Spacing.M })
      .borderRadius(Radius.S)
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        this.confirmReset();
      })
    }
    .width('100%')
    .padding({ top: Spacing.XS, bottom: Spacing.XS })
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(Radius.M)
    .clip(true)
  }

  /** 下拉行当前值 */
  private dropdownValue(key: string): string {
    switch (key) {
      case 'engine': return this.engine;
      case 'tabletInterface': return this.tabletInterface;
      case 'multiPane': return this.multiPane;
      case 'networkCoverBg': return this.networkCoverBg;
      case 'defaultCoverBg': return this.defaultCoverBg;
      default: return '';
    }
  }

  private setDropdownValue(key: string, value: string): void {
    switch (key) {
      case 'engine': this.engine = value; break;
      case 'tabletInterface': this.tabletInterface = value; break;
      case 'multiPane': this.multiPane = value; break;
      case 'networkCoverBg': this.networkCoverBg = value; break;
      case 'defaultCoverBg': this.defaultCoverBg = value; break;
      default: break;
    }
  }

  /** 时间行当前值（HH:mm） */
  private timeValue(key: string): string {
    switch (key) {
      case 'eyeStartTime': return this.eyeStartTime;
      case 'eyeEndTime': return this.eyeEndTime;
      default: return '';
    }
  }

  private setTimeValue(key: string, value: string): void {
    switch (key) {
      case 'eyeStartTime': this.eyeStartTime = value; break;
      case 'eyeEndTime': this.eyeEndTime = value; break;
      default: break;
    }
  }

  /** 颜色行当前值：ARGB 整数，0 = 未选择 */
  private colorOf(key: string): number {
    switch (key) {
      case 'borderColorDay': return this.borderColorDay;
      case 'borderColorNight': return this.borderColorNight;
      case 'dividerColor': return this.dividerColor;
      default: return 0;
    }
  }

  private setColorOf(key: string, argb: number): void {
    switch (key) {
      case 'borderColorDay': this.borderColorDay = argb; break;
      case 'borderColorNight': this.borderColorNight = argb; break;
      case 'dividerColor': this.dividerColor = argb; break;
      default: break;
    }
  }

  /** ARGB 整数 → #AARRGGBB 大写（对齐上游 asHexColorString） */
  private hexOf(argb: number): string {
    const hex: string = (argb >>> 0).toString(16).toUpperCase();
    return '#' + '00000000'.substring(0, 8 - hex.length) + hex;
  }

  /** 解析 #RGB / #RRGGBB / #AARRGGBB；6 位补 FF 前缀，非法返回 -1（对齐上游 parseHexColor） */
  private parseHex(text: string): number {
    let v: string = text.trim();
    if (v.startsWith('#')) {
      v = v.substring(1);
    }
    if (v.length === 6) {
      v = 'FF' + v;
    }
    if (v.length !== 8) {
      return -1;
    }
    for (let i = 0; i < v.length; i++) {
      const c: string = v.charAt(i).toUpperCase();
      const isDigit: boolean = c >= '0' && c <= '9';
      const isAlpha: boolean = c >= 'A' && c <= 'F';
      if (!isDigit && !isAlpha) {
        return -1;
      }
    }
    return parseInt(v, 16);
  }

  /**
   * 下拉行的选择菜单：对齐上游 DropdownListSettingItem（ListSettingItem.kt:19-87），
   * 选中项右侧带对勾（MenuItem.selected 由系统画）。
   * 只有 activeDropdownKey 匹配的那一行才会真正弹出，其余行 isShow 恒为 false。
   */
  @Builder
  dropdownMenuFor(row: ThemeRowSpec) {
    Menu() {
      ForEach(row.options !== undefined ? row.options : [], (opt: string) => {
        MenuItem({ content: opt })
          // selected 只标记状态，必须再开 selectIcon 系统才画出对勾
          .selected(opt === this.dropdownValue(row.key))
          .selectIcon(true)
          .onChange(() => {
            this.setDropdownValue(row.key, opt);
            this.dropdownShow = false;
          })
      }, (opt: string) => opt)
    }
    // 宽度跟随最长项，避免菜单被文字挤成窄条、右侧露出下层内容
    .width(240)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .borderRadius(Radius.M)
    .padding({ top: Spacing.XS, bottom: Spacing.XS })
  }

  /** 打开下拉菜单：记录当前行与候选项，菜单本体挂在 tapRow 的 bindMenu 上 */
  private showDropdown(row: ThemeRowSpec): void {
    this.activeDropdownKey = row.key;
    this.activeDropdownOptions = row.options !== undefined ? row.options : [];
    this.dropdownShow = this.activeDropdownOptions.length > 0;
  }

  /** 打开时间选择对话框（对齐上游 TimePickerDialog.kt:37-69：24 小时制、确定/取消） */
  private openTimePicker(key: string): void {
    const current: string = this.timeValue(key);
    const parts: string[] = current.split(':');
    const hour: number = parts.length === 2 ? parseInt(parts[0], 10) : 0;
    const minute: number = parts.length === 2 ? parseInt(parts[1], 10) : 0;
    const initial: Date = new Date();
    initial.setHours(isNaN(hour) ? 0 : hour, isNaN(minute) ? 0 : minute, 0, 0);
    this.getUIContext().showTimePickerDialog({
      selected: initial,
      useMilitaryTime: true,
      onAccept: (value: TimePickerResult) => {
        const h: number = value.hour !== undefined ? value.hour : 0;
        const m: number = value.minute !== undefined ? value.minute : 0;
        const hh: string = h < 10 ? '0' + h.toString() : h.toString();
        const mm: string = m < 10 ? '0' + m.toString() : m.toString();
        this.setTimeValue(key, hh + ':' + mm);
      }
    });
  }

  // ================= 半模态浮窗（对齐上游 ThemeConfigSheet 七种）=================

  /** 浮窗标题：按 target 决定（上游 BackgroundImageManageSheet.kt:60-70） */
  private sheetTitle(): string {
    if (this.activeSheet === 'BackgroundImageApp') {
      return '背景图片';
    }
    if (this.activeSheet === 'BackgroundImageLarge') {
      return '大容器背景图片';
    }
    if (this.activeSheet === 'BackgroundImageItem') {
      return '项目背景图片';
    }
    if (this.activeSheet === 'MainNavigation') {
      return '首页与导航';
    }
    if (this.activeSheet === 'TopBottomBar') {
      return '顶栏与底栏';
    }
    if (this.activeSheet === 'ColorPicker') {
      return '选择颜色';
    }
    if (this.activeSheet === 'Font') {
      return '字体设置';
    }
    return '设置';
  }

  @Builder
  sheetContent() {
    Column() {
      if (this.activeSheet === 'BackgroundImageApp' || this.activeSheet === 'BackgroundImageLarge'
        || this.activeSheet === 'BackgroundImageItem') {
        this.backgroundImageSheet();
      } else if (this.activeSheet === 'MainNavigation') {
        this.mainNavigationSheet();
      } else if (this.activeSheet === 'TopBottomBar') {
        this.topBottomBarSheet();
      } else if (this.activeSheet === 'ColorPicker') {
        this.colorPickerSheet();
      } else if (this.activeSheet === 'Font') {
        this.fontSelectSheet();
      }
    }
    .width('100%')
    .height('100%')
  }

  /** 背景图片浮窗：左右两个 1:1 图块 + 虚化/透明度滑块（上游 BackgroundImageManageSheet.kt:56-136） */
  @Builder
  backgroundImageSheet() {
    Scroll() {
      Column() {
        Row({ space: Spacing.M }) {
          this.bgImageTile('日间', true);
          this.bgImageTile('夜间', false);
        }
        .width('100%')
        .margin({ top: Spacing.M })

        // App 型是虚化，容器/项目型是不透明度
        if (this.activeSheet === 'BackgroundImageApp') {
          this.sheetSlider('日间背景图片虚化', this.bgBlurDay, 0, 100, (v: number) => {
            this.bgBlurDay = v;
          });
          this.sheetSlider('夜间背景图片虚化', this.bgBlurNight, 0, 100, (v: number) => {
            this.bgBlurNight = v;
          });
        } else {
          this.sheetSlider('大容器背景图透明度', this.bgOpacityDay, 0, 100, (v: number) => {
            this.bgOpacityDay = v;
          });
          this.sheetSlider('项目背景图透明度', this.bgOpacityNight, 0, 100, (v: number) => {
            this.bgOpacityNight = v;
          });
        }
      }
      .width('100%')
      .padding({ left: Spacing.L, right: Spacing.L, bottom: Spacing.XL })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  /** 单张背景图块：空态是加号占位（上游 BackgroundImageTile） */
  @Builder
  bgImageTile(label: string, isDay: boolean) {
    Column() {
      Text(label)
        .fontSize(FontSize.CAPTION)
        .fontColor($r('sys.color.font_secondary'))
        .margin({ bottom: Spacing.XS })
      Stack({ alignContent: Alignment.Center }) {
        if ((isDay && this.bgImageDay) || (!isDay && this.bgImageNight)) {
          Column()
            .width('100%')
            .height('100%')
            .backgroundColor($r('sys.color.comp_emphasize_secondary'))
          SymbolGlyph($r('sys.symbol.xmark'))
            .fontSize(20)
            .fontColor([$r('sys.color.font_primary')])
        } else {
          SymbolGlyph($r('sys.symbol.plus'))
            .fontSize(48)
            .fontColor([$r('sys.color.brand')])
        }
      }
      .width('100%')
      .aspectRatio(1)
      .borderRadius(Radius.M)
      .backgroundColor($r('sys.color.comp_background_tertiary'))
      .clip(true)
      .onClick(() => {
        if (isDay) {
          this.bgImageDay = !this.bgImageDay;
        } else {
          this.bgImageNight = !this.bgImageNight;
        }
      })
    }
    .layoutWeight(1)
  }

  /** 浮窗内的一行滑块：标题 + 数值 + 滑块 */
  @Builder
  sheetSlider(title: string, value: number, min: number, max: number, onChange: (v: number) => void) {
    Column() {
      Row() {
        Text(title)
          .fontSize(FontSize.BODY)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
        Text(value.toString())
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_tertiary'))
      }
      .width('100%')

      Slider({ value: value, min: min, max: max, step: 1, style: SliderStyle.OutSet })
        .width('100%')
        .selectedColor($r('sys.color.brand'))
        .onChange((v: number) => {
          onChange(Math.round(v));
        })
    }
    .width('100%')
    .margin({ top: Spacing.L })
  }

  /** 浮窗内的一行开关 */
  @Builder
  sheetSwitch(title: string, value: boolean, onChange: (v: boolean) => void) {
    Row() {
      Text(title)
        .fontSize(FontSize.BODY)
        .fontColor($r('sys.color.font_primary'))
        .layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: value })
        .selectedColor($r('sys.color.brand'))
        .onChange((isOn: boolean) => {
          onChange(isOn);
        })
    }
    .width('100%')
    .margin({ top: Spacing.M })
  }

  /** 浮窗内的一行下拉：点行弹菜单 */
  @Builder
  sheetDropdown(title: string, value: string, options: string[], onPick: (v: string) => void) {
    Row() {
      Text(title)
        .fontSize(FontSize.BODY)
        .fontColor($r('sys.color.font_primary'))
        .layoutWeight(1)
      Text(value)
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_tertiary'))
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(16)
        .fontColor([$r('sys.color.font_tertiary')])
        .margin({ left: Spacing.XS })
    }
    .width('100%')
    .margin({ top: Spacing.M })
    .bindMenu(options.map((opt: string): MenuElement => {
      return {
        value: opt,
        action: () => {
          onPick(opt);
        }
      };
    }))
  }

  /** 首页与导航浮窗（上游 MainNavigationSettingsSheet.kt:87-195） */
  @Builder
  mainNavigationSheet() {
    Scroll() {
      Column() {
        this.sheetDropdown('默认主页', this.defaultHome, HOME_OPTIONS, (v: string) => {
          this.defaultHome = v;
        });
        this.sheetDropdown('导航标签模式', this.labelVisMode, LABEL_VIS_OPTIONS, (v: string) => {
          this.labelVisMode = v;
        });
        Row() {
          Text('导航图标')
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.font_primary'))
            .layoutWeight(1)
          Text('默认')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_tertiary'))
          SymbolGlyph($r('sys.symbol.chevron_right'))
            .fontSize(16)
            .fontColor([$r('sys.color.font_tertiary')])
            .margin({ left: Spacing.XS })
        }
        .width('100%')
        .margin({ top: Spacing.M })

        // 可拖拽排序的导航项列表（上游 ReorderableSelectionItem）
        Column() {
          ForEach(HOME_OPTIONS, (item: string) => {
            Row() {
              SymbolGlyph($r('sys.symbol.dot_grid_2x2'))
                .fontSize(18)
                .fontColor([$r('sys.color.font_tertiary')])
                .margin({ right: Spacing.S })
              Text(item)
                .fontSize(FontSize.BODY)
                .fontColor($r('sys.color.font_primary'))
                .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: true })
                .selectedColor($r('sys.color.brand'))
            }
            .width('100%')
            .height(48)
          }, (item: string) => item)
        }
        .width('100%')
        .margin({ top: Spacing.M })
      }
      .width('100%')
      .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.XL })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  /** 顶栏与底栏浮窗（上游 TopBottomBarSettingsSheet.kt:36-176，含条件显示） */
  @Builder
  topBottomBarSheet() {
    Scroll() {
      Column() {
        this.sheetSwitch('使用弹性顶栏', this.useFlexibleTopBar, (v: boolean) => {
          this.useFlexibleTopBar = v;
        });
        this.sheetDropdown('顶栏按钮风格', this.topBarButtonStyle, TOP_BAR_STYLE_OPTIONS, (v: string) => {
          this.topBarButtonStyle = v;
        });
        // 非「普通」风格才显示合并项（上游同条件）
        if (this.topBarButtonStyle !== '普通') {
          this.sheetSwitch('合并顶栏操作', this.mergeTopBarActions, (v: boolean) => {
            this.mergeTopBarActions = v;
          });
        }
        this.sheetSwitch('显示底部导航栏', this.showBottomNav, (v: boolean) => {
          this.showBottomNav = v;
        });
        this.sheetSwitch('悬浮底栏', this.floatingBottomBar, (v: boolean) => {
          this.floatingBottomBar = v;
        });
        if (this.floatingBottomBar) {
          this.sheetSwitch('液态玻璃效果', this.liquidGlass, (v: boolean) => {
            this.liquidGlass = v;
          });
          this.sheetSlider('底栏透镜半径', this.lensRadius, 0, 50, (v: number) => {
            this.lensRadius = v;
          });
        }
        if (this.blurEnabled) {
          this.sheetSlider('顶栏模糊半径', this.topBarBlurRadius, 0, 30, (v: number) => {
            this.topBarBlurRadius = v;
          });
          this.sheetSlider('底栏模糊半径', this.bottomBarBlurRadius, 0, 10, (v: number) => {
            this.bottomBarBlurRadius = v;
          });
          this.sheetSlider('顶栏模糊透明度', this.topBarBlurAlpha, 0, 100, (v: number) => {
            this.topBarBlurAlpha = v;
          });
          this.sheetSlider('底栏模糊透明度', this.bottomBarBlurAlpha, 0, 100, (v: number) => {
            this.bottomBarBlurAlpha = v;
          });
        }
      }
      .width('100%')
      .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.XL })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  /** 颜色选择浮窗（上游 ColorPickerSheet.kt:51-163：调色板 + 十六进制输入 + 重置/保存） */
  @Builder
  colorPickerSheet() {
    Scroll() {
      Column() {
        // 调色板 8 行 × 12 列
        ForEach(COLOR_PALETTE_ROWS, (rowColors: string[]) => {
          Row({ space: 2 }) {
            ForEach(rowColors, (color: string) => {
              Column()
                .layoutWeight(1)
                .aspectRatio(1)
                .borderRadius(2)
                .backgroundColor(color)
                .onClick(() => {
                  const parsed: number = this.parseHex(color);
                  if (parsed >= 0) {
                    this.setColorOf(this.activeColorKey, parsed);
                    this.colorHexInput = this.hexOf(parsed);
                  }
                })
            }, (color: string) => color)
          }
          .width('100%')
        }, (rowColors: string[]) => rowColors[0])

        // 预览 + 十六进制输入
        Row({ space: Spacing.M }) {
          Stack()
            .width(40)
            .height(40)
            .borderRadius(Radius.S)
            .backgroundColor(this.parseHex(this.colorHexInput) >= 0
              ? this.parseHex(this.colorHexInput)
              : $r('sys.color.comp_background_tertiary'))
            .border({ width: 1, color: $r('sys.color.comp_divider') })
          TextInput({ text: this.colorHexInput, placeholder: '#AARRGGBB' })
            .layoutWeight(1)
            .height(40)
            .fontSize(FontSize.BODY_S)
            .onChange((v: string) => {
              this.colorHexInput = v;
            })
        }
        .width('100%')
        .margin({ top: Spacing.XL })

        // 重置 / 保存（上游 startAction / endAction）
        Row({ space: Spacing.M }) {
          Button('重置')
            .layoutWeight(1)
            .height(40)
            .backgroundColor($r('sys.color.comp_background_tertiary'))
            .fontColor($r('sys.color.font_primary'))
            .onClick(() => {
              this.setColorOf(this.activeColorKey, 0);
              this.colorHexInput = '';
              this.sheetShow = false;
            })
          Button('保存')
            .layoutWeight(1)
            .height(40)
            .backgroundColor($r('sys.color.brand'))
            .fontColor($r('sys.color.font_on_primary'))
            .enabled(this.parseHex(this.colorHexInput) >= 0)
            .onClick(() => {
              const parsed: number = this.parseHex(this.colorHexInput);
              if (parsed >= 0) {
                this.setColorOf(this.activeColorKey, parsed);
              }
              this.sheetShow = false;
            })
        }
        .width('100%')
        .margin({ top: Spacing.XL })
      }
      .width('100%')
      .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.XL })
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
  }

  /** 字体设置浮窗（上游 FontSelectSheet.kt:49-158 + FontSelectGrid.kt:99-168） */
  @Builder
  fontSelectSheet() {
    Column() {
      // 搜索栏 + 排序菜单
      Row({ space: Spacing.S }) {
        TextInput({ text: this.fontQuery, placeholder: '搜索字体' })
          .layoutWeight(1)
          .height(40)
          .fontSize(FontSize.BODY_S)
          .onChange((v: string) => {
            this.fontQuery = v;
          })
        SymbolGlyph($r('sys.symbol.list_bullet'))
          .fontSize(20)
          .fontColor([$r('sys.color.font_primary')])
          .bindMenu(FONT_SORT_OPTIONS.map((opt: string): MenuElement => {
            return {
              value: opt,
              action: () => {
                this.fontSortIndex = FONT_SORT_OPTIONS.indexOf(opt);
              }
            };
          }))
      }
      .width('100%')

      // 字体网格
      Grid() {
        ForEach(MOCK_FONTS.filter((f: string) => this.fontQuery.length === 0 || f.indexOf(this.fontQuery) >= 0),
          (font: string) => {
            GridItem() {
              Column() {
                Text(font)
                  .fontSize(FontSize.BODY)
                  .fontColor($r('sys.color.font_primary'))
                  .maxLines(1)
              }
              .width('100%')
              .height(64)
              .justifyContent(FlexAlign.Center)
              .borderRadius(Radius.M)
              .backgroundColor($r('sys.color.comp_background_tertiary'))
            }
          }, (font: string) => font)
      }
      .columnsTemplate('1fr 1fr 1fr')
      .columnsGap(Spacing.S)
      .rowsGap(Spacing.S)
      .width('100%')
      .layoutWeight(1)
      .margin({ top: Spacing.M })
    }
    .width('100%')
    .height('100%')
    .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.XL })
  }

  private isSwitchOn(key: string): boolean {
    switch (key) {
      case 'pureBlack': return this.pureBlack;
      case 'customColor': return this.customColor;
      case 'showStatusBar': return this.showStatusBar;
      case 'swipeAnimation': return this.swipeAnimation;
      case 'containerBgImage': return this.containerBgImage;
      case 'followCoverColor': return this.followCoverColor;
      case 'authorSearchFallback': return this.authorSearchFallback;
      case 'eyeProtection': return this.eyeProtection;
      case 'eyeAutoNight': return this.eyeAutoNight;
      case 'eyeSchedule': return this.eyeSchedule;
      case 'blurEnabled': return this.blurEnabled;
      case 'progressiveBlur': return this.progressiveBlur;
      case 'disableGroupRadius': return this.disableGroupRadius;
      case 'overrideCardRadius': return this.overrideCardRadius;
      case 'overrideCardBorder': return this.overrideCardBorder;
      case 'showDivider': return this.showDivider;
      default: return false;
    }
  }

  private setSwitch(key: string, isOn: boolean): void {
    switch (key) {
      case 'pureBlack': this.pureBlack = isOn; break;
      case 'customColor': this.customColor = isOn; break;
      case 'showStatusBar': this.showStatusBar = isOn; break;
      case 'swipeAnimation': this.swipeAnimation = isOn; break;
      case 'containerBgImage': this.containerBgImage = isOn; break;
      case 'followCoverColor': this.followCoverColor = isOn; break;
      case 'authorSearchFallback': this.authorSearchFallback = isOn; break;
      case 'eyeProtection': this.eyeProtection = isOn; break;
      case 'eyeAutoNight': this.eyeAutoNight = isOn; break;
      case 'eyeSchedule': this.eyeSchedule = isOn; break;
      case 'blurEnabled': this.blurEnabled = isOn; break;
      case 'progressiveBlur': this.progressiveBlur = isOn; break;
      case 'disableGroupRadius': this.disableGroupRadius = isOn; break;
      case 'overrideCardRadius': this.overrideCardRadius = isOn; break;
      case 'overrideCardBorder': this.overrideCardBorder = isOn; break;
      case 'showDivider': this.showDivider = isOn; break;
      default: break;
    }
  }

  private sliderValue(key: string): number {
    switch (key) {
      case 'fontScale': return this.fontScale;
      case 'colorTemperature': return this.colorTemperature;
      case 'containerOpacity': return this.containerOpacity;
      case 'cardRadius': return this.cardRadius;
      case 'cardBorderWidth': return this.cardBorderWidth;
      case 'dividerWidth': return this.dividerWidth;
      case 'dividerLength': return this.dividerLength;
      default: return 0;
    }
  }

  private setSlider(key: string, value: number): void {
    switch (key) {
      case 'fontScale': this.fontScale = value; break;
      case 'colorTemperature': this.colorTemperature = value; break;
      case 'containerOpacity': this.containerOpacity = value; break;
      case 'cardRadius': this.cardRadius = value; break;
      case 'cardBorderWidth': this.cardBorderWidth = value; break;
      case 'dividerWidth': this.dividerWidth = value; break;
      case 'dividerLength': this.dividerLength = value; break;
      default: break;
    }
  }

  /** 恢复默认前的确认对话框（上游 ResetDefaults 是 AlertDialog，不是直接执行） */
  private confirmReset(): void {
    this.getUIContext().showAlertDialog({
      title: '恢复默认主题配置',
      message: '将恢复外观页的全部设置为默认值，不影响已保存的主题与封面。',
      autoCancel: true,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '恢复',
        fontColor: $r('sys.color.warning'),
        action: () => {
          this.resetDefaults();
        }
      }
    });
  }

  /** 恢复默认：只重置本页的本地状态 */
  private resetDefaults(): void {
    this.pureBlack = true;
    this.customColor = false;
    this.fontScale = 100;
    this.showStatusBar = true;
    this.swipeAnimation = true;
    this.multiPane = '自动（宽窗口）';
    this.followCoverColor = true;
    this.authorSearchFallback = false;
    this.eyeProtection = false;
    this.eyeAutoNight = false;
    this.colorTemperature = 50;
    this.eyeSchedule = false;
    this.blurEnabled = true;
    this.progressiveBlur = true;
    this.containerOpacity = 100;
    this.disableGroupRadius = false;
    this.overrideCardRadius = false;
    this.cardRadius = 12;
    this.overrideCardBorder = false;
    this.cardBorderWidth = 1;
    this.showDivider = true;
    this.dividerWidth = 1;
    this.dividerLength = 100;
    this.toast('已恢复默认主题配置');
  }

  private back(): void {
    if (this.onBack !== undefined) {
      this.onBack();
      return;
    }
    // 没有外部回调时，自己从主壳的全局路由栈回退一层
    const stack: NavPathStack | undefined = AppStorage.get<NavPathStack>('navStack');
    if (stack !== undefined) {
      stack.pop();
    }
  }

  /** 出口统一走 openExit；未接导航栈时给真话 toast */
  private exit(route: string): void {
    if (this.openExit !== undefined) {
      this.openExit(route);
    } else {
      this.toast('演示版：目标页未接入（出口已挂号）');
    }
  }

  private toast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message, duration: 1500 });
    } catch (e) {
      console.warn('[ThemeConfigPage] toast failed: ' + JSON.stringify(e));
    }
  }
}
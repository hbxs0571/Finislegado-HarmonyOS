/**
 * 设计 Token。
 *
 * 分层原则：语义层（做什么用）在上，原始值在下。
 * 界面代码只许引用语义层，不许直接写 16 / 0.97 / 250 这类裸数字。
 *
 * 来源标注：
 * - H1/H2 = 华为 / OpenHarmony 官方文档
 * - H3    = 官方样例观察
 * - H4    = 本项目 House Style，不是官方标准，不要对外说成官方要求
 */

/** 间距阶梯。4 的倍数，8 为主力。H4 */
export class Spacing {
  static readonly XS: number = 4;
  static readonly S: number = 8;
  static readonly M: number = 12;
  static readonly L: number = 16;
  static readonly XL: number = 24;
  static readonly XXL: number = 32;
  /** 页面左右安全边距。H4 */
  static readonly PAGE: number = 16;
  /** 底部 Tab 栏让位高度（含安全区留白）。H4 */
  static readonly TAB_BAR: number = 56;
  /** 滚动内容区底部留白：让最后一行越过悬浮胶囊栏。T10 任务书 4.1「内容区底部 120」。 */
  static readonly SCROLL_BOTTOM: number = 120;
}

/** 圆角。卡片 16、控件 12、胶囊全圆。H4 */
export class Radius {
  static readonly S: number = 8;
  static readonly M: number = 12;
  static readonly L: number = 16;
  static readonly XL: number = 24;
  static readonly FULL: number = 999;
}

/** 字号阶梯，跟随系统字体缩放。H4 */
export class FontSize {
  static readonly CAPTION: number = 12;
  static readonly BODY_S: number = 14;
  static readonly BODY: number = 16;
  static readonly TITLE_S: number = 18;
  static readonly TITLE: number = 22;
  static readonly TITLE_L: number = 28;
}

/**
 * 语义色。优先用系统颜色资源，保证跟随深浅色与主题。
 * 只有系统没有的语义才自己定义，并在这里写清楚为什么。
 */
export class Palette {
  /** 页面底色 */
  static readonly BACKGROUND: Resource = $r('sys.color.background_primary');
  /** 卡片、浮层底色 */
  static readonly SURFACE: Resource = $r('sys.color.background_secondary');
  /** 正文文字 */
  static readonly TEXT: Resource = $r('sys.color.font_primary');
  /** 次要文字（作者、时间、计数） */
  static readonly TEXT_SECONDARY: Resource = $r('sys.color.font_secondary');
  /** 弱化文字（占位、禁用） */
  static readonly TEXT_TERTIARY: Resource = $r('sys.color.font_tertiary');
  /** 品牌强调色，用于选中态、进度条 */
  static readonly ACCENT: Resource = $r('sys.color.brand');
  /** 分隔线 */
  static readonly DIVIDER: Resource = $r('sys.color.comp_divider');
}

/**
 * 动效时长与曲线。
 * 数值取自 OpenHarmony 公开设计参考（H2），不是强制值。
 * 偏离时要能解释复杂度、距离、频率。
 */
export class Motion {
  /** 简单颜色变化 ~100ms */
  static readonly INSTANT: number = 100;
  /** 局部列表变化 ~200ms */
  static readonly LOCAL: number = 200;
  /** 短距离运动 ~250ms */
  static readonly SHORT: number = 250;
  /** 长距离或全屏 ~350ms */
  static readonly FULL: number = 350;
  /** 顶层页签横移时长。H3 样例观察 */
  static readonly TAB_SWITCH: number = 320;
}

/** 封面占位色板。无封面图时用 id 派生的稳定底色。H4 */
export class CoverColors {
  static readonly PALETTE: string[] = [
    '#5B7C99', '#7C6A99', '#996A7C', '#997F6A',
    '#6A997C', '#6A7C99', '#8C6A99', '#99766A',
    '#4F7A6B', '#7A5C4F', '#4F5C7A', '#6B4F7A'
  ];
}

/** 阴影色。半透明黑，用于卡片/浮层投影。H4 */
export class ShadowColor {
  static readonly LIGHT: string = '#00000040';
}

/**
 * 玻璃材质配色（定稿比例，新增玻璃控件一律照此办理）。
 *
 * 统一配方：uiMaterial.ImmersiveMaterial，style = ImmersiveStyle.THIN，
 * materialColor = Glass.MATERIAL_TINT（0% 白）。上机验证过 THIN 档折射层次最贴近官方；
 * 染色权重很小，ULTRA_THIN 太清透、REGULAR 又过糊，THIN + 0% 白是透度与轮廓的平衡点。
 *
 * 顶栏两个圆按钮 + 分组栏托盘三块各自画圆角容器，挂通用组件属性 systemMaterial()
 * （@since 26.0.0），彼此是三个独立玻璃形状，不被 HdsNavigation titleBar 的整块材质糊成一片。
 * 注意：与底栏 HdsTabs.barFloatingStyle() 的 hdsMaterial 是两套封装，观感会有细微差别，
 * 这是 SDK 限制（hdsMaterial 只能挂 titleBar / HdsTabs，挂不到自绘组件）下的取舍。
 *
 * 空间动效：三处材质都开 interactive:true（按压形变）+ lightEffect（触点光感，
 * 反馈色取 Glass.LIGHT_COLOR）。这两项对所有算力档生效；弹出/消失反馈由系统弹窗组件自带，无需单独配。
 */
export class Glass {
  /** 定稿材质染色：0%（全透明），透度最高且纯黑底轮廓不消失 */
  static readonly MATERIAL_TINT: string = '#00FFFFFF';
  /** 玻璃内的高亮层（选中胶囊）：16% 白 */
  static readonly FILL_STRONG: string = '#29FFFFFF';
  /** 触点光感反馈色：官方默认白，按压瞬间沿触点扩散的一道反馈光（与材质染色是两回事） */
  static readonly LIGHT_COLOR: string = '#FFFFFFFF';
}

/** 触控目标最小边长。H1 无障碍要求，不小于 40vp。 */
export const MIN_TOUCH_TARGET: number = 40;

/**
 * 底部栏几何。
 * 悬浮胶囊与平铺栏高度不同，两个都要留，不许写成一个然后到处区分。
 */
export class BottomBar {
  /** 悬浮胶囊栏的高度（内容区高度，不含外边距）。H3 样例观察 */
  static readonly FLOATING_HEIGHT: number = 56;
  /** 平铺栏的高度。H3 样例观察 */
  static readonly FLAT_HEIGHT: number = 50;
  /** 底座距屏幕底边的回落值（取不到系统导航条高度时用）。H4 */
  static readonly BOTTOM_MARGIN_FALLBACK: number = 8;
  /** 栏项标签字号。H3 样例观察（比 Caption 12 小一号） */
  static readonly LABEL_SIZE: number = 11;
  /** 栏上方的渐隐遮罩高度。H3 样例观察 */
  static readonly GRADIENT_MASK: number = 96;
}

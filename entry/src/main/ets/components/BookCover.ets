import { Radius, CoverColors, ShadowColor } from '../theme/Tokens';

/**
 * 书籍封面。
 *
 * T10 更新：封面比例从正方形改为 5:7（上游 BookItem.kt:273 aspectRatio(5f/7f)）。
 * 网格卡片 clip 4dp 圆角（上游 BookItem.kt:98）。
 *
 * 没有封面图时退化成「文字封面」：取书名首字，配一个由 id 派生的稳定底色。
 * 用 id 而不是标题做哈希，是为了改名后颜色不跳。
 *
 * 为什么不用图片组件加载网络图：现阶段没有后端也没有网络图源，
 * 这里只画占位。接后端时把 Image 分支接上即可。
 *
 * 为什么颜色不用 hsl() 字符串：实测 ArkUI 的 backgroundColor 不认 hsl()，
 * 传进去会退化成透明（模拟器上封面全是黑的）。改用预先算好的色板，
 * 用 Color 常量而不是字符串，编译期就能查出错字。
 */
/** 封面宽高比 5:7（上游 BookItem.kt:273） */
export const COVER_RATIO = 5 / 7;

@Component
export struct BookCover {
  /** 锁定封面模糊半径初值（任务书 3.6.3 写 20 为初值，上机目视再定） */
  static readonly LOCK_BLUR_RADIUS: number = 20;

  @Prop title: string;
  /** 默认空串：调用方漏传时 colorIndex 会读 length 崩（TypeError: Cannot read property length of undefined） */
  @Prop bookId: string = '';
  @Prop coverUri: string = '';
  /** 封面宽度（vp），高度由 5:7 比例算出 */
  @Prop coverWidth: number = 96;
  /** 圆角：网格 4dp，列表 4dp（上游 BookshelfItemCover padding 4 + clip 4dp） */
  @Prop cornerRadius: number = 4;
  /** 是否显示阴影（上游 coverShadow 配置项） */
  @Prop showShadow: boolean = false;
  /** 是否锁定（模糊封面） */
  @Prop isLocked: boolean = false;

  /** 由 bookId 派生一个稳定的色板下标 */
  private colorIndex(): number {
    let hash = 0;
    for (let i = 0; i < this.bookId.length; i++) {
      hash = (hash * 31 + this.bookId.charCodeAt(i)) % 100000;
    }
    return hash % CoverColors.PALETTE.length;
  }

  private initial(): string {
    return this.title.length > 0 ? this.title.substring(0, 1) : '书';
  }

  /** 封面高度 = 宽度 / (5/7) = 宽度 * 7/5 */
  private coverHeight(): number {
    return this.coverWidth / COVER_RATIO;
  }

  build() {
    Stack() {
      if (this.coverUri.length > 0) {
        Image(this.coverUri)
          .width(this.coverWidth)
          .height(this.coverHeight())
          .objectFit(ImageFit.Cover)
          .borderRadius(this.cornerRadius)
          .clip(true)
          // 锁定态：封面单独模糊（上游 BookItem.kt:702-706，tween(320) 的 ArkUI 静态替代）
          .blur(this.isLocked ? BookCover.LOCK_BLUR_RADIUS : 0)
      } else {
        Column() {
          Text(this.initial())
            .fontSize(this.coverWidth * 0.35)
            .fontWeight(FontWeight.Medium)
            .fontColor(Color.White)
        }
        .width(this.coverWidth)
        .height(this.coverHeight())
        .borderRadius(this.cornerRadius)
        .backgroundColor(CoverColors.PALETTE[this.colorIndex()])
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .blur(this.isLocked ? BookCover.LOCK_BLUR_RADIUS : 0)
      }

      // 锁定遮罩：半透明底 + 锁图标；模糊已加在封面本身（见上方 .blur）
      if (this.isLocked) {
        Column() {
          SymbolGlyph($r('sys.symbol.lock'))
            .fontSize(this.coverWidth * 0.25)
            .fontColor([Color.White])
        }
        .width(this.coverWidth)
        .height(this.coverHeight())
        .borderRadius(this.cornerRadius)
        .backgroundColor('#00000066')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
    }
    .width(this.coverWidth)
    .height(this.coverHeight())
    .shadow(this.showShadow ? { radius: 4, color: ShadowColor.LIGHT, offsetX: 0, offsetY: 2 } : undefined)
    // 无障碍：封面本身不承载信息，由父级卡片统一朗读书名
    .accessibilityLevel('no')
  }
}

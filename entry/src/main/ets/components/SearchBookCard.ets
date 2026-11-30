/**
 * 搜索结果卡片：列表卡与网格卡。
 *
 * 信息架构逐条对齐上游
 * `legado-with-MD3/app/src/main/java/io/legado/app/ui/widget/components/book/SearchBookItem.kt`：
 * - 列表卡 `SearchBookListItem`（:68-261）：封面 72vp 宽、5:7 固定比例；封面右上角角标
 *   （在架=勾、同名同作者=换源）；右侧书名行 + 「N 源」角标、作者行 + 「最新: xxx」、
 *   两行简介、横向滚动的标签行。
 * - 网格卡 `SearchBookGridItem`（:263-357）：5:7 封面 + 两行书名，圆角 4vp。
 * - 内容质检排除（:138-155）：封面模糊 + 蒙层 + 居中提示文字。
 *
 * 封面没有真实图片时用「书名首字 + 由书名散列挑的底色」占位，与 BookCard.ets 同一做法。
 */
import { SearchBookView, BookShelfState, kindList } from '../model/SearchView';
import { CoverColors, FontSize, Radius, Spacing } from '../theme/Tokens';

/** 列表卡封面宽度（上游 SearchBookItem.kt:56 coverWidth = 72.dp） */
const COVER_WIDTH: number = 72;
/** 封面比例 5:7（上游 :53 DEFAULT_SEARCH_BOOK_COVER_ASPECT_RATIO = 5f / 7f） */
const COVER_ASPECT: number = 7 / 5;

/** 按书名散列挑一个占位底色，同一本书每次进来颜色一致。 */
function coverColorOf(name: string): string {
  let hash: number = 0;
  for (let i = 0; i < name.length; i++) {
    hash = (hash * 31 + name.charCodeAt(i)) % 100000;
  }
  return CoverColors.PALETTE[hash % CoverColors.PALETTE.length];
}

/** 书名首字（占位封面用）。 */
function initialOf(name: string): string {
  return name.length > 0 ? name.substring(0, 1) : '书';
}

/** 搜索结果列表卡。 */
@Component
export struct SearchBookListItem {
  @Prop book: SearchBookView;
  /** 点击：打开书籍详情（本轮走出口挂号） */
  onOpen: (book: SearchBookView) => void = () => {
  };
  /** 长按：打开预览浮层（上游 :781-793 SearchBookPreviewSheet） */
  onLongPress: (book: SearchBookView) => void = () => {
  };

  /** 封面右上角角标：在架打勾、同名同作者显示换源。 */
  @Builder
  shelfBadge() {
    Stack() {
      SymbolGlyph($r(this.book.shelfState === BookShelfState.IN_SHELF ? 'sys.symbol.checkmark' : 'sys.symbol.shuffle'))
        .fontSize(11)
        .fontColor([$r('sys.color.font_on_primary')])
    }
    .width(18)
    .height(18)
    .borderRadius(4)
    .backgroundColor($r('sys.color.brand'))
    .alignContent(Alignment.Center)
  }

  /** 封面：有图用图，无图画占位；质检排除时压一层蒙版。 */
  @Builder
  cover() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.book.coverUri !== undefined && this.book.coverUri.length > 0) {
        Image(this.book.coverUri)
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
      } else {
        Text(initialOf(this.book.name))
          .fontSize(24)
          .fontColor(Color.White)
          .width('100%')
          .height('100%')
          .textAlign(TextAlign.Center)
          .backgroundColor(coverColorOf(this.book.name))
      }

      if (this.book.qualityExcluded) {
        // 上游 :138-155：封面 blur(8dp) + scrim alpha 0.58 + 居中提示
        Column() {
          Text('已排除')
            .fontSize(10)
            .fontColor(Color.White)
            .textAlign(TextAlign.Center)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#94000000')
      }
    }
    .width(COVER_WIDTH)
    .aspectRatio(1 / COVER_ASPECT)
    .borderRadius(4)
    .clip(true)
    .blur(this.book.qualityExcluded ? 8 : 0)
  }

  build() {
    Row() {
      Stack({ alignContent: Alignment.TopEnd }) {
        this.cover();
        if (this.book.shelfState !== BookShelfState.NOT_IN_SHELF) {
          this.shelfBadge();
        }
      }
      .margin({ right: Spacing.M })

      Column() {
        // 第一行：书名 + 「N 源」角标
        Row() {
          Text(this.book.name)
            .fontSize(FontSize.TITLE_S)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)

          if (this.book.sourceCount > 1) {
            Text(`${this.book.sourceCount} 源`)
              .fontSize(FontSize.CAPTION)
              .fontColor($r('sys.color.font_secondary'))
              .padding({ left: 4, right: 4, top: 2, bottom: 2 })
              .borderRadius(4)
              .backgroundColor($r('sys.color.comp_background_tertiary'))
              .margin({ left: Spacing.XS })
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        // 第二行：作者 + 「· 最新: xxx」
        Text(this.subtitleText())
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .margin({ top: 2 })

        // 简介：固定两行（上游 minLines=2 maxLines=2）
        Text(this.book.intro !== undefined && this.book.intro.length > 0 ? this.book.intro : '暂无简介')
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.font_tertiary'))
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .margin({ top: Spacing.XS })

        // 标签行：横向滚动（上游 :243-260）
        if (kindList(this.book).length > 0) {
          Scroll() {
            Row({ space: Spacing.XS }) {
              ForEach(kindList(this.book), (tag: string) => {
                Text(tag)
                  .fontSize(FontSize.CAPTION)
                  .fontColor($r('sys.color.font_secondary'))
                  .padding({ left: Spacing.XS, right: Spacing.XS, top: 2, bottom: 2 })
                  .borderRadius(4)
                  .backgroundColor($r('sys.color.comp_background_tertiary'))
              }, (tag: string) => tag)
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')
          .margin({ top: Spacing.XS })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.S, bottom: Spacing.S })
    .onClick(() => {
      this.onOpen(this.book);
    })
    .gesture(LongPressGesture().onAction(() => {
      this.onLongPress(this.book);
    }))
  }

  /** 作者行：作者 + 可选「· 最新: 章节名」。 */
  private subtitleText(): string {
    const latest: string = this.book.latestChapterTitle !== undefined && this.book.latestChapterTitle.length > 0
      ? ` · 最新: ${this.book.latestChapterTitle}` : '';
    return `${this.book.author}${latest}`;
  }
}

/** 搜索结果网格卡（按书源分组布局里用）。 */
@Component
export struct SearchBookGridItem {
  @Prop book: SearchBookView;
  onOpen: (book: SearchBookView) => void = () => {
  };
  onLongPress: (book: SearchBookView) => void = () => {
  };

  build() {
    Column() {
      Stack({ alignContent: Alignment.Center }) {
        if (this.book.coverUri !== undefined && this.book.coverUri.length > 0) {
          Image(this.book.coverUri)
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Cover)
        } else {
          Text(initialOf(this.book.name))
            .fontSize(28)
            .fontColor(Color.White)
            .width('100%')
            .height('100%')
            .textAlign(TextAlign.Center)
            .backgroundColor(coverColorOf(this.book.name))
        }
        if (this.book.qualityExcluded) {
          Column() {
            Text('已排除')
              .fontSize(10)
              .fontColor(Color.White)
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .backgroundColor('#94000000')
        }
      }
      .width('100%')
      .aspectRatio(1 / COVER_ASPECT)
      .borderRadius(4)
      .clip(true)
      .blur(this.book.qualityExcluded ? 8 : 0)

      Text(this.book.name)
        .fontSize(FontSize.CAPTION)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .padding({ left: Spacing.XS, right: Spacing.XS, top: Spacing.XS })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .borderRadius(Radius.S)
    .onClick(() => {
      this.onOpen(this.book);
    })
    .gesture(LongPressGesture().onAction(() => {
      this.onLongPress(this.book);
    }))
  }
}

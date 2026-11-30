import { BookView, progressText } from '../model/BookView';
import { BookCover } from './BookCover';
import { Spacing, FontSize, Palette } from '../theme/Tokens';

/**
 * 横向书籍条。
 *
 * 首页各模块共用这一个组件：模块之间的区别是标题和内容，
 * 不是排版。抽成一个组件，避免首页出现三种宽度不一的卡片。
 *
 * 卡片宽度固定 88vp：横向滚动时定宽比自适应更好读，
 * 因为用户是在「扫」而不是在「读」。
 */
@Component
export struct BookStrip {
  @Prop books: BookView[];

  private readonly CARD_WIDTH: number = 88;

  build() {
    Scroll() {
      Row({ space: Spacing.M }) {
        ForEach(this.books, (book: BookView) => {
          Column({ space: Spacing.S }) {
            BookCover({
              title: book.title,
              bookId: book.id,
              coverUri: book.coverUri ?? '',
              coverWidth: this.CARD_WIDTH
            })

            Text(book.title)
              .fontSize(FontSize.CAPTION)
              .fontColor(Palette.TEXT)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .lineHeight(16)
              .width('100%')

            Text(progressText(book.progress))
              .fontSize(FontSize.CAPTION - 1)
              .fontColor(Palette.TEXT_TERTIARY)
              .width('100%')
          }
          .width(this.CARD_WIDTH)
          .alignItems(HorizontalAlign.Start)
          .accessibilityGroup(true)
          .accessibilityText(`${book.title}，${progressText(book.progress)}`)
        }, (book: BookView) => book.id)
      }
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
      .alignItems(VerticalAlign.Top)
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
    .align(Alignment.TopStart)
  }
}

import { BookView, progressText, newChapterText, waitingUpdateText, CardDensity } from '../model/BookView';
import { BookCover } from './BookCover';
import { Spacing, Radius, FontSize, MIN_TOUCH_TARGET } from '../theme/Tokens';

/**
 * 书架列表卡片。
 *
 * T10 重建：对齐上游 BookshelfListItem（BookItem.kt:152-260）。
 * - NormalCard cornerRadius 8dp（上游 :183）
 * - 选中态 secondaryContainer（上游 :184）
 * - 五层信息：标题+角标 / 副标题 / 描述 / 附加 / 分隔线
 * - 封面 5:7 比例
 * - 锁定态：封面单独模糊
 */
@Component
export struct BookRow {
  @Prop book: BookView;
  /** 信息密度：comfortable 显示描述行，compact 不显示 */
  @Prop density: CardDensity = 'comfortable';
  /** 是否选中（编辑态） */
  @Prop isSelected: boolean = false;
  /** 是否处于编辑态：勾选圆圈只在编辑态显示，默认态不画 */
  @Prop isEditMode: boolean = false;
  /** 是否显示分隔线 */
  @Prop showDivider: boolean = true;

  build() {
    Column() {
      Row({ space: Spacing.M }) {
        // 封面（5:7 比例，列表宽度56vp）
        BookCover({
          title: this.book.title,
          bookId: this.book.id,
          coverUri: this.book.coverUri ?? '',
          coverWidth: 56,
          cornerRadius: 4,
          isLocked: this.book.isLocked,
        })

        // 信息列（weight 1）
        Column() {
          // 第一层：标题 + 未读角标
          Row({ space: Spacing.S }) {
            Text(this.book.title)
              .fontSize(FontSize.BODY)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_primary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)

            if (this.book.newChapterCount > 0) {
              Text(newChapterText(this.book.newChapterCount))
                .fontSize(FontSize.CAPTION)
                .fontColor(Color.White)
                .padding({ left: 4, right: 4, top: 1, bottom: 1 })
                .backgroundColor($r('sys.color.warning'))
                .borderRadius(Radius.FULL)
            }
          }
          .width('100%')

          // 第二层：副标题（作者 · 最新章节）
          Row() {
            Text(this.book.author)
              .fontSize(FontSize.CAPTION)
              .fontColor($r('sys.color.font_secondary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })

            if (this.book.latestChapterTitle !== undefined && this.book.latestChapterTitle.length > 0) {
              Text(' · ')
                .fontSize(FontSize.CAPTION)
                .fontColor($r('sys.color.font_tertiary'))

              Text(this.book.latestChapterTitle)
                .fontSize(FontSize.CAPTION)
                .fontColor($r('sys.color.font_tertiary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1)
            }
          }
          .width('100%')
          .margin({ top: 2 })

          // 第三层：描述（仅 comfortable 模式，上游 :230-245 非 compact 时）
          if (this.density === 'comfortable' && this.book.intro !== undefined && this.book.intro.length > 0) {
            Text(this.book.intro)
              .fontSize(FontSize.CAPTION)
              .fontColor($r('sys.color.font_tertiary'))
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .lineHeight(16)
              .width('100%')
              .margin({ top: 2 })
          }

          // 第四层：附加信息（进度 · 等待更新 · 标签）
          Row({ space: Spacing.S }) {
            Text(progressText(this.book.progress))
              .fontSize(FontSize.CAPTION)
              .fontColor($r('sys.color.font_tertiary'))

            if (this.book.waitingUpdateCount > 0) {
              Text(waitingUpdateText(this.book.waitingUpdateCount))
                .fontSize(FontSize.CAPTION)
                .fontColor($r('sys.color.font_tertiary'))
            }

            if (this.book.tags !== undefined && this.book.tags.length > 0) {
              ForEach(this.book.tags.slice(0, 3), (tag: string) => {
                Text(tag)
                  .fontSize(10)
                  .fontColor($r('sys.color.font_tertiary'))
                  .padding({ left: 4, right: 4, top: 1, bottom: 1 })
                  .backgroundColor($r('sys.color.background_tertiary'))
                  .borderRadius(Radius.S)
              }, (tag: string) => tag)
            }
          }
          .width('100%')
          .margin({ top: 2 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .padding({ top: 4, bottom: 4, right: 8, left: 4 })

        // 编辑态勾选标记（行尾）：与网格卡一致 —— 选中是品牌色实心圆 + 白勾，
        // 未选中是半透明底 + 白描边空心圆。列表行只有淡底色时同样看不出选中了哪几本。
        if (this.isEditMode) {
          if (this.isSelected) {
            Row() {
              SymbolGlyph($r('sys.symbol.checkmark'))
                .fontSize(14)
                .fontColor([Color.White])
            }
            .width(24)
            .height(24)
            .justifyContent(FlexAlign.Center)
            .backgroundColor($r('sys.color.brand'))
            .borderRadius(Radius.FULL)
            .margin({ left: Spacing.S })
          } else {
            Row()
              .width(24)
              .height(24)
              .backgroundColor('#0000004D')
              .border({ width: 1.5, color: $r('sys.color.font_tertiary') })
              .borderRadius(Radius.FULL)
              .margin({ left: Spacing.S })
          }
        }
      }
      .width('100%')
      .padding({ left: Spacing.M, right: Spacing.M, top: Spacing.S, bottom: Spacing.S })
      .alignItems(VerticalAlign.Top)
      // 选中态背景（上游 :184 secondaryContainer）
      .backgroundColor(this.isSelected ? $r('sys.color.comp_background_secondary') : Color.Transparent)
      .borderRadius(8)

      // 第五层：分隔线（上游 :253-258 thickness 0.5 outlineVariant@50%）
      if (this.showDivider) {
        Divider()
          .strokeWidth(0.5)
          .color($r('sys.color.comp_divider'))
          .margin({ left: 56 + Spacing.M + Spacing.M, right: 0 })
      }
    }
    .width('100%')
    .accessibilityGroup(true)
    .accessibilityText(`${this.book.title}，${this.book.author}，${progressText(this.book.progress)}${this.book.newChapterCount > 0 ? `，更新${this.book.newChapterCount}章` : ''}`)
  }
}

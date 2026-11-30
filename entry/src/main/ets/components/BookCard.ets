import { BookView, progressText, newChapterText, GridStyle } from '../model/BookView';
import { BookCover, COVER_RATIO } from './BookCover';
import { Spacing, Radius, FontSize } from '../theme/Tokens';

/**
 * 书架网格卡片。
 *
 * T10 重建：对齐上游 BookshelfGridItem（BookItem.kt:80-149）。
 * - 封面 5:7 比例，clip 4dp 圆角
 * - 网格样式 0：标题在封面下方（标准）
 * - 网格样式 1：标题压封面白字+渐变（紧凑）
 * - 选中态：secondaryContainer 背景
 * - 锁定态：封面单独模糊
 * - 角标：未读数（右上）、本地（左上）
 */
@Component
export struct BookCard {
  @Prop book: BookView;
  /** 卡片宽度由父级网格决定 */
  @Prop cardWidth: number = 100;
  /** 网格样式：0=标准(标题在封面下方)，1=紧凑(标题压封面) */
  @Prop gridStyle: GridStyle = 0;
  /** 是否选中（编辑态） */
  @Prop isSelected: boolean = false;
  /** 是否处于编辑态：勾选圆圈只在编辑态显示，默认态不画（否则空心圆会一直挂在书卡上） */
  @Prop isEditMode: boolean = false;

  build() {
    Column() {
      Stack({ alignContent: Alignment.TopEnd }) {
        // 封面（5:7 比例）
        BookCover({
          title: this.book.title,
          bookId: this.book.id,
          coverUri: this.book.coverUri ?? '',
          coverWidth: this.cardWidth,
          cornerRadius: 4,
          isLocked: this.book.isLocked,
        })

        // 网格样式 1：标题压封面，底部渐变+白字
        if (this.gridStyle === 1) {
          Column() {
            Text(this.book.title)
              .fontSize(FontSize.CAPTION)
              .fontColor(Color.White)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .lineHeight(16)
              .width('100%')
          }
          .width('100%')
          .height('40%')
          .borderRadius({ bottomLeft: 4, bottomRight: 4 })
          .linearGradient({
            direction: GradientDirection.Bottom,
            colors: [[Color.Transparent, 0], ['#000000B3', 1]]
          })
          .padding({ left: 4, right: 4, bottom: 4 })
          .justifyContent(FlexAlign.End)
          .alignItems(HorizontalAlign.Start)
        }

        // 未读章节角标（右上）
        if (this.book.newChapterCount > 0) {
          Text(newChapterText(this.book.newChapterCount))
            .fontSize(10)
            .fontColor(Color.White)
            .padding({ left: 4, right: 4, top: 1, bottom: 1 })
            .backgroundColor($r('sys.color.warning'))
            .borderRadius(Radius.FULL)
            .margin({ top: 4, right: 4 })
        }

        // 本地书角标（左上）
        // 用 position 而不是 align：Stack 的子组件里 .align() 不生效（实测仍按 alignContent=TopEnd 排），
        // 角标会跑到右上角去。
        if (this.book.isLocal) {
          Text('本地')
            .fontSize(10)
            .fontColor(Color.White)
            .padding({ left: 4, right: 4, top: 1, bottom: 1 })
            .backgroundColor('#00000066')
            .borderRadius(Radius.S)
            .position({ left: 4, top: 4 })
        }

        // 编辑态勾选标记（右下角）：对齐鸿蒙官方书架 —— 选中是品牌色实心圆 + 白勾，
        // 未选中是半透明黑底 + 白描边空心圆。只有淡底色的话，24 本里选中哪几本看不出来。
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
            .position({ right: 6, bottom: 6 })
          } else {
            Row()
              .width(24)
              .height(24)
              .backgroundColor('#0000004D')
              .border({ width: 1.5, color: Color.White })
              .borderRadius(Radius.FULL)
              .position({ right: 6, bottom: 6 })
          }
        }
      }
      .width(this.cardWidth)
      .height(this.cardWidth / COVER_RATIO)

      // 网格样式 0：标题在封面下方
      // 作者不显示（用户 m09106）；进度保留（用户 m09137「进度有啊」）。
      if (this.gridStyle === 0) {
        Text(this.book.title)
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_primary'))
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .lineHeight(18)
          .width('100%')
          .margin({ top: Spacing.S })

        Text(progressText(this.book.progress))
          .fontSize(FontSize.CAPTION)
          .fontColor(this.book.progress >= 100 ? $r('sys.color.brand') : $r('sys.color.font_tertiary'))
          .width('100%')
      }
    }
    .width(this.cardWidth)
    .alignItems(HorizontalAlign.Start)
    // 选中态背景（上游 BookItem.kt:99 secondaryContainer）
    .backgroundColor(this.isSelected ? $r('sys.color.comp_background_secondary') : Color.Transparent)
    .borderRadius(4)
    // 整张卡片作为一个无障碍节点朗读
    .accessibilityGroup(true)
    .accessibilityText(`${this.book.title}，${this.book.author}，${progressText(this.book.progress)}${this.book.newChapterCount > 0 ? `，更新${this.book.newChapterCount}章` : ''}`)
  }
}

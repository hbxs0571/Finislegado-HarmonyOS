import { Spacing, FontSize, Palette, MIN_TOUCH_TARGET } from '../theme/Tokens';

/**
 * 区块标题。
 *
 * 大标题 + 可选右侧动作。抽出来是因为四个主导航页都要用同一套层级，
 * 各页各写一份会让字号和边距慢慢漂移。
 */
@Component
export struct SectionHeader {
  @Prop title: string;
  @Prop actionLabel: string = '';
  onAction?: () => void;

  build() {
    Row() {
      Text(this.title)
        .fontSize(FontSize.TITLE_S)
        .fontWeight(FontWeight.Medium)
        .fontColor(Palette.TEXT)
      Blank()
      if (this.actionLabel.length > 0) {
        Text(this.actionLabel)
          .fontSize(FontSize.BODY_S)
          .fontColor(Palette.ACCENT)
          .constraintSize({ minHeight: MIN_TOUCH_TARGET })
          .onClick(() => {
            if (this.onAction !== undefined) {
              this.onAction();
            }
          })
      }
    }
    .width('100%')
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.XL, bottom: Spacing.M })
  }
}

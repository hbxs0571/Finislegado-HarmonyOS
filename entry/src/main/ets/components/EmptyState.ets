import { Spacing, FontSize, Palette } from '../theme/Tokens';

/**
 * 空状态。
 *
 * 空状态不是「告诉用户这里没东西」，而是「告诉用户下一步能做什么」。
 * 所以标题 + 说明 + 一个可执行动作，三件齐了才算完整。
 */
@Component
export struct EmptyState {
  @Prop title: string;
  @Prop description: string = '';
  @Prop actionLabel: string = '';
  /** 点击动作；为空时不显示按钮 */
  onAction?: () => void;

  build() {
    Column({ space: Spacing.M }) {
      Text(this.title)
        .fontSize(FontSize.BODY)
        .fontColor(Palette.TEXT_SECONDARY)
        .textAlign(TextAlign.Center)

      if (this.description.length > 0) {
        Text(this.description)
          .fontSize(FontSize.BODY_S)
          .fontColor(Palette.TEXT_TERTIARY)
          .textAlign(TextAlign.Center)
      }

      if (this.actionLabel.length > 0) {
        Button(this.actionLabel)
          .fontSize(FontSize.BODY_S)
          .type(ButtonType.Capsule)
          .onClick(() => {
            if (this.onAction !== undefined) {
              this.onAction();
            }
          })
      }
    }
    .width('100%')
    .padding(Spacing.XXL)
    .justifyContent(FlexAlign.Center)
  }
}

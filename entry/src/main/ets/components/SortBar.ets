import { SORT_OPTIONS, SortOption, ShelfLayout } from '../model/BookView';
import { Spacing, Radius, FontSize, Palette, MIN_TOUCH_TARGET } from '../theme/Tokens';

/**
 * 书架工具条：排序 + 视图切换。
 *
 * 排序用下拉而不是分段控件，因为选项有 7 个，分段控件放不下。
 * 视图切换用图标按钮，两个状态互斥。
 */
@Component
export struct SortBar {
  @Prop sortValue: number = -1;
  @Prop layout: ShelfLayout = 'grid';
  onSortChange?: (value: number) => void;
  onLayoutChange?: (layout: ShelfLayout) => void;

  private currentLabel(): string {
    const matched = SORT_OPTIONS.find((option: SortOption) => option.value === this.sortValue);
    return matched === undefined ? '默认' : matched.label;
  }

  build() {
    Row({ space: Spacing.S }) {
      Select(SORT_OPTIONS.map((option: SortOption) => {
        const item: SelectOption = { value: option.label };
        return item;
      }))
        .selected(this.findIndex())
        .value(this.currentLabel())
        .font({ size: FontSize.BODY_S })
        .fontColor(Palette.TEXT_SECONDARY)
        .selectedOptionFont({ size: FontSize.BODY_S })
        .onSelect((index: number) => {
          const picked = SORT_OPTIONS[index];
          if (picked !== undefined && this.onSortChange !== undefined) {
            this.onSortChange(picked.value);
          }
        })

      Blank()

      // 视图切换：两个互斥状态，用图标按钮而不是开关，
      // 因为这是「当前处于哪种形态」而不是「启用某个功能」
      Row() {
        this.layoutButton('grid', '网格');
        this.layoutButton('list', '列表');
      }
      .backgroundColor(Palette.SURFACE)
      .borderRadius(Radius.FULL)
      .padding(2)
    }
    .width('100%')
    .height(MIN_TOUCH_TARGET)
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
  }

  private findIndex(): number {
    const index = SORT_OPTIONS.findIndex((option: SortOption) => option.value === this.sortValue);
    return index < 0 ? 0 : index;
  }

  @Builder
  layoutButton(target: ShelfLayout, label: string) {
    Text(label)
      .fontSize(FontSize.CAPTION)
      .fontColor(this.layout === target ? Color.White : Palette.TEXT_SECONDARY)
      .padding({ left: Spacing.M, right: Spacing.M, top: Spacing.XS + 2, bottom: Spacing.XS + 2 })
      .backgroundColor(this.layout === target ? Palette.ACCENT : Color.Transparent)
      .borderRadius(Radius.FULL)
      .onClick(() => {
        if (this.onLayoutChange !== undefined) {
          this.onLayoutChange(target);
        }
      })
      .accessibilityText(target === 'grid' ? '切换为网格视图' : '切换为列表视图')
      .accessibilitySelected(this.layout === target)
  }
}

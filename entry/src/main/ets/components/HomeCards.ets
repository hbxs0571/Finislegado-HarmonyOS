import { BookView, progressText } from '../model/BookView';
import { HomeModuleView, HomeRecentBookView } from '../model/HomeView';
import { BookCover } from './BookCover';
import { Spacing, Radius, FontSize, MIN_TOUCH_TARGET } from '../theme/Tokens';

/**
 * 首页的卡片与模块组件。
 *
 * 上游首页的卡片全是 `GlassCard`（`legado-with-MD3/.../ui/main/home/HomeScreen.kt`
 * 里 `RecentBookCard` / `StatisticCard` / `ReadingGoalCard` / `WebDavBackupCard` 都用它）。
 * 本项目没有 GlassCard 组件，这里补一个 —— 注意它挂的是 uiMaterial 系统材质，
 * 与「顶栏玻璃圆按钮」同一套封装，观感一致。
 *
 * 一个已知限制：`systemMaterial` 只在系统认定的区域（HdsNavigation 标题栏的
 * stackBuilder、底栏等）里渲染，内容区的普通卡片挂上去完全不渲染（`MyPage.ets:162-165`
 * 记录了两次实验结论）。所以这里用「半透明底色 + 细描边」模拟玻璃观感，
 * 不挂 systemMaterial —— 宁可静态观感接近，也不做一个永远不生效的属性。
 */

/** 卡片底色：内容区的「玻璃」用半透明叠色，随页底变化 */
const CARD_FILL: string = '#14FFFFFF';
/** 卡片描边：极淡的一圈，勾勒轮廓（材质自带的高光边在内容区拿不到） */
const CARD_STROKE: string = '#1AFFFFFF';

/**
 * 内容区卡片外壳。
 * 圆角 16（上游 GlassCard 默认 cornerRadius 12dp，首页各卡取 12-16，统一取 16 与「我的」页一致）。
 */
@Component
export struct HomeGlassCard {
  @BuilderParam content: () => void = this.emptyContent;

  @Builder
  emptyContent() {
  }

  build() {
    Column() {
      this.content()
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .backgroundColor(CARD_FILL)
    .borderRadius(Radius.L)
    .border({ width: 0.5, color: CARD_STROKE })
  }
}

/**
 * 最近阅读卡。
 * 上游 `RecentBookCard`（HomeScreen.kt:793-931）+ `RecentReadingProgress`（:934-994）：
 * 顶部一行「书本图标 + 最近阅读」标题，下面封面 56 + 书名/作者/章节/百分比。
 */
@Component
export struct RecentBookCard {
  @Prop book: HomeRecentBookView | undefined = undefined;
  onOpen?: () => void;

  build() {
    Column({ space: Spacing.S }) {
      Row({ space: Spacing.S }) {
        SymbolGlyph($r('sys.symbol.book'))
          .fontSize(18)
          .fontColor([$r('sys.color.brand')])
        Text('最近阅读')
          .fontSize(FontSize.BODY)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
      }
      .width('100%')

      if (this.book === undefined) {
        Row() {
          Text('暂无最近阅读')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_tertiary'))
        }
        .width('100%')
        .height(96)
        .justifyContent(FlexAlign.Center)
      } else {
        Row({ space: Spacing.M }) {
          BookCover({
            title: this.book.name,
            bookId: this.book.bookId,
            coverUri: this.book.coverUri ?? '',
            coverWidth: 56
          })

          Column({ space: Spacing.XS }) {
            Text(this.book.name)
              .fontSize(FontSize.BODY)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_primary'))
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')

            Text(this.book.author)
              .fontSize(FontSize.BODY_S)
              .fontColor($r('sys.color.font_secondary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')

            Row({ space: Spacing.XS }) {
              if (this.book.chapterTitle !== undefined && this.book.chapterTitle.length > 0) {
                Text(this.book.chapterTitle)
                  .fontSize(FontSize.BODY_S)
                  .fontColor($r('sys.color.font_secondary'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .layoutWeight(1)
              } else {
                Blank()
              }

              // 百分比胶囊：上游 TextCard(secondaryContainer, cornerRadius 6dp)
              Text(`${Math.round(this.book.chapterProgress * 100)}%`)
                .fontSize(FontSize.CAPTION)
                .fontColor($r('sys.color.font_on_primary'))
                .padding({ left: Spacing.S, right: Spacing.S, top: 2, bottom: 2 })
                .backgroundColor($r('sys.color.brand'))
                .borderRadius(6)
            }
            .width('100%')
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
      }

      // 底部进度条：上游 RecentReadingProgress 的静态形态
      if (this.book !== undefined) {
        Stack({ alignContent: Alignment.Start }) {
          Row()
            .width('100%')
            .height(3)
            .backgroundColor('#1AFFFFFF')
            .borderRadius(Radius.FULL)
          Row()
            .width(`${Math.min(Math.max(this.book.chapterProgress, 0), 1) * 100}%`)
            .height(3)
            .backgroundColor($r('sys.color.brand'))
            .borderRadius(Radius.FULL)
        }
        .width('100%')
        .height(3)
      }
    }
    .width('100%')
    .padding(Spacing.L)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor(CARD_FILL)
    .borderRadius(Radius.L)
    .border({ width: 0.5, color: CARD_STROKE })
    .onClick(() => {
      if (this.onOpen !== undefined) {
        this.onOpen();
      }
    })
    .accessibilityGroup(true)
    .accessibilityText(this.book === undefined
      ? '最近阅读，暂无'
      : `最近阅读，${this.book.name}，读到 ${Math.round(this.book.chapterProgress * 100)}%`)
  }
}

/**
 * 统计小卡：上游 `StatisticCard`（HomeScreen.kt:731-789）。
 * 两列并排，各占一半宽；图标 + 标题 + 值 + 单位。
 */
@Component
export struct StatisticCard {
  @Prop symbol: Resource = $r('sys.symbol.book');
  @Prop title: string = '';
  @Prop value: string = '';
  @Prop unit: string = '';

  build() {
    Row({ space: Spacing.M }) {
      SymbolGlyph(this.symbol)
        .fontSize(20)
        .fontColor([$r('sys.color.brand')])

      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.font_secondary'))
          .maxLines(1)
        Row({ space: Spacing.XS }) {
          Text(this.value)
            .fontSize(FontSize.BODY)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(1)
          Text(this.unit)
            .fontSize(FontSize.CAPTION)
            .fontColor($r('sys.color.font_secondary'))
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.M })
    .alignItems(VerticalAlign.Center)
    .backgroundColor(CARD_FILL)
    .borderRadius(Radius.L)
    .border({ width: 0.5, color: CARD_STROKE })
    .accessibilityGroup(true)
    .accessibilityText(`${this.title}，${this.value}${this.unit}`)
  }
}

/**
 * 最近书籍横排：上游 `RecentBooksRow`（HomeScreen.kt:997-1013）。
 * 只有封面，无文字；宽 60、圆角 12。
 */
@Component
export struct RecentBooksRow {
  @Prop books: BookView[] = [];

  build() {
    Scroll() {
      Row({ space: Spacing.S }) {
        ForEach(this.books, (book: BookView) => {
          BookCover({
            title: book.title,
            bookId: book.id,
            coverUri: book.coverUri ?? '',
            coverWidth: 60,
            cornerRadius: 12
          })
        }, (book: BookView) => book.id)
      }
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
    .align(Alignment.Start)
  }
}

/**
 * 首页模块卡：上游 `ModuleHeader` + 各 Module 的横向书籍条
 * （`HomepageModuleFeed.kt:504-556`）。
 *
 * 8 种模块类型在视觉上的差别只有「怎么排」，这里按最常见的几种给出形态：
 * - banner / card：单张大卡（书名 + 简介）
 * - ranking / gridRanking：带序号
 * - grid / infiniteGrid / waterfall / buttonGroup：定宽横排
 */
@Component
export struct HomeModuleBlock {
  @Prop module: HomeModuleView;
  onShowAll?: () => void;

  private readonly CARD_WIDTH: number = 88;

  build() {
    Column({ space: Spacing.M }) {
      // 模块标题行：标题 + 右侧「查看全部」箭头（上游 ModuleHeader）
      Row({ space: Spacing.XS }) {
        Text(this.module.title)
          .fontSize(FontSize.TITLE_S)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)

        if (this.module.showAll) {
          Row({ space: 2 }) {
            Text('查看全部')
              .fontSize(FontSize.BODY_S)
              .fontColor($r('sys.color.font_secondary'))
            SymbolGlyph($r('sys.symbol.chevron_right'))
              .fontSize(14)
              .fontColor([$r('sys.color.font_secondary')])
          }
          .height(MIN_TOUCH_TARGET)
          .onClick(() => {
            if (this.onShowAll !== undefined) {
              this.onShowAll();
            }
          })
          .accessibilityText(`查看全部${this.module.title}`)
        }
      }
      .width('100%')
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })

      // 内容：排名类带序号，其余横排
      if (this.module.kind === 'ranking' || this.module.kind === 'gridRanking') {
        this.rankRow()
      } else if (this.module.kind === 'banner' || this.module.kind === 'card') {
        this.bannerRow()
      } else {
        this.plainRow()
      }
    }
    .width('100%')
  }

  /** 普通横排：封面 + 书名 + 进度 */
  @Builder
  plainRow() {
    Scroll() {
      Row({ space: Spacing.M }) {
        ForEach(this.module.books, (book: BookView) => {
          this.bookCell(book, 0)
        }, (book: BookView) => book.id)
      }
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
      .alignItems(VerticalAlign.Top)
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
    .align(Alignment.Start)
  }

  /** 排名横排：封面左上角叠序号 */
  @Builder
  rankRow() {
    Scroll() {
      Row({ space: Spacing.M }) {
        ForEach(this.module.books, (book: BookView, index: number) => {
          this.bookCell(book, index + 1)
        }, (book: BookView) => book.id)
      }
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
      .alignItems(VerticalAlign.Top)
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
    .align(Alignment.Start)
  }

  /** 大卡横排：只有一张卡片占据大部分宽度，右侧露出下一张 */
  @Builder
  bannerRow() {
    Scroll() {
      Row({ space: Spacing.M }) {
        ForEach(this.module.books, (book: BookView) => {
          Row({ space: Spacing.M }) {
            BookCover({
              title: book.title,
              bookId: book.id,
              coverUri: book.coverUri ?? '',
              coverWidth: 72
            })
            Column({ space: Spacing.XS }) {
              Text(book.title)
                .fontSize(FontSize.BODY)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('sys.color.font_primary'))
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .width('100%')
              Text(book.author)
                .fontSize(FontSize.BODY_S)
                .fontColor($r('sys.color.font_secondary'))
                .maxLines(1)
                .width('100%')
              if (book.intro !== undefined && book.intro.length > 0) {
                Text(book.intro)
                  .fontSize(FontSize.CAPTION)
                  .fontColor($r('sys.color.font_tertiary'))
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .width('100%')
              }
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width(280)
          .padding(Spacing.M)
          .alignItems(VerticalAlign.Top)
          .backgroundColor(CARD_FILL)
          .borderRadius(Radius.L)
          .border({ width: 0.5, color: CARD_STROKE })
          .accessibilityGroup(true)
          .accessibilityText(`${book.title}，${book.author}`)
        }, (book: BookView) => book.id)
      }
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
      .alignItems(VerticalAlign.Top)
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
    .align(Alignment.Start)
  }

  /** 单个书籍格：封面（可叠序号）+ 书名 + 进度 */
  @Builder
  bookCell(book: BookView, rank: number) {
    Column({ space: Spacing.S }) {
      Stack({ alignContent: Alignment.TopStart }) {
        BookCover({
          title: book.title,
          bookId: book.id,
          coverUri: book.coverUri ?? '',
          coverWidth: this.CARD_WIDTH
        })
        if (rank > 0) {
          Text(`${rank}`)
            .fontSize(FontSize.CAPTION)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
            .width(20)
            .height(20)
            .textAlign(TextAlign.Center)
            .backgroundColor('#CC000000')
            .borderRadius({ topLeft: 4, topRight: 4, bottomRight: 4, bottomLeft: 0 })
        }
      }

      Text(book.title)
        .fontSize(FontSize.CAPTION)
        .fontColor($r('sys.color.font_primary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')

      Text(progressText(book.progress))
        .fontSize(FontSize.CAPTION - 1)
        .fontColor($r('sys.color.font_tertiary'))
        .width('100%')
    }
    .width(this.CARD_WIDTH)
    .alignItems(HorizontalAlign.Start)
    .accessibilityGroup(true)
    .accessibilityText(`${book.title}，${progressText(book.progress)}`)
  }
}

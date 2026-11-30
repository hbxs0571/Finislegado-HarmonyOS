import { uiMaterial } from '@kit.ArkUI';
import { common, ConfigurationConstant } from '@kit.AbilityKit';
import {
  HdsNavigation,
  HdsNavigationBackgroundStyle,
  HdsNavigationTitleBarOptions,
  HdsNavigationTitleBarStyle,
  HdsNavigationTitleMode,
  ScrollEffectOptions,
  ScrollEffectType,
  TitleBarContentOptions,
  TitleBarStyleOptions
} from '@kit.UIDesignKit';
import {
  BookInfoView,
  BookInfoCharacterView,
  BookInfoKnowledgeView,
  BookInfoEventView,
  RelatedBooksView,
  RelatedBookItemView,
  IntroContent,
  chapterProgressText,
  wordCountText,
  parseIntro,
  eventTitle,
  groupNamesText,
  roleLabel
} from '../model/BookInfoView';
import { BookView, BookGroupView, progressText } from '../model/BookView';
import {
  findBookInfo,
  findBookInfoByName,
  groupNamesOf,
  charactersOf,
  knowledgeOf,
  eventsOf,
  relatedBooksOf
} from '../mock/MockBookInfo';
import { MOCK_GROUPS } from '../mock/MockBooks';
import { BookCover } from '../components/BookCover';
import { Spacing, Radius, FontSize, Glass, Motion, MIN_TOUCH_TARGET } from '../theme/Tokens';

/**
 * 书籍详情页。
 *
 * 信息架构对齐上游 BookInfoScreen.kt（2,409 行）：
 *   背景层（模糊封面 + 取色叠加 + 竖向渐变）
 *   → 顶栏（返回 / 编辑 / 分享 / 更多，标题留空）
 *   → 头部（封面 112vp + 书名作者来源 + 高亮标签行 + 分类与分组行）
 *   → 动作区（书架 / 目录 / 换源 / 阅读记录 四个等宽卡）
 *   → 摘要区（目录进度 / 最新章 / 共 N 章 · 进度 / 备注 / 简介）
 *   → 人物 / 知识 / 事件（有数据才显示，横向卡片流）
 *   → 相关书籍（每个书源集一条横幅）
 *   → 右下角「阅读」浮动按钮
 *
 * 本阶段不接后端：数据全部来自 mock/MockBookInfo.ets，行为出口走 toast 或压栈。
 */

const TOP_BAR_BUTTON: number = 36;
const TOP_BAR_ICON: number = 20;
/** 状态栏到标题行的间距，与搜索页 / 订阅页 / 阅读记录页对齐 */
const TITLE_TOP_GAP: number = 51;
/** 封面宽度（上游 BookInfoCoverSizing.kt BOOK_INFO_COVER_WIDTH_DP = 112） */
const COVER_WIDTH: number = 112;
/** 背景封面高度（上游 BookInfoBackdrop 480.dp） */
const BACKDROP_HEIGHT: number = 480;
/** 动作卡高度 */
const ACTION_CARD_HEIGHT: number = 76;
/** 人物卡宽度（上游 CharacterEntryCard 160dp） */
const CHARACTER_CARD_WIDTH: number = 160;
/** 知识卡宽度（上游 KnowledgeInfoCard 140dp） */
const KNOWLEDGE_CARD_WIDTH: number = 140;
/** 事件卡宽度（上游 EventInfoCard 160dp） */
const EVENT_CARD_WIDTH: number = 160;
/** 相关书籍卡宽度 */
const RELATED_CARD_WIDTH: number = 100;
/**
 * 内容区卡片底色 / 描边。
 * systemMaterial 只在系统材质区（HdsNavigation 的 stackBuilder、底栏）渲染，
 * 放内容流里完全不生效，所以这里用半透明白 + 细描边模拟玻璃（与首页卡片同配方）。
 */
const CARD_FILL: string = '#14FFFFFF';
const CARD_STROKE: string = '#1AFFFFFF';

@Component
export struct BookInfoPage {
  /** 要展示哪本书（书架 / 搜索 / 发现 / 首页四处传进来） */
  @Prop bookId: string = '';
  /**
   * 书名与作者。
   * 搜索结果与发现页的书不在 MOCK_BOOKS 里，id 对不上书架，
   * 所以按书名再找一次；都没有时按「未入架的外部书」渲染，不冒充已有那本。
   */
  @Prop bookName: string = '';
  @Prop bookAuthor: string = '';
  /** 返回：由 Index 注入 navStack.pop */
  onBack?: () => void = undefined;

  @State book: BookInfoView = findBookInfo('b01');
  @State characters: BookInfoCharacterView[] = [];
  @State knowledge: BookInfoKnowledgeView[] = [];
  @State events: BookInfoEventView[] = [];
  @State relatedBooks: RelatedBooksView[] = [];
  @State groupNames: string[] = [];
  /** 是否在书架里（动作卡第一格的状态） */
  @State inBookshelf: boolean = true;
  /** 入架后先显示「点击移出书架」，1 秒后换成「长按分组」（上游 LaunchedEffect + delay） */
  @State shelfHintStage: number = 0;
  /** 书名是否展开（默认 2 行，长按可展开） */
  @State titleExpanded: boolean = false;
  /** 更多菜单 */
  @State menuShow: boolean = false;
  /** 分组选择面板 */
  @State groupSheetShow: boolean = false;
  /** 面板里的草稿选择（位掩码） */
  @State draftGroupMask: number = 0;
  @StorageProp('safeAreaTop') safeAreaTop: number = 0;

  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    this.load();
  }

  private load(): void {
    // 先按 id 找；书架里没有这本（搜索结果 / 发现页的书）时按书名 + 作者找，
    // 都没有才按「未入架的外部书」渲染
    this.book = this.bookName.length > 0
      ? findBookInfoByName(this.bookName, this.bookAuthor)
      : findBookInfo(this.bookId);
    this.characters = charactersOf(this.bookId);
    this.knowledge = knowledgeOf(this.bookId);
    this.events = eventsOf(this.bookId);
    this.relatedBooks = relatedBooksOf(this.bookId);
    this.groupNames = groupNamesOf(this.book.groupIds);
    // 是否在书架：书架里找不到这本就是未入架
    this.inBookshelf = this.bookName.length === 0 || this.book.totalChapterNum > 0;
    // 草稿初值 = 当前分组
    let mask = 0;
    for (let i = 0; i < this.book.groupIds.length; i++) {
      mask += this.book.groupIds[i];
    }
    this.draftGroupMask = mask;
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: 2000 });
  }

  /** 是否有人物 / 知识 / 事件中的任意一块（决定头部之后那一整段显不显示） */
  private hasExtras(): boolean {
    return this.characters.length > 0 || this.knowledge.length > 0 || this.events.length > 0;
  }

  /** 顶栏占位高度：状态栏间距 + 标题行 */
  private topAreaHeight(): number {
    return TITLE_TOP_GAP + MIN_TOUCH_TARGET;
  }

  /** 打开阅读记录页：详情页没有 openExit，直接从全局 navStack 压栈（与 MyPage 同做法） */
  private openReadRecord(): void {
    const stack = AppStorage.get<NavPathStack>('navStack');
    if (stack !== undefined) {
      stack.pushPathByName('ReadRecord', null);
      return;
    }
    this.toast('演示版：阅读记录页未接入（出口已挂号）');
  }

  // ==================== 顶栏 ====================

  private titleBarOptions(): HdsNavigationTitleBarOptions {
    const transparentBg: HdsNavigationBackgroundStyle = {
      backgroundColor: Color.Transparent,
      maskExtraHeight: 0
    };
    const transparentBar: HdsNavigationTitleBarStyle = {
      backgroundStyle: transparentBg
    };
    const scrollEffectBg: HdsNavigationBackgroundStyle = {
      backgroundColor: Color.Transparent,
      maskExtraHeight: 20,
      blurRadius: 13
    };
    const scrollEffectBar: HdsNavigationTitleBarStyle = {
      backgroundStyle: scrollEffectBg
    };
    const scrollEffect: ScrollEffectOptions = {
      enableScrollEffect: true,
      scrollEffectType: ScrollEffectType.IMMERSIVE_GRADIENT_BLUR
    };
    const style: TitleBarStyleOptions = {
      originalStyle: transparentBar,
      scrollEffectStyle: scrollEffectBar,
      scrollEffectOpts: scrollEffect
    };
    const content: TitleBarContentOptions = {
      stackBuilder: (): void => {
        this.titleStack();
      }
    };
    const options: HdsNavigationTitleBarOptions = {
      style: style,
      content: content
    };
    return options;
  }

  @Builder
  titleStack() {
    Column() {
      // 状态栏避让：stackBuilder 的内容从状态栏下沿开始，用真实占位行推开
      Row()
        .width('100%')
        .height(TITLE_TOP_GAP)

      Row() {
        this.circleButton('sys.symbol.chevron_left', '返回', () => {
          if (this.onBack !== undefined) {
            this.onBack();
          }
        });

        // 上游标题留空，只放按钮；这里用 Blank 占位把右侧动作推到最右
        Blank()

        // 编辑：仅书架内的书才有（上游 inBookshelf 条件）
        if (this.inBookshelf) {
          this.circleButton('sys.symbol.square_and_pencil', '编辑书籍信息', () => {
            this.toast('演示版：书籍编辑页未接入（出口已挂号）');
          });
        }

        this.circleButton('sys.symbol.share', '分享', () => {
          this.toast(`演示版：分享《${this.book.name}》（出口已挂号）`);
        });

        this.moreButton();
      }
      .width('100%')
      .height(MIN_TOUCH_TARGET)
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 顶栏玻璃圆按钮（与阅读记录页 / 书架页同一份配方） */
  @Builder
  circleButton(symbol: string, label: string, action: () => void) {
    Stack() {
      SymbolGlyph($r(symbol))
        .fontSize(TOP_BAR_ICON)
        .fontColor([$r('sys.color.font_primary')])
    }
    .width(TOP_BAR_BUTTON)
    .height(TOP_BAR_BUTTON)
    .borderRadius(Radius.FULL)
    .backgroundColor(Color.Transparent)
    .systemMaterial(new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.THIN,
      materialColor: Glass.MATERIAL_TINT,
      interactive: true,
      lightEffect: { color: Glass.LIGHT_COLOR }
    }))
    .alignContent(Alignment.Center)
    .margin({ left: Spacing.XS })
    .onClick(action)
    .accessibilityText(label)
  }

  /**
   * 「更多」按钮：菜单必须锚定在这个按钮上（挂在页面根节点会弹到屏幕中间）。
   * 与书架页 overflowMenu 按钮同口径：onClick 置 true、onDisappear 复位。
   */
  @Builder
  moreButton() {
    Stack() {
      SymbolGlyph($r('sys.symbol.more'))
        .fontSize(TOP_BAR_ICON)
        .fontColor([$r('sys.color.font_primary')])
    }
    .width(TOP_BAR_BUTTON)
    .height(TOP_BAR_BUTTON)
    .borderRadius(Radius.FULL)
    .backgroundColor(Color.Transparent)
    .systemMaterial(new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.THIN,
      materialColor: Glass.MATERIAL_TINT,
      interactive: true,
      lightEffect: { color: Glass.LIGHT_COLOR }
    }))
    .alignContent(Alignment.Center)
    .margin({ left: Spacing.XS })
    .onClick(() => {
      this.menuShow = true;
    })
    .accessibilityText('更多操作')
    .bindMenu(this.menuShow, this.moreMenu(), {
      onDisappear: () => {
        this.menuShow = false;
      }
    })
  }

  // ==================== 更多菜单 ====================

  @Builder
  moreMenu() {
    Menu() {
      MenuItem({ content: '刷新目录' })
        .onClick(() => {
          this.menuShow = false;
          this.toast('演示版：刷新目录未接入（出口已挂号）');
        })
      MenuItem({ content: '阅读记录' })
        .onClick(() => {
          this.menuShow = false;
          this.openReadRecord();
        })
      MenuItem({ content: '登录书源' })
        .onClick(() => {
          this.menuShow = false;
          this.toast('演示版：书源登录未接入（出口已挂号）');
        })
      MenuItem({ content: '设置书源变量' })
        .onClick(() => {
          this.menuShow = false;
          this.toast('演示版：书源变量未接入（出口已挂号）');
        })
      MenuItem({ content: '复制书籍网址' })
        .onClick(() => {
          this.menuShow = false;
          this.toast(`已复制：${this.book.bookUrl}`);
        })
      MenuItem({ content: '置顶' })
        .onClick(() => {
          this.menuShow = false;
          this.toast('演示版：置顶未接入（出口已挂号）');
        })
      MenuItem({ content: '清除缓存' })
        .onClick(() => {
          this.menuShow = false;
          this.toast('演示版：清除缓存未接入（出口已挂号）');
        })
      MenuItem({ content: '标记为私密' })
        .onClick(() => {
          this.menuShow = false;
          this.toast('演示版：私密标记未接入（出口已挂号）');
        })
    }
  }

  // ==================== 背景层 ====================

  /**
   * 取页面底色的 rgb，配上指定 alpha 生成 #AARRGGBB。
   * 背景渐变要「同一底色、不同透明度」的多档色阶才能柔和淡出：
   * 直接给 $r('sys.color.background_primary') 只能拿到 100% 不透明色，
   * 它与 Color.Transparent 之间只有两档，虚影会突然消失、边界很硬。
   * 取色口径与 GoalRing.colorOf 一致（getColorSync 拿 ARGB，保留 rgb 换 alpha）。
   */
  private backdropColor(alpha: number): string {
    const host = this.getUIContext().getHostContext();
    if (host === undefined) {
      return '#00000000';
    }
    const argb: number = host.resourceManager.getColorSync($r('sys.color.background_primary').id);
    const r: number = (argb >>> 16) & 0xFF;
    const g: number = (argb >>> 8) & 0xFF;
    const b: number = argb & 0xFF;
    const a: number = Math.round(alpha * 255);
    const h2 = (n: number): string => (n < 16 ? '0' : '') + n.toString(16).toUpperCase();
    return `#${h2(a)}${h2(r)}${h2(g)}${h2(b)}`;
  }

  /**
   * 背景：放大模糊的封面 + 取色叠加 + 竖向渐变。
   *
   * 上游 BookInfoBackdrop(:928) 是 fillMaxSize 固定的，不随内容滚动 —— 这里同样
   * 放在 Stack 底层、HdsNavigation 之外，HdsNavigation 的背景设透明才看得见。
   * 渐变角度 180 度即「从上往下」：顶部透明，越往下越接近页面底色，滚到底部时
   * 内容区的实底会自然接管。
   */
  @Builder
  backdrop() {
    Stack({ alignContent: Alignment.Top }) {
      BookCover({
        title: this.book.name,
        bookId: this.bookId,
        coverUri: this.book.coverUri !== undefined ? this.book.coverUri : '',
        coverWidth: 420,
        cornerRadius: 0
      })
        .blur(24)
        .opacity(0.55)

      Column()
        .width('100%')
        .height(BACKDROP_HEIGHT)
        .linearGradient({
          angle: 180,
          // 关键：渐变的「全底色点」必须与内容实底 Column 的起点精确对齐。
          // 实测（dumpLayout）：分组标签行 Scroll 到 1031px、动作卡行（实底 Column 首节点）
          // 从 1072px 起。backdrop 高 480vp×3.5=1680px，故 1072/1680≈0.638。
          // 让色阶在 0.62（1042px，分组标签行之后、动作卡之前）就到 100% 底色并保持到底，
          // 这样其实底起点处已是纯底色、与内容实底完全同色 —— 接缝消失。
          // 拖到 0.8 才全黑会让 0.638 处仍留约 25% 褐色虚影，接上纯黑实底就是那条硬边。
          colors: [
            ['#00000000', 0],
            [this.backdropColor(0.12), 0.18],
            [this.backdropColor(0.32), 0.34],
            [this.backdropColor(0.62), 0.48],
            [this.backdropColor(0.88), 0.56],
            [this.backdropColor(1.0), 0.62],
            [this.backdropColor(1.0), 1]
          ]
        })
    }
    .width('100%')
    .height(BACKDROP_HEIGHT)
    .clip(true)
  }

  // ==================== 头部 ====================

  @Builder
  header() {
    Column({ space: Spacing.M }) {
      Row({ space: Spacing.L }) {
        // 封面：宽 112vp，高按 5:7 算出（上游默认比例）
        BookCover({
          title: this.book.name,
          bookId: this.bookId,
          coverUri: this.book.coverUri !== undefined ? this.book.coverUri : '',
          coverWidth: COVER_WIDTH,
          cornerRadius: 4,
          showShadow: true
        })
          .onClick(() => {
            this.toast('演示版：封面大图未接入（出口已挂号）');
          })
          .accessibilityText(`《${this.book.name}》封面`)

        // 右侧文字列
        Column({ space: Spacing.XS }) {
          Text(this.book.name)
            .fontSize(FontSize.TITLE_S)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(this.titleExpanded ? 6 : 2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .gesture(LongPressGesture({ repeat: false })
              .onAction(() => {
                this.titleExpanded = !this.titleExpanded;
              }))

          Text(`作者：${this.book.realAuthor}`)
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_secondary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          Text(`来源：${this.book.originName}`)
            .fontSize(FontSize.CAPTION)
            .fontColor($r('sys.color.brand'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .onClick(() => {
              this.toast(`演示版：查看书源「${this.book.originName}」（出口已挂号）`);
            })
        }
        .alignItems(HorizontalAlign.Start)
        .justifyContent(FlexAlign.Center)
        .layoutWeight(1)
        .padding({ top: Spacing.S, bottom: Spacing.S })
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      // 高亮标签行：搜索结果命中的词（上游 HighlightTagRow）
      if (this.book.highlightedTags.length > 0) {
        Row({ space: Spacing.S }) {
          ForEach(this.book.highlightedTags, (tag: string) => {
            Text(tag)
              .fontSize(FontSize.CAPTION)
              .fontColor($r('sys.color.brand'))
              .padding({ left: Spacing.S, right: Spacing.S, top: 2, bottom: 2 })
              .backgroundColor(CARD_FILL)
              .borderRadius(Radius.S)
          }, (tag: string) => tag)
        }
        .width('100%')
      }

      // 分类与分组行：横向滚动，右侧渐隐（上游 LazyRow + fadingEdge）
      if (this.book.kindLabels.length > 0 || this.groupNames.length > 0) {
        Scroll() {
          Row({ space: Spacing.S }) {
            if (this.groupNames.length > 0) {
              Text(groupNamesText(this.groupNames))
                .fontSize(FontSize.CAPTION)
                .fontColor($r('sys.color.font_secondary'))
                .padding({ left: Spacing.M, right: Spacing.M, top: Spacing.XS, bottom: Spacing.XS })
                .backgroundColor(CARD_FILL)
                .borderRadius(Radius.FULL)
                .maxLines(1)
            }
            ForEach(this.book.kindLabels, (label: string) => {
              Text(label)
                .fontSize(FontSize.CAPTION)
                .fontColor($r('sys.color.font_secondary'))
                .padding({ left: Spacing.M, right: Spacing.M, top: Spacing.XS, bottom: Spacing.XS })
                .backgroundColor(CARD_FILL)
                .borderRadius(Radius.FULL)
                .maxLines(1)
            }, (label: string) => label)
          }
          .alignItems(VerticalAlign.Center)
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .height(28)
        .align(Alignment.Start)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.M, bottom: Spacing.M })
  }

  // ==================== 动作区 ====================

  /** 第一格「书架」的图标：已在书架是书本，不在是「加入」 */
  private shelfIcon(): string {
    return this.inBookshelf ? 'sys.symbol.book' : 'sys.symbol.plus';
  }

  /** 第一格「书架」的文案：入架后 1 秒内提示可点移出，之后提示长按分组 */
  private shelfLabel(): string {
    if (this.shelfHintStage === 1) {
      return '点击移出书架';
    }
    if (this.shelfHintStage === 2) {
      return '长按分组';
    }
    return this.inBookshelf ? '已在书架' : '加入书架';
  }

  @Builder
  actionsRow() {
    Row({ space: Spacing.S }) {
      this.actionCard(this.shelfIcon(), this.shelfLabel(), () => {
        this.inBookshelf = !this.inBookshelf;
        if (this.inBookshelf) {
          this.shelfHintStage = 1;
          setTimeout(() => {
            this.shelfHintStage = 2;
          }, 1000);
        } else {
          this.shelfHintStage = 0;
        }
        this.toast(this.inBookshelf ? '已加入书架（演示）' : '已移出书架（演示）');
      });

      this.actionCard('sys.symbol.list_bullet', '查看目录', () => {
        this.toast('演示版：目录页未接入（出口已挂号）');
      });

      this.actionCard('sys.symbol.shuffle', '换源', () => {
        this.toast('演示版：换源面板未接入（出口已挂号）');
      });

      this.actionCard('sys.symbol.clock', '阅读记录', () => {
        this.openReadRecord();
      });
    }
    .width('100%')
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.S, bottom: Spacing.S })
  }

  @Builder
  actionCard(symbol: string, label: string, action: () => void) {
    Column({ space: Spacing.XS }) {
      SymbolGlyph($r(symbol))
        .fontSize(22)
        .fontColor([$r('sys.color.font_primary')])
      Text(label)
        .fontSize(FontSize.CAPTION)
        .fontColor($r('sys.color.font_secondary'))
        .maxLines(2)
        .textAlign(TextAlign.Center)
    }
    .layoutWeight(1)
    .height(ACTION_CARD_HEIGHT)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(CARD_FILL)
    .borderRadius(Radius.M)
    .border({ width: 0.5, color: CARD_STROKE })
    .onClick(action)
    .accessibilityText(label)
  }

  // ==================== 摘要区 ====================

  @Builder
  summaryBlock() {
    Column({ space: Spacing.XS }) {
      // 目录：当前章节
      Text(this.book.durChapterTitle !== undefined && this.book.durChapterTitle.length > 0
        ? `目录：${this.book.durChapterTitle}`
        : '目录：尚未开始阅读')
        .fontSize(FontSize.BODY)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      // 最新章
      if (this.book.latestChapterTitle !== undefined && this.book.latestChapterTitle.length > 0) {
        Text(`最新：${this.book.latestChapterTitle}`)
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }

      // 共 N 章 | 进度 | 字数
      Row({ space: Spacing.S }) {
        Text(`共 ${this.book.totalChapterNum} 章`)
          .fontSize(FontSize.CAPTION)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.brand'))
        Text('|')
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.font_tertiary'))
        Text(chapterProgressText(this.book))
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.font_secondary'))
        if (this.book.wordCount !== undefined && this.book.wordCount > 0) {
          Text('|')
            .fontSize(FontSize.CAPTION)
            .fontColor($r('sys.color.font_tertiary'))
          Text(wordCountText(this.book.wordCount))
            .fontSize(FontSize.CAPTION)
            .fontColor($r('sys.color.font_secondary'))
        }
      }
      .alignItems(VerticalAlign.Center)

      // 备注：有才显示，点开可编辑（编辑面板未接入）
      if (this.book.remark !== undefined && this.book.remark.length > 0) {
        Column() {
          Text(this.book.remark)
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(3)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding(Spacing.L)
        .backgroundColor(CARD_FILL)
        .borderRadius(Radius.M)
        .border({ width: 0.5, color: CARD_STROKE })
        // 上游是 spacedBy(4dp) + Spacer(4dp)，备注卡上下各留 12dp；这里 space 已给 4vp，补 8vp
        .margin({ top: Spacing.S })
        .onClick(() => {
          this.toast('演示版：编辑备注未接入（出口已挂号）');
        })
        .accessibilityText('备注，点击编辑')
      }

      // 简介
      Column({ space: Spacing.S }) {
        Text('简介')
          .fontSize(FontSize.BODY_S)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
        this.introBlock()
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .margin({ top: Spacing.S })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.S, bottom: Spacing.M })
  }

  /**
   * 简介正文。
   * 上游按 `<useweb>` / `<usehtml>` / `<md>` 前缀分四种渲染器；
   * 本阶段三种特殊型都按纯文本显示，并在行首标注类型，避免让人以为渲染器已接。
   */
  @Builder
  introBlock() {
    Column({ space: Spacing.XS }) {
      if (this.introTypeHint().length > 0) {
        Text(this.introTypeHint())
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.font_tertiary'))
      }
      Text(this.introBody())
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_secondary'))
        .lineHeight(22)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  private introContent(): IntroContent {
    return parseIntro(this.book.intro);
  }

  private introBody(): string {
    const content = this.introContent();
    return content.kind === 'none' ? '暂无简介' : content.body;
  }

  private introTypeHint(): string {
    const content = this.introContent();
    if (content.kind === 'web') {
      return '（网页简介，本阶段按纯文本显示）';
    }
    if (content.kind === 'html') {
      return '（HTML 简介，本阶段按纯文本显示）';
    }
    if (content.kind === 'markdown') {
      return '（Markdown 简介，本阶段按纯文本显示）';
    }
    return '';
  }

  // ==================== 人物 / 知识 / 事件 ====================

  @Builder
  sectionHeader(title: string) {
    Text(title)
      .fontSize(FontSize.BODY)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('sys.color.font_primary'))
  }

  @Builder
  charactersBlock() {
    Column({ space: Spacing.S }) {
      Row() {
        this.sectionHeader('人物')
        Blank()
        // 上游 BookInfoCharacters（BookInfoScreen.kt:2170-2238）是 4 个入口：
        // 列表 / 关系网 / 知识 / 事件，这里逐个对齐，图标取鸿蒙系统符号的近似项。
        this.smallAction('sys.symbol.list_bullet', '人物列表', () => {
          this.toast('演示版：人物列表未接入（出口已挂号）');
        });
        this.smallAction('sys.symbol.scope', '人物关系', () => {
          this.toast('演示版：人物关系网未接入（出口已挂号）');
        });
        this.smallAction('sys.symbol.book', '知识', () => {
          this.toast('演示版：知识列表未接入（出口已挂号）');
        });
        this.smallAction('sys.symbol.clock', '事件', () => {
          this.toast('演示版：事件列表未接入（出口已挂号）');
        });
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Row({ space: Spacing.S }) {
          ForEach(this.characters, (character: BookInfoCharacterView) => {
            this.characterCard(character);
          }, (character: BookInfoCharacterView) => character.id)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .align(Alignment.Start)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.S, bottom: Spacing.S })
  }

  @Builder
  smallAction(symbol: string, label: string, action: () => void) {
    Stack() {
      SymbolGlyph($r(symbol))
        .fontSize(18)
        .fontColor([$r('sys.color.font_secondary')])
    }
    .width(32)
    .height(32)
    .borderRadius(Radius.FULL)
    .backgroundColor(CARD_FILL)
    .alignContent(Alignment.Center)
    .margin({ left: Spacing.XS })
    .onClick(action)
    .accessibilityText(label)
  }

  @Builder
  characterCard(character: BookInfoCharacterView) {
    Column({ space: Spacing.XS }) {
      Row({ space: Spacing.S }) {
        Stack() {
          if (character.avatarUri !== undefined && character.avatarUri.length > 0) {
            Image(character.avatarUri)
              .width(36)
              .height(36)
              .borderRadius(Radius.FULL)
              .objectFit(ImageFit.Cover)
          } else {
            SymbolGlyph($r('sys.symbol.person_crop_circle_fill'))
              .fontSize(18)
              .fontColor([$r('sys.color.font_secondary')])
          }
        }
        .width(36)
        .height(36)
        .borderRadius(Radius.FULL)
        .backgroundColor($r('sys.color.comp_background_secondary'))
        .alignContent(Alignment.Center)

        Column({ space: 1 }) {
          Text(character.name)
            .fontSize(FontSize.BODY_S)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          if (roleLabel(character.role).length > 0) {
            Text(roleLabel(character.role))
              .fontSize(FontSize.CAPTION)
              .fontColor($r('sys.color.font_secondary'))
              .maxLines(1)
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (character.tags.length > 0) {
        Text(character.tags.join(' · '))
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.font_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }
    .width(CHARACTER_CARD_WIDTH)
    .alignItems(HorizontalAlign.Start)
    .padding(Spacing.M)
    .backgroundColor(CARD_FILL)
    .borderRadius(Radius.M)
    .border({ width: 0.5, color: CARD_STROKE })
    .onClick(() => {
      this.toast(`演示版：人物「${character.name}」详情未接入（出口已挂号）`);
    })
    .accessibilityText(`人物 ${character.name}`)
  }

  @Builder
  knowledgeBlock() {
    Column({ space: Spacing.S }) {
      Row() {
        this.sectionHeader('知识')
        Blank()
        this.smallAction('sys.symbol.chevron_right', '全部知识', () => {
          this.toast('演示版：知识列表未接入（出口已挂号）');
        });
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Row({ space: Spacing.S }) {
          ForEach(this.knowledge, (item: BookInfoKnowledgeView) => {
            Column({ space: Spacing.XS }) {
              Text(item.title)
                .fontSize(FontSize.BODY_S)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('sys.color.font_primary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(item.summary !== undefined && item.summary.length > 0 ? item.summary : '知识内容')
                .fontSize(FontSize.CAPTION)
                .fontColor($r('sys.color.font_secondary'))
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width(KNOWLEDGE_CARD_WIDTH)
            .alignItems(HorizontalAlign.Start)
            .padding(Spacing.M)
            .backgroundColor(CARD_FILL)
            .borderRadius(Radius.M)
            .border({ width: 0.5, color: CARD_STROKE })
            .onClick(() => {
              this.toast(`演示版：知识「${item.title}」未接入（出口已挂号）`);
            })
            .accessibilityText(`知识 ${item.title}`)
          }, (item: BookInfoKnowledgeView) => item.id)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .align(Alignment.Start)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.S, bottom: Spacing.S })
  }

  @Builder
  eventsBlock() {
    Column({ space: Spacing.S }) {
      Row() {
        this.sectionHeader('事件')
        Blank()
        this.smallAction('sys.symbol.chevron_right', '全部事件', () => {
          this.toast('演示版：事件列表未接入（出口已挂号）');
        });
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Row({ space: Spacing.S }) {
          ForEach(this.events, (event: BookInfoEventView) => {
            Column({ space: Spacing.XS }) {
              Text(eventTitle(event))
                .fontSize(FontSize.BODY_S)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('sys.color.font_primary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(event.content !== undefined && event.content.length > 0 ? event.content : '事件内容')
                .fontSize(FontSize.CAPTION)
                .fontColor($r('sys.color.font_secondary'))
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width(EVENT_CARD_WIDTH)
            .alignItems(HorizontalAlign.Start)
            .padding(Spacing.M)
            .backgroundColor(CARD_FILL)
            .borderRadius(Radius.M)
            .border({ width: 0.5, color: CARD_STROKE })
            .onClick(() => {
              this.toast('演示版：事件详情未接入（出口已挂号）');
            })
            .accessibilityText(`事件 ${eventTitle(event)}`)
          }, (event: BookInfoEventView) => event.id)
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .align(Alignment.Start)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.S, bottom: Spacing.S })
  }

  // ==================== 相关书籍 ====================

  @Builder
  relatedBlock() {
    ForEach(this.relatedBooks, (group: RelatedBooksView) => {
      Column({ space: Spacing.S }) {
        if (group.title.length > 0) {
          Row() {
            Text(group.title)
              .fontSize(FontSize.BODY)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('sys.color.font_primary'))
              .layoutWeight(1)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            // 只有 resolvedUrl 非空才有「查看全部」（上游 showMore 条件）
            if (group.resolvedUrl !== undefined && group.resolvedUrl.length > 0) {
              this.smallAction('sys.symbol.chevron_right', `查看全部${group.title}`, () => {
                this.toast(`演示版：${group.title}全部未接入（出口已挂号）`);
              });
            }
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }

        Scroll() {
          Row({ space: Spacing.M }) {
            ForEach(group.books, (item: RelatedBookItemView) => {
              Column({ space: Spacing.XS }) {
                BookCover({
                  title: item.name,
                  bookId: `${group.key}-${item.name}`,
                  coverUri: item.coverUri !== undefined ? item.coverUri : '',
                  coverWidth: RELATED_CARD_WIDTH,
                  cornerRadius: 4
                })
                Text(item.name)
                  .fontSize(FontSize.CAPTION)
                  .fontColor($r('sys.color.font_primary'))
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .width(RELATED_CARD_WIDTH)
              .alignItems(HorizontalAlign.Start)
              .onClick(() => {
                this.toast(`演示版：《${item.name}》的详情页未接入（出口已挂号）`);
              })
              .accessibilityText(`相关书籍 ${item.name}`)
            }, (item: RelatedBookItemView) => item.name)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .align(Alignment.Start)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE, top: Spacing.S, bottom: Spacing.M })
    }, (group: RelatedBooksView) => group.key)
  }

  // ==================== 分组选择面板 ====================

  private sheetBackground(): ResourceColor {
    const host = this.getUIContext().getHostContext();
    const abilityCtx = host as common.UIAbilityContext;
    const isDark = abilityCtx.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    return isDark ? '#202020' : '#F1F3F5';
  }

  private userGroups(): BookGroupView[] {
    const result: BookGroupView[] = [];
    for (let i = 0; i < MOCK_GROUPS.length; i++) {
      if (MOCK_GROUPS[i].isUserGroup) {
        result.push(MOCK_GROUPS[i]);
      }
    }
    return result;
  }

  @Builder
  groupSheetBody() {
    Column({ space: Spacing.S }) {
      Row() {
        Text('分组选择')
          .fontSize(FontSize.TITLE_S)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
        Stack() {
          SymbolGlyph($r('sys.symbol.checkmark'))
            .fontSize(18)
            .fontColor([$r('sys.color.font_primary')])
        }
        .width(36)
        .height(36)
        .borderRadius(Radius.FULL)
        .systemMaterial(new uiMaterial.ImmersiveMaterial({
          style: uiMaterial.ImmersiveStyle.THIN,
          materialColor: Glass.MATERIAL_TINT,
          interactive: true,
          lightEffect: { color: Glass.LIGHT_COLOR }
        }))
        .alignContent(Alignment.Center)
        .onClick(() => {
          this.groupSheetShow = false;
          this.toast('分组已更新（演示）');
        })
        .accessibilityText('确认')
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Column({ space: Spacing.S }) {
          ForEach(this.userGroups(), (group: BookGroupView) => {
            Row({ space: Spacing.M }) {
              Stack() {
                if ((this.draftGroupMask & group.groupId) !== 0) {
                  SymbolGlyph($r('sys.symbol.checkmark'))
                    .fontSize(14)
                    .fontColor([Color.White])
                }
              }
              .width(22)
              .height(22)
              .borderRadius(Radius.FULL)
              .backgroundColor((this.draftGroupMask & group.groupId) !== 0
                ? $r('sys.color.brand') : Color.Transparent)
              .border({
                width: 1.5,
                color: (this.draftGroupMask & group.groupId) !== 0
                  ? $r('sys.color.brand') : $r('sys.color.font_tertiary')
              })
              .alignContent(Alignment.Center)

              Text(group.groupName)
                .fontSize(FontSize.BODY)
                .fontColor($r('sys.color.font_primary'))
                .layoutWeight(1)
                .maxLines(1)

              Text(`${group.bookCount} 本`)
                .fontSize(FontSize.CAPTION)
                .fontColor($r('sys.color.font_secondary'))
            }
            .width('100%')
            .padding(Spacing.L)
            .backgroundColor(CARD_FILL)
            .borderRadius(Radius.M)
            .alignItems(VerticalAlign.Center)
            .onClick(() => {
              // 位掩码加减：与上游 GroupSelectSheet 同一语义
              if ((this.draftGroupMask & group.groupId) !== 0) {
                this.draftGroupMask = this.draftGroupMask - group.groupId;
              } else {
                this.draftGroupMask = this.draftGroupMask + group.groupId;
              }
            })
            .accessibilityText(`分组 ${group.groupName}`)
          }, (group: BookGroupView) => `${group.groupId}`)
        }
      }
      .constraintSize({ maxHeight: 560 })
      .scrollBar(BarState.Off)
      .width('100%')
      .align(Alignment.Top)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: Spacing.XL, right: Spacing.XL, top: Spacing.XL, bottom: Spacing.XL })
  }

  // ==================== 页面 ====================

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // 背景层：固定不滚动，HdsNavigation 必须透明才看得见
      this.backdrop()

      HdsNavigation() {
        Scroll(this.scroller) {
          Column() {
            // 顶栏让位
            Row()
              .width('100%')
              .height(this.topAreaHeight())

            this.header()

            // 动作区往后全部走实底，滚上来时把背景盖住
            Column() {
              this.actionsRow()

              if (this.hasExtras()) {
                this.charactersBlock()
                if (this.knowledge.length > 0) {
                  this.knowledgeBlock()
                }
                if (this.events.length > 0) {
                  this.eventsBlock()
                }
              }

              this.summaryBlock()

              this.relatedBlock()

              // 底部留白：让最后一块能滚过「阅读」浮动按钮
              Row()
                .width('100%')
                .height(Spacing.SCROLL_BOTTOM)
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .backgroundColor($r('sys.color.background_primary'))
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .height('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .align(Alignment.Top)
        // 用 onWillScroll 而非 onDidScroll：只有它带 scrollSource，
        // 能把 EdgeEffect.Spring 的回弹挡掉（与书架页 / 阅读记录页同一口径）。
        // Scroll 的回调是 4 参形式（xOffset, yOffset, scrollState, scrollSource），
        // 与 Grid / List 的 3 参形式不同，写错会报 ScrollOnWillScrollCallback 不匹配。
        .onWillScroll((xOffset: number, yOffset: number, scrollState: ScrollState, scrollSource: ScrollSource) => {
          if (scrollSource === ScrollSource.EDGE_EFFECT) {
            return;
          }
        })
      }
      .mode(NavigationMode.Stack)
      .hideBackButton(true)
      .hideToolBar(true)
      .titleMode(HdsNavigationTitleMode.FULL)
      .titleBar(this.titleBarOptions())
      .bindToScrollable([this.scroller])
      .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM])
      .width('100%')
      .height('100%')
      .backgroundColor(Color.Transparent)

      // 「阅读」浮动按钮：右下角，实心品牌色胶囊（上游 ExtendedFloatingActionButton）
      Row({ space: Spacing.S }) {
        SymbolGlyph($r('sys.symbol.book'))
          .fontSize(20)
          .fontColor([$r('sys.color.font_on_primary')])
        Text('阅读')
          .fontSize(FontSize.BODY)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_on_primary'))
      }
      .height(52)
      .padding({ left: Spacing.XL, right: Spacing.XL })
      .borderRadius(Radius.FULL)
      .backgroundColor($r('sys.color.brand'))
      .alignItems(VerticalAlign.Center)
      .position({ right: Spacing.PAGE, bottom: Spacing.XXL })
      .onClick(() => {
        this.toast('演示版：阅读器未接入（出口已挂号）');
      })
      .accessibilityText('阅读')
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.background_primary'))
    .bindSheet(this.groupSheetShow, this.groupSheetBody(), {
      height: SheetSize.FIT_CONTENT,
      detents: [SheetSize.FIT_CONTENT, SheetSize.LARGE],
      showClose: false,
      dragBar: true,
      backgroundColor: this.sheetBackground(),
      onDisappear: () => {
        this.groupSheetShow = false;
      }
    })
  }
}

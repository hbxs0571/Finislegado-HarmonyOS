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
  DetailDayGroup,
  ReadDisplayMode,
  ReadRecordDetailView,
  ReadRecordSessionView,
  ReadRecordView,
  SessionDayGroup,
  formatClock,
  formatCompactDuration,
  formatDateTime,
  formatFriendlyDate,
  formatReadDuration,
  groupDetailsByDate,
  groupSessionsByDate,
  matchesKeyword
} from '../model/ReadRecordView';
import {
  MOCK_READ_DETAILS,
  MOCK_READ_RECORDS,
  MOCK_READ_SESSIONS,
  findChapterTitle
} from '../mock/MockReadRecord';
import { BookCover } from '../components/BookCover';
import { Spacing, Radius, FontSize, Glass, Motion, MIN_TOUCH_TARGET } from '../theme/Tokens';

/**
 * 阅读记录页（二级界面）。
 *
 * 信息架构照上游
 * `legado-with-MD3/app/src/main/java/io/legado/app/ui/book/readRecord/ReadRecordScreen.kt`（1663 行）：
 * 顶栏 = 返回 + 标题（副标题写当前模式）+ 三个动作（模式切换 / 搜索 / 操作面板）；
 * 正文首项固定一张汇总卡，其后按三种显示模式铺开：
 * - 汇总 AGGREGATE：按日期分组，每组一张卡片，卡内一天一本一条（明细粒度）
 * - 时间线 TIMELINE：按日期分组，卡内每次连续阅读一个节点（会话粒度）
 * - 最近 LATEST：一本书一行，按最后阅读时间倒序（累计粒度）
 * 长按任意条目进入选择态，顶栏换成「已选择 N 项 + 删除」；左滑单条也能删。
 *
 * 骨架按 `docs/FRONTEND-SPEC.md`：HdsNavigation + 沉浸渐变模糊顶栏，
 * 顶栏内容放 stackBuilder（只有那里 uiMaterial 的玻璃才会渲染）。
 *
 * 数据是 mock（`mock/MockReadRecord.ets`），接后端时把三个数组换成 DAO 查询即可，
 * 页面里的分组/合并/格式化逻辑都写在 `model/ReadRecordView.ets`，与数据来源无关。
 */

/** 顶栏按钮尺寸，与其余页面同一口径（上游 SeriesIconButton.kt:54-55 的 TopBar 档） */
const TOP_BAR_BUTTON: number = 36;
const TOP_BAR_ICON: number = 20;
/** 状态栏到标题行的间距，与搜索页 / 订阅页对齐 */
const TITLE_TOP_GAP: number = 51;
/** 搜索框高度 */
const SEARCH_BAR_HEIGHT: number = 40;
/** 搜索框上下留白：标题行（含顶栏按钮）到搜索框 18，搜索框到内容 12 */
const SEARCH_GAP_TOP: number = 18;
const SEARCH_GAP_BOTTOM: number = 12;
/** 搜索态整块高度（上下留白 + 搜索框本身） */
const SEARCH_BLOCK_HEIGHT: number = SEARCH_GAP_TOP + SEARCH_BAR_HEIGHT + SEARCH_GAP_BOTTOM;
/** 汇总卡里的封面堆叠：单张宽 44，每张右移 12 */
const STACK_COVER_WIDTH: number = 44;
const STACK_COVER_STEP: number = 12;
/** 列表条目里的封面宽度（上游 LatestReadItem / ReadRecordItem 都是 44dp） */
const ROW_COVER_WIDTH: number = 44;
/** 时间线的竖线位置与线宽（上游 nodeRadius 4 / lineWidth 2 / timelineX 16） */
const TIMELINE_X: number = 16;
const TIMELINE_LINE_WIDTH: number = 2;
const TIMELINE_NODE_RADIUS: number = 4;

// ===== 日历热力图（上游 HeatmapConfig：cellSize 16 / cellSpacing 4 / cornerRadius 4 / legendSize 12）=====
const HEAT_CELL_SIZE: number = 16;
const HEAT_CELL_SPACING: number = 4;
const HEAT_CORNER: number = 4;
const HEAT_LEGEND_SIZE: number = 12;
/** 周列顶部留给月份标签的高度（上游 HeatmapWeekColumn 的 padding(top = 24.dp)） */
const HEAT_MONTH_LABEL_TOP: number = 24;
/** 0 档（无阅读）色块的不透明度（上游 onSurface.copy(alpha = 0.08f)） */
const HEAT_EMPTY_ALPHA: number = 0.08;
/** 1..4 档叠加在背景上的品牌色不透明度（上游 HEATMAP_LEVEL_ALPHAS） */
const HEAT_LEVEL_ALPHAS: number[] = [0.35, 0.55, 0.75, 1];

/** 浮层种类。 */
type ReadRecordOverlay = 'none' | 'actions_sheet' | 'calendar_sheet' | 'delete_confirm' | 'merge_dialog';

@Component
export struct ReadRecordPage {
  /** 返回上一级（由 Index 的 secondLevelPage 注入） */
  onBack?: () => void = undefined;

  // ==================== 数据 ====================

  /** 三种粒度的源数据；接后端时替换成查询结果 */
  private records: ReadRecordView[] = MOCK_READ_RECORDS;
  private details: ReadRecordDetailView[] = MOCK_READ_DETAILS;
  private sessions: ReadRecordSessionView[] = MOCK_READ_SESSIONS;

  // ==================== 状态 ====================

  @State displayMode: ReadDisplayMode = ReadDisplayMode.AGGREGATE;
  @State searchKey: string = '';
  @State isSearch: boolean = false;
  @State activeOverlay: ReadRecordOverlay = 'none';
  /** 日历浮层里选中的日期（yyyy-MM-dd），空串表示没选 */
  @State selectedDate: string = '';
  /** 选择态：被选中的条目 key 集合（用数组存，ArkUI 对 Map 的观测不可靠） */
  @State selectedKeys: string[] = [];
  /** 待删除的条目 key（删除确认对话框用） */
  @State pendingDeleteKeys: string[] = [];
  /** 合并对话框的目标书（书名 + 作者） */
  @State mergeTargetName: string = '';
  @State mergeTargetAuthor: string = '';
  /** 合并对话框里被勾选的候选 key */
  @State mergeCheckedKeys: string[] = [];
  /** 合并对话框的过滤词 */
  @State mergeFilterKey: string = '';
  /** 阅读记录总开关（上游「启用阅读记录」） */
  @State readRecordEnabled: boolean = true;
  /** 是否已关掉删除确认（上游 skipDeleteConfirm；关掉后操作面板多一项「恢复删除确认」） */
  @State skipDeleteConfirm: boolean = false;
  /** 待删除条目的粒度标记：区分「删一次阅读时段」与「删整本累计记录」 */
  @State pendingDeleteIsSession: boolean = false;
  @State pendingDeleteIsRecord: boolean = false;
  /** bindSheet 的开关（两个面板共用一条，同一节点只能挂一个 bindSheet） */
  @State sheetShow: boolean = false;
  /** 真沉浸式下让开状态栏的高度（vp），由 Index 测得并发布 */
  @StorageProp('safeAreaTop') safeAreaTop: number = 0;

  private scroller: Scroller = new Scroller();
  /** 日历浮层里横向周列用的滚动控制器（打开时滚到最右，即最新一周） */
  private heatScroller: Scroller = new Scroller();

  // ==================== 派生数据 ====================

  /** 明细按搜索词 + 选中日期过滤后按天分组 */
  private detailGroups(): DetailDayGroup[] {
    const filtered: ReadRecordDetailView[] = this.details.filter((d: ReadRecordDetailView) => {
      const dateOk: boolean = this.selectedDate.length === 0 || d.date === this.selectedDate;
      return dateOk && matchesKeyword(d.bookName, d.bookAuthor, this.searchKey);
    });
    return groupDetailsByDate(filtered);
  }

  /** 会话按搜索词 + 选中日期过滤后按天分组 */
  private sessionGroups(): SessionDayGroup[] {
    const filtered: ReadRecordSessionView[] = this.sessions.filter((s: ReadRecordSessionView) => {
      const dateOk: boolean = this.selectedDate.length === 0 || this.dateOfSession(s) === this.selectedDate;
      return dateOk && matchesKeyword(s.bookName, s.bookAuthor, this.searchKey);
    });
    return groupSessionsByDate(filtered);
  }

  /** 累计记录按搜索词过滤后按最后阅读时间倒序 */
  private latestRecords(): ReadRecordView[] {
    return this.records
      .filter((r: ReadRecordView) => matchesKeyword(r.bookName, r.bookAuthor, this.searchKey))
      .slice()
      .sort((a: ReadRecordView, b: ReadRecordView) => b.lastRead - a.lastRead);
  }

  private dateOfSession(s: ReadRecordSessionView): string {
    const d: Date = new Date(s.startTime);
    const m: string = d.getMonth() + 1 < 10 ? `0${d.getMonth() + 1}` : `${d.getMonth() + 1}`;
    const day: string = d.getDate() < 10 ? `0${d.getDate()}` : `${d.getDate()}`;
    return `${d.getFullYear()}-${m}-${day}`;
  }

  /** 当前模式下可见条目的总条数（判断空态用） */
  private visibleCount(): number {
    if (this.displayMode === ReadDisplayMode.AGGREGATE) {
      let n: number = 0;
      const groups: DetailDayGroup[] = this.detailGroups();
      for (let i = 0; i < groups.length; i++) {
        n += groups[i].items.length;
      }
      return n;
    }
    if (this.displayMode === ReadDisplayMode.TIMELINE) {
      let n: number = 0;
      const groups: SessionDayGroup[] = this.sessionGroups();
      for (let i = 0; i < groups.length; i++) {
        n += groups[i].items.length;
      }
      return n;
    }
    return this.latestRecords().length;
  }

  /** 汇总卡的书数与总时长：选了日期就按该日算，否则按全部累计算 */
  private summaryBookCount(): number {
    if (this.selectedDate.length > 0) {
      return this.detailGroups().reduce((sum: number, g: DetailDayGroup) => sum + g.items.length, 0);
    }
    return this.latestRecords().length;
  }

  private summaryTotalTime(): number {
    if (this.selectedDate.length > 0) {
      return this.detailGroups().reduce((sum: number, g: DetailDayGroup) => sum + g.totalTime, 0);
    }
    return this.records.reduce((sum: number, r: ReadRecordView) => sum + r.readTime, 0);
  }

  /** 汇总卡的标题：选了日期写「M月d日」，否则写「累计成就」 */
  private summaryTitle(): string {
    if (this.selectedDate.length > 0) {
      const parts: string[] = this.selectedDate.split('-');
      if (parts.length === 3) {
        return `${Number(parts[1])}月${Number(parts[2])}日`;
      }
      return this.selectedDate;
    }
    return '累计成就';
  }

  /** 汇总卡右侧堆叠的封面（最多 5 张） */
  private summaryCovers(): ReadRecordView[] {
    if (this.selectedDate.length > 0) {
      const groups: DetailDayGroup[] = this.detailGroups();
      if (groups.length === 0) {
        return [];
      }
      const seen: string[] = [];
      const result: ReadRecordView[] = [];
      const items: ReadRecordDetailView[] = groups[0].items;
      for (let i = 0; i < items.length && result.length < 3; i++) {
        const key: string = `${items[i].bookName}|${items[i].bookAuthor}`;
        if (seen.indexOf(key) < 0) {
          seen.push(key);
          result.push({
            deviceId: items[i].deviceId,
            bookName: items[i].bookName,
            bookAuthor: items[i].bookAuthor,
            readTime: items[i].readTime,
            lastRead: items[i].lastReadTime
          });
        }
      }
      return result;
    }
    return this.latestRecords().slice(0, 5);
  }

  /** 模式切换按钮的图标：汇总→列表，时间线→沙漏，最近→时钟（上游 Timeline/Schedule/List） */
  private modeIcon(): string {
    if (this.displayMode === ReadDisplayMode.TIMELINE) {
      return 'sys.symbol.hourglass';
    }
    if (this.displayMode === ReadDisplayMode.LATEST) {
      return 'sys.symbol.clock';
    }
    return 'sys.symbol.list_bullet';
  }

  /** 模式副标题（上游 read_record_view_aggregate/timeline/latest） */
  private modeSubtitle(): string {
    if (this.displayMode === ReadDisplayMode.TIMELINE) {
      return '时间线视图';
    }
    if (this.displayMode === ReadDisplayMode.LATEST) {
      return '最近阅读';
    }
    return '汇总视图';
  }

  private nextModeLabel(): string {
    if (this.displayMode === ReadDisplayMode.AGGREGATE) {
      return '切换到时间线视图';
    }
    if (this.displayMode === ReadDisplayMode.TIMELINE) {
      return '切换到最近阅读';
    }
    return '切换到汇总视图';
  }

  // ==================== 选择态 ====================

  private inSelectionMode(): boolean {
    return this.selectedKeys.length > 0;
  }

  private isSelected(key: string): boolean {
    return this.selectedKeys.indexOf(key) >= 0;
  }

  /** 点条目：选择态下切换选中，否则按业务动作走 */
  private onItemClick(key: string, normalAction: () => void): void {
    if (this.inSelectionMode()) {
      this.toggleSelected(key);
      return;
    }
    normalAction();
  }

  /** 长按条目：进入选择态并选中（上游 combinedClickable 的 onLongClick） */
  private onItemLongPress(key: string): void {
    if (!this.inSelectionMode()) {
      this.selectedKeys = [key];
      return;
    }
    this.toggleSelected(key);
  }

  private toggleSelected(key: string): void {
    const index: number = this.selectedKeys.indexOf(key);
    if (index >= 0) {
      const next: string[] = this.selectedKeys.slice();
      next.splice(index, 1);
      this.selectedKeys = next;
    } else {
      this.selectedKeys = this.selectedKeys.concat([key]);
    }
  }

  private clearSelection(): void {
    this.selectedKeys = [];
  }

  // ==================== 删除 ====================

  /** 请求删除：skipDeleteConfirm 为真时直接删，否则弹确认（上游 pendingDeleteCount 三档） */
  private requestDelete(keys: string[], isSession: boolean, isRecord: boolean): void {
    if (keys.length === 0) {
      return;
    }
    if (this.skipDeleteConfirm) {
      this.applyDelete(keys);
      return;
    }
    this.pendingDeleteKeys = keys;
    this.pendingDeleteIsSession = isSession;
    this.pendingDeleteIsRecord = isRecord;
    this.activeOverlay = 'delete_confirm';
  }

  /** 执行删除：按 key 前缀分派到三个数组（上游 deleteSelectedReadRecords） */
  private applyDelete(keys: string[]): void {
    const detailKeys: string[] = [];
    const sessionKeys: string[] = [];
    const recordKeys: string[] = [];
    for (let i = 0; i < keys.length; i++) {
      const k: string = keys[i];
      if (k.indexOf('detail|') === 0) {
        detailKeys.push(k);
      } else if (k.indexOf('session|') === 0) {
        sessionKeys.push(k);
      } else if (k.indexOf('record|') === 0) {
        recordKeys.push(k);
      }
    }
    if (detailKeys.length > 0) {
      this.details = this.details.filter((d: ReadRecordDetailView) => detailKeys.indexOf(this.detailKey(d)) < 0);
    }
    if (sessionKeys.length > 0) {
      this.sessions = this.sessions.filter((s: ReadRecordSessionView) => sessionKeys.indexOf(this.sessionKey(s)) < 0);
    }
    if (recordKeys.length > 0) {
      this.records = this.records.filter((r: ReadRecordView) => recordKeys.indexOf(this.recordKey(r)) < 0);
    }
    this.selectedKeys = [];
    this.pendingDeleteKeys = [];
    this.activeOverlay = 'none';
    this.toast('已删除');
  }

  private detailKey(d: ReadRecordDetailView): string {
    return `detail|${d.deviceId}|${d.bookName}|${d.bookAuthor}|${d.date}`;
  }

  private sessionKey(s: ReadRecordSessionView): string {
    return `session|${s.id}`;
  }

  private recordKey(r: ReadRecordView): string {
    return `record|${r.deviceId}|${r.bookName}|${r.bookAuthor}`;
  }

  // ==================== 合并 ====================

  /** 打开合并对话框：候选是所有同名（书名相同）的累计记录 */
  private openMerge(target: ReadRecordView): void {
    this.mergeTargetName = target.bookName;
    this.mergeTargetAuthor = target.bookAuthor;
    this.mergeFilterKey = '';
    // 初始勾选：书名相同的全部（上游 mergeKey 语义）
    const checked: string[] = [];
    for (let i = 0; i < this.records.length; i++) {
      if (this.records[i].bookName === target.bookName) {
        checked.push(this.recordKey(this.records[i]));
      }
    }
    this.mergeCheckedKeys = checked;
    this.activeOverlay = 'merge_dialog';
  }

  private mergeCandidates(): ReadRecordView[] {
    return this.records.filter((r: ReadRecordView) => {
      if (r.bookName !== this.mergeTargetName) {
        return false;
      }
      if (this.mergeFilterKey.length === 0) {
        return true;
      }
      return r.bookName.toLowerCase().indexOf(this.mergeFilterKey.toLowerCase()) >= 0
        || r.bookAuthor.toLowerCase().indexOf(this.mergeFilterKey.toLowerCase()) >= 0;
    });
  }

  private confirmMerge(): void {
    if (this.mergeCheckedKeys.length < 2) {
      this.toast('至少选择两条才能合并');
      return;
    }
    const kept: string = this.mergeCheckedKeys[0];
    let total: number = 0;
    let lastRead: number = 0;
    for (let i = 0; i < this.records.length; i++) {
      const r: ReadRecordView = this.records[i];
      if (this.mergeCheckedKeys.indexOf(this.recordKey(r)) >= 0) {
        total += r.readTime;
        if (r.lastRead > lastRead) {
          lastRead = r.lastRead;
        }
      }
    }
    const merged: ReadRecordView[] = [];
    let written: boolean = false;
    for (let i = 0; i < this.records.length; i++) {
      const r: ReadRecordView = this.records[i];
      if (this.mergeCheckedKeys.indexOf(this.recordKey(r)) >= 0) {
        if (!written) {
          merged.push({ deviceId: r.deviceId, bookName: r.bookName, bookAuthor: r.bookAuthor, readTime: total, lastRead: lastRead });
          written = true;
        }
      } else {
        merged.push(r);
      }
    }
    this.records = merged;
    this.activeOverlay = 'none';
    this.toast(`已合并 ${this.mergeCheckedKeys.length} 条记录（保留 ${kept.split('|')[1]}）`);
  }

  // ==================== 提示 ====================

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: 2000 });
  }

  // ==================== 顶栏 ====================

  /**
   * 切换搜索栏：走 animateTo，让「占位高度 + 搜索框自身」一起过渡，
   * 而不是硬切一帧出现（用户 m20163）。
   *
   * 只动 isSearch 这一个状态：topAreaHeight() 读它，搜索框的 if 也读它，
   * animateTo 会把这一帧里所有受影响的可动画属性一起补间。
   */
  private toggleSearch(): void {
    this.getUIContext().animateTo({
      duration: Motion.SHORT,
      curve: Curve.FastOutSlowIn
    }, () => {
      this.isSearch = !this.isSearch;
      if (!this.isSearch) {
        this.searchKey = '';
      }
    });
  }

  /** 顶栏占位高度：状态栏间距 + 标题行 + 段间距（搜索态再加一行搜索框） */
  private topAreaHeight(): number {
    if (this.isSearch) {
      // SEARCH_BLOCK_HEIGHT 已经含了搜索框上下的 18 / 12，不能再叠 Spacing.M
      return TITLE_TOP_GAP + MIN_TOUCH_TARGET + SEARCH_BLOCK_HEIGHT;
    }
    return TITLE_TOP_GAP + MIN_TOUCH_TARGET + Spacing.M;
  }

  /** 顶栏：渐变模糊蒙版 + 内容走 stackBuilder（系统材质区）。 */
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
      // 状态栏避让：stackBuilder 的内容从状态栏下沿开始，用真实占位行推开。
      Row()
        .width('100%')
        .height(TITLE_TOP_GAP)

      // 标题行
      Row() {
        // 选择态下返回键变成「退出选择」（上游 navigationIcon 同语义）
        this.circleButton('sys.symbol.chevron_left', this.inSelectionMode() ? '退出选择' : '返回', () => {
          if (this.inSelectionMode()) {
            this.clearSelection();
            return;
          }
          if (this.onBack !== undefined) {
            this.onBack();
          }
        });

        Column({ space: 2 }) {
          Text(this.inSelectionMode() ? `已选择 ${this.selectedKeys.length} 项` : '阅读记录')
            .fontSize(this.inSelectionMode() ? FontSize.TITLE : FontSize.TITLE_L)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('sys.color.font_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          if (!this.inSelectionMode()) {
            Text(this.modeSubtitle())
              .fontSize(FontSize.CAPTION)
              .fontColor($r('sys.color.font_secondary'))
              .maxLines(1)
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .margin({ left: Spacing.S, right: Spacing.S })

        if (this.inSelectionMode()) {
          // 选择态只有一个删除（上游同）
          this.circleButton('sys.symbol.trash', `删除已选 ${this.selectedKeys.length} 项`, () => {
            this.requestDelete(this.selectedKeys, false, false);
          });
        } else {
          // 模式切换（循环 汇总→时间线→最近）
          this.circleButton(this.modeIcon(), this.nextModeLabel(), () => {
            this.cycleMode();
          });
          // 搜索
          this.circleButton('sys.symbol.magnifyingglass', '搜索书名或作者', () => {
            this.toggleSearch();
          }, this.isSearch);
          // 操作面板
          this.circleButton('sys.symbol.more', '更多操作', () => {
            this.openSheet('actions_sheet');
          });
        }
      }
      .width('100%')
      .height(MIN_TOUCH_TARGET)
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.PAGE, right: Spacing.PAGE })

      // 搜索框行：与搜索页同一份玻璃配方，但不挂空间动效（输入区要稳定）
      if (this.isSearch) {
        // 上下留白用真实占位行，不用 padding ——
        // stackBuilder 容器高度固定，padding 会被压缩（实测 18vp 只剩 11vp）。
        Column() {
          Row()
            .width('100%')
            .height(SEARCH_GAP_TOP)

          Row() {
            Row() {
              SymbolGlyph($r('sys.symbol.magnifyingglass'))
                .fontSize(16)
                .fontColor([$r('sys.color.font_tertiary')])
                .margin({ right: Spacing.S })
              TextInput({ text: $$this.searchKey, placeholder: '搜索书名或作者' })
                .layoutWeight(1)
                .height(SEARCH_BAR_HEIGHT)
                .padding(0)
                .backgroundColor(Color.Transparent)
                .fontSize(FontSize.BODY)
                .fontColor($r('sys.color.font_primary'))
                .placeholderColor($r('sys.color.font_tertiary'))
                .placeholderFont({ size: FontSize.BODY })
                .onChange((value: string) => {
                  this.searchKey = value;
                })
              if (this.searchKey.length > 0) {
                SymbolGlyph($r('sys.symbol.xmark_circle_fill'))
                  .fontSize(16)
                  .fontColor([$r('sys.color.font_tertiary')])
                  .margin({ left: Spacing.S })
                  .onClick(() => {
                    this.searchKey = '';
                  })
                  .accessibilityText('清空输入')
              }
            }
            .layoutWeight(1)
            .height(SEARCH_BAR_HEIGHT)
            .alignItems(VerticalAlign.Center)
            .padding({ left: Spacing.M, right: Spacing.M })
            .borderRadius(Radius.FULL)
            .systemMaterial(new uiMaterial.ImmersiveMaterial({
              style: uiMaterial.ImmersiveStyle.THIN,
              materialColor: Glass.MATERIAL_TINT
            }))
          }
          .width('100%')
          .padding({ left: Spacing.PAGE, right: Spacing.PAGE })

          Row()
            .width('100%')
            .height(SEARCH_GAP_BOTTOM)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        // 出现时淡入 + 从上方 8vp 落下，消失时反向。位移量取 8vp 而不是整块高度：
        // 整块下滑会和顶栏占位高度的补间撞在一起，看起来像被拽下来。
        .transition(TransitionEffect.OPACITY
          .combine(TransitionEffect.translate({ y: -8 }))
          .animation({ duration: Motion.SHORT, curve: Curve.FastOutSlowIn }))
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  /** 顶栏玻璃圆按钮。active 时用选中色（上游 TopBarAnimatedActionButton 的 checked）。 */
  @Builder
  circleButton(symbol: string, label: string, action: () => void, active: boolean = false) {
    Stack() {
      SymbolGlyph($r(symbol))
        .fontSize(TOP_BAR_ICON)
        .fontColor([active ? $r('sys.color.font_on_primary') : $r('sys.color.font_primary')])
    }
    .width(TOP_BAR_BUTTON)
    .height(TOP_BAR_BUTTON)
    .borderRadius(Radius.FULL)
    .backgroundColor(active ? $r('sys.color.brand') : Color.Transparent)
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

  private cycleMode(): void {
    if (this.displayMode === ReadDisplayMode.AGGREGATE) {
      this.displayMode = ReadDisplayMode.TIMELINE;
    } else if (this.displayMode === ReadDisplayMode.TIMELINE) {
      this.displayMode = ReadDisplayMode.LATEST;
    } else {
      this.displayMode = ReadDisplayMode.AGGREGATE;
    }
    this.clearSelection();
    this.scroller.scrollTo({ xOffset: 0, yOffset: 0 });
  }

  // ==================== 页面 ====================

  build() {
    Stack({ alignContent: Alignment.Top }) {
      HdsNavigation() {
        List({ scroller: this.scroller }) {
          // 顶栏让位：真实占位项，不用 contentStartOffset ——
          // 这个列表首项是汇总卡，占位项写在这里与它同属一个滚动流，滚起来一起走。
          ListItem() {
            Row()
              .width('100%')
              .height(this.topAreaHeight())
          }

          if (this.visibleCount() === 0) {
            ListItem() {
              this.emptyBlock()
            }
          } else {
            // 汇总卡（上游首项固定 summary_card）
            ListItem() {
              this.summaryCard()
            }

            if (this.displayMode === ReadDisplayMode.AGGREGATE) {
              this.aggregateList()
            } else if (this.displayMode === ReadDisplayMode.TIMELINE) {
              this.timelineList()
            } else {
              this.latestList()
            }
          }

          // 底部留白：页签栏是悬浮胶囊，内容要能滚到它下面
          ListItem() {
            Row()
              .width('100%')
              .height(Spacing.SCROLL_BOTTOM)
          }
        }
        .width('100%')
        .height('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .padding({ left: Spacing.PAGE, right: Spacing.PAGE })
        .onWillScroll((scrollOffset: number, scrollState: ScrollState, scrollSource: ScrollSource) => {
          // 二级页不驱动页签栏，这里只留过滤说明：回弹（EDGE_EFFECT）不算用户滚动。
          // 目前无滚动联动逻辑，保留回调是为了与其余页同一形状，将来加联动不用改结构。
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
      .backgroundColor($r('sys.color.background_primary'))
      .bindSheet($$this.sheetShow, this.sheetBody(), {
        height: SheetSize.FIT_CONTENT,
        detents: [SheetSize.FIT_CONTENT, SheetSize.LARGE],
        showClose: false,
        dragBar: false,
        backgroundColor: this.sheetBackground(),
        onDisappear: () => {
          this.sheetShow = false;
          this.activeOverlay = 'none';
        }
      })

      // 对话框类浮层：自绘遮罩 + 居中卡片
      if (this.activeOverlay === 'delete_confirm' || this.activeOverlay === 'merge_dialog') {
        this.dialogLayer()
      }
    }
    .width('100%')
    .height('100%')
  }

  // ==================== 空态 ====================

  @Builder
  emptyBlock() {
    Column({ space: Spacing.M }) {
      SymbolGlyph($r('sys.symbol.clock'))
        .fontSize(48)
        .fontColor([$r('sys.color.font_tertiary')])
      Text(this.searchKey.length > 0 ? '没有匹配的阅读记录' : '还没有阅读记录')
        .fontSize(FontSize.BODY)
        .fontColor($r('sys.color.font_secondary'))
        .textAlign(TextAlign.Center)
      Text(this.searchKey.length > 0 ? '换个关键词试试' : '开始阅读后这里会按日期记录你的阅读时长')
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_tertiary'))
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ top: Spacing.XXL * 2, bottom: Spacing.XXL })
    .justifyContent(FlexAlign.Center)
  }

  // ==================== 汇总卡 ====================

  @Builder
  summaryCard() {
    Row() {
      Column({ space: Spacing.XS }) {
        Text(this.summaryTitle())
          .fontSize(FontSize.BODY_S)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.brand'))
        Row() {
          Text('共 ')
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.font_primary'))
          Text(`${this.summaryBookCount()}`)
            .fontSize(FontSize.TITLE)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('sys.color.brand'))
          Text(' 本')
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.font_primary'))
        }
        .alignItems(VerticalAlign.Bottom)
        Text(`总阅读时长 ${formatCompactDuration(this.summaryTotalTime())}`)
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.font_secondary'))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (this.summaryCovers().length > 0) {
        this.bookStack()
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding(Spacing.L)
    .backgroundColor('#14FFFFFF')
    .borderRadius(Radius.L)
    .border({ width: 0.5, color: '#1AFFFFFF' })
    .margin({ bottom: Spacing.S })
  }

  /** 封面堆叠（上游 BookStackView：每张右移 12、±3 度旋转、阴影 4） */
  @Builder
  bookStack() {
    Stack({ alignContent: Alignment.Start }) {
      ForEach(this.summaryCovers(), (record: ReadRecordView, index: number) => {
        Stack() {
          BookCover({
            title: record.bookName,
            bookId: record.bookName,
            coverWidth: STACK_COVER_WIDTH,
            cornerRadius: 4,
            showShadow: true
          })
        }
        .margin({ left: index * STACK_COVER_STEP })
        .rotate({ angle: index % 2 === 0 ? 3 : -3 })
        .zIndex(index)
      }, (record: ReadRecordView) => record.bookName)
    }
    .width(STACK_COVER_WIDTH + STACK_COVER_STEP * (this.summaryCovers().length - 1))
    .height(STACK_COVER_WIDTH / (5 / 7))
  }

  // ==================== 汇总模式（明细粒度） ====================

  @Builder
  aggregateList() {
    ForEach(this.detailGroups(), (group: DetailDayGroup) => {
      // 日期头
      ListItem() {
        this.dateHeader(group.date, group.totalTime)
      }

      ForEach(group.items, (item: ReadRecordDetailView, index: number) => {
        ListItem() {
          this.detailRow(item, index === group.items.length - 1)
        }
        .swipeAction({
          end: {
            builder: (): void => {
              this.swipeDeleteBuilder()
            },
            actionAreaDistance: 72,
            onAction: () => {
              this.requestDelete([this.detailKey(item)], false, false);
            }
          }
        })
      }, (item: ReadRecordDetailView) => this.detailKey(item))

      // 组间留白
      ListItem() {
        Row()
          .width('100%')
          .height(Spacing.S)
      }
    }, (group: DetailDayGroup) => `agg-${group.date}`)
  }

  /** 日期头：左侧日期（今天/昨天/N天前），右侧当天总时长胶囊（上游 DateHeader） */
  @Builder
  dateHeader(date: string, totalTime: number) {
    Row({ space: Spacing.M }) {
      Text(formatFriendlyDate(date))
        .fontSize(FontSize.BODY_S)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.brand'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      Text(formatReadDuration(totalTime))
        .fontSize(FontSize.CAPTION)
        .fontColor($r('sys.color.font_secondary'))
        .padding({ left: Spacing.S, right: Spacing.S, top: 2, bottom: 2 })
        .backgroundColor($r('sys.color.comp_background_secondary'))
        .borderRadius(Radius.S)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.S })
    .backgroundColor('#14FFFFFF')
    .borderRadius({ topLeft: Radius.L, topRight: Radius.L })
  }

  /** 汇总模式的一条明细：封面 + 书名/作者 + 当天时长（上游 ReadRecordItem） */
  @Builder
  detailRow(item: ReadRecordDetailView, isLast: boolean) {
    Row() {
      BookCover({
        title: item.bookName,
        bookId: item.bookName,
        coverWidth: ROW_COVER_WIDTH,
        cornerRadius: 4
      })
      this.checkmark(this.detailKey(item))
      Column({ space: Spacing.XS }) {
        Text(item.bookName)
          .fontSize(FontSize.BODY)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(item.bookAuthor)
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.font_secondary'))
          .maxLines(1)
        Text(`阅读 ${formatReadDuration(item.readTime)}`)
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.brand'))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: this.inSelectionMode() ? Spacing.S : Spacing.M })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding(Spacing.M)
    .backgroundColor(this.isSelected(this.detailKey(item))
      ? $r('sys.color.comp_background_secondary')
      : '#14FFFFFF')
    .borderRadius(isLast ? { bottomLeft: Radius.L, bottomRight: Radius.L } : 0)
    .onClick(() => {
      this.onItemClick(this.detailKey(item), () => {
        this.toast(`演示版：${item.bookName} 的阅读器未接入（出口已挂号）`);
      });
    })
    .gesture(
      LongPressGesture({ repeat: false })
        .onAction(() => {
          this.onItemLongPress(this.detailKey(item));
        })
    )
    .accessibilityText(`${item.bookName}，${item.bookAuthor}，阅读 ${formatReadDuration(item.readTime)}`)
  }

  // ==================== 时间线模式（会话粒度） ====================

  @Builder
  timelineList() {
    ForEach(this.sessionGroups(), (group: SessionDayGroup) => {
      ListItem() {
        this.dateHeader(group.date, this.sessionTotal(group))
      }

      ForEach(group.items, (item: ReadRecordSessionView, index: number) => {
        ListItem() {
          this.sessionRow(item, index === group.items.length - 1)
        }
        .swipeAction({
          end: {
            builder: (): void => {
              this.swipeDeleteBuilder()
            },
            actionAreaDistance: 72,
            onAction: () => {
              this.requestDelete([this.sessionKey(item)], true, false);
            }
          }
        })
      }, (item: ReadRecordSessionView) => this.sessionKey(item))

      ListItem() {
        Row()
          .width('100%')
          .height(Spacing.S)
      }
    }, (group: SessionDayGroup) => `tl-${group.date}`)
  }

  private sessionTotal(group: SessionDayGroup): number {
    return group.items.reduce((sum: number, s: ReadRecordSessionView) => sum + (s.endTime - s.startTime), 0);
  }

  /**
   * 时间线的一条：左侧竖线 + 节点圆点（上游 TimelineSessionItem 用 drawBehind 画的）。
   * ArkUI 没有 drawBehind，用 Stack 叠一条 2vp 宽的竖线 + 一个圆点实现。
   */
  @Builder
  sessionRow(item: ReadRecordSessionView, isLast: boolean) {
    Row() {
      // 时间轴：竖线就是这列自身的背景（宽 2vp，alignSelf 拉满行高），
      // 节点圆点叠在它中心并向外溢出（Stack 默认不裁剪子项）。
      //
      // 不能用「Stack 里放一条 height('100%') 的线」：Row 的高度由子项决定，
      // 而子项又要 100% 父高，形成循环 —— 实测被解析成 1972px，
      // 整行被撑高、内容被推到底部（截图 tl1.png / tl6.png）。
      // 让这条线自己不参与高度计算（只有背景色 + 固定尺寸的圆点），循环即消失。
      Stack({ alignContent: Alignment.Center }) {
        Row()
          .width(TIMELINE_NODE_RADIUS * 2)
          .height(TIMELINE_NODE_RADIUS * 2)
          .backgroundColor($r('sys.color.brand'))
          .borderRadius(Radius.FULL)
      }
      .width(TIMELINE_LINE_WIDTH)
      .alignSelf(ItemAlign.Stretch)
      .backgroundColor($r('sys.color.comp_divider'))
      .margin({ right: TIMELINE_X * 2 - TIMELINE_LINE_WIDTH })

      // 时刻
      Text(formatClock(item.endTime))
        .fontSize(FontSize.CAPTION)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('sys.color.font_secondary'))
        .width(44)

      BookCover({
        title: item.bookName,
        bookId: item.bookName,
        coverWidth: ROW_COVER_WIDTH,
        cornerRadius: 4
      })
      this.checkmark(this.sessionKey(item))

      Column({ space: Spacing.XS }) {
        Text(item.bookName)
          .fontSize(FontSize.BODY)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(item.bookAuthor)
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.font_secondary'))
          .maxLines(1)
        Text(findChapterTitle(item.bookName, item.chapterIndex))
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.font_tertiary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: this.inSelectionMode() ? Spacing.S : Spacing.M })

      Text(formatReadDuration(item.endTime - item.startTime))
        .fontSize(FontSize.CAPTION)
        .fontColor($r('sys.color.brand'))
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.M })
    .backgroundColor(this.isSelected(this.sessionKey(item))
      ? $r('sys.color.comp_background_secondary')
      : '#14FFFFFF')
    .borderRadius(isLast ? { bottomLeft: Radius.L, bottomRight: Radius.L } : 0)
    .onClick(() => {
      this.onItemClick(this.sessionKey(item), () => {
        this.toast(`演示版：${item.bookName} 的阅读器未接入（出口已挂号）`);
      });
    })
    .gesture(
      LongPressGesture({ repeat: false })
        .onAction(() => {
          this.onItemLongPress(this.sessionKey(item));
        })
    )
    .accessibilityText(`${item.bookName}，${item.bookAuthor}，${formatClock(item.endTime)}，${formatReadDuration(item.endTime - item.startTime)}`)
  }

  // ==================== 最近模式（累计粒度） ====================

  @Builder
  latestList() {
    ForEach(this.latestRecords(), (record: ReadRecordView) => {
      ListItem() {
        this.latestRow(record)
      }
      // 方向对齐上游 LatestReadItem：startAction = 删除、endAction = 合并。
      // ArkUI 与 Compose 同语义：start 是条目起始端（向右滑露出，在左），end 是末尾端（向左滑露出，在右）。
      // 所以「右滑露删除」挂 start、「左滑露合并」挂 end。
      .swipeAction({
        start: {
          builder: (): void => {
            this.swipeDeleteBuilder()
          },
          actionAreaDistance: 72,
          onAction: () => {
            this.requestDelete([this.recordKey(record)], false, true);
          }
        },
        end: {
          builder: (): void => {
            this.swipeMergeBuilder()
          },
          actionAreaDistance: 72,
          onAction: () => {
            this.openMerge(record);
          }
        }
      })
    }, (record: ReadRecordView) => this.recordKey(record))
  }

  /** 最近模式的一行：封面 + 书名/作者 + 时长 · 最后阅读时间（上游 LatestReadItem） */
  @Builder
  latestRow(record: ReadRecordView) {
    Row() {
      BookCover({
        title: record.bookName,
        bookId: record.bookName,
        coverWidth: ROW_COVER_WIDTH,
        cornerRadius: 4
      })
      this.checkmark(this.recordKey(record))
      Column({ space: Spacing.XS }) {
        Text(record.bookName)
          .fontSize(FontSize.BODY)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(record.bookAuthor)
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.font_secondary'))
          .maxLines(1)
        Text(`${formatReadDuration(record.readTime)} · ${formatDateTime(record.lastRead)}`)
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.brand'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .margin({ left: this.inSelectionMode() ? Spacing.S : Spacing.M })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ left: Spacing.L, right: Spacing.L, top: Spacing.M, bottom: Spacing.M })
    .backgroundColor(this.isSelected(this.recordKey(record))
      ? $r('sys.color.comp_background_secondary')
      : '#14FFFFFF')
    .borderRadius(Radius.L)
    .margin({ bottom: Spacing.S })
    .onClick(() => {
      this.onItemClick(this.recordKey(record), () => {
        this.toast(`演示版：${record.bookName} 的阅读器未接入（出口已挂号）`);
      });
    })
    .gesture(
      LongPressGesture({ repeat: false })
        .onAction(() => {
          this.onItemLongPress(this.recordKey(record));
        })
    )
    .accessibilityText(`${record.bookName}，${record.bookAuthor}，${formatReadDuration(record.readTime)}，最后阅读 ${formatDateTime(record.lastRead)}`)
  }

  // ==================== 选择态勾选标记 ====================

  /** 勾选标记：只在选择态出现（上游 SelectionCheckmark） */
  @Builder
  checkmark(key: string) {
    if (this.inSelectionMode()) {
      Stack() {
        if (this.isSelected(key)) {
          SymbolGlyph($r('sys.symbol.checkmark'))
            .fontSize(14)
            .fontColor([Color.White])
        }
      }
      .width(22)
      .height(22)
      .alignContent(Alignment.Center)
      .borderRadius(Radius.FULL)
      .backgroundColor(this.isSelected(key) ? $r('sys.color.brand') : Color.Transparent)
      .border({
        width: this.isSelected(key) ? 0 : 1.5,
        color: $r('sys.color.font_tertiary')
      })
      .margin({ left: Spacing.S })
    }
  }

  // ==================== 左滑动作 ====================

  /** 左滑露出的删除按钮（swipeAction 的 builder 最上层必须是单个组件） */
  @Builder
  swipeDeleteBuilder() {
    Row() {
      SymbolGlyph($r('sys.symbol.trash'))
        .fontSize(20)
        .fontColor([Color.White])
    }
    .width(72)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor($r('sys.color.warning'))
    .borderRadius(Radius.S)
    .accessibilityText('删除')
  }

  /** 左滑露出的合并按钮（仅最近模式右端） */
  @Builder
  swipeMergeBuilder() {
    Row() {
      SymbolGlyph($r('sys.symbol.merges'))
        .fontSize(20)
        .fontColor([Color.White])
    }
    .width(72)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor($r('sys.color.brand'))
    .borderRadius(Radius.S)
    .accessibilityText('合并同名书籍的阅读记录')
  }

  // ==================== 浮层：bindSheet ====================

  /** activeOverlay 变化时同步 sheet 开关（@Watch 只能挂在状态上，这里用方法在赋值处同步） */
  private openSheet(kind: ReadRecordOverlay): void {
    this.activeOverlay = kind;
    this.sheetShow = true;
  }

  @Builder
  sheetBody() {
    Column() {
      // 标题行：标题 + 玻璃圆关闭按钮
      Row() {
        Text(this.activeOverlay === 'calendar_sheet' ? '阅读日历' : '阅读记录设置')
          .fontSize(FontSize.TITLE_S)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('sys.color.font_primary'))
          .layoutWeight(1)
        Row() {
          SymbolGlyph($r('sys.symbol.xmark'))
            .fontSize(20)
            .fontColor([$r('sys.color.font_primary')])
        }
        .width(MIN_TOUCH_TARGET)
        .height(MIN_TOUCH_TARGET)
        .justifyContent(FlexAlign.Center)
        .borderRadius(Radius.FULL)
        .systemMaterial(new uiMaterial.ImmersiveMaterial({
          style: uiMaterial.ImmersiveStyle.THIN,
          materialColor: Glass.MATERIAL_TINT,
          interactive: true,
          lightEffect: { color: Glass.LIGHT_COLOR }
        }))
        .onClick(() => {
          this.sheetShow = false;
          this.activeOverlay = 'none';
        })
        .accessibilityText('关闭')
      }
      .width('100%')
      .height(MIN_TOUCH_TARGET)
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.PAGE, right: Spacing.S, bottom: Spacing.S })

      Scroll() {
        Column() {
          if (this.activeOverlay === 'calendar_sheet') {
            this.calendarContent()
          } else {
            this.actionsContent()
          }
        }
        .width('100%')
      }
      .scrollBar(BarState.Off)
      .constraintSize({ maxHeight: 560 })
    }
    .width('100%')
  }

  /** 面板底色：跟着当前颜色模式走（与 SearchPage.sheetBackground 同口径）。 */
  private sheetBackground(): ResourceColor {
    const host = this.getUIContext().getHostContext();
    let isDark: boolean = true;
    if (host !== undefined) {
      const abilityCtx = host as common.UIAbilityContext;
      isDark = abilityCtx.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    }
    return isDark ? '#202020' : '#F1F3F5';
  }

  // ==================== 操作面板（上游 ReadRecordActionsSheet 六项） ====================

  @Builder
  actionsContent() {
    Column({ space: Spacing.S }) {
      // ① 阅读日历
      this.actionRow($r('sys.symbol.calendar'), '阅读日历', '按天查看读过什么', () => {
        this.sheetShow = false;
        this.openSheet('calendar_sheet');
      })
      // ② 启用阅读记录（开关）
      Row({ space: Spacing.M }) {
        SymbolGlyph($r('sys.symbol.clock'))
          .fontSize(20)
          .fontColor([$r('sys.color.brand')])
        Column({ space: 2 }) {
          Text('启用阅读记录')
            .fontSize(FontSize.BODY)
            .fontColor($r('sys.color.font_primary'))
          Text('关闭后不再统计新的阅读时长')
            .fontSize(FontSize.CAPTION)
            .fontColor($r('sys.color.font_tertiary'))
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.readRecordEnabled })
          .onChange((isOn: boolean) => {
            this.readRecordEnabled = isOn;
            this.toast(isOn ? '已启用阅读记录' : '已停用阅读记录');
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .padding(Spacing.M)
      .borderRadius(Radius.M)
      .backgroundColor($r('sys.color.comp_background_secondary'))

      // ③ 扫描问题
      this.actionRow($r('sys.symbol.magnifyingglass'), '扫描问题', '检查重复与异常的阅读记录', () => {
        this.sheetShow = false;
        this.toast('演示版：扫描未接入（出口已挂号）');
      })
      // ④ 修复数据库
      this.actionRow($r('sys.symbol.merges'), '修复数据库', '合并重复会话、清理孤儿记录', () => {
        this.sheetShow = false;
        this.toast('演示版：修复未接入（出口已挂号）');
      })
      // ⑤ 恢复删除确认（仅在已关掉提醒时出现，上游同）
      if (this.skipDeleteConfirm) {
        this.actionRow($r('sys.symbol.trash'), '恢复删除确认', '删除前重新弹出确认框', () => {
          this.skipDeleteConfirm = false;
          this.sheetShow = false;
          this.toast('已恢复删除确认');
        })
      }
      // ⑥ 清空阅读记录
      this.actionRow($r('sys.symbol.trash'), '清空阅读记录', '删除全部阅读记录，不可恢复', () => {
        this.sheetShow = false;
        this.pendingDeleteKeys = this.records.map((r: ReadRecordView) => this.recordKey(r));
        this.pendingDeleteIsRecord = true;
        this.pendingDeleteIsSession = false;
        this.activeOverlay = 'delete_confirm';
      }, true)
    }
    .width('100%')
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, bottom: Spacing.L })
  }

  /** 操作面板的一行（图标 + 标题 + 说明 + 右侧箭头） */
  @Builder
  actionRow(symbol: Resource, title: string, desc: string, action: () => void, danger: boolean = false) {
    Row({ space: Spacing.M }) {
      SymbolGlyph(symbol)
        .fontSize(20)
        .fontColor([danger ? $r('sys.color.warning') : $r('sys.color.brand')])
      Column({ space: 2 }) {
        Text(title)
          .fontSize(FontSize.BODY)
          .fontColor(danger ? $r('sys.color.warning') : $r('sys.color.font_primary'))
        Text(desc)
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.font_tertiary'))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(16)
        .fontColor([$r('sys.color.font_tertiary')])
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding(Spacing.M)
    .borderRadius(Radius.M)
    .backgroundColor($r('sys.color.comp_background_secondary'))
    .onClick(action)
    .accessibilityText(`${title}，${desc}`)
  }

  // ==================== 日历浮层（上游 HeatmapCalendarSection） ====================

  /**
   * 日历内容：按上游 `HeatmapCalendarSection`（ReadRecordScreen.kt:858-930）重做。
   *
   * 形态是 GitHub 那种「按周分列」的热力图，不是月历：
   * 左侧一列星期标签（只显示一/三/五/日，其余留空省纵向空间），
   * 右侧横向滚动的周列，每列 7 个色块（无日期数字，颜色深浅表示当天阅读量），
   * 范围从「最早有数据的日期前 1 个月」到「最晚有数据的日期」，
   * 打开时自动滚到最右（最新一周）。底部是 5 档色阶图例。
   */
  @Builder
  calendarContent() {
    Column({ space: Spacing.L }) {
      Row() {
        this.weekdayLabels()
        Scroll(this.heatScroller) {
          Row({ space: HEAT_CELL_SPACING }) {
            // 最早数据之前用虚线框提示「没有更早数据」
            if (this.heatHasData()) {
              this.noEarlierDataIndicator()
            }
            ForEach(this.heatWeeks(), (week: HeatDayCell[], wi: number) => {
              this.heatWeekColumn(week, wi)
            }, (week: HeatDayCell[], wi: number) => `heat-week-${wi}`)
          }
          .alignItems(VerticalAlign.Top)
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .layoutWeight(1)
        // 内容比视口窄时，Scroll 默认把内容居中（不是靠左），热力图会飘到中间、与星期标签之间空一大片
        // （实测 2026-11-28）。显式指定起始对齐。滚到最新一周靠 onAppear 里的 scrollEdge。
        .align(Alignment.Start)
        .onAppear(() => {
          // 上游 LaunchedEffect 里 scrollToItem(weeks.size - 1)：滚到最新一周
          this.heatScroller.scrollEdge(Edge.End);
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      this.heatLegend()
    }
    .width('100%')
    .padding({ left: Spacing.PAGE, right: Spacing.PAGE, bottom: Spacing.L })
  }

  /**
   * 星期标签列（上游 `WeekdayLabelsColumn`）。
   * 只在 0/2/4/6 位置放文字（一 / 三 / 五 / 日），奇数位留空，与周列 7 格逐格对齐。
   */
  @Builder
  weekdayLabels() {
    Column() {
      ForEach(['一', '二', '三', '四', '五', '六', '日'], (label: string, index: number) => {
        Row() {
          if (index % 2 === 0) {
            Text(label)
              .fontSize(10)
              .fontColor($r('sys.color.font_tertiary'))
          }
        }
        .height(HEAT_CELL_SIZE)
        .alignItems(VerticalAlign.Center)

        if (index < 6) {
          Row().height(HEAT_CELL_SPACING)
        }
      }, (label: string, index: number) => `wd-${index}`)
    }
    .padding({ top: HEAT_MONTH_LABEL_TOP, right: Spacing.S })
    .alignItems(HorizontalAlign.End)
  }

  /**
   * 一周的色块列（上游 `HeatmapWeekColumn`）。
   * 顶部 24vp 留给月份标签——本周若含某月 1 号，就在左上角标出那个月。
   */
  @Builder
  heatWeekColumn(week: HeatDayCell[], weekIndex: number) {
    Stack({ alignContent: Alignment.TopStart }) {
      Column({ space: HEAT_CELL_SPACING }) {
        ForEach(week, (cell: HeatDayCell, dayIndex: number) => {
          if (cell.date === '') {
            // 首周 / 末周不满 7 天时占位，保持行高一致
            Row()
              .width(HEAT_CELL_SIZE)
              .height(HEAT_CELL_SIZE)
          } else {
            Row()
              .width(HEAT_CELL_SIZE)
              .height(HEAT_CELL_SIZE)
              .borderRadius(HEAT_CORNER)
              .backgroundColor(this.heatCellLevel(cell.time) <= 0
                ? $r('sys.color.font_primary')
                : $r('sys.color.brand'))
              .opacity(this.heatCellLevel(cell.time) <= 0
                ? HEAT_EMPTY_ALPHA
                : HEAT_LEVEL_ALPHAS[this.heatCellLevel(cell.time) - 1])
              .border({
                width: this.selectedDate === cell.date ? 2 : 0,
                color: $r('sys.color.font_primary')
              })
              .onClick(() => {
                this.selectedDate = this.selectedDate === cell.date ? '' : cell.date;
                this.sheetShow = false;
                this.activeOverlay = 'none';
              })
              .accessibilityText(`${cell.date}，${cell.time > 0 ? formatReadDuration(cell.time) : '没有阅读'}`)
          }
        }, (cell: HeatDayCell, dayIndex: number) => `heat-day-${weekIndex}-${dayIndex}`)
      }
      .padding({ top: HEAT_MONTH_LABEL_TOP })

      // 月份标签：本周第一天若为某月 1 号则显示「N月」
      if (this.heatWeekMonthLabel(week).length > 0) {
        Text(this.heatWeekMonthLabel(week))
          .fontSize(10)
          .fontColor($r('sys.color.font_tertiary'))
          .maxLines(1)
      }
    }
    .width(HEAT_CELL_SIZE)
  }

  /** 「没有更早数据」提示（上游 `NoEarlierDataIndicator`）：7 个虚线框 + 竖排文字 */
  @Builder
  noEarlierDataIndicator() {
    Row() {
      Column({ space: HEAT_CELL_SPACING }) {
        ForEach([0, 1, 2, 3, 4, 5, 6], (i: number) => {
          Row()
            .width(HEAT_CELL_SIZE)
            .height(HEAT_CELL_SIZE)
            .borderRadius(HEAT_CORNER)
            .border({ width: 1, color: $r('sys.color.comp_divider'), style: BorderStyle.Dashed })
        }, (i: number) => `nodata-${i}`)
      }
      .padding({ top: HEAT_MONTH_LABEL_TOP })

      Column() {
        ForEach(['没', '有', '更', '早', '数', '据'], (ch: string) => {
          Text(ch)
            .fontSize(9)
            .fontColor($r('sys.color.font_tertiary'))
            .lineHeight(12)
        }, (ch: string, i: number) => `nodata-ch-${i}`)
      }
      .padding({ left: Spacing.S, top: HEAT_MONTH_LABEL_TOP })
    }
    .alignItems(VerticalAlign.Top)
  }

  /** 图例（上游 `HeatmapLegend`）：少(时长) + 5 档色块 + 多(时长) */
  @Builder
  heatLegend() {
    Row({ space: Spacing.XS }) {
      Text('少(时长)')
        .fontSize(FontSize.CAPTION)
        .fontColor($r('sys.color.font_tertiary'))
      ForEach([0, 1, 2, 3, 4], (level: number) => {
        Row()
          .width(HEAT_LEGEND_SIZE)
          .height(HEAT_LEGEND_SIZE)
          .borderRadius(2)
          .backgroundColor(level <= 0 ? $r('sys.color.font_primary') : $r('sys.color.brand'))
          .opacity(level <= 0 ? HEAT_EMPTY_ALPHA : HEAT_LEVEL_ALPHAS[level - 1])
      }, (level: number) => `legend-${level}`)
      Text('多(时长)')
        .fontSize(FontSize.CAPTION)
        .fontColor($r('sys.color.font_tertiary'))
      Blank()
      if (this.selectedDate.length > 0) {
        Text('清除日期筛选')
          .fontSize(FontSize.CAPTION)
          .fontColor($r('sys.color.brand'))
          .onClick(() => {
            this.selectedDate = '';
          })
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  /** 每日总时长表（date → 毫秒），热力图与色阶都读它 */
  private heatTotals(): Map<string, number> {
    const totals: Map<string, number> = new Map<string, number>();
    for (let i = 0; i < this.details.length; i++) {
      const d: ReadRecordDetailView = this.details[i];
      const prev: number | undefined = totals.get(d.date);
      totals.set(d.date, (prev !== undefined ? prev : 0) + d.readTime);
    }
    return totals;
  }

  /** 是否存在任何阅读数据（决定要不要画「没有更早数据」提示） */
  private heatHasData(): boolean {
    const totals: Map<string, number> = this.heatTotals();
    let has: boolean = false;
    totals.forEach((v: number) => {
      if (v > 0) {
        has = true;
      }
    });
    return has;
  }

  /**
   * 按周分列的热力数据（上游 `rememberDateRange` + `rememberDaysInRange` + `rememberWeeks`）。
   *
   * 范围 = 最早有数据那天**往前一个月** → 最晚有数据那天；
   * 首周前面用空串占位补齐到周一开头，所以每一列都是完整的 7 格。
   */
  private heatWeeks(): HeatDayCell[][] {
    const totals: Map<string, number> = this.heatTotals();
    let firstDate: string = '';
    let lastDate: string = '';
    totals.forEach((v: number, date: string) => {
      if (v <= 0) {
        return;
      }
      if (firstDate === '' || date < firstDate) {
        firstDate = date;
      }
      if (lastDate === '' || date > lastDate) {
        lastDate = date;
      }
    });

    const weeks: HeatDayCell[][] = [];
    if (firstDate === '' || lastDate === '') {
      return weeks;
    }

    // 起点：最早数据日往前推一个月（上游 minusMonths(1)）
    const startParts: string[] = firstDate.split('-');
    const startDate: Date = new Date(Number(startParts[0]), Number(startParts[1]) - 2, Number(startParts[2]));
    const endParts: string[] = lastDate.split('-');
    const endDate: Date = new Date(Number(endParts[0]), Number(endParts[1]) - 1, Number(endParts[2]));

    // 首周前面的空白（周一为 0，上游 dayOfWeek.value - 1）
    const leadBlank: number = (startDate.getDay() + 6) % 7;
    let week: HeatDayCell[] = [];
    for (let i = 0; i < leadBlank; i++) {
      week.push({ date: '', time: 0 });
    }

    const cursor: Date = new Date(startDate.getTime());
    while (cursor.getTime() <= endDate.getTime()) {
      const date: string = this.toDateString(cursor);
      const t: number | undefined = totals.get(date);
      week.push({ date: date, time: t !== undefined ? t : 0 });
      if (week.length === 7) {
        weeks.push(week);
        week = [];
      }
      cursor.setDate(cursor.getDate() + 1);
    }
    if (week.length > 0) {
      while (week.length < 7) {
        week.push({ date: '', time: 0 });
      }
      weeks.push(week);
    }
    return weeks;
  }

  /** Date → yyyy-MM-dd */
  private toDateString(d: Date): string {
    const m: string = d.getMonth() + 1 < 10 ? `0${d.getMonth() + 1}` : `${d.getMonth() + 1}`;
    const dd: string = d.getDate() < 10 ? `0${d.getDate()}` : `${d.getDate()}`;
    return `${d.getFullYear()}-${m}-${dd}`;
  }

  /**
   * 单日时长 → 0..4 档（上游 `HeatmapScale.levelOf`）。
   * 分母取全表最大时长，所以永远有一格是满档。
   */
  private heatCellLevel(time: number): number {
    if (time <= 0) {
      return 0;
    }
    let maxTime: number = 1;
    const totals: Map<string, number> = this.heatTotals();
    totals.forEach((v: number) => {
      if (v > maxTime) {
        maxTime = v;
      }
    });
    const fraction: number = time / maxTime;
    if (fraction < 0.25) {
      return 1;
    }
    if (fraction < 0.5) {
      return 2;
    }
    if (fraction < 0.75) {
      return 3;
    }
    return 4;
  }

  /** 本周含某月 1 号时返回「N月」，否则空串（上游 HeatmapWeekColumn 的月份标签） */
  private heatWeekMonthLabel(week: HeatDayCell[]): string {
    for (let i = 0; i < week.length; i++) {
      const date: string = week[i].date;
      if (date.length > 0 && date.substring(8) === '01') {
        return `${Number(date.substring(5, 7))}月`;
      }
    }
    return '';
  }

  // ==================== 对话框（自绘） ====================

  @Builder
  dialogLayer() {
    Stack({ alignContent: Alignment.Center }) {
      // 遮罩：点它关闭
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#00000066')
        .onClick(() => {
          this.activeOverlay = 'none';
          this.pendingDeleteKeys = [];
        })

      if (this.activeOverlay === 'delete_confirm') {
        this.deleteDialog()
      } else if (this.activeOverlay === 'merge_dialog') {
        this.mergeDialog()
      }
    }
    .width('100%')
    .height('100%')
  }

  /** 删除确认：正文按条数分档（上游四档：清空全部 / 单段 / 批量 / 单条） */
  @Builder
  deleteDialog() {
    Column({ space: Spacing.M }) {
      Text('确认删除')
        .fontSize(FontSize.TITLE_S)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
      Text(this.deleteConfirmMessage())
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_secondary'))

      // 两个互斥的「不再提醒」（上游 CheckboxItem，这里用 Toggle 的复选框形态）
      if (this.pendingDeleteKeys.length > 0) {
        Row({ space: Spacing.S }) {
          Checkbox()
            .select(this.skipDeleteConfirm)
            .onChange((value: boolean) => {
              this.skipDeleteConfirm = value;
            })
          Text('以后不再提醒')
            .fontSize(FontSize.BODY_S)
            .fontColor($r('sys.color.font_secondary'))
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }

      Row({ space: Spacing.M }) {
        Button('取消')
          .type(ButtonType.Capsule)
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_primary'))
          .backgroundColor($r('sys.color.comp_background_secondary'))
          .layoutWeight(1)
          .onClick(() => {
            this.activeOverlay = 'none';
            this.pendingDeleteKeys = [];
          })
        Button('删除')
          .type(ButtonType.Capsule)
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_on_primary'))
          .backgroundColor($r('sys.color.warning'))
          .layoutWeight(1)
          .onClick(() => {
            const keys: string[] = this.pendingDeleteKeys.slice();
            this.pendingDeleteKeys = [];
            this.applyDelete(keys);
          })
      }
      .width('100%')
      .margin({ top: Spacing.S })
    }
    .width('calc(100% - 64vp)')
    .constraintSize({ maxWidth: 400 })
    .alignItems(HorizontalAlign.Start)
    .padding(Spacing.XL)
    .backgroundColor($r('sys.color.comp_background_primary'))
    .borderRadius(Radius.XL)
  }

  private deleteConfirmMessage(): string {
    const n: number = this.pendingDeleteKeys.length;
    if (this.pendingDeleteIsRecord && n === this.records.length && n > 1) {
      return '将清空全部阅读记录，此操作不可恢复。';
    }
    if (this.pendingDeleteIsSession && n === 1) {
      return '将删除这一次阅读时段，同一天的其他时段不受影响。';
    }
    if (n > 1) {
      return `将删除选中的 ${n} 条记录，此操作不可恢复。`;
    }
    return '将删除这一条阅读记录，此操作不可恢复。';
  }

  /** 合并同名书：过滤框 + 候选复选列表（上游 merge_read_records 对话框） */
  @Builder
  mergeDialog() {
    Column({ space: Spacing.M }) {
      Text('合并阅读记录')
        .fontSize(FontSize.TITLE_S)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('sys.color.font_primary'))
      Text(`将「${this.mergeTargetName}」（${this.mergeTargetAuthor}）的多条记录合并成一条，时长累加。`)
        .fontSize(FontSize.BODY_S)
        .fontColor($r('sys.color.font_secondary'))

      Row() {
        SymbolGlyph($r('sys.symbol.magnifyingglass'))
          .fontSize(16)
          .fontColor([$r('sys.color.font_tertiary')])
          .margin({ right: Spacing.S })
        TextInput({ text: $$this.mergeFilterKey, placeholder: '筛选候选' })
          .layoutWeight(1)
          .height(36)
          .padding(0)
          .backgroundColor(Color.Transparent)
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_primary'))
          .placeholderColor($r('sys.color.font_tertiary'))
          .placeholderFont({ size: FontSize.BODY_S })
      }
      .width('100%')
      .height(40)
      .alignItems(VerticalAlign.Center)
      .padding({ left: Spacing.M, right: Spacing.M })
      .borderRadius(Radius.FULL)
      .backgroundColor($r('sys.color.comp_background_secondary'))

      Scroll() {
        Column() {
          ForEach(this.mergeCandidates(), (candidate: ReadRecordView) => {
            Row({ space: Spacing.S }) {
              Checkbox()
                .select(this.mergeCheckedKeys.indexOf(this.recordKey(candidate)) >= 0)
                .onChange((value: boolean) => {
                  const key: string = this.recordKey(candidate);
                  const index: number = this.mergeCheckedKeys.indexOf(key);
                  if (value && index < 0) {
                    this.mergeCheckedKeys = this.mergeCheckedKeys.concat([key]);
                  } else if (!value && index >= 0) {
                    const next: string[] = this.mergeCheckedKeys.slice();
                    next.splice(index, 1);
                    this.mergeCheckedKeys = next;
                  }
                })
              Column({ space: 2 }) {
                Text(candidate.bookName)
                  .fontSize(FontSize.BODY_S)
                  .fontColor($r('sys.color.font_primary'))
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(`${candidate.bookAuthor} · ${formatReadDuration(candidate.readTime)}`)
                  .fontSize(FontSize.CAPTION)
                  .fontColor($r('sys.color.font_tertiary'))
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
            .padding({ top: Spacing.S, bottom: Spacing.S })
          }, (candidate: ReadRecordView) => this.recordKey(candidate))
        }
        .width('100%')
      }
      .scrollBar(BarState.Off)
      .constraintSize({ maxHeight: 240 })

      Row({ space: Spacing.M }) {
        Button('取消')
          .type(ButtonType.Capsule)
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_primary'))
          .backgroundColor($r('sys.color.comp_background_secondary'))
          .layoutWeight(1)
          .onClick(() => {
            this.activeOverlay = 'none';
          })
        Button('合并')
          .type(ButtonType.Capsule)
          .fontSize(FontSize.BODY_S)
          .fontColor($r('sys.color.font_on_primary'))
          .backgroundColor($r('sys.color.brand'))
          .layoutWeight(1)
          .onClick(() => {
            this.confirmMerge();
          })
      }
      .width('100%')
    }
    .width('calc(100% - 64vp)')
    .constraintSize({ maxWidth: 400 })
    .alignItems(HorizontalAlign.Start)
    .padding(Spacing.XL)
    .backgroundColor($r('sys.color.comp_background_primary'))
    .borderRadius(Radius.XL)
  }
}

/**
 * 热力格单元。
 * `date` 为空串表示这是首周/末周用来补齐到 7 格的占位，不画色块；
 * `time` 是当天的阅读总时长（毫秒）。
 */
interface HeatDayCell {
  date: string;
  time: number;
}

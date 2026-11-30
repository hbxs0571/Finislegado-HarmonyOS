/**
 * 阅读记录的界面视图模型。
 *
 * 三个实体对齐上游 legado 的表结构（只取界面要用的字段）：
 * - ReadRecordView        ↔ readRecord        每本书一条，累计时长 + 最后阅读时间
 * - ReadRecordDetailView  ↔ readRecordDetail  每本书每天一条，当天时长 / 字数 / 首末次时间
 * - ReadRecordSessionView ↔ readRecordSession 每次连续阅读一段，带起止时间与章节序号
 *
 * 为什么区分 detail 与 session：上游三种显示模式分别吃这两份数据 ——
 * 「汇总」按 detail 逐日列出（一天一本一条），「时间线」按 session 列出（一天可能多段），
 * 「最近」按 record 列出（一本书一条）。这不是冗余，是三种粒度。
 *
 * 上游证据：`legado-with-MD3/app/src/main/java/io/legado/app/data/entities/readRecord/`
 */

/** 显示模式，对齐上游 `ReadRecordViewModel.DisplayMode`。 */
export enum ReadDisplayMode {
  /** 汇总：按日期分组，每组列出当天读过的书与时长 */
  AGGREGATE = 0,
  /** 时间线：按日期分组，每段连续阅读一个节点 */
  TIMELINE = 1,
  /** 最近：一本书一行，按最后阅读时间倒序 */
  LATEST = 2
}

/** 每本书的累计阅读记录（上游 `ReadRecord`，主键 deviceId + bookName + bookAuthor）。 */
export interface ReadRecordView {
  deviceId: string;
  bookName: string;
  bookAuthor: string;
  /** 累计阅读时长（毫秒） */
  readTime: number;
  /** 最后阅读时间戳（毫秒） */
  lastRead: number;
}

/** 每本书每天的阅读明细（上游 `ReadRecordDetail`，主键再加 date）。 */
export interface ReadRecordDetailView {
  deviceId: string;
  bookName: string;
  bookAuthor: string;
  /** yyyy-MM-dd */
  date: string;
  /** 当天阅读时长（毫秒） */
  readTime: number;
  /** 当天阅读字数 */
  readWords: number;
  firstReadTime: number;
  lastReadTime: number;
}

/** 一次连续阅读（上游 `ReadRecordSession`，自增主键 id）。 */
export interface ReadRecordSessionView {
  id: number;
  deviceId: string;
  bookName: string;
  bookAuthor: string;
  startTime: number;
  endTime: number;
  /**
   * 阅读时所在的章节序号（上游字段名叫 `words`，但注释明确它不是字数，
   * 而是 durChapterIndex，用于时间线定位章节标题）。
   */
  chapterIndex: number;
}

/** 「汇总」模式的一天：日期 + 当天总时长 + 当天的明细条目。 */
export interface DetailDayGroup {
  date: string;
  totalTime: number;
  items: ReadRecordDetailView[];
}

/** 「时间线」模式的一天：日期 + 当天的会话节点。 */
export interface SessionDayGroup {
  date: string;
  items: ReadRecordSessionView[];
}

/** 连续阅读的断点：两段之间超过 20 分钟就当成两次阅读（上游同名常量）。 */
export const CONTINUOUS_SESSION_GAP: number = 20 * 60 * 1000;

function pad2(n: number): string {
  return n < 10 ? `0${n}` : `${n}`;
}

/** 时间戳 → yyyy-MM-dd（本地时区）。 */
export function dateStringOf(ts: number): string {
  const d: Date = new Date(ts);
  return `${d.getFullYear()}-${pad2(d.getMonth() + 1)}-${pad2(d.getDate())}`;
}

/** 时间戳 → HH:mm。 */
export function formatClock(ts: number): string {
  const d: Date = new Date(ts);
  return `${pad2(d.getHours())}:${pad2(d.getMinutes())}`;
}

/** 时间戳 → yyyy-MM-dd HH:mm。 */
export function formatDateTime(ts: number): string {
  return `${dateStringOf(ts)} ${formatClock(ts)}`;
}

/**
 * 毫秒 → 中文时长。
 * 对齐上游 `ReadRecordTimeFormatter.formatReadDuration`：天/小时/分钟/秒逐级拼接，
 * 全为 0 时返回「0秒」。
 */
export function formatReadDuration(millis: number): string {
  const total: number = millis > 0 ? Math.floor(millis) : 0;
  const days: number = Math.floor(total / 86400000);
  const hours: number = Math.floor(total % 86400000 / 3600000);
  const minutes: number = Math.floor(total % 3600000 / 60000);
  const seconds: number = Math.floor(total % 60000 / 1000);
  const d: string = days > 0 ? `${days}天` : '';
  const h: string = hours > 0 ? `${hours}小时` : '';
  const m: string = minutes > 0 ? `${minutes}分钟` : '';
  const s: string = seconds > 0 ? `${seconds}秒` : '';
  const joined: string = `${d}${h}${m}${s}`;
  return joined.length === 0 ? '0秒' : joined;
}

/**
 * 汇总卡用的紧凑时长：只到分钟（上游 `ReadingSummaryCard` 的算法）。
 * 超过一小时给「N小时M分钟」，否则「M分钟」。
 */
export function formatCompactDuration(millis: number): string {
  const minutes: number = Math.floor(millis / 60000);
  const hours: number = Math.floor(minutes / 60);
  if (hours > 0) {
    return `${hours}小时${minutes % 60}分钟`;
  }
  return `${minutes}分钟`;
}

/**
 * yyyy-MM-dd → 友好日期。
 * 对齐上游 `StringUtils.formatFriendlyDate`：今天 / 昨天 / N天前（2~5 天）/ 原串。
 */
export function formatFriendlyDate(date: string): string {
  const parts: string[] = date.split('-');
  if (parts.length !== 3) {
    return date;
  }
  const target: number = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2])).getTime();
  const now: Date = new Date();
  const today: number = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
  const days: number = Math.round((today - target) / 86400000);
  if (days === 0) {
    return '今天';
  }
  if (days === 1) {
    return '昨天';
  }
  if (days >= 2 && days <= 5) {
    return `${days}天前`;
  }
  return date;
}

/**
 * 合并相邻的连续阅读段。
 *
 * 对齐上游 `ReadRecordViewModel.mergeContinuousSessions`：同一本书、且下一段的开始
 * 与上一段的结束相差不超过 20 分钟，就并成一段（把 endTime 拉长）。
 * 上游还比较了 bookAuthor，这里同样比 —— 同名不同作者是两本书。
 */
export function mergeContinuousSessions(sessions: ReadRecordSessionView[]): ReadRecordSessionView[] {
  if (sessions.length === 0) {
    return [];
  }
  const sorted: ReadRecordSessionView[] = sessions.slice().sort((a: ReadRecordSessionView, b: ReadRecordSessionView) => a.startTime - b.startTime);
  const merged: ReadRecordSessionView[] = [];
  for (let i = 0; i < sorted.length; i++) {
    const current: ReadRecordSessionView = sorted[i];
    if (merged.length === 0) {
      merged.push(current);
      continue;
    }
    const last: ReadRecordSessionView = merged[merged.length - 1];
    const sameBook: boolean = last.bookName === current.bookName && last.bookAuthor === current.bookAuthor;
    const gap: number = current.startTime - last.endTime;
    if (sameBook && gap <= CONTINUOUS_SESSION_GAP) {
      merged[merged.length - 1] = {
        id: last.id,
        deviceId: last.deviceId,
        bookName: last.bookName,
        bookAuthor: last.bookAuthor,
        startTime: last.startTime,
        endTime: current.endTime,
        chapterIndex: current.chapterIndex > 0 ? current.chapterIndex : last.chapterIndex
      };
    } else {
      merged.push(current);
    }
  }
  return merged;
}

/**
 * 明细按日期分组。
 * 日期倒序（最近的在前），组内按当天最后一次阅读时间倒序。
 */
export function groupDetailsByDate(items: ReadRecordDetailView[]): DetailDayGroup[] {
  const groups: DetailDayGroup[] = [];
  const sorted: ReadRecordDetailView[] = items.slice().sort((a: ReadRecordDetailView, b: ReadRecordDetailView) => {
    if (a.date === b.date) {
      return b.lastReadTime - a.lastReadTime;
    }
    return a.date < b.date ? 1 : -1;
  });
  for (let i = 0; i < sorted.length; i++) {
    const item: ReadRecordDetailView = sorted[i];
    const last: DetailDayGroup | undefined = groups.length > 0 ? groups[groups.length - 1] : undefined;
    if (last !== undefined && last.date === item.date) {
      last.items.push(item);
      last.totalTime += item.readTime;
    } else {
      groups.push({ date: item.date, totalTime: item.readTime, items: [item] });
    }
  }
  return groups;
}

/**
 * 会话按日期分组。
 * 先合并连续段（与上游同序：先 merge 再分组），再按日期倒序、组内按开始时间倒序。
 */
export function groupSessionsByDate(items: ReadRecordSessionView[]): SessionDayGroup[] {
  const merged: ReadRecordSessionView[] = mergeContinuousSessions(items);
  const sorted: ReadRecordSessionView[] = merged.sort((a: ReadRecordSessionView, b: ReadRecordSessionView) => b.startTime - a.startTime);
  const groups: SessionDayGroup[] = [];
  for (let i = 0; i < sorted.length; i++) {
    const item: ReadRecordSessionView = sorted[i];
    const date: string = dateStringOf(item.startTime);
    const last: SessionDayGroup | undefined = groups.length > 0 ? groups[groups.length - 1] : undefined;
    if (last !== undefined && last.date === date) {
      last.items.push(item);
    } else {
      groups.push({ date: date, items: [item] });
    }
  }
  return groups;
}

/** 书名 + 作者是否命中搜索词（上游按 bookName / bookAuthor 两个字段匹配）。 */
export function matchesKeyword(bookName: string, bookAuthor: string, keyword: string): boolean {
  if (keyword.length === 0) {
    return true;
  }
  const k: string = keyword.toLowerCase();
  return bookName.toLowerCase().indexOf(k) >= 0 || bookAuthor.toLowerCase().indexOf(k) >= 0;
}

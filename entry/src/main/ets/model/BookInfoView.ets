/**
 * 书籍详情页的视图模型。
 *
 * 对齐上游 `BookInfoContract.kt` 的 BookInfoUiState / BookInfoBookUi / BookInfoSourceUi /
 * BookInfoCharacterUi / BookInfoKnowledgeUi / BookInfoEventUi / RelatedBooksUi，
 * 只保留界面要显示的部分（上游那套还带 intent/effect 与数据库交互，本阶段不接后端）。
 *
 * 字段语义与上游一致，便于将来接后端时一一映射：
 * - `durChapterIndex` / `durChapterPos` 一起决定「未读 / 第 N 章 / 已读完」（上游 :1533 的三态判断）
 * - `groupIds` 是位掩码集合（上游 GroupSelectSheet.kt 用 `selectedGroupId + groupId` 加减）
 * - `intro` 可能带 `<useweb>` / `<usehtml>` / `<md>` 前缀，走 parseIntro 分流
 */

/** 书籍类型。对齐上游 BookType：0 文本、1 音频、2 漫画。 */
export class BookType {
  static readonly TEXT: number = 0;
  static readonly AUDIO: number = 1;
  static readonly MANGA: number = 2;
}

/** 详情页背景模式。对齐上游 BookInfoBackdropStyle.kt 的三种取值。 */
export class BackdropMode {
  /** 模糊封面 + 取色叠加 */
  static readonly ON: string = 'on';
  /** 清晰封面 + 取色叠加，不模糊 */
  static readonly OFF: string = 'off';
  /** 默认封面（无网络封面）时完全不画背景 */
  static readonly OFF_FOR_DEFAULT: string = 'off_for_default';
}

/** 简介的渲染类型。 */
export type IntroKind = 'none' | 'plain' | 'html' | 'markdown' | 'web';

/** 解析后的简介。上游 parseBookInfoIntro(:1710) 按前缀分四型。 */
export interface IntroContent {
  kind: IntroKind;
  /** 去掉前缀后的正文 */
  body: string;
}

/** 人物角色。对齐上游角色常量与中文映射。 */
export function roleLabel(role: number): string {
  if (role === 1) {
    return '男主';
  }
  if (role === 2) {
    return '女主';
  }
  if (role === 3) {
    return '男配';
  }
  if (role === 4) {
    return '女配';
  }
  return '';
}

/** 人物条目。上游 BookInfoCharacterUi。 */
export interface BookInfoCharacterView {
  id: string;
  name: string;
  /** 头像地址，空时画占位人像 */
  avatarUri?: string;
  /** 1 男主 / 2 女主 / 3 男配 / 4 女配 / 0 未分类 */
  role: number;
  tags: string[];
  summary?: string;
}

/** 知识条目。上游 BookInfoKnowledgeUi。 */
export interface BookInfoKnowledgeView {
  id: string;
  type: string;
  title: string;
  summary?: string;
}

/** 事件条目。上游 BookInfoEventUi。 */
export interface BookInfoEventView {
  id: string;
  chapterTitle?: string;
  eventTimeText?: string;
  content?: string;
  characterName?: string;
}

/** 相关书籍分组（一个书源集里的一批书）。上游 RelatedBooksUi。 */
export interface RelatedBooksView {
  key: string;
  title: string;
  url: string;
  /** 有值时「查看全部」可点 */
  resolvedUrl?: string;
  books: RelatedBookItemView[];
}

/** 相关书籍里的一本（只要点开详情所需的四项）。 */
export interface RelatedBookItemView {
  name: string;
  author: string;
  coverUri?: string;
  originName: string;
}

/** 书源摘要。上游 BookInfoSourceUi。 */
export interface BookInfoSourceView {
  sourceUrl: string;
  sourceName: string;
  hasLogin: boolean;
  hasCustomButton: boolean;
}

/** 详情页主数据。上游 BookInfoBookUi。 */
export interface BookInfoView {
  bookUrl: string;
  name: string;
  author: string;
  /** 真实作者（去掉「著」等后缀），头部显示这个 */
  realAuthor: string;
  origin: string;
  originName: string;
  coverUri?: string;
  /** 所属分组 ID 列表（位掩码语义，与上游一致） */
  groupIds: number[];
  isLocal: boolean;
  type: number;
  canUpdate: boolean;
  disableReadRecord: boolean;
  splitLongChapter: boolean;
  /** 当前阅读到的章节名，空表示没读过 */
  durChapterTitle?: string;
  durChapterIndex: number;
  durChapterPos: number;
  latestChapterTitle?: string;
  totalChapterNum: number;
  remark?: string;
  intro?: string;
  wordCount?: number;
  /** 分类标签（上游 kindLabels），如「玄幻」「都市」 */
  kindLabels: string[];
  /** 高亮标签（搜索结果里命中的词），详情页第二行单独一排 */
  highlightedTags: string[];
}

/**
 * 章节进度文案。对齐上游 BookInfoSummary 的三态判断：
 * 章序号与页内偏移都为 0 → 未读；最后章且总数 > 0 → 已读完；否则「第 N 章」。
 */
export function chapterProgressText(book: BookInfoView): string {
  if (book.durChapterIndex <= 0 && book.durChapterPos <= 0) {
    return '未读';
  }
  if (book.totalChapterNum > 0 && book.durChapterIndex + 1 >= book.totalChapterNum) {
    return '已读完';
  }
  return `第 ${book.durChapterIndex + 1} 章`;
}

/** 字数文案：一万以上按「万字」两位小数（上游 wordCount 同口径）。 */
export function wordCountText(count: number): string {
  if (count <= 0) {
    return '';
  }
  if (count >= 10000) {
    return `${(count / 10000).toFixed(1)} 万字`;
  }
  return `${count} 字`;
}

/**
 * 解析简介前缀。
 * 上游 parseBookInfoIntro(:1710)：`<useweb>` 走 WebView、`<usehtml>` 走富文本、
 * `<md>` 走 Markdown，其余按纯文本。本阶段三种特殊型都降级成纯文本显示，
 * 但保留 kind 以便将来接渲染器（不静默当成普通文本，界面上会提示类型）。
 */
export function parseIntro(intro?: string): IntroContent {
  if (intro === undefined || intro.length === 0) {
    return { kind: 'none', body: '' };
  }
  if (intro.startsWith('<useweb>')) {
    return { kind: 'web', body: intro.substring(8) };
  }
  if (intro.startsWith('<usehtml>')) {
    return { kind: 'html', body: intro.substring(9) };
  }
  if (intro.startsWith('<md>')) {
    return { kind: 'markdown', body: intro.substring(4) };
  }
  return { kind: 'plain', body: intro };
}

/** 事件条目标题：人物名与章节名用「 · 」连接，都空时回退「事件详情」。 */
export function eventTitle(event: BookInfoEventView): string {
  const parts: string[] = [];
  if (event.characterName !== undefined && event.characterName.length > 0) {
    parts.push(event.characterName);
  }
  if (event.chapterTitle !== undefined && event.chapterTitle.length > 0) {
    parts.push(event.chapterTitle);
  }
  if (parts.length === 0) {
    return '事件详情';
  }
  return parts.join(' · ');
}

/** 分组名拼接：上游头部第三行「分组：A、B」。 */
export function groupNamesText(names: string[]): string {
  if (names.length === 0) {
    return '';
  }
  return `分组：${names.join('、')}`;
}

/**
 * 打开详情页要带的三项。
 *
 * 为什么不只传 id：书架 / 发现 / 首页的卡片来自 MOCK_BOOKS，有 id 可用；
 * 但搜索结果（SearchBookView）是另一套 mock，id 对不上书架。
 * 只传 id 会让搜索页点进去显示成别的书，所以书名与作者一并带上，
 * 找不到 id 时用它们构造一份「未知来源」详情，不假装是已有那本。
 */
export interface BookInfoParam {
  bookId: string;
  name: string;
  author: string;
}

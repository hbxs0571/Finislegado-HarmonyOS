/**
 * 搜索页的视图模型。
 *
 * 与 BookView 一样，这不是后端实体。上游的 SearchBook 带 origins / variableMap 等
 * 与书源引擎强相关的字段，这里只保留「搜索结果卡片上要显示什么」。
 *
 * 字段口径对齐上游 `legado-with-MD3/app/src/main/java/io/legado/app/data/entities/SearchBook.kt`
 * 与搜索卡片 `ui/widget/components/book/SearchBookItem.kt:98-260` 的展示语义。
 */

/**
 * 搜索结果这本书在书架上的状态。
 * 上游 `domain/model/BookShelfState`（SearchBookItem.kt:157-161 决定封面右上角角标）。
 */
export enum BookShelfState {
  /** 不在书架 */
  NOT_IN_SHELF = 0,
  /** 已在书架：封面右上角打勾 */
  IN_SHELF = 1,
  /** 同名同作者但不同书源：封面右上角显示换源图标 */
  SAME_NAME_AUTHOR = 2
}

/**
 * 匹配模式。
 * 上游 `domain/model/MatchMode`：DEFAULT 模糊、EXACT 精确。
 * 顶栏「精确搜索」开关切换它（SearchScreen.kt:337-347）。
 */
export enum MatchMode {
  DEFAULT = 0,
  EXACT = 1
}

/**
 * 搜索来源类型。
 * 上游 `R.array` 里的 noval / manga / audio 三档 + 「全部」。
 * 取值对齐上游：0 小说、1 音频、2 漫画（SearchScreen.kt:748-752）。
 */
export class SourceType {
  static readonly NOVEL: number = 0;
  static readonly AUDIO: number = 1;
  static readonly MANGA: number = 2;
}

/** 一本书源（搜索范围的最小单位）。上游 BookSourcePart 的展示子集。 */
export interface SearchSourceView {
  /** 唯一标识（上游 bookSourceUrl） */
  url: string;
  name: string;
  /** 书源分组名，可为空（ScopeSelectSheet.kt:205 副标题） */
  groupName?: string;
  /** 来源类型，见 SourceType */
  sourceType: number;
  /** 是否启用（只有启用的书源参与搜索） */
  enabled: boolean;
}

/** 一条搜索结果。 */
export interface SearchBookView {
  /** 唯一标识：来源 + 书籍地址（上游 SearchScreen.kt:542 的 key 口径） */
  key: string;
  /** 书名 */
  name: string;
  author: string;
  /** 封面地址，空则用文字占位封面 */
  coverUri?: string;
  /** 简介（卡片正文两行，SearchBookItem.kt:231-241） */
  intro?: string;
  /** 最新章节标题（卡片副标题，SearchBookItem.kt:210-226） */
  latestChapterTitle?: string;
  /** 字数（与分类一起拼成标签，SearchBookItem.kt:243） */
  wordCount: number;
  /** 分类名，可空 */
  kind?: string;
  /** 来源标识（分组用的 origin，SearchScreen.kt:459） */
  origin: string;
  /** 来源显示名（为空时回落到 origin，SearchScreen.kt:463-464） */
  originName?: string;
  /** 同一本书被几个书源搜到（卡片右上角「N 源」角标，SearchBookItem.kt:192-200） */
  sourceCount: number;
  /** 该书在书架上的状态 */
  shelfState: BookShelfState;
  /** 是否被内容质检排除（封面打码，SearchBookItem.kt:138-155） */
  qualityExcluded: boolean;
}

/** 一条搜索历史。 */
export interface SearchHistoryView {
  word: string;
  /** 最后使用时间戳（毫秒），用于倒序 */
  time: number;
}

/**
 * 搜索范围（顶栏筛选按钮选出来的东西）。
 * 上游 ScopeSelection（ScopeSelectSheet.kt:63-75）：
 * 要么是「全部书源」，要么是若干分组，要么是若干具体书源，三者互斥。
 */
export interface SearchScopeView {
  /** 是否「全部书源」 */
  isAll: boolean;
  /** 选中的分组名（isSourceScope 为 false 时生效） */
  groupNames: string[];
  /** 选中的书源 url（isSourceScope 为 true 时生效） */
  sourceUrls: string[];
  /** 是否按具体书源筛选 */
  isSourceScope: boolean;
}

/** 搜索布局：0 列表 / 1 按书源分组（上游 searchLayoutMode，SearchScreen.kt:151-152） */
export type SearchLayout = 0 | 1;

/** 把分类与字数拼成卡片上的标签列表（上游 SearchBook.getKindList()）。 */
export function kindList(book: SearchBookView): string[] {
  const list: string[] = [];
  if (book.wordCount > 0) {
    list.push(`${Math.round(book.wordCount / 10000)}万字`);
  }
  if (book.kind !== undefined && book.kind.length > 0) {
    list.push(book.kind);
  }
  return list;
}

/** 空范围（「全部书源」）。 */
export function allScope(): SearchScopeView {
  return { isAll: true, groupNames: [], sourceUrls: [], isSourceScope: false };
}

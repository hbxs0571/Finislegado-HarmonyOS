/**
 * 界面层的书籍视图模型。
 *
 * 这不是后端的 Book 实体。后端的 Book（阅读器工程 model/Book.ets，245 行）带 50 多个
 * 与持久化相关的字段；界面只关心「卡片上要显示什么」，所以这里只挑展示需要的。
 *
 * 为什么不直接复用后端 Book：现阶段不接后端（见 docs/STATUS.md），
 * 而且一旦复用，界面就被后端的字段演化绑住。等真正接后端时，这里加一个
 * fromBook() 映射函数即可，界面代码不用改。
 *
 * T10 扩展：字段对齐上游 BookShelfItem 的展示语义（见任务书 3.10）。
 */

/** 书籍在书架上的阅读状态，决定卡片角标。 */
export type ReadState = 'unread' | 'reading' | 'finished';

/** 上游内置分组 ID（负数），用户自建分组用正数。 */
export class BUILTIN_GROUP {
  static readonly ALL: number = -1;
  static readonly LOCAL: number = -2;
  static readonly READING: number = -20;
  static readonly UNREAD: number = -21;
  static readonly READ_FINISHED: number = -22;
}

/** 书架卡片要显示的一本书。 */
export interface BookView {
  /** 稳定标识，用于列表 key 与拖拽 */
  id: string;
  title: string;
  author: string;
  /** 封面图地址；为空时显示文字占位封面 */
  coverUri?: string;
  /** 阅读进度百分比 0-100 */
  progress: number;
  /** 最新章节标题，列表副标题与网格第二行用 */
  latestChapterTitle?: string;
  /** 新增章节数（上次阅读后源端更新的章节数），0 表示没有新更新 */
  newChapterCount: number;
  /** 未读章节数（总未读，与 newChapterCount 不同） */
  unreadCount: number;
  /** 等待更新数 */
  waitingUpdateCount: number;
  /** 总章节数 */
  totalChapterCount: number;
  /** 最后阅读时间戳（毫秒），用于「最近阅读」排序 */
  lastReadAt: number;
  /** 源端最后更新时间戳（毫秒），用于卡片上「N天前」相对时间显示 */
  lastUpdateTime: number;
  /** 是否本地书 */
  isLocal: boolean;
  /** 是否漫画 */
  isManga: boolean;
  /** 是否有声书 */
  isAudio: boolean;
  /** 阅读状态 */
  readState: ReadState;
  /** 所属分组 ID 列表（一本书可属多组，编辑态「移入分组」要用） */
  groupIds: number[];
  /** 简介（长文本，用来验证 maxLines 与截断） */
  intro?: string;
  /** 标签列表 */
  tags?: string[];
  /** 单本是否锁定（与分组锁定不同） */
  isLocked: boolean;
}

/** 书架分组。对应后端 BookGroup，但只留界面需要的。 */
export interface BookGroupView {
  groupId: number;
  groupName: string;
  /** 该分组下的书数量 */
  bookCount: number;
  /** 是否有未读书（决定分组条上是否显示未读角标） */
  unreadCount: number;
  /** 是否用户自建分组（groupId > 0） */
  isUserGroup: boolean;
  /** 是否私密分组（锁定） */
  isPrivate: boolean;
}

/** 书架排序方式。取值与后端 BOOK_SORT_OPTIONS 一致，保证将来能直接对接。 */
export interface SortOption {
  value: number;
  label: string;
}

export const SORT_OPTIONS: SortOption[] = [
  { value: -1, label: '默认' },
  { value: 0, label: '按最近阅读' },
  { value: 1, label: '按更新时间' },
  { value: 2, label: '按书名' },
  { value: 3, label: '手动排序' },
  { value: 4, label: '综合排序' },
  { value: 5, label: '按作者' }
];

/** 书架展示形态。 */
export type ShelfLayout = 'grid' | 'list';

/** 网格卡片样式。0=标准(标题在封面下方)，1=紧凑(标题压封面)，2=仅封面。 */
export type GridStyle = 0 | 1 | 2;

/** 分组样式。0=标签(有标签)，1=隐藏标签，2=文件夹。 */
export type GroupStyle = 0 | 1 | 2;

/** 卡片信息密度。 */
export type CardDensity = 'compact' | 'comfortable';

/**
 * 按阅读状态算进度文案。
 * 单独抽出来是因为书架、书籍详情、阅读记录三处都要用同一套口径。
 */
export function progressText(progress: number): string {
  if (progress <= 0) {
    return '未读';
  }
  if (progress >= 100) {
    return '已读完';
  }
  return `已读 ${Math.round(progress)}%`;
}

/** 未读章节角标文案，超过 99 显示 99+。 */
export function newChapterText(count: number): string {
  if (count <= 0) {
    return '';
  }
  return count > 99 ? '99+' : `+${count}`;
}

/** 等待更新数文案。 */
export function waitingUpdateText(count: number): string {
  if (count <= 0) {
    return '';
  }
  return `等待${count}章`;
}

import { BookView } from './BookView';

/**
 * 首页视图模型。
 *
 * 上游首页是两段结构（`legado-with-MD3/.../ui/main/home/HomeScreen.kt:443-626`）：
 *
 *   ① **看板**（dashboard）——六个可开关的分区，纵向排列：
 *      最近阅读 / 总阅读本数 / 总阅读时长 / 最近书籍 / 今日阅读目标 / WebDav 备份。
 *      开关集合是 `HomeDashboardSection` 枚举（`domain/model/HomeDashboard.kt:21-42`），
 *      默认全开（`:44-45`）。
 *   ② **模块流**——按「书源集」横向分页，每页是该书源定义的一组模块
 *      （`ui/main/homepage/HomepageModuleFeed.kt`，8 种模块类型）。
 *
 * 这里只留「渲染这一块需要什么」。后端实体 `HomepageModule` 的 16 个字段
 * （`data/entities/HomepageModule.kt:7-25`）里，与渲染无关的同步字段（sourceJsonHash、
 * syncedAt 等）一律不带。
 */

/** 看板分区键。取值对齐上游 `HomeDashboardSection` 的字符串键。 */
export type HomeSectionKey =
  'recent_book' | 'total_read_books' | 'total_read_time' | 'recent_books' | 'daily_goal' | 'webdav_backup';

/** 看板分区的一项：键 + 中文名（供设置面板逐项列开关）。 */
export interface HomeSectionOption {
  key: HomeSectionKey;
  title: string;
}

/**
 * 六个看板分区，顺序对齐上游枚举声明顺序
 * （`domain/model/HomeDashboard.kt:21-42`）。
 */
export const HOME_SECTIONS: HomeSectionOption[] = [
  { key: 'recent_book', title: '最近阅读' },
  { key: 'total_read_books', title: '总阅读本数' },
  { key: 'total_read_time', title: '总阅读时长' },
  { key: 'recent_books', title: '最近书籍' },
  { key: 'daily_goal', title: '今日阅读目标' },
  { key: 'webdav_backup', title: 'WebDav 备份' }
];

/** 最近阅读的那本书。上游 `HomeRecentBookUi`（`HomeContract.kt:34-42`）。 */
export interface HomeRecentBookView {
  bookId: string;
  name: string;
  author: string;
  origin: string;
  coverUri?: string;
  /** 读到第几章的名字，可空 */
  chapterTitle?: string;
  /** 阅读进度 0..1 */
  chapterProgress: number;
}

/**
 * 首页模块类型。键对齐上游 `HomepageModuleType`
 * （`domain/model/HomepageModels.kt:60-69`），共 8 种。
 */
export type HomeModuleKind =
  'banner' | 'ranking' | 'gridRanking' | 'grid' | 'card' | 'infiniteGrid' | 'buttonGroup' | 'waterfall';

/** 一个模块。 */
export interface HomeModuleView {
  id: string;
  /** 上游 moduleKey：同一书源内模块的稳定标识 */
  moduleKey: string;
  kind: HomeModuleKind;
  title: string;
  books: BookView[];
  /** 是否显示「查看全部」（上游 ModuleHeader 的 showAll 按钮） */
  showAll: boolean;
}

/** 一个书源集：上游按 sourceUrl 分页，每页一组模块。 */
export interface HomeSourceSetView {
  sourceUrl: string;
  sourceName: string;
  modules: HomeModuleView[];
}

/** 统计卡数据。 */
export interface HomeStatisticView {
  /** 总阅读本数 */
  books: number;
  /** 总阅读时长（小时，保留一位小数） */
  hours: number;
}

/** 今日阅读目标。上游 `DEFAULT_DAILY_READING_GOAL_MINUTES = 30`（`HomeDashboard.kt:47`）。 */
export interface HomeGoalView {
  /** 今日已读分钟数 */
  minutes: number;
  /** 目标分钟数，合法范围 1..1440（`HomeDashboard.kt:48`） */
  goalMinutes: number;
}

/**
 * WebDav 备份状态。上游四态（`HomeScreen.kt:1180-1194`）：
 * 加载中 / 有备份 / 加载失败 / 暂无备份。
 */
export interface HomeBackupView {
  /** 备份名，如「bookshelf-2026-11-26.zip」；无备份时为空 */
  name?: string;
  /** 最近备份时间文案 */
  lastModify?: string;
  loading: boolean;
  loadError: boolean;
  actionRunning: boolean;
}

/** 备份目标。上游 `HomeBackupDestination`（`HomeContract.kt:111-115`）。 */
export type HomeBackupDestination = 'local' | 'webdav' | 'both';

/** 今日阅读目标的上限与默认值，与上游一致。 */
export const MAX_DAILY_READING_GOAL_MINUTES: number = 24 * 60;
export const DEFAULT_DAILY_READING_GOAL_MINUTES: number = 30;

import { HomeModuleView, HomeSourceSetView, HomeRecentBookView, HomeStatisticView, HomeGoalView, HomeBackupView } from '../model/HomeView';
import { MOCK_BOOKS } from './MockBooks';

/**
 * 首页假数据。
 *
 * 直接复用 MockBooks 里的书，保证「书架里有的书，首页也能看到」，
 * 否则两个页面对不上，验证时会误以为数据有问题。
 *
 * 结构对齐上游两段：看板（六个分区）+ 书源集（横向分页，每页一组模块）。
 * 书源集给两个，才能验证「更多菜单切页」与标题副标题跟随当前页变化。
 */

/** 最近阅读：取 MockBooks 里进度最高的一本（第 1 本进度 62%）。 */
export const MOCK_RECENT_BOOK: HomeRecentBookView = {
  bookId: MOCK_BOOKS[0].id,
  name: MOCK_BOOKS[0].title,
  author: MOCK_BOOKS[0].author,
  origin: '示例书源 A',
  coverUri: MOCK_BOOKS[0].coverUri,
  chapterTitle: MOCK_BOOKS[0].latestChapterTitle,
  chapterProgress: MOCK_BOOKS[0].progress / 100
};

/** 统计卡：本数与时长。 */
export const MOCK_HOME_STATISTIC: HomeStatisticView = {
  books: 24,
  hours: 128.5
};

/** 今日阅读目标：默认目标 30 分钟（上游 HomeDashboard.kt:47）。 */
export const MOCK_HOME_GOAL: HomeGoalView = {
  minutes: 18,
  goalMinutes: 30
};

/** WebDav 备份：有备份的正常态。 */
export const MOCK_HOME_BACKUP: HomeBackupView = {
  name: 'bookshelf-2026-11-26.zip',
  lastModify: '今天 09:14',
  loading: false,
  loadError: false,
  actionRunning: false
};

/** 第一个书源集：示例书源 A（三个模块，覆盖三种常见模块形态）。 */
const SET_A_MODULES: HomeModuleView[] = [
  {
    id: 'm-a1',
    moduleKey: 'ranking-week',
    kind: 'ranking',
    title: '本周热榜',
    showAll: true,
    books: [MOCK_BOOKS[0], MOCK_BOOKS[1], MOCK_BOOKS[4], MOCK_BOOKS[6]]
  },
  {
    id: 'm-a2',
    moduleKey: 'grid-new',
    kind: 'grid',
    title: '新书速递',
    showAll: true,
    books: [MOCK_BOOKS[2], MOCK_BOOKS[3], MOCK_BOOKS[5], MOCK_BOOKS[7], MOCK_BOOKS[8], MOCK_BOOKS[9]]
  },
  {
    id: 'm-a3',
    moduleKey: 'card-editor',
    kind: 'card',
    title: '编辑推荐',
    showAll: false,
    books: [MOCK_BOOKS[10], MOCK_BOOKS[11]]
  }
];

/** 第二个书源集：示例书源 B（两个模块，覆盖轮播与按钮组）。 */
const SET_B_MODULES: HomeModuleView[] = [
  {
    id: 'm-b1',
    moduleKey: 'banner-slide',
    kind: 'banner',
    title: '精选轮播',
    showAll: false,
    books: [MOCK_BOOKS[12], MOCK_BOOKS[13], MOCK_BOOKS[14]]
  },
  {
    id: 'm-b2',
    moduleKey: 'button-group',
    kind: 'buttonGroup',
    title: '分类入口',
    showAll: false,
    books: [MOCK_BOOKS[15], MOCK_BOOKS[16], MOCK_BOOKS[17], MOCK_BOOKS[18]]
  }
];

/** 两个书源集。上游按 sourceUrl 横向分页，标题副标题跟着当前页的书源名走。 */
export const MOCK_HOME_SOURCE_SETS: HomeSourceSetView[] = [
  {
    sourceUrl: 'https://example.com/source-a',
    sourceName: '示例书源 A',
    modules: SET_A_MODULES
  },
  {
    sourceUrl: 'https://example.com/source-b',
    sourceName: '示例书源 B',
    modules: SET_B_MODULES
  }
];

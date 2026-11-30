import {
  ReadRecordDetailView,
  ReadRecordSessionView,
  ReadRecordView,
  dateStringOf
} from '../model/ReadRecordView';

/**
 * 阅读记录的假数据。
 *
 * 与 MockBooks.ets 同一套约束：书名作者取自那里（虚构作品），时间用固定基准点，
 * 保证每次启动顺序一致、时长数字不变，便于对照截图验收。
 *
 * 覆盖的边界样本：
 * 1. 跨多天同一本书（汇总模式同一天多条、不同天重复出现）
 * 2. 同一天多本书
 * 3. 连续两段间隔 < 20 分钟（应被合并成一段）
 * 4. 同一本书分属不同天（时间线每天一组）
 * 5. 超长书名（标题截断）
 * 6. 章节序号为 0（章节标题取不到，回退成「第N章」或空）
 */

/**
 * 基准时刻：当天 22:30（运行时算）。
 *
 * 不能硬编码时间戳：页面的「今天 / 昨天 / N天前」是用真实当前日期算的
 * （`formatFriendlyDate`），硬编码基准一旦和运行日期差一天，就会冒出「明天」的
 * 分组（实测 2026-11-28 排在了「今天」前面）。运行时取当天 22:30，
 * 同一次启动内所有数字仍然固定，可对照截图。
 */
const NOW: number = ((): number => {
  const d: Date = new Date();
  d.setHours(22, 30, 0, 0);
  return d.getTime();
})();
const MINUTE: number = 60 * 1000;
const HOUR: number = 60 * MINUTE;
const DAY: number = 24 * HOUR;

/** 日期字符串工具：今天往前推 n 天。 */
function daysAgo(n: number): string {
  return dateStringOf(NOW - n * DAY);
}

/** 今天往前推 n 天的某个时刻（时:分）。 */
function at(n: number, hour: number, minute: number): number {
  const base: Date = new Date(NOW - n * DAY);
  base.setHours(hour, minute, 0, 0);
  return base.getTime();
}

/** 每本书的累计记录（上游 ReadRecord）。 */
export const MOCK_READ_RECORDS: ReadRecordView[] = [
  {
    deviceId: 'local',
    bookName: '山茶文具店',
    bookAuthor: '小川糸',
    readTime: 8 * HOUR + 42 * MINUTE,
    lastRead: at(0, 22, 18)
  },
  {
    deviceId: 'local',
    bookName: '海边的卡夫卡',
    bookAuthor: '村上春树',
    readTime: 5 * HOUR + 12 * MINUTE,
    lastRead: at(1, 23, 5)
  },
  {
    deviceId: 'local',
    bookName: '百年孤独',
    bookAuthor: '加西亚·马尔克斯',
    readTime: 3 * HOUR + 27 * MINUTE,
    lastRead: at(2, 21, 40)
  },
  {
    deviceId: 'local',
    bookName: '在细雨中呼喊',
    bookAuthor: '余华',
    readTime: 2 * HOUR + 8 * MINUTE,
    lastRead: at(3, 20, 12)
  },
  {
    deviceId: 'local',
    bookName: '一本书名特别特别长的书用来测试卡片标题的折行与截断行为是否合理',
    bookAuthor: '某位名字也不短的作者',
    readTime: 1 * HOUR + 36 * MINUTE,
    lastRead: at(4, 19, 48)
  },
  {
    deviceId: 'local',
    bookName: '我们仨',
    bookAuthor: '杨绛',
    readTime: 52 * MINUTE,
    lastRead: at(5, 22, 3)
  },
  {
    deviceId: 'local',
    bookName: '雪国',
    bookAuthor: '川端康成',
    readTime: 24 * MINUTE,
    lastRead: at(6, 18, 30)
  }
];

/** 每本书每天的明细（上游 ReadRecordDetail）。 */
export const MOCK_READ_DETAILS: ReadRecordDetailView[] = [
  // 今天
  {
    deviceId: 'local',
    bookName: '山茶文具店',
    bookAuthor: '小川糸',
    date: daysAgo(0),
    readTime: 1 * HOUR + 12 * MINUTE,
    readWords: 18400,
    firstReadTime: at(0, 20, 40),
    lastReadTime: at(0, 22, 18)
  },
  {
    deviceId: 'local',
    bookName: '海边的卡夫卡',
    bookAuthor: '村上春树',
    date: daysAgo(0),
    readTime: 38 * MINUTE,
    readWords: 9200,
    firstReadTime: at(0, 19, 5),
    lastReadTime: at(0, 19, 43)
  },
  // 昨天
  {
    deviceId: 'local',
    bookName: '山茶文具店',
    bookAuthor: '小川糸',
    date: daysAgo(1),
    readTime: 2 * HOUR + 5 * MINUTE,
    readWords: 31200,
    firstReadTime: at(1, 20, 10),
    lastReadTime: at(1, 22, 15)
  },
  {
    deviceId: 'local',
    bookName: '海边的卡夫卡',
    bookAuthor: '村上春树',
    date: daysAgo(1),
    readTime: 1 * HOUR + 34 * MINUTE,
    readWords: 22800,
    firstReadTime: at(1, 21, 30),
    lastReadTime: at(1, 23, 5)
  },
  // 2 天前
  {
    deviceId: 'local',
    bookName: '百年孤独',
    bookAuthor: '加西亚·马尔克斯',
    date: daysAgo(2),
    readTime: 1 * HOUR + 47 * MINUTE,
    readWords: 26500,
    firstReadTime: at(2, 19, 50),
    lastReadTime: at(2, 21, 40)
  },
  {
    deviceId: 'local',
    bookName: '山茶文具店',
    bookAuthor: '小川糸',
    date: daysAgo(2),
    readTime: 45 * MINUTE,
    readWords: 11000,
    firstReadTime: at(2, 18, 0),
    lastReadTime: at(2, 18, 45)
  },
  // 3 天前
  {
    deviceId: 'local',
    bookName: '在细雨中呼喊',
    bookAuthor: '余华',
    date: daysAgo(3),
    readTime: 1 * HOUR + 20 * MINUTE,
    readWords: 19600,
    firstReadTime: at(3, 18, 50),
    lastReadTime: at(3, 20, 12)
  },
  // 4 天前
  {
    deviceId: 'local',
    bookName: '一本书名特别特别长的书用来测试卡片标题的折行与截断行为是否合理',
    bookAuthor: '某位名字也不短的作者',
    date: daysAgo(4),
    readTime: 1 * HOUR + 36 * MINUTE,
    readWords: 24100,
    firstReadTime: at(4, 18, 10),
    lastReadTime: at(4, 19, 48)
  },
  // 5 天前
  {
    deviceId: 'local',
    bookName: '我们仨',
    bookAuthor: '杨绛',
    date: daysAgo(5),
    readTime: 52 * MINUTE,
    readWords: 12800,
    firstReadTime: at(5, 21, 10),
    lastReadTime: at(5, 22, 3)
  },
  // 6 天前
  {
    deviceId: 'local',
    bookName: '雪国',
    bookAuthor: '川端康成',
    date: daysAgo(6),
    readTime: 24 * MINUTE,
    readWords: 6100,
    firstReadTime: at(6, 18, 5),
    lastReadTime: at(6, 18, 30)
  }
];

/**
 * 会话记录（上游 ReadRecordSession）。
 *
 * 特意造了两种要合并的情形：今天「山茶文具店」20:40-21:10 与 21:18-22:18
 * 间隔 8 分钟（< 20 分钟断点），合并后应显示成 20:40-22:18 一段；
 * 而 21:10 到 21:18 之间若换了书则不合并。
 */
export const MOCK_READ_SESSIONS: ReadRecordSessionView[] = [
  // 今天：山茶文具店两段（应合并）
  {
    id: 1,
    deviceId: 'local',
    bookName: '山茶文具店',
    bookAuthor: '小川糸',
    startTime: at(0, 20, 40),
    endTime: at(0, 21, 10),
    chapterIndex: 12
  },
  {
    id: 2,
    deviceId: 'local',
    bookName: '山茶文具店',
    bookAuthor: '小川糸',
    startTime: at(0, 21, 18),
    endTime: at(0, 22, 18),
    chapterIndex: 15
  },
  // 今天：海边的卡夫卡一段
  {
    id: 3,
    deviceId: 'local',
    bookName: '海边的卡夫卡',
    bookAuthor: '村上春树',
    startTime: at(0, 19, 5),
    endTime: at(0, 19, 43),
    chapterIndex: 7
  },
  // 昨天：山茶文具店三段，其中后两段相邻（应合并）
  {
    id: 4,
    deviceId: 'local',
    bookName: '山茶文具店',
    bookAuthor: '小川糸',
    startTime: at(1, 20, 10),
    endTime: at(1, 21, 0),
    chapterIndex: 9
  },
  {
    id: 5,
    deviceId: 'local',
    bookName: '山茶文具店',
    bookAuthor: '小川糸',
    startTime: at(1, 21, 30),
    endTime: at(1, 22, 0),
    chapterIndex: 10
  },
  {
    id: 6,
    deviceId: 'local',
    bookName: '山茶文具店',
    bookAuthor: '小川糸',
    startTime: at(1, 22, 2),
    endTime: at(1, 22, 15),
    chapterIndex: 11
  },
  // 昨天：海边的卡夫卡（间隔 25 分钟，不合并）
  {
    id: 7,
    deviceId: 'local',
    bookName: '海边的卡夫卡',
    bookAuthor: '村上春树',
    startTime: at(1, 21, 30),
    endTime: at(1, 22, 30),
    chapterIndex: 4
  },
  {
    id: 8,
    deviceId: 'local',
    bookName: '海边的卡夫卡',
    bookAuthor: '村上春树',
    startTime: at(1, 22, 55),
    endTime: at(1, 23, 5),
    chapterIndex: 5
  },
  // 2 天前
  {
    id: 9,
    deviceId: 'local',
    bookName: '百年孤独',
    bookAuthor: '加西亚·马尔克斯',
    startTime: at(2, 19, 50),
    endTime: at(2, 21, 40),
    chapterIndex: 3
  },
  {
    id: 10,
    deviceId: 'local',
    bookName: '山茶文具店',
    bookAuthor: '小川糸',
    startTime: at(2, 18, 0),
    endTime: at(2, 18, 45),
    chapterIndex: 8
  },
  // 3 天前
  {
    id: 11,
    deviceId: 'local',
    bookName: '在细雨中呼喊',
    bookAuthor: '余华',
    startTime: at(3, 18, 50),
    endTime: at(3, 20, 12),
    chapterIndex: 0
  },
  // 4 天前
  {
    id: 12,
    deviceId: 'local',
    bookName: '一本书名特别特别长的书用来测试卡片标题的折行与截断行为是否合理',
    bookAuthor: '某位名字也不短的作者',
    startTime: at(4, 18, 10),
    endTime: at(4, 19, 48),
    chapterIndex: 22
  },
  // 5 天前
  {
    id: 13,
    deviceId: 'local',
    bookName: '我们仨',
    bookAuthor: '杨绛',
    startTime: at(5, 21, 10),
    endTime: at(5, 22, 3),
    chapterIndex: 6
  },
  // 6 天前
  {
    id: 14,
    deviceId: 'local',
    bookName: '雪国',
    bookAuthor: '川端康成',
    startTime: at(6, 18, 5),
    endTime: at(6, 18, 30),
    chapterIndex: 2
  }
];

/**
 * 章节标题假数据：key 是 `${bookName}|${chapterIndex}`。
 * 时间线里拿不到就给「第 N 章」，与上游 `chapter_index_format` 一致。
 */
export const MOCK_CHAPTER_TITLES: Map<string, string> = new Map<string, string>([
  ['山茶文具店|8', '第八章 秋天的问候'],
  ['山茶文具店|9', '第九章 代笔人的规矩'],
  ['山茶文具店|10', '第十章 一封道歉信'],
  ['山茶文具店|11', '第十一章 樱花与墨水'],
  ['山茶文具店|12', '第十二章 夏日的信'],
  ['山茶文具店|15', '第十五章 上代的手'],
  ['海边的卡夫卡|4', '第四章 名叫乌鸦的少年'],
  ['海边的卡夫卡|5', '第五章 中田老人'],
  ['海边的卡夫卡|7', '第七章 图书馆的少女'],
  ['百年孤独|3', '第三章 马孔多的雨'],
  ['我们仨|6', '第六章 我们仨失散了'],
  ['雪国|2', '第二章 雪国的夜'],
  ['一本书名特别特别长的书用来测试卡片标题的折行与截断行为是否合理|22', '第二十二章 用来测试超长章节标题在时间线里的截断表现']
]);

/** 按书名 + 作者找累计记录。 */
export function findRecord(bookName: string, bookAuthor: string): ReadRecordView | undefined {
  for (let i = 0; i < MOCK_READ_RECORDS.length; i++) {
    const r: ReadRecordView = MOCK_READ_RECORDS[i];
    if (r.bookName === bookName && r.bookAuthor === bookAuthor) {
      return r;
    }
  }
  return undefined;
}

/** 按书名 + 作者 + 章节序号找章节标题，找不到返回空串。 */
export function findChapterTitle(bookName: string, chapterIndex: number): string {
  if (chapterIndex <= 0) {
    return '';
  }
  const hit: string | undefined = MOCK_CHAPTER_TITLES.get(`${bookName}|${chapterIndex}`);
  return hit !== undefined ? hit : `第${chapterIndex}章`;
}

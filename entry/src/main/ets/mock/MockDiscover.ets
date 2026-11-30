import { ExploreKindView, ExploreSourceView } from '../model/DiscoverView';
import { BookView } from '../model/BookView';
import { MOCK_BOOKS } from './MockBooks';

/**
 * 发现页假数据。书源名用虚构的，不对应真实站点。
 *
 * 上游的探索页把分类挂在书源下面（`ExploreScreen.kt:348-483`），所以这里每个源
 * 都带自己的分类列表，而不是全页共用一份分类。各源的分类刻意不完全相同——
 * 现实里不同书源能提供的分类本来就不一样，共用一份会掩盖「展开不同源看到的
 * 内容不同」这个行为。
 *
 * 每个分类再挂 6 本书（上游一行 6 列的口径）。书从 MOCK_BOOKS 里按偏移切片取，
 * 不另造一份——同一本书在书架和发现页出现时信息应当一致，另造会掩盖字段映射的问题。
 */

/**
 * 每个分类展示的书本数。
 * 上游是 calculateExploreKindRows(exploreKinds, 6) 六本，用户看下来觉得一屏太多，改成 3 本。
 */
const KIND_BOOK_COUNT: number = 3;

/**
 * 从 MOCK_BOOKS 里按偏移取 count 本，绕回开头补齐。
 * 偏移让不同分类看到不同的书，避免所有分类长得一模一样。
 */
function pickBooks(offset: number, count: number): BookView[] {
  const picked: BookView[] = [];
  for (let i = 0; i < count; i++) {
    picked.push(MOCK_BOOKS[(offset + i) % MOCK_BOOKS.length]);
  }
  return picked;
}

export const MOCK_EXPLORE_SOURCES: ExploreSourceView[] = [
  {
    id: 's1',
    name: '青云书阁',
    groupName: '网络小说',
    hasLoginUrl: true,
    enabled: true,
    kinds: [
      { id: 's1-k1', name: '玄幻', bookCount: 1240, books: pickBooks(0, KIND_BOOK_COUNT) },
      { id: 's1-k2', name: '仙侠', bookCount: 902, books: pickBooks(3, KIND_BOOK_COUNT) },
      { id: 's1-k3', name: '都市', bookCount: 986, books: pickBooks(6, KIND_BOOK_COUNT) },
      { id: 's1-k4', name: '历史', bookCount: 754, books: pickBooks(9, KIND_BOOK_COUNT) },
      { id: 's1-k5', name: '科幻', bookCount: 512, books: pickBooks(12, KIND_BOOK_COUNT) },
      { id: 's1-k6', name: '武侠', bookCount: 388, books: pickBooks(15, KIND_BOOK_COUNT) },
      { id: 's1-k7', name: '悬疑', bookCount: 276, books: pickBooks(18, KIND_BOOK_COUNT) },
      { id: 's1-k8', name: '言情', bookCount: 1650, books: pickBooks(21, KIND_BOOK_COUNT) }
    ]
  },
  {
    id: 's2',
    name: '墨香文库',
    groupName: '网络小说',
    hasLoginUrl: false,
    enabled: true,
    kinds: [
      { id: 's2-k1', name: '玄幻', bookCount: 618, books: pickBooks(1, KIND_BOOK_COUNT) },
      { id: 's2-k2', name: '都市', bookCount: 742, books: pickBooks(4, KIND_BOOK_COUNT) },
      { id: 's2-k3', name: '游戏', bookCount: 195, books: pickBooks(7, KIND_BOOK_COUNT) },
      { id: 's2-k4', name: '竞技', bookCount: 88, books: pickBooks(10, KIND_BOOK_COUNT) },
      { id: 's2-k5', name: '同人', bookCount: 431, books: pickBooks(13, KIND_BOOK_COUNT) },
      { id: 's2-k6', name: '短篇', bookCount: 1204, books: pickBooks(16, KIND_BOOK_COUNT) }
    ]
  },
  {
    id: 's3',
    name: '听雨轩',
    groupName: '网络小说',
    hasLoginUrl: true,
    enabled: true,
    kinds: [
      { id: 's3-k1', name: '言情', bookCount: 880, books: pickBooks(2, KIND_BOOK_COUNT) },
      { id: 's3-k2', name: '古言', bookCount: 512, books: pickBooks(5, KIND_BOOK_COUNT) },
      { id: 's3-k3', name: '现言', bookCount: 640, books: pickBooks(8, KIND_BOOK_COUNT) },
      { id: 's3-k4', name: '幻言', bookCount: 233, books: pickBooks(11, KIND_BOOK_COUNT) },
      { id: 's3-k5', name: '百合', bookCount: 147, books: pickBooks(14, KIND_BOOK_COUNT) }
    ]
  },
  {
    id: 's4',
    name: '白鹿书院',
    groupName: '出版物',
    hasLoginUrl: false,
    enabled: true,
    kinds: [
      { id: 's4-k1', name: '文学', bookCount: 326, books: pickBooks(0, KIND_BOOK_COUNT) },
      { id: 's4-k2', name: '社科', bookCount: 214, books: pickBooks(6, KIND_BOOK_COUNT) },
      { id: 's4-k3', name: '传记', bookCount: 96, books: pickBooks(12, KIND_BOOK_COUNT) },
      { id: 's4-k4', name: '哲学', bookCount: 73, books: pickBooks(18, KIND_BOOK_COUNT) }
    ]
  },
  {
    id: 's5',
    name: '远山书社',
    groupName: '出版物',
    hasLoginUrl: false,
    enabled: false,
    kinds: [
      { id: 's5-k1', name: '历史', bookCount: 158, books: pickBooks(3, KIND_BOOK_COUNT) },
      { id: 's5-k2', name: '军事', bookCount: 62, books: pickBooks(9, KIND_BOOK_COUNT) }
    ]
  },
  {
    id: 's6',
    name: '孤舟渡口',
    groupName: '轻小说',
    hasLoginUrl: false,
    enabled: true,
    kinds: [
      { id: 's6-k1', name: '轻小说', bookCount: 934, books: pickBooks(2, KIND_BOOK_COUNT) },
      { id: 's6-k2', name: '日轻', bookCount: 587, books: pickBooks(5, KIND_BOOK_COUNT) },
      { id: 's6-k3', name: '国轻', bookCount: 349, books: pickBooks(8, KIND_BOOK_COUNT) },
      { id: 's6-k4', name: '乙女', bookCount: 168, books: pickBooks(11, KIND_BOOK_COUNT) },
      { id: 's6-k5', name: '后宫', bookCount: 421, books: pickBooks(14, KIND_BOOK_COUNT) },
      { id: 's6-k6', name: '冒险', bookCount: 703, books: pickBooks(17, KIND_BOOK_COUNT) },
      { id: 's6-k7', name: '日常', bookCount: 512, books: pickBooks(20, KIND_BOOK_COUNT) }
    ]
  }
];

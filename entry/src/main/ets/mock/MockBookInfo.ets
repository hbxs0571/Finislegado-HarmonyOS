import { BookView, BookGroupView } from '../model/BookView';
import { MOCK_BOOKS, MOCK_GROUPS } from './MockBooks';
import {
  BookInfoView,
  BookInfoCharacterView,
  BookInfoKnowledgeView,
  BookInfoEventView,
  RelatedBooksView,
  BookInfoSourceView,
  RelatedBookItemView,
  BookType
} from '../model/BookInfoView';

/**
 * 书籍详情页假数据。
 *
 * 与 MockBooks 的关系：以 MOCK_BOOKS 里的 24 本为基础，按 id 生成详情数据，
 * 只为前 6 本手写了人物 / 知识 / 事件 / 相关书籍（用来覆盖「有内容」与「无内容」
 * 两种分支），其余书走通用兜底，保证任意一本书点进去都不空。
 *
 * 不接后端，所以 origin / originName / bookUrl 都是编的，不对应真实书源。
 */

/** 书源名，按书名哈希稳定取一个，避免每次刷新跳变。 */
const SOURCE_NAMES: string[] = ['青云书阁', '墨香文库', '拾贝书屋', '墨澜书院', '南风书斋'];

function hashOf(text: string): number {
  let hash = 0;
  for (let i = 0; i < text.length; i++) {
    hash = (hash * 31 + text.charCodeAt(i)) % 100000;
  }
  return hash;
}

/** 书源：由书名派生，保证同一本书每次进来都一致。 */
function sourceOf(book: BookView): BookInfoSourceView {
  const index = hashOf(book.title) % SOURCE_NAMES.length;
  const name = SOURCE_NAMES[index];
  return {
    sourceUrl: `mock://source/${index}`,
    sourceName: name,
    hasLogin: index % 2 === 0,
    hasCustomButton: index === 1
  };
}

/** 分类标签：优先用 mock 里已有的 tags，没有就给一组通用标签。 */
function kindLabelsOf(book: BookView): string[] {
  if (book.tags !== undefined && book.tags.length > 0) {
    return book.tags;
  }
  const pool: string[] = ['玄幻', '都市', '历史', '科幻', '悬疑', '言情'];
  return [pool[hashOf(book.title) % pool.length]];
}

/** 字数：按章节数估，一章约 2600 字，保证量级合理。 */
function wordCountOf(book: BookView): number {
  const perChapter = 2600;
  const base = book.totalChapterCount * perChapter;
  return base > 0 ? base : 12000;
}

/** 当前章节名：有进度才有，与 latestChapterTitle 区分开。 */
function durChapterTitleOf(book: BookView): string {
  if (book.progress <= 0 || book.totalChapterCount <= 0) {
    return '';
  }
  const index = Math.max(0, Math.min(book.totalChapterCount - 1,
    Math.floor(book.totalChapterCount * book.progress / 100)));
  return `第${index + 1}章`;
}

/** 当前章节序号：与 durChapterTitleOf 同一套算法，两处必须一致。 */
function durChapterIndexOf(book: BookView): number {
  if (book.progress <= 0 || book.totalChapterCount <= 0) {
    return 0;
  }
  return Math.max(0, Math.min(book.totalChapterCount - 1,
    Math.floor(book.totalChapterCount * book.progress / 100)));
}

/** 把书架里的一本书转成详情页主数据。 */
export function toBookInfoView(book: BookView): BookInfoView {
  return {
    bookUrl: `mock://book/${book.id}`,
    name: book.title,
    author: book.author,
    realAuthor: book.author,
    origin: sourceOf(book).sourceUrl,
    originName: sourceOf(book).sourceName,
    coverUri: book.coverUri,
    groupIds: book.groupIds,
    isLocal: book.isLocal,
    type: book.isManga ? BookType.MANGA : (book.isAudio ? BookType.AUDIO : BookType.TEXT),
    canUpdate: !book.isLocal,
    disableReadRecord: false,
    splitLongChapter: false,
    durChapterTitle: durChapterTitleOf(book),
    durChapterIndex: durChapterIndexOf(book),
    durChapterPos: 0,
    latestChapterTitle: book.latestChapterTitle,
    totalChapterNum: book.totalChapterCount,
    remark: book.id === 'b01' ? '读到代笔人给前男友写信那段，很喜欢。' : undefined,
    intro: book.intro !== undefined && book.intro.length > 0
      ? book.intro
      : '这本书还没有简介。可以在书源里刷新目录与详情，或者手动补充备注。',
    wordCount: wordCountOf(book),
    kindLabels: kindLabelsOf(book),
    highlightedTags: []
  };
}

/** 按 id 找详情主数据；找不到时按书名 + 作者造一份，仍找不到才回退第一本。 */
export function findBookInfo(bookId: string): BookInfoView {
  for (let i = 0; i < MOCK_BOOKS.length; i++) {
    if (MOCK_BOOKS[i].id === bookId) {
      return toBookInfoView(MOCK_BOOKS[i]);
    }
  }
  return toBookInfoView(MOCK_BOOKS[0]);
}

/** 按书名 + 作者找书架里的那本；用于搜索 / 发现页的书（它们的 id 与书架不同）。 */
export function findBookInfoByName(name: string, author: string): BookInfoView {
  for (let i = 0; i < MOCK_BOOKS.length; i++) {
    if (MOCK_BOOKS[i].title === name) {
      return toBookInfoView(MOCK_BOOKS[i]);
    }
  }
  // 书架里没有：造一份「未入架」的详情，不冒充已有那本
  const source = sourceOfByName(name);
  return {
    bookUrl: `mock://external/${encodeURIComponent(name)}`,
    name: name,
    author: author,
    realAuthor: author,
    origin: source.sourceUrl,
    originName: source.sourceName,
    coverUri: undefined,
    groupIds: [],
    isLocal: false,
    type: BookType.TEXT,
    canUpdate: true,
    disableReadRecord: false,
    splitLongChapter: false,
    durChapterTitle: '',
    durChapterIndex: 0,
    durChapterPos: 0,
    latestChapterTitle: '第一章',
    totalChapterNum: 0,
    remark: undefined,
    intro: '这本书还没有从书源加载详情。加入书架后可以刷新目录与简介。',
    wordCount: 0,
    kindLabels: [],
    highlightedTags: []
  };
}

/** 由书名派生书源（外部书用）。 */
function sourceOfByName(name: string): BookInfoSourceView {
  const index = hashOf(name) % SOURCE_NAMES.length;
  return {
    sourceUrl: `mock://source/${index}`,
    sourceName: SOURCE_NAMES[index],
    hasLogin: false,
    hasCustomButton: false
  };
}


/** 分组名列表：把位掩码里的 ID 翻译成组名（内置组不显示在「分组：」里）。 */
export function groupNamesOf(groupIds: number[]): string[] {
  const names: string[] = [];
  for (let i = 0; i < groupIds.length; i++) {
    for (let j = 0; j < MOCK_GROUPS.length; j++) {
      const group: BookGroupView = MOCK_GROUPS[j];
      if (group.groupId === groupIds[i] && group.isUserGroup) {
        names.push(group.groupName);
      }
    }
  }
  return names;
}

// ==================== 人物 / 知识 / 事件 / 相关书籍 ====================

/** 人物：只给前两本造数据，其余返回空数组（页面自动隐藏整块）。 */
export function charactersOf(bookId: string): BookInfoCharacterView[] {
  if (bookId === 'b01') {
    return [
      { id: 'c1', name: '雨宫鸠子', role: 2, tags: ['代笔人', '镰仓'], summary: '文具店第十一代传人，替人写信。' },
      { id: 'c2', name: '芭芭拉夫人', role: 4, tags: ['邻居', '优雅'], summary: '住在山上的老夫人，鸠子的忘年交。' },
      { id: 'c3', name: '守景', role: 1, tags: ['同学', '温柔'], summary: '鸠子的青梅竹马，后来去了东京。' },
      { id: 'c4', name: '上代', role: 4, tags: ['祖母', '严厉'], summary: '把鸠子一手带大的人，已故。' }
    ];
  }
  if (bookId === 'b02') {
    return [
      { id: 'c1', name: '纪德', role: 1, tags: ['作家'], summary: '书中反复引用的作者。' },
      { id: 'c2', name: '无名旅人', role: 0, tags: ['叙述者'], summary: '走过长夜的人。' }
    ];
  }
  return [];
}

/** 知识：只给第一本造数据。 */
export function knowledgeOf(bookId: string): BookInfoKnowledgeView[] {
  if (bookId === 'b01') {
    return [
      { id: 'k1', type: 'concept', title: '代笔', summary: '代人写信的职业，需要模仿委托人的笔迹与语气。' },
      { id: 'k2', type: 'place', title: '镰仓', summary: '位于神奈川县的古都，故事发生地。' },
      { id: 'k3', type: 'object', title: '玻璃笔', summary: '鸠子常用的书写工具之一。' }
    ];
  }
  return [];
}

/** 事件：只给第一本造数据。 */
export function eventsOf(bookId: string): BookInfoEventView[] {
  if (bookId === 'b01') {
    return [
      { id: 'e1', chapterTitle: '第一章', eventTimeText: '春', content: '鸠子接手文具店，收到第一封代笔委托。', characterName: '雨宫鸠子' },
      { id: 'e2', chapterTitle: '第三章', eventTimeText: '夏', content: '为一位想给前男友写信的客人执笔。', characterName: '雨宫鸠子' },
      { id: 'e3', chapterTitle: '第五章', eventTimeText: '秋', content: '与芭芭拉夫人一起看海。', characterName: '芭芭拉夫人' }
    ];
  }
  return [];
}

/** 相关书籍：两批，用于覆盖「有查看全部」与「没有查看全部」两种。 */
export function relatedBooksOf(bookId: string): RelatedBooksView[] {
  if (bookId !== 'b01' && bookId !== 'b02') {
    return [];
  }
  const pool: BookView[] = MOCK_BOOKS.slice(4, 10);
  const first: RelatedBookItemView[] = [];
  const second: RelatedBookItemView[] = [];
  for (let i = 0; i < pool.length; i++) {
    const item: RelatedBookItemView = {
      name: pool[i].title,
      author: pool[i].author,
      coverUri: pool[i].coverUri,
      originName: sourceOf(pool[i]).sourceName
    };
    if (i % 2 === 0) {
      first.push(item);
    } else {
      second.push(item);
    }
  }
  return [
    { key: 'r1', title: '同作者的书', url: 'mock://related/author', resolvedUrl: 'mock://related/author/all', books: first },
    { key: 'r2', title: '读者也在看', url: 'mock://related/readers', books: second }
  ];
}

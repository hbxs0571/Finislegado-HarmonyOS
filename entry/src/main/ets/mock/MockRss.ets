import { RssArticleView, RssSourceView } from '../model/RssView';

/**
 * 订阅页假数据。来源名用虚构的。
 *
 * 自洽约束（很重要）：每个源的 unreadCount 必须等于该源下未读文章的实际条数。
 * 第一版写的时候源未读数是随手编的（加起来 20），文章却只有 3 篇未读，
 * 界面顶部显示「20 未读」而列表里只有 3 条加粗——这是数据说谎，不是 UI 问题。
 * 现在改成从文章列表算出来，两者不可能再对不上。
 */

const HOUR = 60 * 60 * 1000;
/** 2026-11-21 08:00:00 UTC = 北京时间 16:00 */
const NOW = 1795248000000;

export const MOCK_RSS_ARTICLES: RssArticleView[] = [
  {
    id: 'a1',
    title: '为什么你的列表滚动会掉帧',
    sourceName: '技术周刊',
    publishedAt: NOW - 2 * HOUR,
    read: false,
    starred: false,
    summary: '从布局测量、复用池到合成线程，逐层拆解滚动性能的瓶颈来源。'
  },
  {
    id: 'a2',
    title: '一个按钮的十种状态',
    sourceName: '设计观察',
    publishedAt: NOW - 5 * HOUR,
    read: false,
    starred: true,
    summary: '默认、悬停、按下、聚焦、禁用、加载、成功、失败、选中、只读。'
  },
  {
    id: 'a3',
    title: '我如何用三个月读完二十本书',
    sourceName: '独立博客精选',
    publishedAt: NOW - 30 * HOUR,
    read: true,
    starred: false
  },
  {
    id: 'a4',
    title: '深色模式不是把白色换成黑色',
    sourceName: '设计观察',
    publishedAt: NOW - 8 * HOUR,
    read: false,
    starred: false,
    summary: '对比度、饱和度、层级反转——三个最容易做错的地方。'
  },
  {
    id: 'a5',
    title: '本地优先的同步方案',
    sourceName: '技术周刊',
    publishedAt: NOW - 26 * HOUR,
    read: true,
    starred: false,
    summary: '冲突解决、向量时钟、以及为什么「最后写入者获胜」常常是错的。'
  },
  {
    id: 'a6',
    title: '排版里的呼吸感从哪来',
    sourceName: '设计观察',
    publishedAt: NOW - 11 * HOUR,
    read: false,
    starred: false,
    summary: '行高、字距、段间距三者不是独立参数，改一个另外两个要跟着动。'
  }
];

/**
 * 订阅源元信息：分组、是否有登录地址、是否启用。
 *
 * 与文章列表分开写，因为这三项不是从文章推得出来的；未读数与最近更新时间
 * 则一律从文章算（见 buildSources），保证两处不会打架。
 */
interface RssSourceMeta {
  name: string;
  groupName: string;
  hasLoginUrl: boolean;
  enabled: boolean;
}

const SOURCE_META: RssSourceMeta[] = [
  { name: '技术周刊', groupName: '技术', hasLoginUrl: true, enabled: true },
  { name: '设计观察', groupName: '设计', hasLoginUrl: false, enabled: true },
  { name: '独立博客精选', groupName: '博客', hasLoginUrl: false, enabled: true },
  // 故意留一个已停用的源，用来验证置灰形态
  { name: '旧站存档', groupName: '博客', hasLoginUrl: false, enabled: false }
];

/** 订阅源。unreadCount / updatedAt 不手写，由文章列表算出来，避免两处数据打架。 */
function buildSources(): RssSourceView[] {
  const result: RssSourceView[] = [];
  for (let i = 0; i < SOURCE_META.length; i++) {
    const meta = SOURCE_META[i];
    let unread = 0;
    let latest = 0;
    for (const article of MOCK_RSS_ARTICLES) {
      if (article.sourceName === meta.name) {
        if (!article.read) {
          unread++;
        }
        if (article.publishedAt > latest) {
          latest = article.publishedAt;
        }
      }
    }
    result.push({
      id: `r${i + 1}`,
      name: meta.name,
      groupName: meta.groupName,
      hasLoginUrl: meta.hasLoginUrl,
      enabled: meta.enabled,
      unreadCount: unread,
      updatedAt: latest
    });
  }
  return result;
}

export const MOCK_RSS_SOURCES: RssSourceView[] = buildSources();

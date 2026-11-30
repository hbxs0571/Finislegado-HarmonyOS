/**
 * 订阅（RSS）页视图模型。
 *
 * 上游把 RSS 与书籍分开建模：RSS 有独立的源、独立的收藏、独立的已读状态。
 * 界面沿用这个划分，不把 RSS 硬塞进 BookView。
 *
 * 一级界面（本文件服务的页面）只到「订阅源」这一层：上游
 * `legado-with-MD3/.../ui/main/rss/RssScreen.kt` 是一个订阅源网格，
 * 点进某个源看文章列表属于二级界面（RssReadScreen），本轮不实现。
 */

/** 一篇订阅文章。二级界面（某个源的文章列表）用，本轮页面不直接消费。 */
export interface RssArticleView {
  id: string;
  title: string;
  /** 来源订阅名 */
  sourceName: string;
  /** 发布时间戳 */
  publishedAt: number;
  /** 是否已读 */
  read: boolean;
  /** 是否收藏 */
  starred: boolean;
  /** 摘要，可能为空 */
  summary?: string;
}

/** 一个订阅源。 */
export interface RssSourceView {
  id: string;
  name: string;
  /** 所属分组名，空串表示未分组（上游顶栏副标题取它，空则显示「全部」） */
  groupName: string;
  /** 是否有登录地址（决定长按菜单里出不出现「登录」，上游 `!source.loginUrl.isNullOrBlank()`） */
  hasLoginUrl: boolean;
  /** 是否启用（停用的源在网格里置灰） */
  enabled: boolean;
  /** 该源下的未读数 */
  unreadCount: number;
  /** 最近更新时间戳 */
  updatedAt: number;
}

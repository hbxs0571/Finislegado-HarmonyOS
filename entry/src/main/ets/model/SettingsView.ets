/**
 * 「我的」页的设置项模型。
 *
 * T10 重建：对齐上游 MyScreen.kt 的 3 组 14 行结构（任务书第四节）。
 * 上游是全局功能入口页，自身不持数据，深度 1。
 * 与旧版的差异：4组15行→3组14行，删掉假统计值，加图标，加开关，加条件展开。
 */

/** 行的尾随控件类型 */
export type TrailingType = 'chevron' | 'switch' | 'none';

/** 「我的」页的一行设置项 */
export interface MyPageItem {
  /** 稳定标识 */
  id: string;
  /** 行文案（上游原文） */
  title: string;
  /** 描述位（仅书源管理行有，其余为空） */
  description?: string;
  /** leading 图标的 sys.symbol 名 */
  iconSymbol: string;
  /** 尾随控件类型：箭头 / 开关 / 无（退出行无箭头） */
  trailing: TrailingType;
  /** 出口 route 名（点击后去向，从 IA-MD3.md 的 73 个路由里挑） */
  route?: string;
}

/** 「我的」页的分组 */
export interface MyPageGroup {
  /** 稳定标识 */
  id: string;
  /** 组标题，空字符串表示无标题组（组1 Web 服务块） */
  title: string;
  items: MyPageItem[];
}

/** Web 服务运行状态（整页唯一「活的」控件） */
export type WebServiceState = 'off' | 'on' | 'permission_denied';

/** 「阅读记录」卡片的一条记录（用户 m08331：从「其它」组迁出成独立卡片，版式仿官方浏览历史；卡名仍叫阅读记录） */
export interface BrowseHistoryItem {
  /** 稳定标识 */
  id: string;
  /** 书名 */
  bookTitle: string;
  /** 封面角标文案（免费/限免等） */
  badge: string;
  /** 阅读进度文案（读至 第X章 章节名） */
  progress: string;
}

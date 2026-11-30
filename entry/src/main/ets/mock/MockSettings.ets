import { BrowseHistoryItem, MyPageGroup, MyPageItem } from '../model/SettingsView';

/**
 * 「我的」页假数据。
 *
 * T10 重建：3 组 14 行，对齐上游 MyScreen.kt 的信息架构（任务书第四节）。
 * 旧版 4 组 15 行（内容/外观/数据/关于）已废弃——那是早期 mock，与上游无关。
 *
 * 14 行矩阵（行号 = items 数组下标+1）：
 *  组1(无标题): 1.Web服务(开关)
 *  组2(规则):   2.书源管理 3.替换净化 4.TXT目录规则 5.字典规则 6.标签规则
 *  组3(其它):   7.AI对话 8.设置 9.书签 10.阅读记录 11.缓存管理 12.文件管理 13.关于 14.退出
 *
 * 特殊行：
 *  - 第2行(书源管理)是唯一有描述位的行
 *  - 第14行(退出)是唯一无尾随箭头的行
 *  - 第1行(Web服务)是唯一有开关的行，开关打开后条件展开两个按钮
 */
export const MOCK_MY_PAGE_GROUPS: MyPageGroup[] = [
  {
    id: 'g1',
    title: '',
    items: [
      {
        id: 'web_service',
        title: 'Web 服务',
        iconSymbol: 'website',
        trailing: 'switch',
        route: 'WebServiceSetting',
      },
    ],
  },
  {
    id: 'g2',
    title: '规则',
    items: [
      {
        id: 'book_source',
        title: '书源管理',
        description: '新建 · 导入 · 编辑或管理书源',
        iconSymbol: 'doc_text',
        trailing: 'chevron',
        route: 'BookSourceList',
      },
      {
        id: 'replace_rule',
        title: '替换净化',
        iconSymbol: 'arrow_left_arrow_right',
        trailing: 'chevron',
        route: 'ReplaceRuleList',
      },
      {
        id: 'txt_toc_rule',
        title: 'TXT 目录规则',
        iconSymbol: 'list_bullet',
        trailing: 'chevron',
        route: 'TxtTocRuleList',
      },
      {
        id: 'dict_rule',
        title: '字典规则',
        iconSymbol: 'book',
        trailing: 'chevron',
        route: 'DictRuleList',
      },
      {
        id: 'tag_rule',
        title: '标签规则',
        iconSymbol: 'label',
        trailing: 'chevron',
        route: 'HighlightTagRuleList',
      },
    ],
  },
  {
    id: 'g3',
    title: '其它',
    items: [
      {
        id: 'ai_chat',
        title: 'AI 对话',
        iconSymbol: 'wand_and_stars',
        trailing: 'chevron',
        route: 'AiChat',
      },
      {
        id: 'bookmark',
        title: '书签',
        iconSymbol: 'bookmark',
        trailing: 'chevron',
        route: 'AllBookmark',
      },
      {
        id: 'cache_manage',
        title: '缓存管理',
        iconSymbol: 'download',
        trailing: 'chevron',
        route: 'BookCacheManage',
      },
      {
        id: 'file_manage',
        title: '文件管理',
        iconSymbol: 'folder',
        trailing: 'chevron',
        route: 'FileManage',
      },
      {
        id: 'about',
        title: '关于',
        iconSymbol: 'info_circle',
        trailing: 'chevron',
        route: 'About',
      },
      {
        id: 'exit',
        title: '退出',
        iconSymbol: 'rectangle_and_arrowshape_turn_up_right',
        trailing: 'none',
      },
    ],
  },
];

/**
 * 「阅读记录」卡片的假数据（用户 m08331：从「其它」组迁出成独立卡片，版式仿官方浏览历史）。
 * 三条按官方截图的结构造：封面 + 书名 + 免费角标 + 读至第X章。卡名仍叫「阅读记录」（用户 m08365）。
 */
export const MOCK_BROWSE_HISTORY: BrowseHistoryItem[] = [
  { id: 'bh1', bookTitle: '牧神记', badge: '免费', progress: '读至 第五章 漓江五老' },
  { id: 'bh2', bookTitle: '青山', badge: '免费', progress: '读至 22、天才' },
  { id: 'bh3', bookTitle: '温柔的姁姁', badge: '免费', progress: '读至 第1章 温柔的姁姁' },
];

/**
 * 搜索页的 mock 数据。
 *
 * 现阶段不接书源引擎（见 docs/STATUS.md），搜索结果全部是造出来的静态数据。
 * 字段口径见 model/SearchView.ets；数量与分组刻意做成「多个书源搜到同一本书」的样子，
 * 好让「N 源」角标、按书源分组布局、去重后的结果数都有东西可显示。
 */

import { BookShelfState, SearchBookView, SearchHistoryView, SearchSourceView, SourceType } from '../model/SearchView';

/** 书源列表。分组名对齐上游常见的「正版 / 聚合 / 有声」。 */
export const MOCK_SOURCES: SearchSourceView[] = [
  { url: 'https://source.example.com/a', name: '示例书源 A', groupName: '正版', sourceType: SourceType.NOVEL, enabled: true },
  { url: 'https://source.example.com/b', name: '示例书源 B', groupName: '正版', sourceType: SourceType.NOVEL, enabled: true },
  { url: 'https://source.example.com/c', name: '示例书源 C', groupName: '聚合', sourceType: SourceType.NOVEL, enabled: true },
  { url: 'https://source.example.com/d', name: '示例书源 D', groupName: '聚合', sourceType: SourceType.NOVEL, enabled: true },
  { url: 'https://source.example.com/e', name: '示例漫画源', groupName: '聚合', sourceType: SourceType.MANGA, enabled: true },
  { url: 'https://source.example.com/f', name: '示例有声源', groupName: '有声', sourceType: SourceType.AUDIO, enabled: false },
];

/** 书源分组名（去重、保序），ScopeSelectSheet 的「分组」tab 用。 */
export const MOCK_SOURCE_GROUPS: string[] = ['正版', '聚合', '有声'];

/** 搜索历史。按时间倒序展示。 */
export const MOCK_SEARCH_HISTORY: SearchHistoryView[] = [
  { word: '剑来', time: 1732600000000 },
  { word: '诡秘之主', time: 1732500000000 },
  { word: '三体', time: 1732400000000 },
  { word: '雪中悍刀行', time: 1732300000000 },
  { word: '凡人修仙传', time: 1732200000000 },
];

/**
 * 搜索结果。
 * sourceCount > 1 的那几条刻意重复了书名与作者——用来演示「同一本书被多个书源搜到」，
 * 卡片右上角会显示「N 源」，按书源分组时也会出现在多个源的分组里。
 */
export const MOCK_SEARCH_RESULTS: SearchBookView[] = [
  {
    key: 'a:1',
    name: '剑来',
    author: '烽火戏诸侯',
    intro: '大千世界，无奇不有。我陈平安，唯有一剑，可搬山，倒海，降妖，镇魔，敕神，摘星，断江，摧城，开天。',
    latestChapterTitle: '第一千一百二十三章 剑光起',
    wordCount: 6200000,
    kind: '武侠仙侠',
    origin: 'https://source.example.com/a',
    originName: '示例书源 A',
    sourceCount: 3,
    shelfState: BookShelfState.IN_SHELF,
    qualityExcluded: false
  },
  {
    key: 'b:1',
    name: '剑来',
    author: '烽火戏诸侯',
    intro: '大千世界，无奇不有。我陈平安，唯有一剑，可搬山，倒海，降妖，镇魔，敕神，摘星，断江，摧城，开天。',
    latestChapterTitle: '第一千一百二十三章 剑光起',
    wordCount: 6200000,
    kind: '武侠仙侠',
    origin: 'https://source.example.com/b',
    originName: '示例书源 B',
    sourceCount: 3,
    shelfState: BookShelfState.SAME_NAME_AUTHOR,
    qualityExcluded: false
  },
  {
    key: 'c:1',
    name: '剑来',
    author: '烽火戏诸侯',
    intro: '大千世界，无奇不有。我陈平安，唯有一剑。',
    latestChapterTitle: '第一千一百二十三章 剑光起',
    wordCount: 6200000,
    kind: '武侠仙侠',
    origin: 'https://source.example.com/c',
    originName: '示例书源 C',
    sourceCount: 3,
    shelfState: BookShelfState.NOT_IN_SHELF,
    qualityExcluded: false
  },
  {
    key: 'a:2',
    name: '诡秘之主',
    author: '爱潜水的乌贼',
    intro: '蒸汽与机械的浪潮中，谁能触及非凡？历史和黑暗的迷雾里，又是谁在耳语？我从诡秘中醒来，睁眼看见这个世界。',
    latestChapterTitle: '第一千三百九十四章 愚者',
    wordCount: 4600000,
    kind: '奇幻玄幻',
    origin: 'https://source.example.com/a',
    originName: '示例书源 A',
    sourceCount: 2,
    shelfState: BookShelfState.IN_SHELF,
    qualityExcluded: false
  },
  {
    key: 'c:2',
    name: '诡秘之主',
    author: '爱潜水的乌贼',
    intro: '蒸汽与机械的浪潮中，谁能触及非凡？',
    latestChapterTitle: '第一千三百九十四章 愚者',
    wordCount: 4600000,
    kind: '奇幻玄幻',
    origin: 'https://source.example.com/c',
    originName: '示例书源 C',
    sourceCount: 2,
    shelfState: BookShelfState.SAME_NAME_AUTHOR,
    qualityExcluded: false
  },
  {
    key: 'a:3',
    name: '三体',
    author: '刘慈欣',
    intro: '文化大革命如火如荼进行的同时，军方探寻外星文明的绝秘计划「红岸工程」取得了突破性进展。',
    latestChapterTitle: '第三部 死神永生 第六章',
    wordCount: 880000,
    kind: '科幻',
    origin: 'https://source.example.com/a',
    originName: '示例书源 A',
    sourceCount: 1,
    shelfState: BookShelfState.IN_SHELF,
    qualityExcluded: false
  },
  {
    key: 'b:3',
    name: '雪中悍刀行',
    author: '烽火戏诸侯',
    intro: '江湖是一张珠帘。大人物小人物，是珠子，大故事小故事，是串线。情义二字，则是那些珠子里最亮眼的。',
    latestChapterTitle: '第三百四十一章 江湖再见',
    wordCount: 4500000,
    kind: '武侠仙侠',
    origin: 'https://source.example.com/b',
    originName: '示例书源 B',
    sourceCount: 1,
    shelfState: BookShelfState.NOT_IN_SHELF,
    qualityExcluded: false
  },
  {
    key: 'd:3',
    name: '凡人修仙传',
    author: '忘语',
    intro: '一个普通山村小子，偶然下进入到当地江湖小门派，成了一名记名弟子。他以这样身份，在门派中立足。',
    latestChapterTitle: '第两千四百四十六章 大道归一',
    wordCount: 7400000,
    kind: '武侠仙侠',
    origin: 'https://source.example.com/d',
    originName: '示例书源 D',
    sourceCount: 1,
    shelfState: BookShelfState.NOT_IN_SHELF,
    qualityExcluded: false
  },
  {
    key: 'd:4',
    name: '赘婿',
    author: '愤怒的香蕉',
    intro: '武朝末年，岁月峥嵘，天下纷乱，金辽相抗，局势动荡。江宁城中，暗流涌动。',
    latestChapterTitle: '第一千零七十章 南下',
    wordCount: 5200000,
    kind: '历史军事',
    origin: 'https://source.example.com/d',
    originName: '示例书源 D',
    sourceCount: 1,
    shelfState: BookShelfState.NOT_IN_SHELF,
    qualityExcluded: false
  },
  {
    key: 'e:1',
    name: '剑来（漫画版）',
    author: '烽火戏诸侯 / 某某工作室',
    intro: '改编自烽火戏诸侯同名小说，骊珠洞天中的少年陈平安，一步步走上修行之路。',
    latestChapterTitle: '第 320 话 剑光',
    wordCount: 0,
    kind: '热血',
    origin: 'https://source.example.com/e',
    originName: '示例漫画源',
    sourceCount: 1,
    shelfState: BookShelfState.NOT_IN_SHELF,
    qualityExcluded: false
  },
  {
    key: 'a:5',
    name: '大奉打更人',
    author: '卖报小郎君',
    intro: '这个世界，有儒；有道；有佛；有妖；有术士。警校毕业的许七安幽幽醒来，发现自己身处牢狱之中。',
    latestChapterTitle: '第九百八十七章 大结局',
    wordCount: 3800000,
    kind: '奇幻玄幻',
    origin: 'https://source.example.com/a',
    originName: '示例书源 A',
    sourceCount: 1,
    shelfState: BookShelfState.NOT_IN_SHELF,
    qualityExcluded: false
  },
  {
    key: 'c:5',
    name: '牧神记',
    author: '宅猪',
    intro: '大墟的祖训说，天黑，别出门。大墟残老村的老弱病残们从江边捡到了一个婴儿，取名秦牧。',
    latestChapterTitle: '第一千一百章 混沌',
    wordCount: 4900000,
    kind: '奇幻玄幻',
    origin: 'https://source.example.com/c',
    originName: '示例书源 C',
    sourceCount: 1,
    shelfState: BookShelfState.NOT_IN_SHELF,
    qualityExcluded: false
  },
  {
    key: 'b:6',
    name: '夜的命名术',
    author: '会说话的肘子',
    intro: '「不要让时代的悲哀，成为你的悲哀。」——这是一句来自旧时代的箴言。',
    latestChapterTitle: '第八百六十章 收束',
    wordCount: 3100000,
    kind: '都市',
    origin: 'https://source.example.com/b',
    originName: '示例书源 B',
    sourceCount: 1,
    shelfState: BookShelfState.NOT_IN_SHELF,
    qualityExcluded: true
  }
];

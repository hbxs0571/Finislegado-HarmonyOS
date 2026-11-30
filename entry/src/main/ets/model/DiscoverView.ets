import { BookView } from './BookView';

/**
 * 发现页视图模型。
 *
 * 上游是「探索」（`legado-with-MD3/.../ui/main/explore/ExploreScreen.kt`）：
 * 一个纵向列表，每行是一个书源；点一下展开该源的分类网格（一行 6 列），
 * 长按弹菜单（置顶/编辑/搜索/登录/刷新/删除）。顶栏有分组下拉与搜索。
 *
 * 本版按用户 2026-11-26 的要求改了呈现方式（IA 不变）：
 * 书源从「纵向卡片列表」改成顶栏里一排横向胶囊（与顶栏按钮同层、同一份玻璃材质），
 * 选中某个源之后，正文直接纵向铺开它的每个分类，每个分类横向放前 6 本书。
 * 上游「一行 6 列」的口径保留（`calculateExploreKindRows(exploreKinds, 6)`），
 * 只是格子里从「分类名 + 本数」换成了书的封面。
 */

/** 一个分类入口（上游 ExploreKind）。 */
export interface ExploreKindView {
  /** 稳定标识，用于列表 key */
  id: string;
  name: string;
  /** 该分类在源端的总本数（分类标题上显示，不是 books.length） */
  bookCount: number;
  /** 该分类下的书。界面只放前 6 本，与上游一行 6 列同口径 */
  books: BookView[];
}

/** 一个书源。 */
export interface ExploreSourceView {
  /** 稳定标识（= bookSourceUrl） */
  id: string;
  name: string;
  /** 所属分组名，空串表示未分组 */
  groupName: string;
  /** 该源的分类列表，选中该源后纵向铺开 */
  kinds: ExploreKindView[];
  /** 是否有登录地址（决定长按菜单里出不出现「登录」，上游 `item.hasLoginUrl`） */
  hasLoginUrl: boolean;
  enabled: boolean;
}

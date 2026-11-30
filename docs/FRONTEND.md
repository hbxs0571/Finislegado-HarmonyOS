# 前端外壳：现状与设计说明

> 本文记录 2026-11-21 完成的前端外壳。数字均为当日实测，命令附在文末。
> 定位：这是**只做前端**的第一版，数据全部来自 `mock/`，没有接后端。
> ⚠️ **本文是 2026-11-21 的历史快照**：当时 27 个 `.ets` / 2,037 行。当前规模与缺口见 [STATUS.md](STATUS.md) 第一节与 [GAPS-VS-READER.md](GAPS-VS-READER.md)。

---

## 一、一句话结论

五个主导航页 + 主壳已经**在鸿蒙模拟器上跑起来了**，能编译、能安装、能点击切换、能滚动。
但它是**假数据驱动的界面原型**，没有任何持久化、没有真实书籍、没有网络。

## 二、实际做了什么

### 2.1 代码规模（2026-11-21 15:59 实测）

```
27 个 .ets 文件 / 2,037 行
```

| 目录 | 文件数 | 内容 |
| --- | --- | --- |
| `theme/` | 1 | Tokens.ets：间距、圆角、字号、语义色、动效时长 |
| `model/` | 5 | 界面层视图模型（BookView / DiscoverView / HomeView / RssView / SettingsView） |
| `mock/` | 5 | 假数据，全部标注了虚构 |
| `components/` | 8 | BookCover / BookCard / BookRow / BookStrip / GroupTabs / SortBar / SectionHeader / EmptyState |
| `pages/` | 6 | Index（主壳）+ 五个主导航页 |
| `util/` | 1 | TimeFormat.ets：相对时间 |
| `entryability/` | 1 | EntryAbility.ets |

对比：阅读器工程界面层 79 文件 / 58,219 行。本项目的 2,037 行只做了五个页面，
比例上说明不了什么，但至少证明「不用一个 12,214 行的 Index.ets 装下所有页面」是可行的。

### 2.2 页面清单

| 页面 | 文件 | 行数 | 做了什么 |
| --- | --- | --- | --- |
| 主壳 | `pages/Index.ets` | 98 | 五项底部导航，默认落在书架 |
| 首页 | `pages/HomePage.ets` | 69 | 模块化的「继续阅读 / 最近更新 / 最近阅读」横向书籍条 |
| 书架 | `pages/BookshelfPage.ets` | 179 | 分组筛选 + 排序 + 网格/列表双形态 |
| 发现 | `pages/DiscoverPage.ets` | 168 | 书源分组筛选 + 书源卡 + 分类入口 |
| 订阅 | `pages/RssPage.ets` | 190 | 源筛选 + 只看未读 + 文章流 |
| 我的 | `pages/MyPage.ets` | 106 | 四组设置入口（内容/外观/数据/关于） |

### 2.3 信息架构的来源

主导航五项与上游逐字一致：**首页 / 书架 / 发现 / 订阅 / 我的**
（上游 `MainDestination.kt` 的 home/bookshelf/explore/rss/my）。
默认落在**书架**，也对齐上游 `DEFAULT_HOME_PAGE_DEFAULT='bookshelf'`。

这里刻意**没有**照搬阅读器工程的「一个 Index.ets 装所有页面」结构。
阅读器工程 49 个 `pages/*.ets` 里只有 `pages/Index` 注册进 `main_pages.json`，
其余 48 个全被它单点 import——那是「一个页面文件当路由用」的做法。
本项目用的是真路由页 + 组件复用。

## 三、设计决策（每条都写清楚为什么）

### 3.1 为什么先做 Token 再写页面

先定 `theme/Tokens.ets`，页面只许引用语义名（`Palette.TEXT`、`Spacing.PAGE`），
不许写裸数字。理由：阅读器工程 5,287 条中文字面量、659 处 `Text('中文')` 的教训是
**没有约束的界面会自然腐化**。Token 是最便宜的约束。

来源分级写在文件头：H1/H2 官方、H4 House Style。不得把 H4 说成官方标准。

### 3.2 为什么分组用 Chip 不用系统 Tabs

书架的「分组」是**筛选器**，不是页面层级。切换分组不该整页重载，
也不该保留各分组的滚动位置。系统 `Tabs` 的语义是「并列的页面」，用在这里是错的。

### 3.3 为什么封面用色板不用 hsl()

实测：`backgroundColor('hsl(210, 32%, 46%)')` 在 ArkUI 上**不生效**，会退化成透明。
第一版就撞了这个坑，模拟器上所有封面是黑的。改成预定义色板数组 + 下标取色后正常。

这个坑值得记：ArkUI 的颜色属性接受 `Resource`、`Color` 枚举、`#RRGGBB` 字符串，
但不接受 CSS 的 `hsl()` 函数式写法，且**不报错**，只是画不出来。

### 3.4 为什么卡片宽度用 onAreaChange 不用屏幕尺寸

第一版用 `display.getDefaultDisplaySync().width` 算卡片宽度，编译直接报
`arkts-no-any-unknown`（该 API 返回类型推断不出），且 `px2vp` 已废弃。
更重要的是：**屏幕尺寸在分屏、折叠屏、自由窗口下不等于可用宽度**，按屏幕算会溢出。
改成父容器 `onAreaChange` 回填宽度，既绕开 API 问题，语义也对。

### 3.5 数字必须从真源算，不许在第二个地方手写

这是本次做出来的两条真实教训，都是自己写的假数据自相矛盾：

| 症状 | 原因 | 修法 |
| --- | --- | --- |
| 订阅页顶部显示「20 未读」，列表只有 3 条未读 | 源未读数是手写的，文章是另写的 | `unreadCount` 改成从文章列表算 |
| 书架标签写「在读 7」，点进去有 9 本 | 分组 bookCount 是手写的 | `bookCount` 改成 `countBooks(predicate)` 算 |

同一个毛病犯两次，说明这不是疏忽，是**默认习惯错了**：写假数据时顺手编一个数字最省事，
但界面上任何「两个地方表达同一件事」的地方，迟早会打架。

### 3.6 无障碍处理

- 卡片整组朗读（`accessibilityGroup(true)` + `accessibilityText`），不逐个 Text 割裂
- 封面 `accessibilityLevel('no')`，因为书名由父级统一读
- 选中的 Chip / Tab 标 `accessibilitySelected`
- 触控目标最小 40vp（`MIN_TOUCH_TARGET`）

**未验证**：没有用 TalkBack 或屏幕朗读实际走过一遍，以上只是代码层面的声明。

## 四、明确没做的

| 项 | 状态 |
| --- | --- |
| 接后端 | **没做**。用户 2026-11-21 明确指示「不要接入后端，只是做个前端出来」 |
| 持久化 | 没做。关掉应用数据全丢 |
| 网络 | 没做。没有书源请求、没有封面图下载 |
| 页面跳转 | 没做。五页并列，点书籍卡没反应 |
| 阅读页 | 没做。九个页面里最重要的那个还没开始 |
| 响应式 | 没做。网格固定 3 列，平板/折叠屏没验证 |
| 浅色模式 | **没验证**。模拟器是深色，浅色下对比度未检查 |
| 真机 | 没做。只在模拟器（API 26，1280×2832）上跑过 |
| 图标 | 没做。底部导航只有文字 |
| 签名 | 没做。装的是未签名 HAP，模拟器允许 |

## 五、怎么跑起来

```bash
cd N:/HarmonyProjects/Finislegado-HarmonyOS
bash scripts/build.sh          # 需要 danger-full-access 沙箱，见 docs/BUILD.md
```

装到模拟器（未签名可直接装）：

```bash
export PATH="/d/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains:$PATH"
hdc install -r entry/build/default/outputs/default/entry-default-unsigned.hap
hdc shell aa start -a EntryAbility -b io.legado.harmonyshell
```

截图在 `docs/screenshots/`（全部 2026-11-21 在模拟器上实拍，1280×2832）：

| 文件 | 内容 |
| --- | --- |
| `v6-final-shelf.jpeg` | 书架·网格形态 |
| `v4-list.jpeg` | 书架·列表形态 |
| `v6-reading.jpeg` | 书架·「在读」分组筛选后 |
| `v7-bottom.jpeg` | 书架·滚动到底（验证最后一行不被底栏裁切） |
| `final-home.jpeg` | 首页·三个模块 |
| `final-discover.jpeg` | 发现·书源卡与分类 |
| `v3-4-rss.jpeg` | 订阅·文章流与未读色条 |
| `final-my.jpeg` | 我的·四组设置入口 |

## 六、复跑命令

代码规模：

```bash
cd N:/HarmonyProjects/Finislegado-HarmonyOS/entry/src/main/ets
find . -name "*.ets" | wc -l          # 文件数
cat $(find . -name "*.ets") | wc -l   # 总行数
```

2026-11-21 15:59 实测：27 文件 / 2,037 行。

## 七、下一步

按价值排序，不是按工作量：

1. **阅读页** —— 九个页面里最能体现鸿蒙差异的一个，也是最难的一个（排版、翻页、手势、朗读控制都在这）。没有它，这个外壳还证明不了什么。
2. **页面跳转** —— 现在点书没反应，五页是孤岛。引入 `Navigation` + `NavPathStack`，把「点书架的书 → 书籍详情 → 阅读」这条链路打通。
3. **响应式** —— 网格固定 3 列，平板和折叠屏没验证。这是「一次开发多端」的第一道真实考题。
4. **浅色模式** —— 深色下看着还行，浅色没看过。系统色资源理论上会跟着切，但没验证过。

# 主题风格共存可行性取证

> 问题（用户 m05399）：「阅读器工程那边不是有一个主题风格的设置吗，那我现在实现的风格能不能作为一种主题风格加上去，和原来的前端共存？」
> 结论先行：**能到「预置主题包」这一层，不能到「整套界面」这一层。** 全文只取证，不含实现。

---

## 〇、一句话结论

阅读器工程的「主题风格」是**颜色 / 圆角 / 间距 / 字体的取值集合**（`ThemeSnapshot` 69 字段 + `ThemePortableConfig` 40+ 字段），**不是**一个可以整套替换界面的「皮肤引擎」。所以：

- ✅ 现在这套视觉（HDS 悬浮胶囊底栏 + 玻璃材质 + 深色）可以作为**一个预置主题包**共存；
- ✅ 但要在阅读器工程里**新增一档「底栏材质」**（原来只有 haze，没有 HDS）；
- ❌ 不能把整页布局 / 路由 / IA 作为「主题」塞进去——那不是主题，是第二个前端。

## 一、上游 MD3 的「主题风格」到底是什么

是 `composeEngine`，不是颜色主题：

| 事实 | 位置 |
| --- | --- |
| 偏好键 | `app/src/main/java/io/legado/app/constant/PreferKey.kt:226` — `const val composeEngine = "composeEngine"` |
| 默认值与两档 | `domain/model/settings/AppShellSettings.kt:6` — `val composeEngine: String = "material"`，两档 `material` / `miuix` |
| 消费面 | `ThemeResolver.isMiuixEngine(LegadoTheme.composeEngine)` 遍布 30+ 处：`base/BaseComposeActivity.kt:181`、`ui/about/AboutScreen.kt:60`、`ui/book/info/BookInfoScreen.kt:295`/`:745`、`ui/book/manage/BookshelfManageScreen.kt:551`、`ui/book/search/SearchScreen.kt:165`、`ui/config/themeConfig/ThemeConfigScreen.kt:128-130`/`:275` |

所以上游的「主题风格」= **两套 Compose 控件引擎**（Material 3 vs Miuix）。它换的不只是颜色，是控件外观（按钮 / 开关 / 滑块 / 对话框）。**这是 ArkUI 上不存在的概念——ArkUI 只有一套原生控件。**

## 二、阅读器工程为什么没搬这个开关

- `data/ThemeSettingsRepository.ets` 的 `ThemeSnapshot` **69 个字段里没有 `composeEngine`**（:47-213）。
- `pages/ThemeSettingsPage.ets` 无引擎切换 UI；唯一提 Compose 的是 `:740` 一句提示文案。
- 全仓唯一 `composeEngine` 字符串在 `data/BackupRepository.ets:632` 的**备份排除名单**里。
- 注释自认：`pages/BookshelfManagePage.ets:1802`、`components/settings/TopBottomBarSettingsSheet.ets:42`——「ArkUI 无 miuix 引擎，取非 miuix 分支」。

结论：**阅读器工程自己也没有「主题风格引擎」这个概念**，它只有一套 Material 3 外观 + 一堆可调参数。

## 三、能挂靠的现成机制

### 3.1 主题包：`ThemePortableConfig` 40+ 字段

`data/ThemePackageRepository.ets:54` 定义 `ThemePortableConfig`，字段覆盖：

`appTheme` / `themeMode` / `isPureBlack` / `paletteStyle` / `materialVersion` / `fontScale` / `containerOpacity` / `baseCardCornerRadius` / `baseCardBorderWidth` / `itemDivider*` / `topBarBlurRadius` / `bottomBarBlurRadius` / `bottomBarLensRadius` / `topBarOpacity` / `bottomBarOpacity` / `useFloatingBottomBar` / `useFloatingBottomBarLiquidGlass` / `labelVisibilityMode` …

`pages/ThemeManagePage.ets`（447 行）已有完整的保存 / 导出 / 导入 / 读取流程。**这是「预置主题包」的现成落点。**

### 3.2 悬浮底栏在阅读器工程是活的

| 位置 | 原文 |
| --- | --- |
| `pages/Index.ets:15911` | `.width(this.themeUseFloatingBottomBar ? 'calc(100% - 32vp)' : '100%')` |
| `pages/Index.ets:15920` | `bottom: this.themeUseFloatingBottomBar ? 6 : 6 + this.appBottomInset` |
| `pages/Index.ets:15922` | `.margin(this.themeUseFloatingBottomBar ? { left: 16, right: 16, bottom: 8 } : 0)` |
| `pages/Index.ets:15889` | 注释：底栏挂 `regularHazeEffect(hazeState)` |

也就是说「悬浮胶囊」这层形态阅读器工程自己能做（默认关），只是它用的是 **haze 模糊**，不是 HDS 的 `hdsMaterial`。

### 3.3 两边的现状差

- **阅读器工程 HDS 命中 0**：`UIDesignKit` / `hdsMaterial` / `HdsTabs` 全仓 grep = 0。
- **本项目预留了口子**：`theme/MaterialRuntime.ets:37` 注释——「留这个函数是为了将来接『底栏样式』设置项时，把设置值并进来改一处即可（上游 useFloatingBottomBar 默认 false）」。

## 四、三档可行性

| 档 | 内容 | 可行性 | 依据 |
| --- | --- | --- | --- |
| ① 视觉值 | 颜色 / 圆角 / 间距 / 字体 / 透明度 | ✅ **能**，做成一个 `ThemePortableConfig` 预置包 | 40+ 字段已覆盖 |
| ② 底栏形态 + 材质 | 悬浮胶囊 + HDS 玻璃 | ✅ **能，但要加一档** | 阅读器已有 `useFloatingBottomBar` 活开关；HDS 材质要新增字段（如 `bottomBarMaterial: "hds"`），底栏判 `MaterialRuntime.supportsHdsTabs()` 走 `HdsTabs`，否则回退 haze |
| ③ 页面布局 / 路由 / IA | 整页结构与导航 | ❌ **不能** | 阅读器 `Index.ets` 16,149 行单点 if/else；本项目真路由 + 独立页。这不是主题，是第二套前端 |

**关键区别**：①是「换颜色」，②是「换底栏实现」，③是「换应用结构」。前两档能共存，第三档不能叫「主题」。

## 五、三个方案

| 方案 | 内容 | 成本 | 判断 |
| --- | --- | --- | --- |
| A 预置主题包 | 只做 ①：把本项目视觉参数导出成一个 `ThemePortableConfig` JSON，阅读器工程的主题管理页可导入 | 中低 | **推荐**，风险最小 |
| B 底栏材质双实现 | A + ②：阅读器底栏加 `bottomBarMaterial` 档，HDS 可用时走 `HdsTabs` | 中 | A 的必要补充；不做 B，A 的「胶囊」效果进不去 |
| C 整套前端分叉 | 把本项目全部代码搬进阅读器工程，当第二种界面 | 大 | **不建议**：等于维护两个前端 + 一套数据适配 |

## 六、障碍清单

1. **`ThemeSnapshot` 69 字段平铺**，没有「风格包」抽象——加一个预置包要么扩字段，要么在导入时映射。
2. **`paletteStyle` / `customContrast` / `materialVersion` 三个字段只落盘、不产生渲染差异**（`data/CustomThemeColors.ets:17` 自述）。
3. **阅读器工程 Token 覆盖不全**：`.fontSize(数字)` 47 处硬编码，改主题时这些不跟。
4. **HdsTabs 限制**：必须 `barOverlap(true)` 才出胶囊；材质只能挂 `HdsTabs` / `TitleBar`（`NavDestination` 零命中）。
5. **两个工程形态不同**：阅读器是 git 仓库，本项目当时不是（2026-11-30 已建，但历史深度远不及阅读器工程）。
6. **阅读器主题设置项很多**：`ThemeSettingsPage.ets` 1,092 行；新增一档要动 UI + 持久化 + 备份（备份排除名单已有 `composeEngine` 先例）。

## 七、如果要做，第一步是什么

**不是写代码，是先确定「预置包」的字段映射表**：`ThemePortableConfig` 的 40+ 字段 ↔ 本项目 `theme/Tokens.ets` 的取值。

这份映射表不出来，做出来的包在阅读器工程里会有一半字段无效果（见障碍 2 / 3）。映射表的形式建议是：

| `ThemePortableConfig` 字段 | 本项目 Token | 单位/换算 | 是否真的生效 |
| --- | --- | --- | --- |
| 例：`baseCardCornerRadius` | `RADIUS_CARD` | vp ↔ dp | 待核 |

（上表是**格式示例，不是内容**——一行都还没填。）

## 八、没验的部分

- **没在阅读器工程上机**：所有结论来自静态读码。
- **没做字段映射**：40+ 字段与本项目 Token 的对应关系一个都没列。
- **HDS 材质挂进阅读器底栏的可行性没验证**：阅读器底栏是 `regularHazeEffect`，换成 `HdsTabs` 是结构调整，不是换参数。
- **没核 `ThemePortableConfig` 的确切字段数**：「40+」是数到 40 个后停止的估计。
- **没核 `ThemeManagePage` 的导入格式**：是否接受外部 JSON、是否有 schema 校验，未读该页的导入分支。

## 九、复跑命令

```bash
cd N:/HarmonyProjects/legado-with-md3-harmonyos
grep -n 'composeEngine' app/src/main/java/io/legado/app/constant/PreferKey.kt
grep -n 'composeEngine' app/src/main/java/io/legado/app/domain/model/settings/AppShellSettings.kt
grep -rn 'isMiuixEngine' app/src/main/java --include=*.kt | wc -l
grep -rn 'UIDesignKit\|hdsMaterial\|HdsTabs' entry/src/main/ets | wc -l   # 应为 0
sed -n '47,213p' entry/src/main/ets/data/ThemeSettingsRepository.ets | grep -c 'val '
grep -n 'useFloatingBottomBar' entry/src/main/ets/pages/Index.ets | head
grep -c 'val ' entry/src/main/ets/data/ThemePackageRepository.ets
```

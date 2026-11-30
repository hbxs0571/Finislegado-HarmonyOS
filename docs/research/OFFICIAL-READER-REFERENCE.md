# 鸿蒙官方有没有阅读器前端源码（取证）

> 取证时间 2026-11-22 06:20（Asia/Shanghai），核实时间 2026-11-22 07:50。
> 起因：User said (m01648)「鸿蒙官方的阅读器前端源码作为设计参考给我实现的提示词」。
> 本文只回答一个问题：**鸿蒙官方到底有没有可作参考的阅读器前端源码**。答案是**没有**。下面是证据、替代资产、以及明确不许说的话。

---

## 零、结论速览

| 问题 | 答案 | 证据强度 |
| --- | --- | --- |
| 鸿蒙官方有电子书阅读器应用源码吗 | **没有** | 强（全树过滤 + 组织仓库清单双重复核） |
| 官方有「最接近」的替代资产吗 | 有，但都不是阅读器 | 强（仓库可访问、文件可读） |
| 第三方有真用上 HDS 材质的鸿蒙阅读器吗 | 有（`wip3l/qingye-reader`） | 强（源码可读，含关键实现手法） |
| 能拿第三方代码直接抄吗 | **不能**（GPL-3.0，且本项目已必然 GPL 衍生，但抄代码会改变定性证据链） | 见第四节 |

> **补充（2026-11-25）**：官方应用源码的全量清单已另立 [OFFICIAL-APPS-INVENTORY.md](OFFICIAL-APPS-INVENTORY.md)——43 个 `applications_*` 仓库、9 个已克隆实测、5 个值得读，附 HDS 在官方应用里的真实分布（全生态只有 `applications_settings` 有 7 处调用点）。本文只回答「有没有阅读器」，不重复那份清单。

---

## 一、否定证据：官方没有阅读器源码

### 1.1 `applications_app_samples` 全树过滤

```
api.github.com/repos/openharmony/applications_app_samples/contents/code
```

`code/` 下只有 12 个域：`AI`、`ArkTS1.2`、`BasicFeature`、`DataMock`、`DocsSample`、`LanguageBaseClassLibrary`、`Performance`、`Project`、`Solutions`、`SuperFeature`、`SystemFeature`、`UI`。

- `code/Solutions/` 只有：Game、IM、InputMethod、Media、Shopping、Social、Tools。其中 `code/Solutions/Media/MultiMedia` 是**音视频播放**示例，不是阅读器。
- `code/UI/` 18 项（2026-11-22 复核）：ArkTsComponentCollection、CalendarViewSwitch、CitySearch、CustomAnimationTab、DragAndExchange、ExpandTitle、FoldableAdaptation、ImageViewer、**Immersive**、ImperativeDynamicLayouts、KeyboardAvoid、ListBeExchange、PageLoading、PullToRefresh、SearchComponent、TabContentTouchHotZone、VerifyCode、WindowStartIcon。**没有一项是阅读器。**

### 1.2 全树关键词过滤

取 `git/trees/master?recursive=1`（共 48,650 条，`truncated=true`），按 `read|book|epub|novel|magazine|reader` 过滤，**只命中** `README.md` / `SampleReadTemplate.md` / 各类第三方库的 README。**没有任何阅读器工程目录。**

### 1.3 OpenHarmony 组织仓库清单

组织 400+ 仓库翻到第 9 页（第 10 页 API 返回 HTML 而中断），`applications_*` 全清单里**没有 book / read / epub / novel 类仓库**。

系统应用只有这些：call、camera、contacts、launcher、mms、photos、settings、systemui、notes、browser、players、calendar、calculator、clock、sound_recorder、filepicker、screenrecorder。

**所以：鸿蒙官方不存在「阅读器前端源码」可作参考。** 按 [../../AGENTS.md](../../AGENTS.md) 第三节红线，**不得拿近似项目冒充**。

---

## 二、官方最接近的资产（有源码，可读）

### 2.1 `openharmony/applications_notes`（备忘录系统应用）

| 项 | 值 |
| --- | --- |
| 许可 | Apache-2.0 |
| size | 5,412 KB |
| 规模 | 179 blobs / 30 个 `.ets` |
| 最近推送 | 2026-10-08 |
| 描述 | Notes system app / 备忘录应用 |

**为什么值得看**：它的分层是「一个 Index 装所有」的反面样本。

```
common/utils/src/main/ets/default/{baseUtil, model/databaseModel, constants}
features/src/main/ets/components/*
product/default/src/main/ets/pages/*
```

页面 / 组件 / 工具 / 数据模型**四层分家**，跨模块状态用 `@Consume('SelectedNoteData')` / `@StorageLink('AllNoteArray')`，正文用 `webview.WebviewController` + HTML，横竖屏是两份组件（`NoteContentComp` / `NoteContentCompPortrait`）+ `mediaquery`。

**注意**：`raw.githubusercontent` 取该仓 `README.md` 报 404（仓库可能是镜像/裁剪），但源码路径可正常取。

### 2.2 `code/UI/Immersive`（沉浸式适配官方案例）

两种官方方案：

1. **组件级安全区**（单页推荐）：`expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP])`
2. **整应用**（推荐全局）：`windowClass.setWindowLayoutFullScreen(true)` + `getWindowAvoidArea()` + `on('avoidAreaChange')`

源码：`code/UI/Immersive/casesfeature/immersive/src/main/ets/view/{NavImmersive,FullScreenImmersive,WebImmersive,GoodsDetails}.ets`

`NavImmersive.ets` 里 `Navigation(this.navPathStack)` 内 `Column().backgroundColor(...).width('100%').expandSafeArea(...)`，`Scroll(){...}.expandSafeArea([SafeAreaType.SYSTEM],[SafeAreaEdge.BOTTOM])`，配 `@StorageLink('avoidAreaTopToModule') avoidAreaTop: number = 0` + `padding({top: px2vp(this.avoidAreaTop)})`。常量：COLUM_SPACE=10、IMAGE_ASPECT_RATIO=1、LAYOUT_WEIGHT=1、OPACITY=0.6。

**必须分清**：这是「**沉浸式**（内容画到状态栏下）」，**不是「材质」**。两件事不能混说。

### 2.3 其他

- `code/UI/FoldableAdaptation` 目录存在（README_zh.md / AppScope / entry / screenshots），未精读，折叠屏适配可作 T4 参考。
- 华为开发者联盟 samples 页有「多设备新闻阅读界面」「听书应用」「平行视界」条目，但页面是 JS 渲染列表，抓取只拿到导航骨架，**未取得下载链接**。DevEco Studio 安装目录下**没有** samples 目录。

---

## 三、第三方：唯一「鸿蒙原生 + 真用上 HDS 材质」的阅读器

### 3.1 `wip3l/qingye-reader`（开源轻页）

| 项 | 值 |
| --- | --- |
| 许可 | **GPL-3.0** |
| 规模 | 188,418 KB / 1,738 blobs / 525 个 `.ets` / 83 个 pages |
| Stars | 56（2026-11-22 复核） |
| 最近推送 | 2026-11-21 |
| 包名 | `io.legado.read` |
| 版本 | 4.6.033 |
| deviceTypes | phone / tablet / 2in1 / pc |
| SDK | compatibleSdkVersion 6.0.0(20)、targetSdkVersion 26.0.0 |

**⚠ 安全提醒**：它的 `build-profile.json5` 有**三个 signingConfigs 含明文口令与 `.cer`/`.p7b`/`.p12` 路径**，**不得外传、不得抄进本项目**。

另有 `mgz0227/legado-Harmony`（GPL-3.0，2,257 stars，2026-10-26 推送），是阅读器的鸿蒙版仓库，未细查。

### 3.2 关键源码证据（只学思路，代码自己写）

#### `entry/src/main/ets/utils/ImmersiveMaterialRuntime.ets`

- `supportsHdsTabs(): boolean` → `deviceInfo.sdkApiVersion >= 23`
- `supportsHds(): boolean` → `if (deviceInfo.sdkApiVersion < 26) return false;` 再 `uiMaterial.isImmersiveMaterialSupported()`
  **关键事实：ArkUI `uiMaterial` 是 API 26，HDS tabs/material 是 API 23，两条独立能力线。**
- `supportsHdsMaterial(): boolean` → `hdsMaterial.getSystemMaterialTypes()` 含 IMMERSIVE 或 ADAPTIVE
- `materialType()` → 优先 IMMERSIVE，退 ADAPTIVE，再退 NONE；缓存 resolvedType；注释「旧系统可能没有 hdsMaterial，禁止在模块静态初始化时访问其枚举」
- `deviceMaterialWeak(): boolean` → `uiMaterial.getGlobalMaterialLevel() === uiMaterial.MaterialLevel.SMOOTH`；注释「该档位由设备决定、用户改不了；系统在这类设备上会削减甚至不画沉浸材质」
- `materialLevel(configured)` → 'high'→EXQUISITE、'balanced'→GENTLE、'weak'→SMOOTH、其余→ADAPTIVE
- `effectiveLevel(level)` → 'adaptive' 且弱档设备时按 'balanced'（理由：跟随系统的面板底色全透明、只靠系统沉浸材质着色，弱档设备削减材质后面板会直接露出背景）
- `reducedMaterial(level)` → weak/balanced 时显式关掉原生材质，改实色底 + 组件模糊
- `surfaceColor(level, darkMode, fallback, compact, themeTint)` → 面板 25%/50%（'40'/'80' alpha），紧凑控件 15%/40%（'26'/'66'）
- `componentMaterial(options, level)` → `reducedMaterial ? uiMaterial.Material.empty : new uiMaterial.ImmersiveMaterial(options)`
- `class SelectMenuMaterialModifier implements AttributeModifier<SelectAttribute>`：`sdkApiVersion >= 20` 才设 `menuOutline`，`< 26` 直接 return，再 `menuSystemMaterial`/`menuBackgroundColor`/`menuBackgroundBlurStyle`；注释「menuSystemMaterial 只在 API 26 存在；在旧系统上直接调会在页面构建时失败，所以通过 modifier 设置」
- `class ImmersiveTagModifier` / `class GlassTagModifier`：**「组件级系统材质放在不透明卡片里没有可透出的内容，几乎看不见」**，所以手画三层 —— `linearGradient({direction: GradientDirection.Bottom, colors: [[highlight,0],[surface,0.62],[surface,1]]})` + `border({width:0.75, color})` + `shadow({radius:6, offsetX:0, offsetY:2})` + `borderRadius(999)`；GlassTag 注释「不做实时背景模糊：列表里几十个标签各开一块离屏缓冲，显存开销过大」

#### `entry/src/main/ets/components/ImmersiveMaterialSurface.ets`（最值得学的手法）

借一个**只有悬浮栏**的 `HdsTabs` 承载 IMMERSIVE 材质，内容叠上去：

```
HdsTabs({ barPosition: BarPosition.End, index: 0 }) {
  TabContent() { Column() }.height(this.surfaceHeight).tabBar(this.materialTabContent())
}
.barMode(BarMode.Fixed).barHeight(this.surfaceHeight).barOverlap(true)
.barFloatingStyle({
  barWidth: { smallWidth: this.surfaceWidth, mediumWidth: this.surfaceWidth, largeWidth: this.surfaceWidth },
  systemMaterialEffect: {...}, barSideMargin: 0, barBottomMargin: 0,
  gradientMask: { maskColor: Color.Transparent, maskHeight: this.surfaceHeight },
  adaptToHandedness: false, thermoCtrl: true, barOpacity: 1
})
.scrollable(false).onContentWillChange(() => false)
.width(this.surfaceWidth).height(this.surfaceHeight).hitTestBehavior(HitTestMode.None)
```

注释原文：「悬浮栏只接受明确的宽度，surfaceWidth 必须是具体数值」。`class ImmersiveSurfaceClip implements AttributeModifier<CommonAttribute>`：有 HDS 材质时 `node.borderRadius(this.radius, RenderStrategy.OFFSCREEN)`，否则普通 borderRadius，都配 `node.clip(true)`。

#### `entry/src/main/ets/pages/Index.ets`（1,867 行，双分支）

- `:5` `import { HdsAnimationMode, HdsBarWidthRangeOptions, HdsTabs, HdsTabsController } from '@kit.UIDesignKit';`
- `:118` `@State hdsMaterialRenderBranch: boolean = false;`；`:121` `private immersiveTabsController: HdsTabsController = new HdsTabsController();`
- `:1652-1703` `immersiveTabs()`：`HdsTabs({ barPosition: BarPosition.End, index: this.currentIndex, controller: this.immersiveTabsController })`；ForEach 生成 TabContent，每项 `.expandSafeArea([SafeAreaType.SYSTEM],[SafeAreaEdge.BOTTOM])`；链式 `.barMode(BarMode.Fixed).barHeight(...).barOverlap(true).clip(true).barFloatingStyle({...}).scrollable(false)`
- 三条原文注释：
  - 「不加圆角：屏幕/窗口的圆角由系统裁，内容再裁一层会在截图和圆角较小的屏上把顶部背景两角切掉。」
  - 「页签用 ForEach 按列表生成：三页签时若在「我的」前面留一个空的 if 分支，系统更新页签栏项时会错位一格，选中态图标和文字颜色对不上。」
  - 「主题/深浅色切换会重建 HdsTabs，新实例需要重新应用显隐状态。」
- `:1705-1744` `compatTabs()` 降级：原生 `Tabs` + `.barBackgroundBlurStyle(BlurStyle.NONE)` + `.barBackgroundEffect(...)` + `.barOverlap(...)`

**这三条注释与本项目 T1 的结论互相印证**（`barOverlap(true)` 是胶囊出现的前提，见 [HDS-CAPABILITY.md](HDS-CAPABILITY.md) 第七节）。

---

## 四、明确不能声称的 5 件事

1. **不能说「鸿蒙官方有阅读器源码，我们参考了它」**——官方没有，这是伪证。
2. **不能说「官方最佳实践要求这样做」**——官方只提供了 `Immersive` 案例（沉浸式），没提供阅读器设计规范。HDS 是组件库不是设计规范。
3. **不能把 `qingye-reader` 的代码当自己的**——GPL-3.0，抄进去会污染本项目自己的新增部分定性。**只学思路，代码自己写。**
4. **不能外传 `qingye-reader` 的 signingConfigs**（含明文口令与证书路径）。
5. **不能把「官方没有」当成「不用做」的理由**——替代路径是：以 MD3 为信息架构基准（见 [IA-MD3.md](IA-MD3.md)），以 HDS 为能力层（见 [HDS-CAPABILITY.md](HDS-CAPABILITY.md)）。

---

## 五、复跑命令

```bash
# 1. 官方 samples 顶层
curl -s https://api.github.com/repos/openharmony/applications_app_samples/contents/code | grep '"name"'

# 2. UI 目录 18 项
curl -s https://api.github.com/repos/openharmony/applications_app_samples/contents/code/UI | grep '"name"'

# 3. 全树关键词过滤（48,650 条，truncated=true）
curl -s "https://api.github.com/repos/openharmony/applications_app_samples/git/trees/master?recursive=1" \
  | grep -oiE '"[^"]*(read|book|epub|novel|magazine|reader)[^"]*"' | head -40

# 4. 三个仓库元数据
for r in openharmony/applications_notes wip3l/qingye-reader mgz0227/legado-Harmony; do
  curl -s "https://api.github.com/repos/$r" | grep -E '"(full_name|size|stargazers_count|pushed_at|default_branch)"'
done
```

2026-11-22 07:50 复核：三条 API 全部 200，元数据与正文一致（notes 5,412KB / Apache-2.0 / pushed 2026-10-08；qingye-reader 188,418KB / GPL-3.0 / 56 stars / pushed 2026-11-21；legado-Harmony 56,317KB / GPL-3.0 / 2,257 stars / pushed 2026-10-26）。

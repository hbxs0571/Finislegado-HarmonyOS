# 官方备忘录（`applications_notes`）源码研究

> 目的：把鸿蒙官方一份**可读的真实应用源码**读透，回答两个问题——
> ①「鸿蒙官方出品的应用」到底怎么做界面与状态？②如果我们照它的效果做，我们的后端（`legado-with-md3-harmonyos`）需要多大改动？
>
> 实测时间：2026-11-24 ~ 2026-11-25。本文所有数字都给了复跑命令（第十节），后端数字一律标注 **HEAD 与工作树/提交态口径**。

---

## 一、一句话结论

- **官方备忘录的「后端」几乎不存在**：数据层约 `1,743` 行、`4` 张表、`约 35` 个方法，所有查询都是**内存数组 filter**，全量数据塞进 `AppStorage`。
- 我们的后端有 **53** 个 Repository / **959** 个方法 / 七目录 **2,018** 个方法（提交态 1,993）、**270 文件 / 72,339 行**（2026-11-25 工作树实测；HEAD `a0a745b1` 提交态是 268 / 71,702）。方法口径是官方的 **27 倍**（959 / 35），全部方法口径 **58 倍**（2,018 / 35）。
- 所以「达到官方效果，后端会不会需要很大改动」的答案是：**不需要大改。** 官方效果落不到后端上——它落在**界面层怎么摆、状态怎么共享、系统能力怎么用**这三件事上。
- 真正的工作量在**外壳如何消费后端**：官方把「全量数组 + AppStorage」当数据库用，这个模式搬不到阅读器（一个书源几千本书、一本书几万章）。这不是「后端要改」，是「外壳要用对后端的异步分页接口」。

---

## 二、取证前提（可复跑）

| 项 | 值 |
| --- | --- |
| 仓库 | `https://gitcode.com/openharmony/applications_notes.git` |
| 克隆命令 | `git clone --depth 1 https://gitcode.com/openharmony/applications_notes.git` |
| 落地路径 | `N:/HarmonyProjects/Finislegado-HarmonyOS/tmp/official-notes/notes` |
| HEAD | `93b08f4afb1874b93329b19b879a6f52956af242` |
| 提交时间 | 2026-08-03 |
| 提交信息 | `!333 merge master into master` |
| 许可证 | Apache-2.0（`LICENSE`、`bundle.json` 的 `license` 字段） |

**注意**：`git clone` 需要 `danger-full-access`（`workspace-write` 拦全部出站连接）；且命令不能带 `rm -rf` 前缀——CC Safety Net 会拦 `rm.recursive-force-outside-cwd`。

---

## 三、工程结构：四层 = 四个工程内模块

`build-profile.json5` 的 `modules[]` 全部走 `srcPath`：

| modules[].name | srcPath | 包名 | type | 内容 |
| --- | --- | --- | --- | --- |
| `default` | `./product/default` | `default` | **entry** | 4 个页面 + `MainAbility.ts`(275) + `AbilityStage.ts`(21) |
| `utils` | `./common/utils` | `@ohos/utils` | har | `access/` `baseUtil/` `constants/` `model/` 共 18 个 `.ets` |
| `resources` | `./common/resources` | `@ohos/resources` | har | 资源层：`base/media` 一堆 svg + `rawfile/`（`editor.html` 等）+ 1 个模板组件 |
| `component` | `./features` | `@ohos/component` | har | 7 个 UI 组件（`NoteListComp` 1,334 / `NoteContentComp` 1,081 / `CusDialogComp` 1,014 / …） |

### 3.1 官方也用 `file:` 依赖，而且是在 `srcPath` 模块之上再叠一层

`product/default/oh-package.json5`：

```json5
"dependencies": {
  "@ohos/utils": "file:../../common/utils",
  "@ohos/component": "file:../../features",
  "@ohos/source": "file:../../common/resources"
}
```

`common/utils/oh-package.json5` 依赖 `@ohos/source: "file:../resources"`。

**这条要谨慎引用**：它证明「`file:` 依赖 + `srcPath` 模块」这种并存写法在官方仓库里存在，**但官方工程我没编译过**。所以**不能**据此说「`file:` 依赖不会崩」，只能说「`file:` 本身不是崩的充分条件，阅读器工程那次 `00305010` 更可能是 `srcPath` 缺失或两套相对路径基准对不上」。

### 3.2 基线：`26.0.0` + `OpenHarmony`

```json5
"compileSdkVersion": "26.0.0",
"compatibleSdkVersion": "26.0.0",
"runtimeOS": "OpenHarmony"
```

**没有括号后缀**（我们的工程写的是 `6.0.0(20)`）。`runtimeOS` 是 `OpenHarmony` 不是 `HarmonyOS`——这份源码是面向 OpenHarmony 的示例，不是华为商用版的「官方 App」。

### 3.3 `deviceTypes` 只有 `["tablet","default"]`

```json5
"deviceTypes": ["tablet", "default"]
```

**没有 `phone`**。但它代码里到处判 `deviceInfo.deviceType === 'phone' || deviceInfo.deviceType === 'default'` 走竖屏版本——也就是说：**产品声明是平板/默认设备，代码里保留手机的竖屏形态**。

---

## 四、规模

| 类别 | 数量 |
| --- | --- |
| `.ets` | **30 个 / 8,581 行** |
| `.ts` | 6 个 / 400 行（`MainAbility.ts` 275、`LogUtil.ts` 50、`AbilityStage.ts` 21、3 个 `hvigorfile.ts` 各 18） |
| web 资产 | `editor.html` 39 行 + `rich_editor.js` **551 行** + `editor_style.css` 115 行 = **705 行** |
| ArkTS 合计 | **约 9,000 行**（8,581 + 400 + 少量） |
| 页面 | **4 个**（`MyNoteHome` 141 / `NoteHome` 190 / `NoteHomePortrait` 95 / `NoteContentHome` 84） |

单个文件行数（降序，前 10）：`NoteListComp.ets` 1,334 / `NoteContentComp.ets` 1,081 / `CusDialogComp.ets` 1,014 / `NoteContentCompPortrait.ets` 948 / `NoteContent.ets` 651 / `FolderListComp.ets` 593 / `RdbStoreUtil.ets` 528 / `NoteUtil.ets` 308 / `FolderUtil.ets` 228 / `EnumData.ets` 212。

**对照**：我们的阅读器工程 `entry/src/main/ets` 是 **387 文件 / 158,149 行**。官方这份是它的 **5.7%**。

---

## 五、架构决策逐条

### 5.1 没有页面栈：`router.pushUrl` + 4 个 `@Entry` 页

全仓 `Navigation(` **0 命中**、`NavDestination` **0 命中**、`NavPathStack` **0 命中**。

跳转只有一处：`MyNoteHome.ets` 的

```ts
this.getUIContext().getRouter().pushUrl({ url: 'pages/NoteContentHome' });
```

`main_pages.json` 注册 4 个页面（三个模块各有一份同名文件，内容一致）：

```json
{ "src": ["pages/MyNoteHome", "pages/NoteContentHome", "pages/NoteHome", "pages/NoteHomePortrait"] }
```

真正的入口页是 `MyNoteHome`（`MainAbility.onWindowStageCreate` 里 `windowStage.setUIContent(this.context, "pages/MyNoteHome", null)`），它只画一件事：

```ts
if (this.dBQueryFinished == 1) {
  NoteHomePortraitComp()      // 手机/竖屏版
}
```

→ **平板版的 `NoteHomeComp` 和 `NoteContentComp` 都不在入口路径上**。官方保留了两套组件，入口只跑竖屏那套。这是「双份组件」策略的实际收口——**声明了平板，实际跑的是竖屏 UI + 抽屉式文件夹**。

### 5.2 断点：三档 `520 / 840`（vp），在 UIAbility 里算一次

全仓 `mediaquery` **只 1 处命中**，且是个硬编码判断（`NoteContentComp.ets:182`：`matchMediaSync('(width < 2000)')`）。真正的断点逻辑在 `MainAbility.ts`：

```ts
window.getLastWindow(this.context, (err, data) => {
  let windowWidth = data.getWindowProperties().windowRect.width;
  this.screenBreakPoints(windowWidth);
})

screenBreakPoints(data) {
  let displayClass = display.getDefaultDisplaySync();
  let screenDpi = displayClass.densityDPI;
  AppStorage.setOrCreate('dpi', screenDpi);
  let windowWidth = data / (screenDpi / 160);        // px → vp，手算，不用 px2vp()
  if (windowWidth >= 320 && windowWidth < 520 || windowWidth < 320) {
    AppStorage.setOrCreate('breakPoint', 'sm');
  } else if (windowWidth >= 520 && windowWidth < 840) {
    AppStorage.setOrCreate('breakPoint', 'md');
  } else if (windowWidth >= 840) {
    AppStorage.setOrCreate('breakPoint', 'lg');
  }
}
```

**三个可直接引用的数字**：`sm < 520` / `md 520–840` / `lg ≥ 840`（单位 vp）。
**两个做法**：①由 UIAbility 主动取 `window.getLastWindow()` 的 `windowRect.width`，不是等组件自查；②换算用手算 `data / (dpi/160)`，并把 `dpi` 也灌进 AppStorage。

**一处官方自己承认的缺陷**（`MainAbility.ts` 里被注释掉的代码，原文）：

```ts
// 窗口尺寸改变时改变页面布局，可能导致freeze，暂时注释代码进行规避，验证freeze问题后删除。
// windowClass.on('windowSizeChange', (data) => {
//   this.screenBreakPoints(data.width);
// })
```

→ **官方的断点只在上电时算一次，窗口尺寸变化不跟随**。所以「像官方」不等于「做得完美」：官方的多端适配是**静态一次性快照 + 双份组件**，不是真响应式。

### 5.3 状态共享：`@Provide`/`@Consume` + `@StorageLink`

实测计数：

| 装饰器 | 命中数 |
| --- | --- |
| `@Consume` | **101** |
| `@StorageLink` | **76** |
| `@Provide` | **38** |
| `@State` | 17 |
| `@Watch` | 10 |
| `@Prop` | **0** |
| `@Link` | **0** |
| `@Observed` / `@ObjectLink` | **0** |

→ 官方的状态模型是**两层**：
1. **子树内**：`@Provide` 在页面根下发，`@Consume` 在任意深度取（101 处消费 vs 38 处提供，比例 2.7:1，说明一颗 provider 喂很多消费者）。
2. **跨页/跨模块**：`@StorageLink` 直连 `AppStorage` 键（76 处），**完全不用 `@Observed`/`@ObjectLink`**。

`NoteHome.ets` 的 14 个 `@Provide` 全部从 `AppStorage.get(...)!` 起手，例如：

```ts
@Provide('SelectedFolderData') selectedFolderData: FolderData = AppStorage.get('Folder')!;
@Provide('SectionStatus') sectionStatus: number = AppStorage.get('Section')!;
@StorageLink('breakPoint') @Watch('onBreakPoints') breakPoints: string = 'lg';
```

### 5.4 数据：全量内存数组，塞进 `AppStorage`

`RdbStoreUtil.initAppStorage(context)` 干的事：把 `folder_table` 与 `note_table` **全表查出来**，逐行转成 `FolderData`/`NoteData` 对象，然后

```ts
AppStorage.SetOrCreate('AllFolderArray', folderDataArray)
AppStorage.SetOrCreate('AllNoteArray', noteDataArray)
AppStorage.SetOrCreate('DBQueryFinished', 1)
```

UI 层拿到的是 **`@StorageLink('AllNoteArray') AllNoteArray: NoteData[]`**，所有「查询」都是数组运算：

```ts
// NoteUtil.getNoteDataArray —— 唯一的「列表查询」实现
getNoteDataArray(allNoteDataArray: NoteData[], folderUuid: string): NoteData[] {
  return allNoteDataArray.filter(...).sort(...)
}
```

**这是整份源码最重要的一个取舍**：它用「全量 + 内存 + AppStorage」换来了「零异步、零分页、零缓存失效问题」。代价是**只适合几百条笔记**。
→ **这一点搬不到阅读器**（书源可上千本、一本书几万章、章节缓存几十 MB）。我们这侧必须继续用后端的异步分页 + 缓存，**而不是照抄官方这套**。

注意 `DBQueryFinished == 1` 这个**首屏闸门**：`MyNoteHome` 与 `NoteContentHome` 都是 `if (this.dBQueryFinished == 1) { ... }` 才画内容。它是官方唯一的「加载态」实现。

### 5.5 弹层：全用 `@CustomDialog`，没有 `bindSheet` / `bindContentCover`

| API | 命中 |
| --- | --- |
| `@CustomDialog` | **6 个组件**（全在 `CusDialogComp.ets`） |
| `CustomDialogController` | 27 处（`CusDialogComp` 6 / `FolderListComp` 8 / `NoteListComp` 4 / `NoteContentCompPortrait` 4 / `NoteContentComp` 3 / `NoteContent` 2） |
| `bindSheet` | **0** |
| `bindContentCover` | **0** |
| `bindMenu` | 0 |

→ 官方的模态一律 `@CustomDialog` + `CustomDialogController`。这与我方任务书里「设置子页用 NavDestination、sheet 用 bindSheet」不是一回事——官方根本没有第二级页面容器。

### 5.6 富文本：webview 里的 `contenteditable` + `.javaScriptProxy()`

这是官方唯一的「重技术」，闭环如下：

```ts
Web({ src: $rawfile('editor.html'), controller: this.controllerShow })
  .javaScriptAccess(true)
  .javaScriptProxy({
    object: this.noteContent,
    name: "callBackToApp",                                  // html 侧调用 callBackToApp.xxx()
    methodList: ["callbackhtml", "callbackScheduledSave", "callbackPasteImage",
                 "callbackImagePath", "callbackGetSize"],
    controller: this.controllerShow
  })
  .onPageEnd((e) => {
    this.controllerShow.runJavaScript("changeSizeToRk()")
    this.controllerShow.runJavaScript("RICH_EDITOR.setHtml('" + content + "')", () => {
      setTimeout(() => { self.restoreScrollTop(); self.restoreFocus(); }, 100)
    })
  })
  .zoomAccess(false).imageAccess(true).onlineImageAccess(true).fileAccess(true).domStorageAccess(true)
  .onScroll((event) => { this.storeScrollTop(event.yOffset) })
  .onClick(() => { /* 每 3s setInterval(runJavaScript("scheduledSaveContent()")) */ })
```

- web 资产：`editor.html`（39 行，`<div contenteditable="true">` + 3 个按钮）、`rich_editor.js`（551 行，`document.execCommand` 系 + `localStorage`）、`editor_style.css`（115 行）。
- 回传：JS 侧调 `callBackToApp.callbackhtml(html)` → ArkTS 侧 `NoteContentType.callbackhtml` 里写库（`RdbStoreUtil.update`）+ 更新 `AppStorage('NewNote')` + 写 `ContinueNote`（为接续备料）。
- 正文格式：**HTML 字符串**，支持 base64（`RICH_EDITOR.setHtml` 里 `atob` + `decodeURIComponent(escape(...))`）。
- **箭头方向有 101 处 `runJavaScript`（ArkTS→JS）与 5 个 proxy 方法（JS→ArkTS）**，双向都通。

**教训（我自己的）**：第一轮我用 `grep registerJavaScriptProxy` 得到 0 命中，差点写成「官方没有 JS 代理」。实际写法是**属性方法 `.javaScriptProxy()`**（3 处）。**关键字选错 → 假零命中**，这类结论必须换 2–3 个关键词交叉验证后才许写进文档。

### 5.7 沉浸式：全屏 + 自己画一条避让条

```ts
windowClass.setWindowLayoutFullScreen(true);          // 全屏
const sysBarProps: window.SystemBarProperties = {
  statusBarColor: "#ffffff", navigationBarColor: '#ffffff',
  statusBarContentColor: '#000000', navigationBarContentColor: '#000000'
};
windowClass.setWindowSystemBarProperties(sysBarProps);
windowClass.on('avoidAreaChange', ({ type, area }) => {
  if (type === window.AvoidAreaType.TYPE_SYSTEM) {
    AppStorage.setOrCreate<number>('topHeight', area.topRect.height);
    AppStorage.setOrCreate<number>('topWidth', area.topRect.width);
  }
});
```

页面侧自己补一条：

```ts
Row().width(this.getUIContext().px2vp(this.topWidth)).height(this.getUIContext().px2vp(this.topHeight))
```

→ **系统栏颜色是写死的白底黑字**，没有主题化（对比我们后端 `ThemePalette` 会灌 42 个 `themeColor*` 键）。`safeArea` **0 命中**——官方不依赖声明式安全区，全靠这条手画 Row。

### 5.8 跨设备接续（Continuation）：这份源码唯一做实的鸿蒙特性

```ts
// MainAbility.ts —— 发送端（onContinue）
onContinue(wantParam) {
  wantParam["Search"] = AppStorage.get<boolean>('Search');
  wantParam["ContinueNote"] = JSON.stringify(note.toNoteObject());
  wantParam["ContinueSection"] = continueSection;
  wantParam["ScrollTopPercent"] = scrollTopPercent;
  wantParam["isFocusOnSearch"] = isFocusOnSearch;
  if (deviceInfo.deviceType === 'phone' || deviceInfo.deviceType === 'default') {
    wantParam["ContinueChoose"] = true;
  }
  // 把笔记 HTML 里引用的图片复制到 distributedFilesDir —— 对端拿不到你的 filesDir
  let srcArray = this.getSrcFromHtml(continueNoteObj.content_text);
  srcArray.forEach((src) => { this.writeToDisFileDir(imgName); });
  return AbilityConstant.OnContinueResult.AGREE;
}
```

接收端在 `onCreate` 判 `launchParam.launchReason == AbilityConstant.LaunchReason.CONTINUATION`，把 `want.parameters` 全部灌进 AppStorage，然后 `this.context.restoreWindowStage(null)`。

**四个可复用的工程细节**：
1. 迁过去的只是**原始类型 + JSON 字符串**（`wantParam` 装不了对象图）。
2. **图片必须自己复制到 `context.distributedFilesDir`**（`fileio.copyFileSync`），否则对端打开是空图。这是接续最容易漏的一步。
3. 用**新键名**存迁移数据（`remoteScrollTopPercent` / `isRemoteFocusOnSearch`），注释原文：「使用新的key保存数据，防止迁移过来的数据在使用前被本地操作覆盖」。
4. 滚动位置存的是**百分比**（`scrollTop / pageHeight`），不是像素——两端分辨率不同。

---

---

## 六、鸿蒙特色能力：官方只做了一项

这是本项目最容易被误判的一节。很多人会假设「官方应用一定把服务卡片、分布式、一多、实况窗都用上了」，实测**不是**。

### 6.1 零命中的能力（全部查过，不是没查）

| 能力 | 关键字（全仓 grep） | 命中 |
| --- | --- | --- |
| 服务卡片 | `extensionAbilities`、`formInfo`、`formBindingData`、`FormExtension` | **0** |
| 分布式数据 | `distributedKVStore`、`DistributedDataObject`、`deviceManager` | **0** |
| 实况窗 / 意图框架 | `LiveView`、`liveView`、`intentAgent`、`InsightIntent` | **0** |
| HDS 设计系统 | `UIDesignKit`、`hdsMaterial`、`HdsTabs`、`HdsNavigation` | **0** |

**第 4 行值得单独说**：官方备忘录**没有用 HDS**。这不仅说明「像官方」不等于「用 HDS」，也说明 HDS 是本项目自己的选择，不能拿「官方都这么干」当理由——理由只能是 HDS 确实解决了问题（悬浮胶囊、系统材质）。反过来说，也别指望从这份源码里抄到 HDS 的用法。

> `form_table`（`EnumData.ets`）里确实建了一张服务卡片表（3 列：id / name / dimension），但**没有任何代码读它**，`extensionAbilities` 也是 0。这是立项时的预留，不是实现。

### 6.2 真做实的：跨设备接续（Continuation）

| 项 | 证据 |
| --- | --- |
| `onContinue` | `product/default/src/main/ets/MainAbility/MainAbility.ts:163` |
| 图片跨设备搬运 | 同文件 `:203` 起，复制到 `context.distributedFilesDir` |
| 接收判定 | `onCreate` 里 `launchParam.launchReason == AbilityConstant.LaunchReason.CONTINUATION` |
| 权限 | `ohos.permission.DISTRIBUTED_DATASYNC`（`module.json5`） |
| 设备类型限制 | `onContinue` 里判 `deviceInfo.deviceType === phone \|\| default` 才写 `ContinueChoose` |

### 6.3 半做的：沉浸式

`windowClass.setWindowLayoutFullScreen(true)`（`MainAbility.ts:97`）+ `avoidAreaChange` 监听（`:89`）→ 把 `topRect.height` / `width` 写进 AppStorage → 页面顶部画一条同尺寸的空 `Row` 让位（`MyNoteHome.ets`）。

`safeArea` 全仓 0 命中；`expandSafeArea` 只 1 处（`features/src/main/ets/components/NoteContentCompPortrait.ets`）。

**这件事官方做得并不好**：手画让位条意味着每条页面都要记得画，漏一条就被状态栏压住。ArkUI 现在的正确做法是给根容器 `.expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])` 再让内容自己处理内边距。这条应写进「不宜照抄」。

### 6.4 断点：算了但不算数

见 5.2。三档 520 / 840 的判断逻辑本身可用，但 `windowSizeChange` 监听被注释掉了（`MainAbility.ts:83-86`，注释原文「窗口尺寸改变时改变页面布局，可能导致freeze，暂时注释代码进行规避，验证freeze问题后删除」）。**结果就是：平板横竖屏切换、折叠屏展开、PC 拖窗口，这个应用的断点都不跟随。**

全仓 `mediaquery` 真命中只有 1 处（`NoteContentComp.ets:182`，硬编码 `(width < 2000)`）。

---

## 七、官方代码里不宜照抄的地方

下面每一条都带 `文件:行号`，都是**读过代码确认的**，不是风格意见。

| # | 位置 | 问题 | 我们该怎么做 |
| --- | --- | --- | --- |
| 1 | `SearchModel.ets:47`、`:59` | 正则写成了 `new RegExp('/^([0-9a-zA-Z+/]{4})*...$/')` 与 `new RegExp('/<[^>]+>/g')`——**字符串形式里斜杠和 `g` 被当成字面字符**，两条正则都不生效：剥 HTML 那句实际匹配的是含 `<`、`>`、`/`、`g` 的字面串，base64 判定永远 false | 写正则时不套斜杠，`new RegExp('^([0-9a-zA-Z+/]{4})*$/')` 才对；能用字面量 `/.../g` 就用字面量 |
| 2 | `FolderUtil.ets:122`、`:124` | `folderData.uuid! === undefined` 与 `folderData.uuid! == 'sys_def_unClassified_uuid';`——非空断言之后判 undefined（永远 false）；`:124` 是一个**没有 return、没有赋值、什么也不做的表达式语句** | ArkTS 里判空要在取值之前；`!` 不是「可能为空」的标记，是「我保证不为空」的断言 |
| 3 | `MainAbility.ts:83-86` | `windowSizeChange` 监听整段注释掉，断点只在上电算一次 | 用 `@StorageLink` + `onAreaChange` 或 `mediaquery` 跟随窗口；**判据必须来自当前窗口不是设备**（MD3 `AppAdaptiveNavigation.kt` 有同款注释） |
| 4 | `MyNoteHome.ets:69-76` | 声明了 `permissionList = [ohos.permission.DISTRIBUTED_DATASYNC]`，实际申请的却是 `ohos.permission.MANAGE_DISPOSED_APP_STATUS`（`AtManager.requestPermissionsFromUser(context, [...])`）——声明的是死代码 | 申请哪个就声明哪个；两个都要就都列进 `module.json5` 的 `requestPermissions` 再一起申请 |
| 5 | `NoteBaseData.ets:86-96` | 字段名 `noteCotentWeight` / `noteCotentVisibility`——`Content` 拼成 `Cotent`，贯穿整个工程 | 我们自己的令牌命名不要沿用这个拼写 |
| 6 | 全工程 | 页面顶部手画 `Row` 让位（`MyNoteHome.ets`）代替安全区 | 用 `expandSafeArea` + `padding` 让容器自己避让 |
| 7 | `RdbStoreUtil.ets` `initAppStorage` | 启动时**全表查询**，把全部笔记塞进 `AppStorage` 的 `AllNoteArray`；搜索在 `SearchModel.ets:59` 对全数组线性遍历 | 阅读器的量级（一个书源几千本、一本书几万章）搬不了这套。**外壳必须用后端已有的异步分页/缓存接口**（见第八节） |
| 8 | `MyNoteHome.ets:90-100` | 启动时先 `fileio.accessSync` 探 `databaseDir/db/note.db`、再探 `/rdb/note.db`，都没有才建库——把老版本迁移逻辑塞进页面生命周期 | 迁移/建库属数据层，放 AbilityStage 或 repository，页面只等 ready |
| 9 | `NoteContent.ets` | 富文本编辑交给 webview + `contenteditable` + `document.execCommand`（`rich_editor.js:551` 行），3000ms 定时 `runJavaScript` 轮询保存 | **不要照抄这个模式**。它不是「官方推荐做法」，是「当时 ArkUI 没有富文本编辑组件」的绕法。本项目不需要富文本编辑 |
| 10 | `CusDialogComp.ets`（1,014 行，6 个 `@CustomDialog`） | 全部弹层自己做：`bindSheet` 0 命中、`bindContentCover` 0 命中、`bindMenu` 只 3 处（全是 webview 工具栏） | 简单菜单/面板用 ArkUI 现成的 `bindSheet` / `bindMenu` / `bindContentCover`，少写一千行 |

### 7.1 一条方法论的教训（比上面十条都重要）

我第一次查「官方怎么做 JS 互通」，用的是 `grep registerJavaScriptProxy`，**得 0 命中**，差点写成「官方没有 JS 代理」。真实的写法是属性方法 `.javaScriptProxy()`（3 处）。

**关键字选错 = 假零命中。** 这类结论必须换 2–3 个关键词交叉验证（例如同时查 `javaScriptProxy`、`registerJavaScriptProxy`、`methodList`）才允许写进文档。本文件 6.1 那四条 `0` 都是这样验过的：`extensionAbilities`/`formInfo`/`formBindingData`/`FormExtension` 四个词一起查，`UIDesignKit`/`hdsMaterial`/`HdsTabs`/`HdsNavigation` 四个词一起查。

---

## 八、达到官方效果，后端要不要大改

这一节直接回答用户的问题（m04464）。

### 8.1 一句话结论

**按官方这份源码实际做出来的效果逐项核对，没有一项要求后端新增能力。** 官方所有「看起来是官方感」的东西——三档断点分栏、抽屉式文件夹、沉浸式全屏、跨设备接续、自定义弹层——全部落在 UIAbility / 页面 / 组件层；它的数据层只有 1,743 行，做的是「本地笔记表读写 + 全量塞进内存」。

**但有两类需求会真的逼后端改动**（8.4），且我都没验，不许当成已解决。

### 8.2 量级对比

| 维度 | 官方备忘录 | 阅读器工程后端 | 倍数 |
| --- | --- | --- | --- |
| ArkTS 代码量 | 30 个 `.ets` / **8,581 行** | 后端 7 目录 **270 文件 / 72,339 行**（工作树；HEAD `a0a745b1` 提交态是 268 / 71,702） | 8.4× |
| 数据层代码 | **1,743 行**（9 个文件） | `data/` **151 文件**（含 **53** 个 `*Repository.ets`） | — |
| 公开数据方法 | 约 **35 个**（手数，估算） | Repository **959 个**，后端七目录全部 **2,018 个**（提交态 1,993；959 提交态与工作树一致） | **27×–58×** |
| 表 | 4 张（folder / note / attachment / form），其中 form 无人读 | — | — |
| 状态管理 | 全量数组进 `AppStorage`（`@StorageLink` 76 处） | `AppStorage` 已被后端占用 **48 个键**（其中 `ThemePalette.ets:1133` 起写 42 个 `themeColor*`） | — |
| 中间层 | 无（页面直接调 RdbStoreUtil） | `viewmodel/` 只有 **1 文件 / 753 行**（`BackupConfigViewModel.ets`） | — |

**读法**：官方那份之所以能「页面直接调数据层」，是因为它只有 35 个方法、4 张表、数据量小到可以全量进内存。阅读器后端 959 个 Repository 方法，一对一直连页面就是本项目已经拒绝的那条路（`pages/Index.ets` 15,302 行就是这么长出来的）。**这不是「后端该改」，是「外壳不能这么写」。**

### 8.3 官方效果逐项核对：落点在哪、后端要不要改

| # | 官方效果 | 官方实现位置 | 落在哪层 | 后端要不要改 |
| --- | --- | --- | --- | --- |
| 1 | 三档断点（520 / 840 vp）+ 三栏 16% / 34% / 50% | `MainAbility.ts:260` `screenBreakPoints`、`NoteBaseData.ets` 三档 `WidthWeightMessage` | 界面层 | **不改**。外壳自己算窗口宽度，阈值照抄 520 / 840 |
| 2 | 抽屉式文件夹（`translate` + 0.2 黑蒙层 + 200ms） | `NoteHome.ets`（md 档）、`NoteHomePortrait.ets`（窄档） | 界面层 | **不改** |
| 3 | 沉浸式全屏 + 避让 | `MainAbility.ts:97` / `:89` | Ability + 页面 | **不改**（但改用 `expandSafeArea`，见 7 节第 6 条） |
| 4 | 跨设备接续 | `MainAbility.ts:163` `onContinue` + `onCreate` 判定 | Ability 层 | **数据能力已存在**：`ReadRecordRepository`（69 个方法）管进度。但「一次序列化整本书打开状态」我没验后端有没有现成接口 → 见 8.4 第 2 条 |
| 5 | 自定义弹层（6 个 `@CustomDialog`） | `CusDialogComp.ets` 1,014 行 | 界面层 | **不改**。且我们用 `bindSheet` / `bindMenu` 更省 |
| 6 | 8 色圆形色盘 / 7 档字号色 | `NoteBaseData.ets` `circleColorArray` / `fontColorArray` | 界面层（令牌） | **不改**。阅读器的主题色已由 `ThemePalette` 写进 AppStorage，外壳读它 |
| 7 | 富文本编辑（webview + `contenteditable`） | `NoteContent.ets` 651 + `NoteContentComp.ets` 1,081 + `NoteContentCompPortrait.ets` 948 + web 资产 705 | 界面层 | **不改，也不需要**。阅读器不编辑书；官方这块合计 **3,385 行 = 它的 39%** |
| 8 | 全量内存数组 + AppStorage 刷新 | `RdbStoreUtil.ets` `initAppStorage` | 数据层 | **不能用**（量级不允许）。改用后端异步分页/缓存接口——这是「外壳要用对后端」，不是「后端要改」 |

**7 行「不改」+ 1 行「不能用官方模式」，且那 1 行的替代方案后端已经有**。

### 8.4 真正会逼后端改动的两类需求（现在是未验）

**第 1 类：多窗口 / 折叠屏的**分页粒度**。**
官方三栏是「文件夹列表 / 笔记列表 / 正文」三块，每块都是一次全量数组切片——切换分栏不需要重新取数。阅读器的书架在不同宽度下要显示不同列数，一页 book 的字段量比 note 大一个量级；如果后端只提供「一次取全书架」或「固定页大小」，外壳就做不出官方那种「拖窗口时列数变化但不闪」。**需要的是 `getBooks(offset, limit)` 级别的分页，我没查后端是否都已具备这种签名。**

**第 2 类：接续要「一次序列化整本书的打开状态」。**
官方接续传的是一篇笔记的 HTML 字符串（`wantParam["ContinueNote"] = JSON.stringify(...)`）。阅读器要接续的是「哪本书 + 哪一章 + 章内字符位置 + 该书的阅读设置（字号/行距/主题/翻页动画）+ 是否在朗读」。这些分散在 `ReadRecordRepository`、`ReaderSettingsRepository`、`BookRepository` 至少三个仓储里。**要么外壳逐个查完再拼，要么后端加一个「导出/导入打开状态」的聚合方法。前者不优雅但不用改后端，后者要改一行后端。这是唯一一处我认为「为了让效果更好，后端值得改一个方法」的地方。**

### 8.5 如果真要照抄官方的 AppStorage 模式，代价是多少

不推荐，但把账算清：后端 `AppStorage` 已占 48 个键（`ThemePalette.ets:1133` 起 42 个 `themeColor*`、`PrivateAccessRepository.ets` 3 个、`TocRefreshQueue.ets` 1 个、`GlassColor.ets` 1 个、`ThemeCardStyle.ets` 1 个、`StartWindowBackground.ets` 首帧灌色）。外壳若也把业务状态全塞 `AppStorage`：

1. **命名冲突风险**：外壳键必须加前缀（如 `shell_`），否则迟早撞上后端的 `themeColor*`。
2. **全量数组进内存不可行**：一个书源几千本书、一本书几万章，`AllBookArray` 这种结构在真机上会 OOM。
3. **序列化开销**：`@StorageLink` 传的是引用，但跨 HAR / 跨模块时有拷贝成本，官方把小对象（`FolderData` / `NoteData`）直接塞进去才成立。

结论：官方这套模式**只在「数据量小 + 单模块」两个条件下成立**，我们两个条件都不满足。

### 8.6 所以后端到底要不要改

| 问题 | 答案 | 依据 |
| --- | --- | --- |
| 为了「像官方」而后端要不要大改？ | **不要** | 8.3 的 8 行核对：没有一项要求新增后端能力 |
| 后端要不要小改？ | **可能要一处** | 8.4 第 2 类：接续的「导出/导入打开状态」聚合方法。一处，可选 |
| 后端要不要为「多端分栏」改？ | **要看现有分页签名** | 8.4 第 1 类。**未验** |
| 最该改的其实是什么？ | **外壳** | 官方效果 100% 落在 UIAbility / 页面 / 组件层；外壳目前 28 个 `.ets` / 2,331 行，全是 mock |

**一句话**：达到官方效果的成本在外壳，不在后端。后端真正的成本在「把 15,302 行的 `pages/Index.ets` 编排逻辑搬出来重写」（见 `BACKEND-INTEGRATION-FEASIBILITY.md` 重建版），那是接后端时的成本，与「像不像官方」无关。

---

## 九、不能声称的事

写任务书或对外汇报时，下面每条都不许说成成立：

| # | 不许声称 | 事实 |
| --- | --- | --- |
| 1 | 「鸿蒙官方有阅读器源码，我们参考了它」 | `applications_notes` 是**备忘录**，不是阅读器。官方阅读器源码不存在（见 `OFFICIAL-READER-REFERENCE.md:166`） |
| 2 | 「官方应用用了 HDS」 | `UIDesignKit` / `hdsMaterial` / `HdsTabs` / `HdsNavigation` 四个关键字全仓 **0 命中**。用 HDS 是本项目自己的决定 |
| 3 | 「官方用的是 Navigation / Tabs / Grid / 断点响应式布局」 | `Navigation(` 0、`NavDestination` 0、`NavPathStack` 0、`Tabs(` 0、`Grid(` 0；布局是 `Flex` + `layoutWeight` + `translate` |
| 4 | 「官方的三档断点方案可以直接抄」 | 判断逻辑可用，但 `windowSizeChange` 监听被官方自己注释掉了（`MainAbility.ts:83-86`，理由是 freeze），**断点不跟随窗口变化**。抄逻辑，不抄这条 |
| 5 | 「官方没有 JS 互通」 | 有：`.javaScriptProxy()` 3 处。我第一遍用 `registerJavaScriptProxy` 查出 0，是**假零命中** |
| 6 | 「`file:` 依赖在本项目可行」 | 我只读了官方的 `oh-package.json5`，**没编译官方工程**。只能说 file: 不是崩溃的充分条件 |
| 7 | 「后端一行都不用改」 | 8.4 的两类需求（分页粒度、接续状态导出）**都没验**。准确说法是「按官方这份源码做出的效果，不需要新增后端能力」 |
| 8 | 后端「269 文件 / 72,126 行」 | 该数来自 `BACKEND-INTEGRATION-FEASIBILITY.md`（重建版保留的旧值表），本次精确复跑与之不符：HEAD `a0a745b1` 提交态 **268 / 71,702**，工作树（+2 未跟踪文件、5 个 M）**270 / 72,339**。引用后端数字必须带 HEAD 与工作树口径 |
| 9 | 「官方代码是可照抄的范本」 | 第七节 10 条里，第 1、2、4 条是**功能性失效**（正则不生效、权限申请错、无效语句），不是风格问题 |

### 9.1 本轮自己踩的数字坑（写给下一次）

1. **`cat 一层 glob` ≠ 递归**：`cat data/*.ets` 得 63,458 行，`find data -name '*.ets' -exec cat {} +` 得 **72,339**。差出来的就是子目录文件（`data/` 有 151 个 `.ets`，一层只在几十个）。
2. **`git show` 口径与工作树口径必须分开说**：判「工程现在多大」用工作树；判「某个提交多大」用 `git ls-tree` + `git show`。两者差 2 个未跟踪文件（`bookSource/BookImageService.ets`、`data/CacheManageContract.ets`）与 5 个未提交修改。
3. **`grep -rl 'mediaquery'` 得 0 不等于没用媒体查询**：代码里写的是 `getMediaQuery()`（`NoteContentComp.ets:182`）。中文/驼峰/API 名三种写法都要试。

---

## 十、复跑命令（全部实测过）

仓库位置与版本：

```bash
cd N:/HarmonyProjects/Finislegado-HarmonyOS/tmp/official-notes/notes
# 克隆（需 danger-full-access；命令前不能加 rm -rf，CC Safety Net 会拦）
# git clone --depth 1 https://gitcode.com/openharmony/applications_notes.git
git rev-parse HEAD   # 93b08f4afb1874b93329b19b879a6f52956af242
git log -1 --format='%h %ad %s' --date=iso   # 93b08f4 2026-08-03 !333 merge master into master
```

规模：

```bash
find . -name '*.ets' -not -path './.git/*' | wc -l          # 30
find . -name '*.ets' -not -path './.git/*' -exec cat {} + | wc -l   # 8581
wc -l common/resources/src/main/resources/rawfile/editor.html \
      common/resources/src/main/resources/rawfile/rich_editor.js \
      common/resources/src/main/resources/rawfile/editor_style.css | tail -1   # 705
find . -name '*.ts' -not -path './.git/*' -not -name 'hvigorfile.ts' -exec cat {} + | wc -l   # 349
```

修饰符计数（决定「官方怎么共享状态」）：

```bash
for k in Consume StorageLink Provide State Prop Link Observed ObjectLink StorageProp Component Entry Builder; do
  printf '%-14s %s\n' "@$k" "$(grep -rho "@$k" --include='*.ets' . | wc -l)";
done
# 实测：@Consume 101 / @StorageLink 76 / @Provide 38 / @State 17 / @Prop 0 / @Link 0
#       @Observed 0 / @ObjectLink 0 / @StorageProp 0 / @Component 31 / @Entry 5 / @Builder 4
```

关键零命中（六个词一组，防假零命中）：

```bash
for k in extensionAbilities formInfo formBindingData FormExtension UIDesignKit hdsMaterial HdsTabs HdsNavigation \
         distributedKVStore DistributedDataObject deviceManager LiveView intentAgent InsightIntent \
         'Navigation(' NavDestination NavPathStack 'Tabs(' 'Grid(' 'Swiper(' bindSheet bindContentCover; do
  printf '%-22s %s\n' "$k" "$(grep -rl -- "$k" --include='*.ets' . 2>/dev/null | wc -l)";
done   # 以上全部 0
grep -rn 'matchMediaSync' --include='*.ets' .   # 1 行：NoteContentComp.ets:182
grep -rn 'javaScriptProxy' --include='*.ets' .   # 3 处
```

缺陷定位（第七节每条的出处）：

```bash
grep -n 'RegExp' common/utils/src/main/ets/default/model/searchModel/SearchModel.ets      # :47 :59
grep -n 'uuid!' common/utils/src/main/ets/default/baseUtil/FolderUtil.ets                 # :122 :124 :127
grep -n 'windowSizeChange\|freeze' product/default/src/main/ets/MainAbility/MainAbility.ts  # :83-86 注释掉
grep -n 'requestPermissionsFromUser\|permissionList' product/default/src/main/ets/pages/MyNoteHome.ets  # :69-76
grep -n 'noteCotent' common/utils/src/main/ets/default/model/NoteBaseData.ets            # :86 :87 :90 :95 :96
```

后端量级对比（两套口径都要跑，别混）：

```bash
B=N:/HarmonyProjects/legado-with-md3-harmonyos/entry/src/main/ets
cd "$B"
# 口径 A：工作树（含未提交）
find bookSource data lib model readaloud reader viewmodel -name '*.ets' | wc -l            # 270
find bookSource data lib model readaloud reader viewmodel -name '*.ets' -exec cat {} + | wc -l  # 72339
find bookSource data lib model readaloud reader viewmodel -name '*.ets' -exec cat {} + \
  | grep -cE '^  (private )?(static )?(async )?[a-zA-Z_][a-zA-Z0-9_]*\\('                  # 2018（工作树；提交态 1993）
# 口径 B：HEAD 提交态
git ls-tree -r HEAD --name-only \
  | grep -E '^entry/src/main/ets/(bookSource|data|lib|model|readaloud|reader|viewmodel)/.*\.ets$' | wc -l  # 268
# Repository 专项
find data -name '*Repository.ets' | wc -l                                                  # 53
find data -name '*Repository.ets' -exec cat {} + \
  | grep -cE '^  (private )?(static )?(async )?[a-zA-Z_][a-zA-Z0-9_]*\\('                  # 959
# AppStorage 已被后端占用的键（themeColor* 一类）
grep -hoE "AppStorage\.setOrCreate\('[a-zA-Z]+'" data/ThemePalette.ets | wc -l              # 42
```

外壳自身规模（写任务书时引用）：

```bash
S=N:/HarmonyProjects/Finislegado-HarmonyOS/entry/src
find "$S" -name '*.ets' | wc -l                       # 28
find "$S" -name '*.ets' -exec cat {} + | wc -l         # 2331
wc -l "$B/pages/Index.ets" "$B/pages/ReaderPage.ets"   # 15302 / 9967
```

### 10.1 一句话记住

**这份源码值得学的是「拆法」（四模块分家、三档断点、@Provide/@Consume 两层状态、接续搬运图片），不值得学的是「做法」（全量数组进内存、手画避让条、webview 富文本、弹层自己造）。要达到官方效果，成本在外壳不在后端。**

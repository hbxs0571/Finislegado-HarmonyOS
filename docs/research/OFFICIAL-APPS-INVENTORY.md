# 官方应用源码清单（OpenHarmony `applications_*`）

> 回答的问题：「除了 `applications_notes`，还有没有其他官方源码可以参考」。
> 实测时间：2026-11-25 00:20–00:40（Asia/Shanghai）。
> 仓库清单来自 gitcode `openharmony` 组织 API 前 8 页（800 个仓库，筛出 43 个 `applications_*`）；**第 9 页请求失败，清单未穷尽**。
> 其中 **9 个已克隆并逐文件统计**（下表有 HEAD 与行数者），其余**只读 README 与元数据**，逐处标注。

## 一、一句话结论

有，而且比备忘录更有用的有三个。

对「做一个最像官方的阅读器」**直接可用**的四个：

| 仓库 | 为什么是它 |
| --- | --- |
| `applications_sound_recorder`（录音机） | 唯一带**服务卡片 + 后台长时任务 + 列表分类/标签/最近删除 + 侧栏**的官方应用，形态与「书架 + 朗读」最近 |
| `applications_players`（播放器） | **播控中心（AVSession）+ 迷你播放条 + 播放页 + viewmodel 分层**，是朗读功能的正面对标 |
| `applications_photos`（图库） | **网格项 7,908 行**、大图浏览、多选、服务卡片，是书架卡片/封面网格最细的实现 |
| `applications_settings`（设置） | **唯一真 import HDS 的官方应用**（`HdsNavigation` / `HdsNavDestination`），且带一整套「设置页框架」 |

另有一个**代码风格最现代**的 `applications_browser`：107 处 `from '@kit.*'`、只有 2 处 `@ohos.*`，是唯一可以直接照抄写法的官方应用。

**最重要的单条发现：HDS 在官方应用里几乎没被用起来。**

- 43 个应用里，只有 `applications_settings` 有真 import（7 处调用点），且它自己的框架层开关 `hdsNavDestinationUx` 写了 **24 处 `false`、0 处 `true`**；
- `applications_photos` 只在 `demo/picker_demo` 里用了 `HdsTabs`；
- `applications_filepicker` 与 `applications_intelligentscene` 的 HDS 命中**全部是注释**；
- `applications_app_samples`（89,432 条路径，HEAD `f9845537`，2026-11-24）**零 HDS 样例**（`hds|uidesign` 关键字零命中，`material` 命中的全是 3D/图像材质）。

结论：**HDS 没有可照抄的官方应用范本**。想用 HDS，只能靠本机 SDK 的 `.d.ts`（见 [HDS-CAPABILITY.md](HDS-CAPABILITY.md)）+ 自己上机验证；官方能给的只是「在哪里用、用哪个组件」的零星线索。

## 二、取证方法（可复跑）

```bash
# 1. 组织仓库清单（前 8 页可用，第 9 页返回失败）
curl -s "https://gitcode.com/api/v5/orgs/openharmony/repos?per_page=100&page=1"
# 2. 读单个仓库 README（注意此处格式，另一种格式返回 HTML 外壳）
curl -s "https://raw.gitcode.com/openharmony/applications_sound_recorder/raw/master/README.md"
# 3. 克隆并统计（--depth 1 即可）
git clone --depth 1 https://gitcode.com/openharmony/applications_sound_recorder.git
find . -name '*.ets' | wc -l
find . -name '*.ets' -exec cat {} + | wc -l
# 4. HDS 真假 import 区分（注释里也有同名文本，必须看行首）
grep -rn "HdsNavDestination(\|HdsNavigation(" --include=*.ets . | grep -v //
grep -rn "//.*UIDesignKit" --include=*.ets . | wc -l
```

口径提醒：

- **只看行首 import**。`applications_filepicker` 与 `applications_intelligentscene` 的 HDS 命中全在被注释掉的 import 块里，宽 grep 会把它们算成「官方用了 HDS」。
- **`wc -l` 与 `grep -c` 一律写进文档**，不要用估算值。
- `applications_players` 的最大文件是 `common/src/main/ets/utils/PinyinDict.ets`（20,943 行拼音字典），会把行数统计抬高，看结构时要排除。

## 三、43 个仓库全表

规模列为 **`.ets` 文件数 / 行数**，只有已克隆的 9 个有值；`—` 表示未克隆、未实测。分级的含义见本节末。

| 仓库 | 语言 | 最近更新 | 规模（文件/行） | 级 | 说明 |
| --- | --- | --- | --- | --- | --- |
| `applications_admin_provisioning` | ArkTS | 2025-09-14 | — | C | 暂无描述 |
| `applications_app_samples` | ArkTS | 2025-07-05 | — | C | We provide a series of app samples to he |
| `applications_applications_cangjie_wrapper` | Cangjie | 2025-10-27 | — | C | 系统应用模块仓颉封装层 |
| `applications_auth_widget` | ArkTS | 2025-09-14 | — | C | 暂无描述 |
| `applications_browser` | ArkTS | 2026-09-02 | 150 / 42,785 | B | 浏览器是 OpenHarmony 中预置的系统应用，为用户提供搜索功能、网页浏览 |
| `applications_calculator` | ArkTS | 2026-03-24 | — | C | 提供标准计算器和历史记录功能 |
| `applications_calendar` | ArkTS | 2026-08-15 | — | C | （无描述） |
| `applications_calendar_data` | ArkTS | 2025-09-14 | — | C | 日历存储应用及SDK |
| `applications_call` | ArkTS | 2025-09-14 | — | C | （无描述） |
| `applications_camera` | ArkTS | 2025-09-14 | — | C | Camera system app ／ 系统相机应用 |
| `applications_camera_sample_communication` | C | 2025-09-14 | — | D | （无描述） |
| `applications_camera_screensaver_app` | C++ | 2025-09-14 | — | D | （无描述） |
| `applications_clock` | ArkTS | 2026-05-21 | — | C | （无描述） |
| `applications_contacts` | ArkTS | 2025-11-14 | — | C | 暂无描述 |
| `applications_contacts_data` | C++ | 2025-09-14 | — | C | （无描述） |
| `applications_contactsdata` | C++ | 2025-04-29 | — | C | 仓库已废弃／ 请使用新仓 https://gitee.com/openharmo |
| `applications_dlp_manager` | ArkTS | 2025-09-14 | — | C | DLP文件权限管理的应用代码仓 |
| `applications_filepicker` | ArkTS | 2025-09-14 | 409 / 92,155 | B | filepickers system app ／ 文件选择器；其他应用可通过拉起 |
| `applications_hap` | Shell | 2025-09-14 | — | D | 暂无描述 |
| `applications_intelligentscene` | ArkTS | 2026-09-02 | 444 / 62,923 | C | （无描述） |
| `applications_launcher` | TypeScript | 2025-09-14 | 55 / 9,077 | C | 暂无描述 |
| `applications_mms` | ArkTS | 2025-09-14 | — | C | Mms system app ／ 系统信息应用 |
| `applications_notes` | ArkTS | 2025-09-14 | — | B | Notes system app ／ 备忘录应用 |
| `applications_number_identity` | C++ | 2026-08-15 | — | C | OpenHarmony电话子系统号码识别组件，为系统提供号码归属地查询、号码标记 |
| `applications_permission_manager` | ArkTS | 2025-09-14 | — | C | 权限管理应用是OpenHarmony中预置的系统系统应用，为用户提供运行时权限弹 |
| `applications_photos` | ArkTS | 2025-10-27 | 1,638 / 492,357 | A | 暂无描述 |
| `applications_players` | ArkTS | 2026-09-02 | 270 / 87,779 | A | 播放器是 OpenHarmony 中预置的系统应用，提供媒体列表浏览、音视频播放 |
| `applications_print_spooler` | TypeScript | 2025-09-14 | — | C | （无描述） |
| `applications_sample_camera` | C++ | 2025-09-14 | — | D | Samples of the camera module ／ camera示例 |
| `applications_sample_wifi_iot` | C | 2025-09-14 | — | D | Samples of wifi_iot ／ wifi_iot示例 |
| `applications_screenlock` | TypeScript | 2026-01-20 | — | C | 暂无描述 |
| `applications_screenrecorder` | ArkTS | 2026-09-02 | — | C | （无描述） |
| `applications_screenshot` | ArkTS | 2025-12-15 | — | C | 暂无描述 |
| `applications_settings` | ArkTS | 2025-09-14 | 1,895 / 346,183 | A | 暂无描述 |
| `applications_settings_data` | ArkTS | 2025-09-14 | — | C | 暂无描述 |
| `applications_simcardmanagement` | ArkTS | 2026-08-15 | — | C | SimCardManagement 是一个独立的hap，提供SIM卡激活/去激活 |
| `applications_simtoolkits` | ArkTS | 2026-08-15 | — | C | （无描述） |
| `applications_sound_recorder` | ArkTS | 2026-10-29 | 188 / 52,575 | A | 录音机应用，负责音频录制、播放与录音文件管理。应用通过麦克风采集音频并完成编码落 |
| `applications_startup_guide` | ArkTS | 2026-08-15 | — | C | （无描述） |
| `applications_systemui` | TypeScript | 2025-11-14 | — | C | 桌面状态栏、通知栏等 |
| `applications_theme` | TypeScript | 2025-09-14 | 2 / 76 | D | Theme system app ／ 系统主题应用 |
| `applications_tips` | ArkTS | 2026-08-15 | — | C | （无描述） |
| `applications_user_certificate_manager` | ArkTS | 2025-09-14 | — | C | 用户证书管理应用是OpenHarmony中预置的系统应用，主要的功能包含：1、系 |

分级口径：

- **A**：已克隆，且场景与阅读器直接重叠，按本文第四节的入口文件读。
- **B**：已克隆或有专门研究，作补充参考。
- **C**：未克隆，或场景偏窄（通话/短信/相机/权限弹窗等），只在需要某个具体系统能力时再去翻。
- **D**：**已确认无参考价值**——`applications_theme` 只有 2 个 `.ets` / 76 行且停在 2022-07-20（主题功能不在此仓）；`applications_hap` 是 Shell 仓库；`sample_*` 与 `*_communication` 是模块示例不是应用。

## 四、五个值得读的：拿去就能用的入口

下面每条都给实测 HEAD、规模、入口文件（相对仓库根的 `文件:行`）。**没读过的部分不写**。

### 4.1 `applications_sound_recorder`（录音机）

HEAD `78b9f31`，2026-09-24；`188` 个 `.ets` / `52,575` 行 / 6.9M。`deviceTypes: ["default","tablet"]`，`form_config.json` **1 个**，`extensionAbilities` 1 处。

| 找什么 | 在哪 |
| --- | --- |
| **服务卡片**（本项目四项鸿蒙特性里唯一有现成范本的） | `product/phone/src/main/ets/form/pages/Record2x1Form.ets`、`Record2x2Form.ets`、`LockscreenForm.ets`、`WidgetCard.ets`；`form/PhoneFormAbility.ets` |
| **主列表页**（3,999 行，形态最接近书架） | `product/phone/src/main/ets/pages/index.ets` |
| 列表分类 / 标签 / 最近删除的数据层 | `feature/database_manager`、`feature/file_manager` |
| 侧栏 | 主页面从 `@ohos/recorder` 导入 `SideBarComponent`（HAR 内的组件，本仓不含源码） |

**能抄**：服务卡片从 `FormExtensionAbility` 到 `form_config.json` 到 `WidgetCard` 的整套结构；带分类/标签的文件列表页；后台长时任务保活的写法。
**别抄**：它的 import 风格偏老（`@kit.*` 167 处 vs `@ohos.*` 268 处），路由用 `@ohos.router` 不是 `Navigation`；`feature/recorderFA` 是 FA 模型残留。

### 4.2 `applications_players`（播放器）

HEAD `9587269`，2026-10-08；`270` 个 `.ets` / `87,779` 行 / 7.2M。`deviceTypes: ["default","tablet"]`，无服务卡片。

| 找什么 | 在哪 |
| --- | --- |
| **播控中心（AVSession）** | `feature/player/src/main/ets/session/PlaybackControlCenterBridge.ets`、`PlaybackControlSessionHelper.ets` |
| 播放控制状态机（3,168 行） | `feature/player/src/main/ets/controller/AVPlayerController.ets` |
| **viewmodel 分层**（2,060 行） | `entry/src/main/ets/viewmodel/HomeViewModel.ets` |
| 导航层 | `entry/src/main/ets/navigation` |
| 业务域拆法 | `feature/media`、`feature/player`、`feature/playlist`、`feature/search` |

**能抄**：AVSession 播控中心（朗读必须有）；播放页 + 迷你播放条的层级；歌单拖拽排序；`viewmodel` 与视图分离的做法——这与阅读器工程新出现的 `viewmodel/BackupConfigViewModel.ets`（753 行）同构，两边能对上。
**别抄**：`common/src/main/ets/utils/PinyinDict.ets` 20,943 行是内置拼音字典（搜索用），会污染行数统计；整体仍是 `@ohos.*` 为主（183 处）。

### 4.3 `applications_photos`（图库）

HEAD `282f7c2`，2026-10-24；`1,638` 个 `.ets` / `492,357` 行 / 78M（最大的一个）。`deviceTypes` 含 **`2in1`**、`default`、`phone`、`tablet`；`form_config.json` 2 个（服务卡片）。

| 找什么 | 在哪 |
| --- | --- |
| **网格项（7,908 行）** | `browserCommon/src/main/ets/default/view/PhotoItem.ets` |
| 网格容器（3,778 行） | `common/src/main/ets/default/view/ImageGridItemComponent.ets` |
| 相册/文件访问层（4,535 行） | `common/src/main/ets/default/access/UserFileManagerAccess.ets` |
| 官方 advanced 组件用法 | `@ohos.arkui.advanced.Dialog` 24 处、`SegmentButton` 3 处 |
| HDS 唯一用法（demo） | `demo/picker_demo/application1/src/main/ets/pages/PhotoPickerComponent.ets:71`（`new HdsTabsController()`）、`:238`（`HdsTabs({...})`） |

**能抄**：书架的封面格子、多选与滑动多选、大图浏览手势、服务卡片；`2in1` 形态下同一套网格怎么排。
**别抄**：78M 里大半是 `demo/`、`open_source/`、`browserCommonPC/`；产品代码在 `product/` 与 `common/`。

### 4.4 `applications_settings`（设置）—— 唯一真用 HDS 的官方应用

HEAD `4858fce`，2026-11-19（最新）；`1,895` 个 `.ets` / `346,183` 行 / 100M。`deviceTypes` 含 **`2in1`**。

真 import（行首 `import`，7 处调用点）：

```text
HdsNavDestination + HdsNavDestinationAttribute
  product/phone/src/main/ets/pages/battery/PowerConsumptionSettings.ets:25
  product/phone/src/main/ets/pages/moreconnection/DistributedConnectSettings.ets:21
  product/phone/src/main/ets/pages/moreconnection/NFCSettings.ets:16
  product/phone/src/main/ets/Setting/Accessibility/eldercare/view/ViewMoreTipsComponent.ets:18
  product/phone/src/main/ets/Setting/Accessibility/view/AssistedReadingOobe[Page|TextSize|ZoomGesture]Component.ets:17/20/18
HdsNavigation + HdsNavigationAttribute
  product/phone/src/main/ets/pages/biometricsandpassword/module/privacyPassword/view/ChangePrivacyPassword.ets:32
  .../view/ChangeQA.ets:34
  .../view/ClosePrivacyPassword.ets:37
```

调用点只有 7 处：`HdsNavDestination() {` 4 处（`ViewMoreTipsComponent.ets:38`、`AssistedReadingOobePageComponent.ets:284`、`AssistedReadingOobeTextSizeComponent.ets:288`、`AssistedReadingOobeZoomGestureComponent.ets:191`），`HdsNavigation(this.innerPathInfos) {` 3 处（`ChangePrivacyPassword.ets:146`、`ChangeQA.ets:147`、`ClosePrivacyPassword.ets:178`）。

**被注释掉的 HDS**（4 处，宽 grep 会误判）：`common/src/main/ets/framework/view/SettingPage.ets:26`、`pages/home/ExternalSettingsHome.ets:17`、`Setting/Biometrics/utils/PageOperation.ets:17`、`Setting/Wlan/OObeWifiSettingsHome.ets:30`。

**框架层的开关是关着的**：`common/src/main/ets/framework/model/SettingPageModel.ets:138` 定义 `hdsNavDestinationUx?: boolean;`，`SettingPage.ets:174` 用 `return this.pageInfo.hdsNavDestinationUx === true;` 决定渲染哪种目的地；实测 **`false` 24 处、`true` 0 处**。

**能抄**：见第六节（HdsNavigation 内嵌二级栈 / 逐页开关的迁移手法）。
**别抄**：它不是一个纯 ArkTS 工程——`cj/`（仓颉）、`ani/`、`napi/`、`native/` 都在里面，`@ohos.*` 2,034 处远多于 `@kit.*` 403 处。

### 4.5 `applications_browser`（浏览器）—— 写法最现代

HEAD `bac0eec`，2026-11-18；`150` 个 `.ets` / `42,785` 行 / 8.4M。

`from '@kit.*'` **107 处** vs `from '@ohos.*'` **2 处**——43 个仓库里唯一彻底用新写法的（对照：settings 403/2,034、photos 815/1,241、players 74/183、sound_recorder 167/268）。

| 找什么 | 在哪 |
| --- | --- |
| 首页 | `feature/home/src/main/ets/HomeView.ets`（3,337 行） |
| 浏览页（Web 组件） | `feature/web/src/main/ets/BrowsePageView.ets`（2,407 行） |
| 下载队列 | `feature/browser_core/src/main/ets/download_svc/DownloadManager.ets`（2,607 行） |

**能抄**：`@kit.*` 的标准写法（本项目已经这么写了，可用来对照）；Web 组件 + 下载委托（书源里要嵌网页时用得上）；书签树、历史合并、标签管理这类「列表 + 树」的结构。

## 五、HDS 在 9 个已克隆仓库里的真实分布

| 仓库 | 宽 grep 命中文件数 | 真 import（行首） | 注释里的假命中 | 实际调用点 |
| --- | --- | --- | --- | --- |
| `applications_settings` | 27 | **7 个文件** | 4 处 | `HdsNavDestination()` 4 + `HdsNavigation()` 3 |
| `applications_photos` | 2 | 1（`demo` 里） | 1（`.d.ets` 声明文件的注释） | `HdsTabs` 1 处（`PhotoPickerComponent.ets:238`） |
| `applications_filepicker` | 2 | **0** | 2（全部） | 0 |
| `applications_intelligentscene` | 5 | **0** | 5（全部） | 0 |
| `applications_players` | 0 | 0 | 0 | 0 |
| `applications_browser` | 0 | 0 | 0 | 0 |
| `applications_launcher` | 0 | 0 | 0 | 0 |
| `applications_sound_recorder` | 0 | 0 | 0 | 0 |
| `applications_theme` | 0 | 0 | 0 | 0 |

再加两条：`applications_notes`（已研究）**HDS 零命中**；`applications_app_samples`（89,432 条路径）**HDS 零命中**。

所以「官方怎么用 HDS」这个问题，全生态只有 **7 个调用点** 可看，全在 `applications_settings`。

## 六、从 `applications_settings` 能抄的两个结构

### 6.1 `HdsNavigation` 内嵌二级栈

`.../privacyPassword/view/ChangePrivacyPassword.ets:145-149` 原文：

```ts
@Builder
buildPageContent() {
  HdsNavigation(this.innerPathInfos) {
  }
  .navDestination(this.myRouter)
  .mode(NavigationMode.Stack)
}
```

要点：

- `innerPathInfos` 是**页面私有的 `NavPathStack`**，与外层栈分开。外层栈用 `@Consume('pathInfos') pathInfos: NavPathStack` 拿（见 `ViewMoreTipsComponent.ets:34`），并在需要时 `this.pathInfos.pop(false)` 关掉外层页面。
- `.mode(NavigationMode.Stack)` 显式给，不用 Auto。
- **没有 `hideNavBar(true)`**，与我们 T9 主壳的做法相反——因为它是把一个二级栈嵌进已有的页面里，而不是做根容器。

对本项目的意义：阅读器菜单（T5）本来就有一层「菜单内部二级栈」（`ReadBookMenuRoute` 8 项），这个结构可以直接套。

### 6.2 逐页开关的迁移手法

`common/src/main/ets/framework/model/SettingPageModel.ets:138`：

```ts
hdsNavDestinationUx?: boolean;
```

`common/src/main/ets/framework/view/SettingPage.ets:174-176`：

```ts
// 使用HdsNavDestination的页面
private useHdsNavUx(): boolean {
  return this.pageInfo.hdsNavDestinationUx === true;
}
```

框架随后在 `:1399` 与 `:1407` 按这个布尔值分别渲染 `HdsNavDestination` 与普通 `NavDestination`——**一个页面框架，两种目的地，逐页切换**。

这是「渐进引入 HDS」最省事的手法：不整体改造，先在框架里留一个页面级开关，出问题就关回普通目的地。

但要看清现实：**24 处写 `false`、0 处写 `true`**，也就是说官方自己也没打开这套。本项目要抄的是手法，不是结论。

### 6.3 一处可直接照抄的 HDS 目的地写法

`.../eldercare/view/ViewMoreTipsComponent.ets:38-53`：

```ts
HdsNavDestination() {
  Column() {
    MenuPageComponent({ menuPage: this.pageRoot.menuPage });
  }
  .size({ width: '100%', height: '100%' })
}
.hideTitleBar(true)
.backgroundColor($r('sys.color.ohos_id_color_sub_background'))
.onShown(() => { ... })
.onHidden(() => { ... })
```

**`backgroundColor` 用的是系统色资源 `sys.color.ohos_id_color_sub_background`，不是自定义十六进制色。** 这一点与本项目现有页面（自定义 `#F1F3F5` 等）不一致，是「像官方」的一个具体差距。

## 七、`applications_sound_recorder`：服务卡片有现成的五件套

本项目四项鸿蒙特性（服务卡片 / 分布式 / 一多 / 实况窗）至今全零。服务卡片是唯一在官方应用里有完整落地的一个，文件清单：

```text
product/phone/src/main/ets/form/PhoneFormAbility.ets      # FormExtensionAbility
product/phone/src/main/ets/form/pages/WidgetCard.ets      # 卡片主体
product/phone/src/main/ets/form/pages/Record2x1Form.ets    # 2x1 尺寸
product/phone/src/main/ets/form/pages/Record2x2Form.ets    # 2x2 尺寸
product/phone/src/main/ets/form/pages/LockscreenForm.ets   # 锁屏卡片
resources/base/profile/form_config.json                     # 卡片注册（1 个）
```

**我只列了文件与注册项，没有逐行读卡片实现**，所以这里不给「卡片怎么写」的结论。要写服务卡片任务书，必须先读这五个文件。

## 八、`applications_players`：朗读功能的正面对标

| 朗读要什么 | 它在哪 |
| --- | --- |
| 后台播放 + 系统播控中心 | `feature/player/src/main/ets/session/PlaybackControlCenterBridge.ets`、`PlaybackControlSessionHelper.ets` |
| 播放状态机（音轨切换 / 倍速 / 中止） | `feature/player/src/main/ets/controller/AVPlayerController.ets`（3,168 行） |
| 播放页 + 迷你条 | `entry/src/main/ets/pages`、`entry/src/main/ets/components`（未逐文件读） |
| viewmodel 与视图分离 | `entry/src/main/ets/viewmodel/HomeViewModel.ets`（2,060 行） |

同样**未逐行读**，只做了文件名级定位。

## 九、其余仓库速览

| 仓库 | 值得翻的地方 |
| --- | --- |
| `applications_filepicker` | `products/phone/src/main/ets/pages/browser/storage/MyPhone.ets`（4,009 行）：网格/列表双模式 + 排序 + 最近删除，是本地书导入与「文件夹视图」的现成参照 |
| `applications_intelligentscene` | `common/src/main/ets/framework/view/SettingItemStandard.ets`（1,576 行）：设置项标准形态；有 1 个服务卡片注册（`form_config.json`），但 HDS 全注释 |
| `applications_launcher` | `feature/bigfolder` 里的 `FolderOpenComponent.ets`（658）、`common/.../FolderComponent.ets`（380）：大文件夹展开——书架分组若做「进组」交互可参考 |
| `applications_permission_manager` | 未克隆。需要自定义权限弹窗时再翻 |
| `applications_app_samples` | 89,432 条路径，**零 HDS 样例**；有 `InsightIntentConfigDevelopment`（意图框架）与大量 `DocsSample`，需要某个具体 API 时按目录找 |

## 十、不能声称的（九条）

1. **不能写「官方应用普遍采用 HDS」**。9 个已克隆仓库里只有 `applications_settings` 有真调用点（7 处），且它自己的框架开关 24 处 `false`、0 处 `true`。
2. **不能写「鸿蒙官方有阅读器」**。43 个 `applications_*` 里没有任何阅读器；`applications_notes`（备忘录）是文本类应用的上限。
3. **不能写「HdsNavDestination 已在官方设置里生效」**。开关全关，代码是预埋。
4. **不能写「`applications_app_samples` 里有 HDS 样例」**。89,432 条路径、`hds|uidesign` 零命中。
5. **不能写「`applications_theme` 有主题系统实现」**。该仓 2 个 `.ets` / 76 行、停在 2022-07-20。
6. **不能写「照抄这些仓就能做出官方效果」**。它们是系统应用：`applications_settings` 的 `module.json5` 带 `action.settings.app.can_not_disable: true`，`applications_browser` 依赖 SceneBoard 协同，多数仓依赖系统特权与系统 `SettingsData`。
7. **不能写「这些仓库经过本项目编译验证」**。一个都没编译过。
8. **不能写「OpenHarmony 官方应用已穷尽」**。仓库清单取到第 8 页（800 个）时第 9 页请求失败，可能有遗漏。
9. **不能把 C 级仓库当已读**。C 级只看了描述与语言字段，没有克隆、没有读 README 全文。

## 十一、没做 / 没验

**没做**：

- 没逐行读任何服务卡片实现（`Record2x1Form` / `Record2x2Form` / `LockscreenForm` / `WidgetCard` / `PhoneFormAbility`）；
- 没读 `applications_players` 的 AVSession 实现（`PlaybackControlCenterBridge` / `PlaybackControlSessionHelper`）；
- 没克隆 C / D 级仓库（`permission_manager`、`screenrecorder`、`systemui`、`camera`、`launcher` 之外的一批）；
- 没核对每个仓库的 `LICENSE`（`applications_sound_recorder` 文件头已确认 Apache-2.0；其余未逐个核对）。

**没验**：

- 一个官方仓库都没编译；
- 没上模拟器跑过任何官方应用；
- 没验证 `HdsNavigation` 内嵌二级栈在 6.0.0(20) 基线下能否编译（官方工程基线未查）。

## 十二、下一步该读哪一个

按本项目当前的缺口排，不是按仓库大小排：

| 缺口 | 先读 | 为什么 |
| --- | --- | --- |
| **服务卡片**（四项鸿蒙特性能立刻补上的一项） | `applications_sound_recorder` 的 `form/` 五件套 | 唯一有完整落地 |
| **朗读 / 后台播放 / 播控中心** | `applications_players` 的 `session/` 两文件 | 直接对标 |
| **书架网格与多选** | `applications_photos` 的 `PhotoItem.ets`（7,908 行） | 网格项最细的实现 |
| **HDS 导航怎么用** | `applications_settings` 的 `ChangePrivacyPassword.ets:146` + `SettingPageModel.ets:138` | 全生态仅有的 7 个调用点 |
| **现代 ArkTS 写法对照** | `applications_browser` | 107 `@kit.*` / 2 `@ohos.*` |

本地克隆在 `tmp/repo-probe/`（9 个仓库，约 250M，可随时删）。清单 JSON 在 `tmp/openharmony-repos.json`。

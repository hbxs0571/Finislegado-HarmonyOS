# 版权、来源与修改说明

**末页（Finislegado-HarmonyOS）** 是一个只做界面外壳的鸿蒙原生阅读器工程：它复用阅读器工程 [legado-with-md3-harmonyos](https://github.com/hbxs0571/legado-with-md3-harmonyos) 的后端（数据、排版、书源、朗读），界面层按鸿蒙的能力与上游的信息架构重新组织。

**本项目按 GNU General Public License v3.0 分发，完整许可文本见 [LICENSE](LICENSE)。它是 GPL-3.0 衍生工程，不是独立创作。**

## 一、上游链条

| 层 | 工程 | 许可 | 与本项目的关系 |
| --- | --- | --- | --- |
| 1 | [gedoor/legado](https://github.com/gedoor/legado) | GPL-3.0 | Android 原作；版权归其作者与贡献者 |
| 2 | [HapeLee/legado-with-MD3](https://github.com/HapeLee/legado-with-MD3) | GPL-3.0 | Material 3 重写版；阅读器工程的对照基线 `bba5c64` |
| 3 | [hbxs0571/legado-with-md3-harmonyos](https://github.com/hbxs0571/legado-with-md3-harmonyos) | GPL-3.0 | 鸿蒙原生移植（ArkTS / ArkUI），其 [NOTICE.md](https://github.com/hbxs0571/legado-with-md3-harmonyos/blob/main/NOTICE.md) 已自认 GPL-3.0 衍生工程；本项目的后端来自这里 |
| 4 | 本项目 | GPL-3.0 | 只做外壳：界面、导航、主题与页面编排 |

本项目不对上面三层的创作主张任何权利。第 1–3 层的版权归各自作者与贡献者所有。

## 二、本项目的代码从哪来

界面代码由本项目编写，但**不是凭空创作**：每个视觉与行为决策都逐项对照上游 Kotlin 实现，源码里保留了 `文件名.kt:行号` 形式的注释，例如 `entry/src/main/ets/components/BookCard.ets:8` 写着「对齐上游 `BookshelfGridItem`（`BookItem.kt:80-149`）」。截至本快照（2026-11-26），这类行号引用共 **97 处**，提到「上游」的地方共 **305 处**，随开发继续增长。

按 GPL-3.0 的定性与阅读器工程 NOTICE 的口径，**按上游规格逐项重写属于改编**，因此本项目整体按 GPL-3.0 分发，不主张为独立开发。

本项目**没有**把阅读器工程的代码文件复制进来：`entry/src/main/ets` 下全部 `.ets`（本快照 35 个）的 import 都指向本工程内部模块，没有任何一处 import 其 `data/`、`reader/`、`bookSource/`、`lib/` 下的类。

**当前状态（2026-11-26）**：本项目**尚未接入后端**。后端四个目录与 `model/` 实体还没有复制进来，界面跑在 mock 数据上。接入时会把它们作为工程内模块引入，并在本文件补充记录接入的基线提交与文件范围；接入之后本项目仍是 GPL-3.0 衍生工程，义务不变。

## 三、资源来源

| 资源 | 是什么 | 来源与许可 |
| --- | --- | --- |
| `AppScope/resources/base/media/app_icon_background.svg`、`app_icon_foreground.svg`、`layered_image.json` | 分层应用图标（桌面图标）。后景满铺方角 `#1D292D`，前景为四张向上翻起的纸页 | 本项目自有，2026-11-27 由项目作者提供（素材目录 `测试/last-page-icon/`，含 SVG 源稿与 1024×1024 PNG）。**素材未附作者署名与许可声明，待补。** 替换掉原先复制自阅读器工程的旧图标 |
| `entry/src/main/resources/base/media/app_icon_foreground.svg` | 开屏图标（`module.json5` 的 `startWindowIcon`）。透明底，只有纸页 | 同上。开屏不用带底色的 `app_icon.svg`：带底版会在开屏画成一整块深色圆角方块（用户 m19214 判定观感过重），底色改由 `startWindowBackground` 提供 |
| `AppScope/resources/base/media/app_icon.svg`、`entry/src/main/resources/base/media/app_icon.svg` | 单层版应用图标（自带圆角 `#1D292D` 底） | 同上。**当前无引用点**（桌面走 `layered_image`、开屏走 `app_icon_foreground`），保留作单层场景备用 |
| `entry/src/main/resources/rawfile/icons/tab_bookshelf.svg`、`tab_explore.svg`、`tab_home.svg`、`tab_my.svg`、`tab_rss.svg` | 24×24 底部导航图标 | 本项目自绘。阅读器工程没有同名文件；路径为 24×24 描边（`stroke-width="2"`），`stroke="black"` 由运行时 tint 覆盖 |
| `docs/` 下的全部文档 | 项目文档与取证记录 | 本项目编写；引用上游时给出 `文件:行号` |
| `scripts/` 下的脚本 | 构建、模拟器、文档体检 | 本项目编写。`scripts/md-check.py` 移植自阅读器工程同名脚本，功能一致，只改了两处说明文字 |

本项目**不含**：任何第三方字体、背景图片或品牌素材；上游的 Android 二进制与 `.webp` 图片；任何凭据、口令、证书或私钥。

## 四、修改声明的位置（GPL-3.0 第 5(a) 条）

GPL-3.0 第 5 条 a) 项要求对修改过的文件作醒目声明。本项目对应的声明位置：

- 本文件 —— 整体定性与来源
- [docs/PROJECT-IDENTITY.md](docs/PROJECT-IDENTITY.md) —— 与阅读器工程的关系、名字由来
- [docs/LICENSING.md](docs/LICENSING.md) —— GPL 义务怎么履行、闭源与上架的边界

## 五、无担保与商标

本项目按 GPL-3.0 第 15、16 条「AS IS」提供，不附带任何明示或默示担保。

GPL-3.0 不授予任何商标权。「Legado」「末页」等名称不构成对任何第三方商标的主张；本项目不使用华为或其他公司的商标、标识或品牌素材。

## 六、对应源码

GPL-3.0 要求分发二进制时向接收者提供对应源码。本项目的完整源码与本文同在仓库根：`entry/`（应用代码与资源）、`AppScope/`（应用级配置）、`scripts/`（工具）、`docs/`（文档）。构建方法见 [docs/BUILD.md](docs/BUILD.md)。

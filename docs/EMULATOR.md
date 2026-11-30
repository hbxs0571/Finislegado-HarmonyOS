# 模拟器使用说明

本机用 HarmonyOS 模拟器做设备侧验收。本文件记录**怎么起停、怎么截图、怎么判断密度是否正常、多对话怎么排队**，以及这些做法背后的实测依据 —— 踩过的坑不重复踩。

> 最后复核：**2026-11-25**（对照本机 SDK 26 / 模拟器 OpenHarmony-7.0.0.105）。文中标「未复测」的段落是按母本实测记录写的，用前先按第十三节核环境。

日常操作用 `scripts/emu.sh`：

```bash
bash scripts/emu.sh who        # 先查锁：空闲？谁占着？几分钟前？
bash scripts/emu.sh claim --for '上机验书架页' --session <对话标识>
bash scripts/emu.sh start      # 启动 + 等设备真正可连 + 自检密度
bash scripts/emu.sh stop       # 停止，等进程退干净
bash scripts/emu.sh restart    # 密度异常时的唯一解法
bash scripts/emu.sh status     # 在线状态 / 密度 / 视口 / 实例状态 / 锁
bash scripts/emu.sh cap docs/screenshots/x.jpeg   # 截图
bash scripts/emu.sh tree       # 列这一屏可点的控件（带序号、bounds、字符）
bash scripts/emu.sh tap 3      # 按序号点，点完自动比对前后两棵树
bash scripts/emu.sh release --session <对话标识>
```

目标设备：`Mate 90 Pro`（`127.0.0.1:5555`，API 26，1280×2832，560dpi → **Density 3.5**、视口 365×809vp），本工程包名 `io.legado.harmonyshell`。

> 本文件与脚本都搬自 [legado-with-md3-harmonyos](../../legado-with-md3-harmonyos/docs/EMULATOR.md)。搬过来时只改了两处：包名、构建脚本名。**坑与理由一字未改** —— 它们是同一台机器、同一个模拟器上实测出来的，换项目不改变结论。
>
> **脚本已经落后于母本**：母本 `emu.sh` 648 行，本项目 597 行；母本多出 `shot` / `diff` / `--pixels`（像素差分）。本项目尚未同步，第十二节写的是「没有差分命令时怎么做」。同步是独立任务，不在本文范围内。

---

## 一、排队：先查锁，再动手

本机同时跑多个对话是常态，模拟器只有一台。**不排队就会互相踩：一个对话在验 A 页面，另一个把应用冷停重启，前者的截图和点击全部作废。**

`scripts/emu.sh` 用一把锁当「谁在用」的唯一存证：

```bash
bash scripts/emu.sh who                                              # 空闲？谁占着？几分钟前？
bash scripts/emu.sh claim --for '上机验书架页' --session lead-shelf-ui
bash scripts/emu.sh release --session lead-shelf-ui
```

- 锁在 `tmp/emulator.lock/owner`（`tmp/` 已被 `.gitignore` 忽略），内容是 session / 用途 / 开始时间 / epoch。
- **不做进程存活检测**：`emu.sh` 每次调用都是短命进程，PID 一退出就没有意义。改用时间戳 + TTL（默认 90 分钟，`EMU_LOCK_TTL` 可调）。
- 过期**不会**自动清。`who` 与 `require_lock` 只提示「可能已被放弃」，清锁要人确认后 `release --force` —— 自动清等于替另一个对话判断「它应该跑完了」。
- `start` / `stop` / `restart` 硬拦：没锁报错并给出 claim 命令，别人的锁报错并打印持有者。
- `cap` 不拦，但别的对话正持锁时会提示一句：截到的可能是对方的中间态。
- `tree` 只读，不要求持锁。`tap` / `tap-text` / `tap-seq` / `route play` 会改设备状态，**要持锁**，与 `start` 同级。
- 身份靠 `--session` / `EMU_SESSION` 显式传。同一个 Windows 用户下的多个对话默认同名，**不加标识就分不出谁是谁**，`release` 会因此校验失败要求 `--force` —— 这正是该显式传标识的理由。
- `start` / `stop` / `restart` 同样认 `--session`：不加的话脚本认不出你是持有者，会按「别人的锁」拒绝，看起来像自己占的锁不认自己。

**锁是按项目目录分的**：本项目的锁在 `Finislegado-HarmonyOS/tmp/emulator.lock`，阅读器工程在 `legado-with-md3-harmonyos/tmp/emulator.lock`。**两把锁互不可见，但抢的是同一台模拟器。** 所以：

- 动手前**两边都要查**：`bash scripts/emu.sh who`（本项目）+ 看 `../legado-with-md3-harmonyos/tmp/emulator.lock/owner`（隔壁）。
- 隔壁持锁时，本项目的 `emu.sh` 不会拦你 —— 它不知道那把锁。**这时靠人判断：不要动模拟器。**
- 反过来同理：你持本项目锁时，隔壁也看不见，不会拦它。**尽量缩短持锁时间**，验完立刻 `release`。

---

## 二、密度：最容易被误判成「应用写死了尺寸」的问题

模拟器跑一段时间后，系统密度会从 3.5 掉到 **1.5**，整屏 UI 明显偏小（字更小、留白更多）。这不是应用的错，配置也没坏：

| | 正常 | 异常 |
| --- | --- | --- |
| DMS `Density` | 3.5 | 1.5 |
| `VirtualWidth × VirtualHeight` | 365×809vp | 853×1888vp |
| 「书架」标题实测高度 | 115px | 49px |

查当前值：

```bash
hdc shell "hidumper -s DisplayManagerService -a -a" | grep -E 'Density|VirtualWidth|VirtualHeight'
```

**`scripts/emu.sh` 每次 start 都会自检这一项，不等于 `3.5` 就报警。**

排查时已确认过、走不通的路（别再试）：

- `wm size` / `wm density` —— 鸿蒙没有这两个命令
- `param set persist.sys.density`（`errNum 1001`）、`const.product.density`（`errNum 106`），以及 `persist.sys.display.density`、`ro.sf.lcd_density`、`debug.dms.density` 等十余个键 —— 全部失败
- `hidumper -s DisplayManagerService` 没有 set density 子命令
- 模拟器配置本身是好的：`config.ini` 与 `hardware-qemu.ini` 都是 `hw.lcd.density=560`，`Emulator.log` 每次启动都记 `Init Phone dpi = 560`

**真正的原因是系统设置里的「显示大小缩放」档位，不是配置坏了，也不必重启模拟器。**

路径：`设置 → 显示和亮度 → 字体大小和界面缩放 → 显示大小缩放`，共三档。

两个实测细节：

- **点已选中档无效**：hilog 会打 `ScreenZoomSettings : slider dpi value not change`，档位没变。
- **必须切到别的档再切回原档** 才会真正生效（相当于强制重算一次 dpi）。

改完桌面可能不重排，需要 `hdc shell reboot`。

---

## 三、启动必须给足权限

`Emulator.exe -start` 要写 `C:/Users/<user>/AppData/Local/Huawei/Emulator/deployed/<name>/*.qcow2`。在受限沙箱下会失败：

```
Emulator.exe: Could not create '.../cache.img.qcow2': Permission denied
Emulator.exe: -drive ... system.img.qcow2 ...: 拒绝访问。
```

需要以 full-access 权限运行。脚本会识别这个错误并给出提示。

另有一个反直觉之处：带足权限重跑后可能报 `this emulator instance is already running` —— 那是因为**上一次失败的启动其实已经把进程锁留下了**，此时用 `hdc list targets` 查，设备往往已经在启动中。`emu.sh` 用端口监听状态判断，不会撞这个坑。

---

## 四、判断设备在不在，不要信这三样

| 手段 | 为什么不能用 |
| --- | --- |
| `tasklist \| grep -i emulator` | Windows 侧**匹配不到**模拟器进程名，永远空 |
| `Emulator.exe -list -details` 的 `isRunning` | 设备在线、5555 端口在监听时它照样报 `"false"` |
| `Emulator.exe -list` 有无输出 | 不管实例在不在跑都会列出来 |

**可靠信号只有两个**：`hdc list targets` 里有目标串（设备可连）、`netstat` 里 `127.0.0.1:5555` 处于 `LISTENING`（进程还在）。

而且「可连」不等于「就绪」：刚启动时 `uitest dumpLayout` 会直接报 `[Fail]ExecuteCommand need connect-key? please confirm a device by help info`。要能成功执行一条 `hdc shell "echo ok"` 才算真正可用 —— `emu.sh` 的 `wait_online` 就是按这个判定。

---


## 五、截图

```bash
bash scripts/emu.sh cap docs/screenshots/x.jpeg
```

为什么不直接 `hdc file recv`：**实测它对 JPEG 大文件会挂住不返回**（两次都超 120 秒，`timeout` 也不生效，只能杀 job）。脚本走 `hdc shell "base64 -w 0 /data/local/tmp/cap.jpeg"` 取回再本地 `base64 -d`，稳定。

另有两个细节：

- `snapshot_display -f` 的文件后缀**必须是 `.jpeg`**，写 `.png` 直接报 `error: fileName ... invalid, suffix must be .jpeg`
- `hdc file recv` 前若用绝对 POSIX 路径（`/n/...`），在 Git Bash 下会被拼成 `<盘符>:\<工程目录>\/n/...`。用相对文件名，或先 `cd` 到目标目录
- **文件名每次换新**：`hdc file recv` 遇到已存在的目标会复用旧文件，拍十次拿到同一张图

截图备选：`hdc shell uitest screenCap -p /data/local/tmp/x.png`（这个支持 `.png`）。

---

## 六、控件树取坐标：不知道该点哪个、点不准怎么办

截图目测坐标有两个老问题：**图标按钮不知道是干什么的**，**点下去经常没命中** —— 点色块要落进 56×56 的圆才算命中（点标题行无效），Toggle 还会偶发第一次点不中且不报错。`uitest dumpLayout` 给每个节点带 `bounds`，那是设备像素，取中心就精准。

```bash
bash scripts/emu.sh tree                  # 这一屏可点 / 有字的控件，带序号
bash scripts/emu.sh tree --all            # 连没字的节点一起列
bash scripts/emu.sh tree --keys           # 打印 attributes 里实际存在的字段名
bash scripts/emu.sh tap 3                 # 点 tree 里的第 3 项
bash scripts/emu.sh tap-text 书架          # 按文字找，点它的中心
bash scripts/emu.sh tap-seq 搜索 3 顶部 · 5          # 一次连点多个
bash scripts/emu.sh tap-seq --one-shot 顶部 3 4     # 只取一次树、用同一屏坐标连点
bash scripts/emu.sh route play 进书源管理            # 回放录过的路径
```

输出形如（最后一列 `C` 表示节点自己 `clickable`）：

```
可点/有字节点 12 个（共 87 个带 bounds 的节点）
  0  Text           书架                        [40,220][300,300]
  1  Button         -                           [1090,2400][1260,2560]  C
```

命中节点本身不可点时，脚本**沿父链上溯**找第一个可点的祖先再取中心 —— 点 `Text` 的父 `Button`，而不是硬点文字本身。

几个取舍都是踩出来的：

- **点完自动复验**：`tap` / `tap-text` 点下后等 `SETTLE`（默认 0.8 秒）再取一棵树，对比前后文字多集，打印「精确命中已消失 / 仍在」以及新出现、消失的文字。因为「点了」和「生效了」是两件事，靠截图对比像素容易把旧帧当成结果。
- **重名不猜**：同一文字命中多处时打印候选并以退出码 4 结束，要求 `--occurrence N` 或改用序号。猜一个点下去，验证记录就失去意义。
- **`tree --keys` 是校准工具**：`dumpLayout` 的属性名在不同组件上并不一致 —— 实测菜单里的图标按钮连 `text` / `description` 都不暴露，字段对不上时先看真实字段名，别靠猜。
- **坐标是设备像素，不是 vp**：密度 3.5 时 1vp = 3.5px。`--settle` 太短会拍到旧帧，太长会错过过渡态。

三个最容易错用掉的口径：

- **`tree --all` 的序号不能用于 `tap`**：`--all` 输出的是全部有 bounds 的节点（实测书架页 168 个），`tap` / `tap-seq` 的序号只数「可点 / 有字」那份清单（同一屏 33 个）。两套序号对不上。
- **序号只对当前屏有效**：底栏那些只有图标的 tab 在树里没有 `text`（无法用文字找），只能记序号；但书架上多一本书、页面多一行，序号就错位。路径里优先记文字，序号只作补充。
- **点任何控件都没反应时，先怀疑 App 实例卡死**：两次 `dumpLayout` 的 md5 一模一样、点底栏也不变、但进程还在 —— 这不是 dump 冻住，是 App 卡了；`aa force-stop` 再 `aa start` 即恢复。

脚本里**所有交给 python 的路径都过一层 `to_native`**（内部 `cygpath -w`）：本脚本跑在 Git Bash，`/n/...` 传给 Windows 版 python 会被当作 `N:\n\...`，报 `can't open file`。自己往脚本里加新调用时也要走这一层。

---

## 七、页面导航：先认区域，再点控件

上机走查用固定顺序，别一上来就全局搜控件：

1. `emu.sh status` 看在线与密度；`tree` 看当前屏有哪些可点项
2. 冷停再起，保证从首屏开始：`hdc shell aa force-stop io.legado.harmonyshell` → `hdc shell aa start -a EntryAbility -b io.legado.harmonyshell`
3. 每跳一层先 `tree` 认这一屏的控件，再用 `tap-text` / `tap` 走，**不靠记住的像素坐标**
4. 点完看脚本打印的「已消失 / 仍在」与新增文字，确认真的换了页面，再继续下一层

本工程当前只有五个顶层 tab（首页 / 书架 / 发现 / 订阅 / 我的，`pages/Index.ets` 里的 `Tabs(barPosition: End)`），**没有页面栈**。逐页路标等真正独占模拟器走一遍再补 —— 凭记忆写出来的地图比没有更糟。

---

## 八、录制与回放：一条路径只摸一次

路径探索真正贵的不是「点中一次」，是「每次都从头摸」。点准了以后把那一串步骤记下来，下次直接重走：

```bash
bash scripts/emu.sh tap-text 我的 --record 进书源管理        # 记第 1 步
bash scripts/emu.sh tap-text 书源管理 --record 进书源管理    # 追加第 2 步
bash scripts/emu.sh route show 进书源管理                   # 看记了什么
bash scripts/emu.sh route play 进书源管理                   # 逐步重走
bash scripts/emu.sh route list                              # 有哪些路径
bash scripts/emu.sh route check 进书源管理                   # 查格式
bash scripts/emu.sh route rm 进书源管理                      # 删掉
```

- 路径文件落在 `tmp/routes/<名字>.json`（`tmp/` 已被 `.gitignore` 忽略），契约是 `{"version":1,"steps":[{"label":"…"}],"updated":"…"}`。**优先记文字**：序号随屏幕内容错位，文字回放才稳。
- 回放中途某一步的目标不在当前屏，就地停下并打印这一屏可点的清单 —— 一眼看出是被弹窗挡住还是本来就走错了层。
- 回放同样**要持锁**：它会点设备。
- 回放读步骤文件前先 `tr -d '\r'`：Windows 版 python 的输出以 `\r\n` 结尾，`read` 会把 `\r` 当成目标文字的一部分，于是每步都报断。

---


## 九、装包

```bash
HDC="/d/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe"

# 正确：先 cd 到 HAP 目录，用相对文件名
cd entry/build/default/outputs/default
"$HDC" install -r entry-default-unsigned.hap

# 也可以
"$HDC" file install -r entry-default-unsigned.hap /data/local/tmp/a.hap && \
  "$HDC" shell "bm install -r -p /data/local/tmp/a.hap"
```

**`hdc install -r N:/...` 这种正斜杠绝对路径会失败**，报 `Error opening file: no such file or directory, path:N:\HarmonyProjects\N:/...`（hdc 自己拼了前缀）。必须 `cd` 到目录后用相对文件名。

本工程 HAP 未签名，**模拟器可以直接装**（实测成功）；真机不行，需要签名配置。

启动：

```bash
"$HDC" shell "aa force-stop io.legado.harmonyshell"
"$HDC" shell "aa start -a EntryAbility -b io.legado.harmonyshell"
```

---

## 十、构建

```bash
bash scripts/build.sh          # debug
bash scripts/build.sh release  # release
```

产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`。

**构建必须在 full-access 下跑**（hvigor 写 `~/.hvigor` 缓存并让 pnpm 建符号链接，workspace-write 下 EPERM）。四个必需环境变量已固化进 `scripts/build.sh`，缺任何一条都会在奇怪的地方失败。完整踩坑见 [BUILD.md](BUILD.md)。

`hvigor ENOENT` 多半不是真的缺文件，而是 spawn 被沙箱拒绝后吞成的假错误。增量编译会 UP-TO-DATE 蒙混，`touch` 目标文件可强制重编。

---

## 十一、常用设备命令速查

```bash
HDC="/d/Program Files/Huawei/DevEco Studio/sdk/default/openharmony/toolchains/hdc.exe"

"$HDC" list targets                                          # 有哪些设备
"$HDC" shell "hidumper -s DisplayManagerService -a -a"        # 密度/视口
"$HDC" shell "uitest dumpLayout -p /data/local/tmp/x.json"    # 组件树
"$HDC" shell "uitest uiInput click 640 1500"                  # 点击（不是 uinput）
"$HDC" shell "snapshot_display -f /data/local/tmp/cap.jpeg"   # 截图（必须 .jpeg）
"$HDC" shell "ps -A | grep harmonyshell"                      # 进程在不在
```

`uitest uiInput click X Y` 是点击命令，**不是 `uinput`**（后者无效）。

本工程偏好文件（如果以后用到）会在 `/data/app/el2/100/base/io.legado.harmonyshell/haps/entry/preferences/`，模拟器上没有 `run-as`，改单个键用 `sed` 就地改后 `cp` 覆盖（新建文件会 `Permission denied`）。


---

## 十二、先验「这一步真的发生了」，再验结果对不对

回弹、过渡、翻页这类验收，最容易出的错不是「判断错了」，而是**操作压根没发生**，然后拿两次一样的截图去比，得出「没看到效果」的假结论。

上游 Legado 的渲染基线（`docs/dev/track-c3-reader-parity-baseline.md`）有一条硬规矩：

> 脚本在前进操作后停留并截图；若起点与前进页的差异像素不足 1%，立即失败，避免「前进/后退未发生却因终点相同而误报通过」。

### 12.1 本项目当前有什么

`scripts/emu.sh`（597 行）**没有** `shot` / `diff` / `--pixels`；母本（阅读器工程，648 行）有。所以本项目现在能用的证据只有三类：

| 证据 | 命令 | 回答什么 |
| --- | --- | --- |
| 控件树前后对比 | `emu.sh tap` / `tap-text` 自动打印「精确命中已消失 / 仍在 / 新增文字」 | 这一下点中了没有、页面换没换 |
| 两张截图 | `emu.sh cap a.jpeg` → 操作 → `emu.sh cap b.jpeg` | 画面动没动（要自己比对） |
| 进程与日志 | `hdc shell ps -A \| grep harmonyshell`、`hdc shell hilog` | 应用是否崩溃、是否卡死 |

### 12.2 没有差分命令时怎么做

```bash
bash scripts/emu.sh cap tmp/shots/before.jpeg
# ……做点什么……
bash scripts/emu.sh cap tmp/shots/after.jpeg
# 用任意图像差分工具比较两张：灰度差 > 16 的像素占比 > 0.05% 才算「画面变了」
```

三个阈值要点（数值来历见 12.3）：

- **灰度差阈值 16**：滤掉 JPEG 压缩噪点；低于 16 的差异不算。
- **变化面积阈值 0.05%**：局部操作（切一个标签、勾一个开关）变化区域可能只占屏幕千分之几，用 1% 会把「真的点中了」误判成「没点中」。
- **同屏连拍应当是 0**：`snapshot_display` 是确定性的。如果同一屏连拍两张就有大面积差异，说明画面在动（动画、加载、光标），这次比对不成立。

### 12.3 阈值与两条基线（母本实测，2026-11-22，1280×2832）

- **同屏连拍两张**：`DIFF 像素 0 = 0.000%` —— 确定性，0 就是 0。
- **点「本地 2」标签**：`37.274%`，有变化。
- **再点一次同一个已选中的标签**：`0.000%` —— 这正是要抓的「点了等于没点」。

**这三条未在本项目复测**：本项目脚本没有 `diff`，也没有在同一台设备上重跑过这三组。引用时按「母本实测」写，不按「本项目已验证」写。

### 12.4 别拿它代替判断

差分只回答「变没变」，不回答「变得对不对」。页面跳到别处也是变。变化对不对，仍然要回到控件树、回到任务书的验收判据、回到截图本身。

---

## 十三、版本与环境核对

做任何上机结论之前，先核这三层版本。**声明版本不等于运行版本**，本项目现在就处于「声明 20、跑在 26」的状态。

### 13.1 三个数

| 层 | 当前实测值 | 怎么查 |
| --- | --- | --- |
| SDK | `apiVersion: "26"` / `HarmonyOS 26.0.0` / `26.0.0.105` | 读 `D:/Program Files/Huawei/DevEco Studio/sdk/default/sdk-pkg.json` |
| 模拟器 | `OpenHarmony-7.0.0.105` / `const.ohos.apiversion = 26` | `hdc shell param get const.ohos.apiversion`、`hdc shell param get const.ohos.fullname` |
| 项目声明 | `compatibleSdkVersion: "6.0.0(20)"` / `targetSdkVersion: "6.0.0(20)"` | `build-profile.json5:6-7` |

### 13.2 这意味着什么

- 编译用的是 API 26 的 SDK，不是 20。`@since 6.1.0(23)` 的 HDS 接口在这套组合下**只报 WARN、不报 ERROR**（T9 实测）。
- `compatibleSdkVersion` 是**最低支持声明**，不是编译版本。声明 20 但用了 21+ 的接口，在真 20 设备上会崩——而本项目 `canIUse(` 只有 1 处（`data/PdfRepository.ets:23`，判的还是 PDF 能力不是 API 版本）。
- 把基线提到 26 是**两行改动 + 一次重编**（环境已就位），代价在产品和验证：不再支持 HarmonyOS 6 及以下设备，且要全量回归。**这是产品决策，未做，不在本文范围内。**

### 13.3 核对命令

```bash
python -c "import json,io;d=json.load(io.open('D:/Program Files/Huawei/DevEco Studio/sdk/default/sdk-pkg.json',encoding='utf-8'));print(d['data']['apiVersion'], d['data']['displayName'])"
hdc shell param get const.ohos.apiversion
hdc shell param get const.ohos.fullname
```

### 13.4 未验

`targetSdkVersion` 26 的**强制行为变更清单**（32vp 触摸目标、沉浸光感 scope 等）本地没有 Release Notes 可查，未经逐条验证。任何人要写「升到 7.0 只有两行」时，必须同时写「行为门未验」。

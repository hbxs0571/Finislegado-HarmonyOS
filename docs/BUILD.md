# 构建说明

> 实测时间：2026-11-21 15:20–15:27（Asia/Shanghai）
> 结论：**这个工程能编过，产出未签名 HAP。** 这是本项目第一次真正构建通过。

---

## 一、现在能编出什么

```text
entry/build/default/outputs/default/entry-default-unsigned.hap   22,711 字节
```

`BUILD SUCCESSFUL`，33 个任务。产物是**未签名** HAP——没有配签名，所以只能证明「代码能编译、能打包」，不能上机安装。上机要另配签名证书。

现在工程里只有一屏占位界面（`entry/src/main/ets/pages/Index.ets`），**还没有接任何后端**。这个 HAP 证明的是工具链通，不是功能通。

---

## 二、怎么编

```bash
bash scripts/build.sh          # debug
bash scripts/build.sh release  # release
```

脚本里那 4 个环境变量不是可有可无的封装，每一条都对应一次实测失败：

| 变量 | 值 | 不设会怎样 |
| --- | --- | --- |
| `DEVECO_SDK_HOME` | `D:/Program Files/Huawei/DevEco Studio/sdk` | `00303217 Configuration Error: Invalid value of 'DEVECO_SDK_HOME'` |
| `PATH` += `.../DevEco Studio/jbr/bin` | 同上 | `00308018 Unknown Error: spawn java ENOENT`（打包 HAP 阶段才报，前面 29 个任务全过） |
| `npm_config_registry` | `https://repo.harmonyos.com/npm/` | pnpm 去 `registry.npmjs.org` 拉 `@ohos/hvigor-ohos-plugin` 得 **404** |
| `npm_config_@ohos:registry` | 同上 | `00303137` 报「用户目录没有 npmrc」。设了这两个变量，hvigor 的 `checkNpmConfig()` 直接 return，不再检查 npmrc 文件 |

`npm_config_@ohos:registry` 这个名字带冒号，bash 的 `export` 不接受，必须用 `env "npm_config_@ohos:registry=..."` 前缀形式传。

---

## 三、沙箱

**构建必须在 `danger-full-access` 下跑。** 在 `workspace-write` 下会撞两个与权限无关的硬墙：

| 现象 | 原因 |
| --- | --- |
| `EPERM: operation not permitted, mkdir 'C:\Users\<用户名>\.hvigor\project_caches\<hash>\workspace'` | hvigor 的缓存目录固定在用户目录，工作区沙箱不许写 |
| `EPERM: operation not permitted, symlink 'D:\...\hvigor-ohos-plugin' -> '...\node_modules\@ohos\hvigor-ohos-plugin'` | pnpm 装依赖靠符号链接，沙箱不允许建 |

试过并**失败**的绕法（记下来省得再试）：
- 设 `HVIGOR_USER_HOME` 指向工程内 → 缓存能进去，但 pnpm 要在新目录重装一遍，撞 404
- 复制已有 workspace 到目标 hash 槽位 → hvigor 仍要重建符号链接，EPERM
- `npm_config_node_linker=hoisted` → pnpm 对 `file:` 依赖仍走符号链接
- 预置 `node_modules` 实体（`cp -r` 而非软链）→ hvigor 判定依赖未装，重来

---

## 四、踩过的坑与结论

| 坑 | 结论 |
| --- | --- |
| `ohpm install --all` | **这个参数不存在**。正确写法是 `ohpm install`（本项目 `AGENTS.md` 第五节已订正） |
| `hvigorw` 在哪 | 工程根目录没有 `hvigorw` 脚本，直接用 `D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat` |
| `@ohos/hvigor-ohos-plugin` 从哪来 | 只在 `https://repo.harmonyos.com/npm/` 有（实测 200）；`repo.huaweicloud.com/repository/npm/` 是 **404** |
| 用户目录没有 npmrc | 实测 `C:\Users\<用户名>` 下 npmrc 计数 **0**。不要去创建它——用上面两个环境变量绕过检查 |
| SDK 版本 | 装的 SDK 是 **HarmonyOS 26.0.0（API 26）**，但工程 `compatibleSdkVersion` 写的是 `6.0.0(20)`，能编过。基线是否要跟 SDK 对齐，等有后端了再定 |
| `.hvigor/` 与 `.build/` | 都是构建缓存，已加进 `.gitignore`。工程源码本体只有 1.9 MB 里的 `entry/`(523K) + `docs/`(112K) + 配置 |

---

## 五、本文没验的

- **没上机**。没有签名，也没有连设备/模拟器。`hdc` 与模拟器镜像的状态未查。
- **没验 API 20 与 API 26 的行为差异**。工程声明 `6.0.0(20)`，SDK 是 26.0.0，编译通过不代表运行时一致。
- **没接后端**。HAR 模块还没建，SEAM.md 的「能拆」结论仍未经过编译验证。
- ~~release 构建没跑过~~ → **已实测**（2026-11-21 15:31）：`bash scripts/build.sh release` BUILD SUCCESSFUL，33 任务 / 22 执行。产物同为未签名 HAP。

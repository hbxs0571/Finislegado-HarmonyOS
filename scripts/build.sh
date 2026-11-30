#!/usr/bin/env bash
# 构建 Finislegado-HarmonyOS（末页）的 HAP。
#
# 这个脚本不是「自动化封装」，它记录的是一组实测出来的必要环境变量：
# 缺任何一条，构建都会在奇怪的地方失败（见 docs/BUILD.md 的「踩过的坑」）。
#
# 用法：
#   bash scripts/build.sh            # debug 构建
#   bash scripts/build.sh release    # release 构建
#
# 注意：hvigor 会写 ~/.hvigor 缓存并让 pnpm 建符号链接，
# 因此在 DSH 的 workspace-write 沙箱下会被拒（EPERM）。
# 需要 danger-full-access 才能跑通。

set -euo pipefail

MODE="${1:-debug}"
DEVECO="/d/Program Files/Huawei/DevEco Studio"
PROJECT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# 1) SDK 路径。不设会报 00303217 Invalid value of 'DEVECO_SDK_HOME'
export DEVECO_SDK_HOME="${DEVECO}/sdk"

# 2) JDK。打包 HAP 阶段要 spawn java，不在 PATH 里会报 00308018 spawn java ENOENT
export PATH="${DEVECO}/jbr/bin:${PATH}"

# 3) npm 缓存放工程内，不污染用户目录
export npm_config_cache="${PROJECT}/.build/npm-cache"

# 4) @ohos 系列包只在 repo.harmonyos.com，公共 npm 源没有（会 404）。
#    同时设这两个变量可让 hvigor 跳过「用户目录必须有 npmrc」的检查（00303137）。
export npm_config_registry="https://repo.harmonyos.com/npm/"
# 变量名带冒号，bash 的 export 不接受，必须走 env

cd "${PROJECT}"
exec env "npm_config_@ohos:registry=https://repo.harmonyos.com/npm/" \
  "${DEVECO}/tools/hvigor/bin/hvigorw.bat" assembleHap \
  -p product=default \
  -p buildMode="${MODE}" \
  --no-daemon

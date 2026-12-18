#!/usr/bin/env bash
set -euo pipefail
# RCA 挂载的 /data 可能不属于镜像里的 neronet(1000)：以 root 运行上游入口，
# 避免官方入口对 uid 1000 的写权限检查失败（上游入口不会自己切换用户）。
exec /usr/local/bin/neronet-entrypoint "$@"

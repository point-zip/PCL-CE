#!/usr/bin/env bash
# 仅限本 fork：把 Windows 产物打成单个 exe（框架依赖，目标机需要安装 .NET 运行时）。
#
# 开关通过环境变量 PCL_SINGLEFILE=1 传给 MSBuild，由 Directory.Build.targets 消费，
# 这样就不需要改动上游的 PCL.Launcher.csproj、scripts/publish.sh 与 scripts/verify-artifact.sh。
#
# 用法：scripts/publish-singlefile.sh [win-x64|win-arm64] [configuration] [output-root]
set -euo pipefail

RID="${1:-win-x64}"
CONFIG="${2:-Release}"
OUT_ROOT="${3:-dist}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DOTNET="${DOTNET:-$HOME/.dotnet/dotnet}"

case "$RID" in
  win-x64) PLATFORM=x64 ;;
  win-arm64) PLATFORM=ARM64 ;;
  *) echo "[singlefile] 单文件发布仅支持 Windows RID，收到：$RID" >&2; exit 2 ;;
esac

if [ "${OUT_ROOT#/}" != "$OUT_ROOT" ]; then
  OUT="$OUT_ROOT/$RID"
else
  OUT="$ROOT/$OUT_ROOT/$RID"
fi
rm -rf "$OUT"
mkdir -p "$OUT"

PCL_SINGLEFILE=1 "$DOTNET" publish "$ROOT/PCL.Launcher/PCL.Launcher.csproj" \
  -c "$CONFIG" -r "$RID" -p:Platform="$PLATFORM" \
  --no-self-contained -o "$OUT"

find "$OUT" -name '*.pdb' -delete

# 严格校验：发布目录里必须恰好只有一个 PCL.Launcher.exe，否则说明单文件没有真正生效。
shopt -s nullglob
entries=("$OUT"/*)
if [ "${#entries[@]}" -ne 1 ] || [ ! -f "${entries[0]}" ] \
  || [ "$(basename "${entries[0]}")" != "PCL.Launcher.exe" ]; then
  echo "[singlefile] 期望产物只有一个 PCL.Launcher.exe，实际为：" >&2
  if [ "${#entries[@]}" -eq 0 ]; then
    echo "  (空目录)" >&2
  else
    printf '  %s\n' "$(basename "${entries[@]}")" >&2
  fi
  exit 1
fi

echo "published single file: $OUT/PCL.Launcher.exe ($(du -h "$OUT/PCL.Launcher.exe" | cut -f1))"

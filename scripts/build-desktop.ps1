<#
.SYNOPSIS
    Windows 桌面客户端（Electron + Vue3 + WebRTC）二开打包脚本
.DESCRIPTION
    1. 检查 Node.js (>=20) 与 pnpm 环境
    2. 检查 repos/billd-desk 与 generated/client-endpoints.json 是否就绪
    3. 自动安装依赖并执行桌面端打包（输出安装包到 repos/billd-desk/release 或 dist）
.EXAMPLE
    .\scripts\build-desktop.ps1
.EXAMPLE
    # 仅检查环境与配置，不实际触发构建
    .\scripts\build-desktop.ps1 -CheckOnly
#>

[CmdletBinding()]
param(
    [switch]$CheckOnly,
    [switch]$SkipInstall
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RootDir = Split-Path -Parent $PSScriptRoot
$ClientRepo = Join-Path $RootDir "repos\billd-desk"
$EndpointsFile = Join-Path $RootDir "generated\client-endpoints.json"

Write-Host "=== BilldDesk Windows 桌面客户端构建前检查 ===" -ForegroundColor Cyan

$nodeCmd = Get-Command node -ErrorAction SilentlyContinue
if (-not $nodeCmd) {
    throw "未检测到 Node.js！请安装 Node.js 20 LTS（https://nodejs.org/）后重新打开终端运行。"
}
$nodeVer = (node -v).Trim()
Write-Host "[OK] Node.js: $nodeVer" -ForegroundColor Green

$pnpmCmd = Get-Command pnpm -ErrorAction SilentlyContinue
if (-not $pnpmCmd) {
    Write-Host "[WARN] 未检测到 pnpm，尝试通过 corepack 启用..." -ForegroundColor Yellow
    corepack enable
    corepack prepare pnpm@latest --activate
}
Write-Host "[OK] pnpm: $((pnpm -v).Trim())" -ForegroundColor Green

if (-not (Test-Path (Join-Path $ClientRepo "package.json"))) {
    throw "未找到 $ClientRepo\package.json，请先运行 .\scripts\init-repos.ps1 拉取源码。"
}
Write-Host "[OK] 客户端源码就绪: $ClientRepo" -ForegroundColor Green

if (Test-Path $EndpointsFile) {
    Write-Host "[INFO] 请确认已将以下自建服务地址与 TURN 凭据写入 repos\billd-desk 的配置（src/spec-config.ts 或 .env）：" -ForegroundColor Yellow
    Get-Content $EndpointsFile -Encoding UTF8 | Write-Host
}

if ($CheckOnly) {
    Write-Host "[OK] 检查完成（-CheckOnly 模式未执行构建）。" -ForegroundColor Green
    exit 0
}

Push-Location $ClientRepo
try {
    if (-not $SkipInstall) {
        Write-Host "[*] 安装依赖 (pnpm install)..." -ForegroundColor Cyan
        pnpm install
    }

    # 读取 package.json 自动探测打包脚本名（兼容上游脚本命名演进）
    $pkg = Get-Content "package.json" -Raw | ConvertFrom-Json
    $scripts = $pkg.scripts.PSObject.Properties.Name
    $buildScript = $null
    foreach ($candidate in @('build:win', 'build:electron', 'electron:build', 'build')) {
        if ($scripts -contains $candidate) {
            $buildScript = $candidate
            break
        }
    }

    if (-not $buildScript) {
        throw "在 package.json 中未找到可识别的桌面构建脚本，可用脚本：$($scripts -join ', ')"
    }

    Write-Host "[*] 执行桌面客户端打包: pnpm run $buildScript ..." -ForegroundColor Cyan
    pnpm run $buildScript
    Write-Host "[OK] 桌面客户端打包完成！请检查 $ClientRepo 下的 release / dist_electron / dist 目录。" -ForegroundColor Green
} finally {
    Pop-Location
}

<#
.SYNOPSIS
    一键拉取或更新 BilldDesk 全栈开源仓库（MIT 协议）
.EXAMPLE
    .\scripts\init-repos.ps1
.EXAMPLE
    # 包含 Flutter 移动端仓库，并使用国内 GitHub 镜像加速
    .\scripts\init-repos.ps1 -IncludeMobile -MirrorPrefix "https://gh-proxy.com/"
#>

[CmdletBinding()]
param(
    [switch]$IncludeMobile,
    [string]$MirrorPrefix = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RootDir = Split-Path -Parent $PSScriptRoot
$ReposDir = Join-Path $RootDir "repos"

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    throw "未检测到 git，请先安装 Git。"
}

if (-not (Test-Path $ReposDir)) {
    New-Item -ItemType Directory -Path $ReposDir -Force | Out-Null
}

$repos = @(
    @{ Name = "billd-desk";        Url = "https://github.com/galaxy-s10/billd-desk.git";        Desc = "桌面客户端 (Electron+Vue3) & Web 远控端" },
    @{ Name = "billd-desk-server"; Url = "https://github.com/galaxy-s10/billd-desk-server.git"; Desc = "信令与业务服务端 (Node+Koa2+TS)" },
    @{ Name = "billd-desk-admin";  Url = "https://github.com/galaxy-s10/billd-desk-admin.git";  Desc = "Web 管理后台 (Vue3+NaiveUI)" }
)

if ($IncludeMobile) {
    $repos += @{ Name = "billd-desk-flutter"; Url = "https://github.com/galaxy-s10/billd-desk-flutter.git"; Desc = "移动端 App (Flutter3+WebRTC)" }
}

foreach ($r in $repos) {
    $target = Join-Path $ReposDir $r.Name
    $cloneUrl = if ([string]::IsNullOrWhiteSpace($MirrorPrefix)) { $r.Url } else { "$($MirrorPrefix.TrimEnd('/'))/$($r.Url)" }

    Write-Host ""
    Write-Host "[*] 处理仓库: $($r.Name) - $($r.Desc)" -ForegroundColor Cyan
    if (Test-Path (Join-Path $target ".git")) {
        Write-Host "    已存在，执行 git pull --ff-only ..." -ForegroundColor Yellow
        git -C $target pull --ff-only
    } else {
        Write-Host "    正在克隆 $cloneUrl ..." -ForegroundColor Green
        git clone --depth 1 $cloneUrl $target
    }
}

Write-Host ""
Write-Host "[OK] 全部仓库已就绪：$ReposDir" -ForegroundColor Green
Write-Host "下一步：" -ForegroundColor Cyan
Write-Host "  1. 复制 .env.example 为 .env 并填好你的域名/公网IP/密码"
Write-Host "  2. 运行 .\scripts\sync-config.ps1 自动生成 Coturn 与后端/前端配置"

<#
.SYNOPSIS
    读取根目录 .env，一键同步生成 Coturn 配置、WebRTC ICE 配置与后端 Secret 参考文件
.EXAMPLE
    .\scripts\sync-config.ps1
#>

[CmdletBinding()]
param(
    [string]$EnvFile = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RootDir = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($EnvFile)) {
    $EnvFile = Join-Path $RootDir ".env"
}

if (-not (Test-Path $EnvFile)) {
    $example = Join-Path $RootDir ".env.example"
    Copy-Item $example $EnvFile
    Write-Host "[WARN] 未找到 .env，已从 .env.example 复制生成，请核对其中域名与公网 IP。" -ForegroundColor Yellow
}

# 解析 .env（忽略注释和空行）
$envMap = @{}
foreach ($line in Get-Content $EnvFile -Encoding UTF8) {
    $trimmed = $line.Trim()
    if ([string]::IsNullOrWhiteSpace($trimmed) -or $trimmed.StartsWith('#')) { continue }
    $idx = $trimmed.IndexOf('=')
    if ($idx -gt 0) {
        $k = $trimmed.Substring(0, $idx).Trim()
        $v = $trimmed.Substring($idx + 1).Trim().Trim('"').Trim("'")
        $envMap[$k] = $v
    }
}

function Get-EnvVal([string]$Key, [string]$Default = '') {
    if ($envMap.ContainsKey($Key) -and -not [string]::IsNullOrWhiteSpace($envMap[$Key])) {
        return $envMap[$Key]
    }
    return $Default
}

$publicIp   = Get-EnvVal 'PUBLIC_IP' '127.0.0.1'
$apiDomain  = Get-EnvVal 'API_DOMAIN' 'api-desk.example.com'
$webDomain  = Get-EnvVal 'WEB_DOMAIN' 'desk.example.com'
$adminDomain= Get-EnvVal 'ADMIN_DOMAIN' 'admin-desk.example.com'
$serverPort = Get-EnvVal 'SERVER_PORT' '4300'
$mysqlDb    = Get-EnvVal 'MYSQL_DATABASE' 'billd_desk'
$mysqlUser  = Get-EnvVal 'MYSQL_USER' 'billd'
$mysqlPwd   = Get-EnvVal 'MYSQL_PASSWORD' 'billd123456'
$mysqlRoot  = Get-EnvVal 'MYSQL_ROOT_PASSWORD' 'root123456'
$redisPwd   = Get-EnvVal 'REDIS_PASSWORD' ''
$jwtSecret  = Get-EnvVal 'JWT_SECRET' 'change-me-jwt-secret'
$turnPort   = Get-EnvVal 'TURN_PORT' '3478'
$turnTls    = Get-EnvVal 'TURN_TLS_PORT' '5349'
$turnMin    = Get-EnvVal 'TURN_MIN_PORT' '49152'
$turnMax    = Get-EnvVal 'TURN_MAX_PORT' '49352'
$turnUser   = Get-EnvVal 'TURN_USER' 'billd'
$turnPwd    = Get-EnvVal 'TURN_PASSWORD' 'billd123456'
$turnRealm  = Get-EnvVal 'TURN_REALM' $webDomain

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# 1. 渲染 server/coturn/turnserver.conf
$turnTpl = Join-Path $RootDir "server\coturn\turnserver.conf.template"
$turnOut = Join-Path $RootDir "server\coturn\turnserver.conf"
$turnContent = [System.IO.File]::ReadAllText($turnTpl)
$turnContent = $turnContent.Replace('__TURN_PORT__', $turnPort)
$turnContent = $turnContent.Replace('__TURN_TLS_PORT__', $turnTls)
$turnContent = $turnContent.Replace('__PUBLIC_IP__', $publicIp)
$turnContent = $turnContent.Replace('__TURN_MIN_PORT__', $turnMin)
$turnContent = $turnContent.Replace('__TURN_MAX_PORT__', $turnMax)
$turnContent = $turnContent.Replace('__TURN_USER__', $turnUser)
$turnContent = $turnContent.Replace('__TURN_PASSWORD__', $turnPwd)
$turnContent = $turnContent.Replace('__TURN_REALM__', $turnRealm)
$turnContent = $turnContent -replace "`r`n", "`n"
[System.IO.File]::WriteAllText($turnOut, $turnContent, $utf8NoBom)
Write-Host "[OK] 已生成 Coturn 配置: $turnOut" -ForegroundColor Green

# 2. 生成前端 / 客户端 WebRTC ICE 配置与接口清单（generated/client-endpoints.json）
$genDir = Join-Path $RootDir "generated"
if (-not (Test-Path $genDir)) { New-Item -ItemType Directory -Path $genDir -Force | Out-Null }

$iceObj = [ordered]@{
    apiBaseUrl   = "https://$apiDomain"
    wsUrl        = "wss://$apiDomain"
    webClientUrl = "https://$webDomain"
    adminUrl     = "https://$adminDomain"
    iceServers   = @(
        [ordered]@{ urls = "stun:$publicIp`:$turnPort" },
        [ordered]@{
            urls       = "turn:$publicIp`:$turnPort"
            username   = $turnUser
            credential = $turnPwd
        }
    )
}
$icePath = Join-Path $genDir "client-endpoints.json"
[System.IO.File]::WriteAllText($icePath, (($iceObj | ConvertTo-Json -Depth 5) -replace "`r`n", "`n"), $utf8NoBom)
Write-Host "[OK] 已生成前端/客户端对接清单: $icePath" -ForegroundColor Green

# 3. 生成 billd-desk-server 生产与开发密钥参考（并自动检测是否可直接同步到已克隆的仓库）
$secretRef = @"
// 由 billd-desk-dev-kit/scripts/sync-config.ps1 根据 .env 自动生成
// 请核对 repos/billd-desk-server/src/secret/secret.example.ts 字段名后同步至 secret-prod.ts / secret-dev.ts

export const JWT_SECRET = '$jwtSecret';

export const MYSQL_CONFIG = {
  host: 'mysql',          // 本地直连开发时改为 '127.0.0.1'
  port: 3306,
  database: '$mysqlDb',
  username: '$mysqlUser',
  password: '$mysqlPwd',
  docker: {
    MYSQL_ROOT_PASSWORD: '$mysqlRoot',
  },
};

export const REDIS_CONFIG = {
  host: 'redis',          // 本地直连开发时改为 '127.0.0.1'
  port: 6379,
  password: '$redisPwd',
  database: 0,
};

export const PROJECT_PORT = $serverPort;
"@

$secretRefPath = Join-Path $genDir "server-secret.reference.ts"
[System.IO.File]::WriteAllText($secretRefPath, ($secretRef -replace "`r`n", "`n"), $utf8NoBom)
Write-Host "[OK] 已生成服务端 Secret 参考文件: $secretRefPath" -ForegroundColor Green

$repoSecretDir = Join-Path $RootDir "repos\billd-desk-server\src\secret"
if (Test-Path $repoSecretDir) {
    $prodTarget = Join-Path $repoSecretDir "secret-prod.ts"
    if (-not (Test-Path $prodTarget)) {
        Copy-Item $secretRefPath $prodTarget
        Write-Host "[OK] 检测到 billd-desk-server 仓库，已初始化: $prodTarget" -ForegroundColor Cyan
    } else {
        Write-Host "[INFO] $prodTarget 已存在，未覆盖（参考新值见 $secretRefPath）。" -ForegroundColor Yellow
    }
}

<#
.SYNOPSIS
  WDA Windows Kit 一键启动

.DESCRIPTION
  依次做五件事：定位 SideTap 目录、查本机局域网 IP、检查依赖和端口、
  挂开发者镜像、起 phone-harness 和 mcp-proxy 两个窗口，最后打印 MCP 地址。

.PARAMETER SideTapDir
  SideTap 克隆下来的目录，phone-harness 在里面。
  不填的话会去脚本上一级找 SideTap。

.PARAMETER Port
  mcp-proxy 监听的端口，默认 8081。

.PARAMETER IP
  手动指定本机局域网 IP。不填会自动查，查到多个时用第一个。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\scripts\start.ps1 -SideTapDir "C:\Tools\SideTap"

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\scripts\start.ps1 -SideTapDir "C:\Tools\SideTap" -Port 8082 -IP 192.168.5.18
#>

param(
    [string]$SideTapDir = "",
    [int]$Port = 8081,
    [string]$IP = ""
)

$ErrorActionPreference = "Stop"

function Step($m) { Write-Host "==> $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "    $m" -ForegroundColor Green }
function Warn($m) { Write-Host "    $m" -ForegroundColor Yellow }
function Die($m)  { Write-Host "    $m" -ForegroundColor Red; exit 1 }

# ---------- 1. 定位 SideTap ----------
Step "定位 SideTap 目录"
if ([string]::IsNullOrWhiteSpace($SideTapDir)) {
    $guess = Join-Path (Split-Path $PSScriptRoot -Parent) "SideTap"
    if (Test-Path $guess) { $SideTapDir = (Resolve-Path $guess).Path }
    else { Die "没找到 SideTap，用 -SideTapDir 指定，例如 -SideTapDir `"C:\Tools\SideTap`"" }
}
if (-not (Test-Path $SideTapDir)) { Die "目录不存在：$SideTapDir" }

$harness = Get-ChildItem -Path $SideTapDir -Filter "phone-harness*" -ErrorAction SilentlyContinue |
           Select-Object -First 1
if (-not $harness) { Die "$SideTapDir 里没有 phone-harness，确认一下路径对不对" }
Ok $SideTapDir
Ok $harness.Name

# ---------- 2. 查 IP ----------
Step "查本机局域网 IP"
if ([string]::IsNullOrWhiteSpace($IP)) {
    $cands = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
             Where-Object {
                 $_.IPAddress -notlike "127.*" -and
                 $_.IPAddress -notlike "169.254.*" -and
                 $_.PrefixOrigin -ne "WellKnown"
             } |
             Select-Object -ExpandProperty IPAddress
    if (-not $cands) { Die "没有局域网 IP，检查 WiFi 或网线" }
    $IP = $cands[0]
    if ($cands.Count -gt 1) {
        Warn ("发现多个 IP：" + ($cands -join ", "))
        Warn "默认用 $IP，要换就加 -IP 参数"
    }
}
Ok "IP = $IP"

# ---------- 3. 检查依赖 ----------
Step "检查依赖"
$deps = [ordered]@{
    "ios.exe"             = "npm i -g go-ios --allow-scripts=go-ios"
    "pymobiledevice3.exe" = "pip install -U pymobiledevice3"
    "mcp-proxy.exe"       = "一般在 Python 的 Scripts 目录，把它加进 PATH"
}
$missing = @()
foreach ($k in $deps.Keys) {
    $cmd = Get-Command $k -ErrorAction SilentlyContinue
    if ($cmd) { Ok "$k -> $($cmd.Source)" }
    else {
        Warn "找不到 $k"
        Warn "  装法：$($deps[$k])"
        $missing += $k
    }
}
if ($missing -contains "ios.exe" -or $missing -contains "pymobiledevice3.exe") {
    Die "缺关键依赖，先装完再跑"
}
if ($missing -contains "mcp-proxy.exe") {
    Die "缺 mcp-proxy.exe，装上再跑"
}

# ---------- 4. 检查端口 ----------
Step "检查端口 $Port"
$busy = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
if ($busy) {
    Warn "端口 $Port 已被占用，PID：$($busy.OwningProcess)"
    Warn "先跑 scripts\stop.ps1，或者换个端口 -Port 8082"
    Die "端口占用，停在这里"
}
Ok "端口空闲"

# ---------- 5. 挂开发者镜像 ----------
Step "挂开发者镜像"
python -m pymobiledevice3 mounter auto-mount
if ($LASTEXITCODE -ne 0) {
    Warn "挂镜像失败，看上面报错"
    Warn "如果是 x509 certificate signed by unknown authority，是这台机器的根证书库旧，不是梯子的问题"
    Warn "继续往下跑，但后面很可能连不上手机"
}

# ---------- 6. 起两个服务 ----------
Step "起 phone-harness（新窗口）"
Start-Process powershell -ArgumentList @(
    "-NoExit", "-Command",
    "Set-Location '$SideTapDir'; & '$($harness.FullName)' up"
)

Start-Sleep -Seconds 5

Step "起 mcp-proxy（新窗口）"
Start-Process powershell -ArgumentList @(
    "-NoExit", "-Command",
    "mcp-proxy.exe --host 0.0.0.0 --port $Port --allowed-host ${IP}:${Port}"
)

Start-Sleep -Seconds 2

# ---------- 7. 收尾 ----------
Step "好了"
Write-Host ""
Write-Host "  MCP 地址：http://${IP}:${Port}/mcp" -ForegroundColor Magenta
Write-Host ""
Warn "把这个地址填进 MCP 客户端，传输方式选 streamable-http。"
Warn "拔插过数据线之后要重跑一次；IP 变了，地址也要跟着改。"
Warn "想关掉就跑 scripts\stop.ps1。"

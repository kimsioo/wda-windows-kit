<#
.SYNOPSIS
  停掉 phone-harness 和 mcp-proxy

.DESCRIPTION
  按进程名匹配，只动这两个，不碰别的东西。
  上次没关干净导致端口被占，跑这个就行。
#>

$targets = @("mcp-proxy", "phone-harness")

foreach ($t in $targets) {
    $procs = Get-Process -Name $t -ErrorAction SilentlyContinue
    if ($procs) {
        $procs | Stop-Process -Force
        Write-Host "已停：$t（$($procs.Count) 个进程）" -ForegroundColor Green
    } else {
        Write-Host "没在跑：$t" -ForegroundColor DarkGray
    }
}

Write-Host ""
Write-Host "如果端口还是被占，用这个看是谁占着：" -ForegroundColor Cyan
Write-Host "  Get-NetTCPConnection -LocalPort 8081 -State Listen | Select-Object OwningProcess"

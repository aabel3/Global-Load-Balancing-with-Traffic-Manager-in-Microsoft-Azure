<#
verify-traffic-routing.ps1
Azure global load balancing lab: client-side verification

Run in PowerShell on your local computer and again on the South-Africa VM. Checks:
  1. The Traffic Manager name resolves to an IP address
  2. The resolved IP accepts TCP connections on port 80
  3. The site answers with HTTP 200
  4. Which region answered (compare with the region you expect for this client)
  5. Both web servers in that region answer (round robin inside the region)

Usage:   .\verify-traffic-routing.ps1 <fqdn> [expected-region] [requests]
Example: .\verify-traffic-routing.ps1 <prefix>-tm.trafficmanager.net Canada 20

Each request opens a new connection (keep-alive off), because the load balancer chooses a
server per connection. The expected region is a word from the page text, such as Canada or Spain.

Written by: Avraham Abel
#>

param(
    [Parameter(Position = 0)][string]$Fqdn,
    [Parameter(Position = 1)][string]$Expected = '',
    [Parameter(Position = 2)][int]$Requests = 20
)

if (-not $Fqdn) {
    Write-Host "Usage: .\verify-traffic-routing.ps1 <fqdn> [expected-region] [requests]"
    exit 2
}

$script:Pass = 0
$script:Fail = 0

function Check {
    param([string]$Name, [bool]$Ok)
    if ($Ok) { Write-Host "[ OK ]   $Name"; $script:Pass++ }
    else     { Write-Host "[FAIL]   $Name"; $script:Fail++ }
}

# --- Splash screen ---------------------------------------------------------
Write-Host ('#' * 50)
Write-Host "  Azure Traffic Manager + Load Balancer - Verification"
Write-Host "  Target:   $Fqdn"
Write-Host "  Expected: $(if ($Expected) { $Expected } else { '(any)' })"
Write-Host "  Requests: $Requests"
Write-Host ('#' * 50)

# --- 1. DNS resolution -----------------------------------------------------
Write-Host "`n1. DNS resolution"
$dns = Resolve-DnsName -Name $Fqdn -Type A -ErrorAction SilentlyContinue
$ip  = ($dns | Where-Object { $_.Type -eq 'A' } | Select-Object -First 1).IPAddress
Check "$Fqdn resolves to an IP ($ip)" ([bool]$ip)

# --- 2. TCP connectivity ---------------------------------------------------
Write-Host "`n2. TCP connectivity on port 80"
$tcp = Test-NetConnection -ComputerName $Fqdn -Port 80 -WarningAction SilentlyContinue
Check "TCP 80 reachable on $Fqdn" ([bool]$tcp.TcpTestSucceeded)

# --- 3. HTTP response ------------------------------------------------------
Write-Host "`n3. HTTP response"
$status = 0
try {
    $status = (Invoke-WebRequest -Uri "http://$Fqdn" -UseBasicParsing -DisableKeepAlive -TimeoutSec 10).StatusCode
} catch { }
Check "HTTP GET returns 200 (got $status)" ($status -eq 200)

# --- 4 and 5. Region and server distribution -------------------------------
Write-Host "`n4. Sending $Requests requests"
$seen = @{}
for ($i = 1; $i -le $Requests; $i++) {
    try {
        $body = (Invoke-WebRequest -Uri "http://$Fqdn" -UseBasicParsing -DisableKeepAlive -TimeoutSec 10).Content
        if ($body -match 'hosted on ([\w-]+)') {
            $vm = $Matches[1]
            if ($seen.ContainsKey($vm)) { $seen[$vm]++ } else { $seen[$vm] = 1 }
        }
    } catch { }
}
$seen.GetEnumerator() | Sort-Object Name | ForEach-Object { Write-Host ("   {0,-20} {1} responses" -f $_.Name, $_.Value) }

Write-Host "`n5. Region and round robin"
Check "At least one server answered" ($seen.Count -ge 1)
if ($Expected) {
    $wrong = @($seen.Keys | Where-Object { $_ -notlike "*$Expected*" })
    Check "Only $Expected servers answered" ($seen.Count -ge 1 -and $wrong.Count -eq 0)
}
Check "Both servers in the region answered (round robin)" ($seen.Count -ge 2)

# --- Summary ---------------------------------------------------------------
Write-Host ""
Write-Host "Result: $script:Pass passed, $script:Fail failed"
exit $script:Fail

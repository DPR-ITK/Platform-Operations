<#
.SYNOPSIS
  Basic WSUS health check for connectivity and high-level status.

.DESCRIPTION
  - Tests TCP connectivity to WSUS (host/port)
  - Attempts WSUS API connection (requires WSUS Admin Console / API available)
  - Outputs a simple object and optionally writes JSON/CSV

.NOTES
  Default server/port set for your environment:
  MUSAHDC2SUS001:8530
#>

[CmdletBinding()]
param(
  [Parameter(Mandatory=$false)]
  [string]$WsusServer = "MUSAHDC2SUS001",

  [Parameter(Mandatory=$false)]
  [int]$Port = 8530,

  [Parameter(Mandatory=$false)]
  [string]$OutputPath = ".\Output",

  [Parameter(Mandatory=$false)]
  [switch]$ExportJson,

  [Parameter(Mandatory=$false)]
  [switch]$ExportCsv
)

function New-Result {
  param(
    [string]$Check,
    [string]$Status,
    [string]$Details
  )
  [pscustomobject]@{
    Time    = (Get-Date).ToString("s")
    Check   = $Check
    Status  = $Status
    Details = $Details
  }
}

$results = New-Object System.Collections.Generic.List[object]

# 1) TCP connectivity
try {
  $tcp = Test-NetConnection -ComputerName $WsusServer -Port $Port -WarningAction SilentlyContinue
  if ($tcp.TcpTestSucceeded) {
    $results.Add((New-Result -Check "TCP connectivity" -Status "PASS" -Details "$WsusServer`:$Port reachable"))
  } else {
    $results.Add((New-Result -Check "TCP connectivity" -Status "FAIL" -Details "$WsusServer`:$Port not reachable"))
  }
} catch {
  $results.Add((New-Result -Check "TCP connectivity" -Status "FAIL" -Details $_.Exception.Message))
}

# 2) WSUS API connectivity
# This requires the WSUS API assembly; on servers with WSUS console installed it usually works.
try {
  Add-Type -AssemblyName "Microsoft.UpdateServices.Administration" -ErrorAction Stop
  $wsus = [Microsoft.UpdateServices.Administration.AdminProxy]::GetUpdateServer($WsusServer, $false, $Port)

  # A few lightweight calls to prove the connection
  $subCount = ($wsus.GetSubscription()).GetType().Name
  $targetGroups = $wsus.GetComputerTargetGroups() | Measure-Object | Select-Object -ExpandProperty Count

  $results.Add((New-Result -Check "WSUS API connection" -Status "PASS" -Details "Connected. TargetGroups=$targetGroups"))
} catch {
  $results.Add((New-Result -Check "WSUS API connection" -Status "WARN" -Details "WSUS API not available or access denied. $($_.Exception.Message)"))
}

# 3) Disk space quick check (local machine running the script)
# Optional but useful when running on the WSUS server itself.
try {
  $systemDrive = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'" -ErrorAction Stop
  $freeGB = [math]::Round($systemDrive.FreeSpace / 1GB, 2)
  $sizeGB = [math]::Round($systemDrive.Size / 1GB, 2)
  $pctFree = [math]::Round(($systemDrive.FreeSpace / $systemDrive.Size) * 100, 2)

  $status = if ($pctFree -lt 10) { "FAIL" } elseif ($pctFree -lt 20) { "WARN" } else { "PASS" }
  $results.Add((New-Result -Check "Disk free (C:)" -Status $status -Details "Free=${freeGB}GB of ${sizeGB}GB (${pctFree}% free)"))
} catch {
  $results.Add((New-Result -Check "Disk free (C:)" -Status "WARN" -Details $_.Exception.Message))
}

# Output
$results | Format-Table -AutoSize

# Export
if ($ExportJson -or $ExportCsv) {
  if (-not (Test-Path $OutputPath)) {
    New-Item -ItemType Directory -Path $OutputPath | Out-Null
  }

  $stamp = (Get-Date).ToString("yyyyMMdd-HHmmss")
  if ($ExportJson) {
    $jsonFile = Join-Path $OutputPath "WsusHealth-$stamp.json"
    $results | ConvertTo-Json -Depth 5 | Out-File -FilePath $jsonFile -Encoding utf8
    Write-Host "JSON exported: $jsonFile"
  }
  if ($ExportCsv) {
    $csvFile = Join-Path $OutputPath "WsusHealth-$stamp.csv"
    $results | Export-Csv -Path $csvFile -NoTypeInformation -Encoding UTF8
    Write-Host "CSV exported: $csvFile"
  }
}

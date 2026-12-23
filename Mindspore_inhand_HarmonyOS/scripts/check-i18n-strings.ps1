$ErrorActionPreference = 'Stop'
$resources = Join-Path $PSScriptRoot '..\entry\src\main\resources'
$base = $null
foreach ($locale in 'base', 'zh_CN', 'en_US') {
  $path = Join-Path $resources "$locale\element\string.json"
  $strings = (Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json).string
  if (-not $strings) { throw "Empty string table: $path" }
  $values = @{}
  foreach ($entry in $strings) {
    $key = [string]$entry.name
    if (-not $key -or $values.ContainsKey($key)) { throw "Missing or duplicate key '$key' in $path" }
    $values[$key] = $entry.value
  }
  if ($locale -eq 'base') {
    $base = $values
    continue
  }
  $diff = Compare-Object -ReferenceObject @($base.Keys) -DifferenceObject @($values.Keys) -CaseSensitive
  if ($diff) { throw "String keys differ in $locale. Mismatches: $($diff.InputObject -join ', ')" }
  if ($locale -eq 'zh_CN') {
    foreach ($key in $base.Keys) {
      if ($values[$key] -cne $base[$key]) { throw "Fallback text differs from zh_CN for '$key'" }
    }
  }
}
Write-Host "Verified $($base.Count) string keys in base, zh_CN and en_US."

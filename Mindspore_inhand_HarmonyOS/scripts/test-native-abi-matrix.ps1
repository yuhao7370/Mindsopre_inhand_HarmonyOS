[CmdletBinding()]
param([switch]$PassThru)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$projectRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$profile = Get-Content -LiteralPath (Join-Path $projectRoot 'entry\build-profile.json5') -Raw
$abiSectionMatch = [regex]::Match($profile, '"abiFilters"\s*:\s*\[(?<abis>.*?)\]', [System.Text.RegularExpressions.RegexOptions]::Singleline)
if (-not $abiSectionMatch.Success) { throw 'Unable to read abiFilters from build-profile.json5' }
$abis = [regex]::Matches($abiSectionMatch.Groups['abis'].Value, '"([^"]+)"') | ForEach-Object { $_.Groups[1].Value }

if (-not $abis) { throw 'abiFilters list in build-profile.json5 is empty.' }
$expectedAbis = @('arm64-v8a', 'x86_64')
if (($abis -join ',') -cne ($expectedAbis -join ',')) {
  throw "abiFilters must be arm64-v8a,x86_64; got $($abis -join ',')"
}

foreach ($abi in $expectedAbis) {
  $mnnManifestName = if ($abi -ceq 'arm64-v8a') { 'MNN_BUILD_MANIFEST.json' } else { "MNN_BUILD_MANIFEST.$abi.json" }
  $xzManifestName = if ($abi -ceq 'arm64-v8a') { 'XZ_BUILD_MANIFEST.json' } else { "XZ_BUILD_MANIFEST.$abi.json" }
  $mnnManifestPath = Join-Path $projectRoot "entry\src\main\cpp\$mnnManifestName"
  $xzManifestPath = Join-Path $projectRoot "entry\src\main\cpp\translation_xz\$xzManifestName"
  $mnnPath = Join-Path $projectRoot "entry\libs\$abi\libMNN.so"
  $lzmaPath = Join-Path $projectRoot "entry\src\main\cpp\translation_xz\third_party\xz\lib\$abi\liblzma.a"
  $wrapperPath = Join-Path $projectRoot "entry\libs\$abi\libtranslation_archive.so"
  foreach ($path in @($mnnManifestPath, $xzManifestPath, $mnnPath, $lzmaPath, $wrapperPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
      throw "Missing native dependency for ${abi}: $path"
    }
  }
  $mnn = Get-Content -LiteralPath $mnnManifestPath -Raw | ConvertFrom-Json
  $xz = Get-Content -LiteralPath $xzManifestPath -Raw | ConvertFrom-Json
  if ($mnn.toolchain.abi -cne $abi -or $xz.toolchain.abi -cne $abi) { throw "Manifest ABI mismatch: $abi" }
  if ((Get-FileHash -LiteralPath $mnnPath -Algorithm SHA256).Hash -cne $mnn.artifact.sha256) { throw "MNN hash mismatch: $abi" }
  if ((Get-FileHash -LiteralPath $lzmaPath -Algorithm SHA256).Hash -cne $xz.artifacts.liblzma.sha256) { throw "liblzma hash mismatch: $abi" }
  if ((Get-FileHash -LiteralPath $wrapperPath -Algorithm SHA256).Hash -cne $xz.artifacts.napi.sha256) { throw "translation wrapper hash mismatch: $abi" }
}

if ($PassThru) { return $abis }
Write-Output ('Native libraries verified: ' + ($abis -join ', '))

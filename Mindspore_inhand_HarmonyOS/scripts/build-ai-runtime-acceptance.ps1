$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
& "$PSScriptRoot\build-hap.ps1"

$sdk = $env:DEVECO_SDK_HOME
$readelf = @(
  "$sdk\native\llvm\bin\llvm-readelf.exe",
  "$sdk\default\openharmony\native\llvm\bin\llvm-readelf.exe",
  "$sdk\openharmony\native\llvm\bin\llvm-readelf.exe"
) | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $readelf) { throw "llvm-readelf.exe not found under $sdk" }

$build = Join-Path $projectRoot 'entry\build\default'
$machines = @{ 'arm64-v8a' = 'AArch64'; 'x86_64' = 'Advanced Micro Devices X86-64' }
$wrappers = @('libgesture_mnn.so', 'libsegmentation_mnn.so', 'libobject_detection_mnn.so',
              'libocr_mnn.so', 'libstyle_transfer_mnn.so', 'libtranslation_archive.so')
foreach ($abi in $machines.Keys) {
  foreach ($library in $wrappers) {
    $path = "$build\intermediates\stripped_native_libs\default\$abi\$library"
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing stripped library: $path" }
    $elf = & $readelf -h -d $path 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { throw "llvm-readelf failed for $path" }
    if ($elf -notmatch '(?m)^\s*Class:\s+ELF64\s*$' -or
        $elf -notmatch ('(?m)^\s*Machine:\s+' + [regex]::Escape($machines[$abi]) + '\s*$')) {
      throw "Wrong ELF architecture for $path"
    }
    $translation = $library -eq 'libtranslation_archive.so'
    $runtime = if ($translation) { 'libohcrypto.so' } else { 'libMNN.so' }
    $expected = @($runtime, 'libace_napi.z.so', 'libc++_shared.so', 'libc.so') | Sort-Object
    $actual = [regex]::Matches($elf, '\(NEEDED\).*\[([^\]]+)\]') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
    if (($actual -join '|') -cne ($expected -join '|')) { throw "DT_NEEDED mismatch for $path" }
    if (-not $translation -and $elf -notmatch '\((RUNPATH|RPATH)\).*\[\$ORIGIN\]') {
      throw "Missing ORIGIN runpath for $path"
    }
  }
}

Push-Location -LiteralPath $projectRoot
try {
  $devEcoRoot = Split-Path -Parent $sdk
  & "$devEcoRoot\tools\hvigor\bin\hvigorw.bat" assembleHap --mode module -p product=default -p module=entry@ohosTest --no-daemon
  if ($LASTEXITCODE -ne 0) { throw "ohosTest build failed with exit code $LASTEXITCODE" }
  $mainHap = "$build\outputs\default\entry-default-unsigned.hap"
  $testHap = "$build\outputs\ohosTest\entry-ohosTest-unsigned.hap"
  & "$PSScriptRoot\verify-ai-runtime-haps.ps1" -MainHapPath $mainHap -OhosTestHapPath $testHap
} finally {
  Pop-Location
}

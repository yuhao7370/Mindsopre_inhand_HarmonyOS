$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$devEcoRoot = @(
  $env:DEVECO_STUDIO_HOME,
  'C:\Program Files\Huawei\DevEco Studio',
  'F:\Program Files\Huawei\DevEco Studio'
) | Where-Object { $_ -and (Test-Path -LiteralPath (Join-Path $_ 'tools\hvigor\bin\hvigorw.bat') -PathType Leaf) } | Select-Object -First 1
if (-not $devEcoRoot) { throw 'DevEco Studio not found. Set DEVECO_STUDIO_HOME.' }

$nodeDir = $null
foreach ($homePath in @($env:DEVECO_NODE_HOME, $env:NODE_HOME, (Join-Path $devEcoRoot 'tools\node'), 'C:\Program Files\Nodejs')) {
  if (-not $homePath) { continue }
  foreach ($dir in @((Join-Path $homePath 'bin'), $homePath)) {
    if (Test-Path -LiteralPath (Join-Path $dir 'node.exe') -PathType Leaf) {
      $env:NODE_HOME = $homePath
      $nodeDir = $dir
      break
    }
  }
  if ($nodeDir) { break }
}
if (-not $nodeDir) { throw 'Node.js not found. Set DEVECO_NODE_HOME.' }
$env:DEVECO_SDK_HOME = Join-Path $devEcoRoot 'sdk'
$env:PATH = "$nodeDir;$devEcoRoot\jbr\bin;$env:PATH"

& "$PSScriptRoot\check-i18n-strings.ps1"
& "$PSScriptRoot\ensure-mindspore-models.ps1"
$translation = Join-Path $projectRoot 'entry\src\main\resources\rawfile\models\translation'
& python -B "$projectRoot\..\tools\translation\verify_open_source_translation_package.py" --root $translation
if ($LASTEXITCODE -ne 0) { throw 'Translation model verification failed.' }
$abis = & "$PSScriptRoot\test-native-abi-matrix.ps1" -PassThru
foreach ($abi in $abis) {
  & "$PSScriptRoot\build-mnn-ohos.ps1" -Abi $abi -VerifyOnly
  & "$PSScriptRoot\build-translation-xz-ohos.ps1" -Abi $abi -VerifyOnly
}

Push-Location -LiteralPath $projectRoot
try {
  & "$devEcoRoot\tools\hvigor\bin\hvigorw.bat" assembleHap --no-daemon
  if ($LASTEXITCODE -ne 0) { throw "hvigor assembleHap failed with exit code $LASTEXITCODE" }
  & "$PSScriptRoot\verify-ai-runtime-haps.ps1" -MainHapPath "$projectRoot\entry\build\default\outputs\default\entry-default-unsigned.hap"
} finally {
  Pop-Location
}

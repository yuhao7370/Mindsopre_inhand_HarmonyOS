$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$raw = Join-Path $project 'entry\src\main\resources\rawfile'
$fixtures = Join-Path $project 'entry\src\ohosTest\resources\rawfile\fixtures'
$custom = Join-Path $project 'model_sources\custom_model'

function Assert-Asset([string]$Path, [string]$Sha256, [long]$Size = -1) {
  $file = Get-Item -LiteralPath $Path -ErrorAction Stop
  if ($Size -ge 0 -and $file.Length -ne $Size) {
    throw "Wrong size for $Path. Expected $Size bytes, found $($file.Length)."
  }
  if ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ine $Sha256) {
    throw "SHA-256 mismatch for $Path"
  }
}

function Assert-Notice([string]$Path, [string[]]$Required) {
  $text = [IO.File]::ReadAllText($Path)
  foreach ($value in $Required) {
    if (-not $text.Contains($value)) { throw "Missing '$value' in $Path" }
  }
}

function Assert-Labels([string]$Name, [int]$Count, [string]$First, [string]$Last) {
  foreach ($prefix in '', 'zh_CN/') {
    $path = Join-Path $raw "labels/$prefix$Name"
    $bytes = [IO.File]::ReadAllBytes($path)
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191) {
      throw "Unexpected UTF-8 BOM in $path"
    }
    $labels = [IO.File]::ReadAllLines($path)
    if ($labels.Length -ne $Count -or
        (-not $prefix -and ($labels[0] -cne $First -or $labels[-1] -cne $Last))) {
      throw "Unexpected label count or order in $path"
    }
  }
}

# The artifacts are versioned. Verification never downloads or rewrites them.
Assert-Asset "$raw/model/mobilenetv2.ms" '5A7CCD53BF92D8B294A703A1302D4230A311B2D19A8D212EEDD65FF6838CFA84' 13988384
Assert-Asset "$raw/model/movenet_singlepose_lightning_float16_v4.ms" '972F3BE55A484B0A86A418693CF134C5BD5BD32B3418965891E7FF1DD2874677' 9348680
Assert-Asset "$raw/model/resnet18-place365.ms" '286F2C85249FD51F6C437986E1C2C1F4EC10358A9B0EB97C886F2DC1AC63ECD9' 45448504
Assert-Asset "$raw/model/nanodet_plus_m_320.mnn" '8E0266D957F8CCA939952F4349639438967EB855FA2EDD1C430546EC0C447E9C' 4785492
Assert-Asset "$raw/model/style_predict_fp16.mnn" 'E23E713FA343B20B11110F8E02FFAA54E3E18B9CB17F26E42B3D7F32135144A6' 9354924
Assert-Asset "$raw/model/style_transform_fp16.mnn" '079005963B9EBA264BDEF0CD78921612A99344771AE31ACD0423A730D6FB9724' 771144
Assert-Asset "$raw/model/selfie_segmentation.mnn" '2EC8CB8940B42DE3F453EDFEBC0945905C81F2DD6C8A751128AAF6F98B8DB128' 446064
Assert-Asset "$raw/model/lenet_mnist.ms" '4CBF1D2E07C9D2BAD1B742C18AFA55996EA6CC0D335875C5D8E66C9447FD23C3' 182520
Assert-Asset "$project/model_sources/posenet/movenet_singlepose_lightning_float16_v4.tflite" '0FAC2226112D0371903CA86E3853CEC24EF603A0B2F96F589B180F0EBDD135AB' 4758512
Assert-Asset "$raw/model/LICENSE-Apache-2.0.txt" (Get-FileHash "$project/entry/src/main/cpp/third_party/MNN/LICENSE.txt" -Algorithm SHA256).Hash
Assert-Notice "$raw/model/NOTICE.md" @('MindSpore Model Zoo', 'Apache-2.0', 'non-commercial research and educational use', 'Copyright 2025 Huawei Device Co., Ltd.')
Assert-Notice "$raw/model/selfie_segmentation.NOTICE.md" @('Apache License 2.0', 'input_1', 'activation_10', '2EC8CB8940B42DE3F453EDFEBC0945905C81F2DD6C8A751128AAF6F98B8DB128')
Assert-Notice "$raw/model/lenet_mnist.NOTICE.md" @('converter_lite', '4CBF1D2E07C9D2BAD1B742C18AFA55996EA6CC0D335875C5D8E66C9447FD23C3')
Assert-Labels 'image_category_old.txt' 1000 'tench' 'toilet_tissue'
Assert-Labels 'object_category.txt' 81 'background' 'toothbrush'
Assert-Asset "$raw/labels/places365.txt" 'DE7AB93ADE1235B47809BBF63EF476F8F209FBC4EFDF677825302B4E90EE95C8'
& "$PSScriptRoot\verify-hms-gesture-model.ps1"

# OCR and custom model inputs have exact byte contracts, including line endings.
Assert-Asset "$raw/models/ocr/ppocrv3_det.mnn" '4C49C41D6675BDCC25718E976D0EB3A9560BF030FAA79E20B51378CA98480FB2'
Assert-Notice "$raw/models/ocr/NOTICE.md" @('ppocrv3_det.mnn', '4C49C41D6675BDCC25718E976D0EB3A9560BF030FAA79E20B51378CA98480FB2')
Assert-Asset "$raw/models/ocr/ppocrv3_rec.mnn" '2B67F7CA600FFFAE2CB3243B1661458109060BC9BCFD978E25CE39A22170FA3B'
Assert-Notice "$raw/models/ocr/NOTICE.md" @('ppocrv3_rec.mnn', '2B67F7CA600FFFAE2CB3243B1661458109060BC9BCFD978E25CE39A22170FA3B')
Assert-Asset "$raw/models/ocr/ppocr_keys_v1.txt" '28B2362AD4AB2DC38769AA72FEB535E3A9DDB3FD2A7585A05920E6393B1DC7F7'
Assert-Notice "$raw/models/ocr/NOTICE.md" @('ppocr_keys_v1.txt', '28B2362AD4AB2DC38769AA72FEB535E3A9DDB3FD2A7585A05920E6393B1DC7F7')
Assert-Asset "$raw/model/custom_channel_mean.ms" 'DB1A0A273DA0658155473FB391E95D027D0D5606C72FB2FFB18BFAE0FDC85409' 600
Assert-Asset "$raw/model/custom_channel_mean_inverted.ms" '7EB540E46CE1437FB3004CAB1AF80BBAEBE2D83355923DA4432006482EA336D9' 800
Assert-Asset "$raw/model/custom_channel_mean_non_finite.ms" 'C8087D8D7C94CD3BB92F872BC0665CABC0BB343A6C0D16B276FC4659C4AE0957' 800
Assert-Asset "$custom/custom_channel_mean.tflite" '99A725E615C3B6B64C015DCE2EFE5796DCA65DDA22DD6B5B1753F500447A9B7A' 948
Assert-Asset "$custom/custom_channel_mean_inverted.tflite" 'AFC464560DFE364E68B7D83544FB45E141B5A471813166FA7FCEEC37166D47AD' 1180
Assert-Asset "$custom/custom_channel_mean_non_finite.tflite" 'C722CA178EBBAB5AD6ECDF4327B46FFD72E009EE62FC46E858C4D41DA03DA52D' 1184
Assert-Asset "$custom/custom_text_classifier.tflite" '24F70321EE950765DEC2AEEDD722989D27D878646484A6C2F3A34F911417E991' 1800
Assert-Asset "$custom/package_image/manifest.json" 'FB6CA7750108A250C73E012337A11B69C356FB204D617F4082C490B785F45928' 608
Assert-Asset "$custom/package_image/model.ms" 'DB1A0A273DA0658155473FB391E95D027D0D5606C72FB2FFB18BFAE0FDC85409' 600
Assert-Asset "$custom/package_image/labels.txt" '9FEC8B87D457CDAB76088586670CBCC3B6F5F39EF95B320C07F4EC2B539C2BE4' 15
Assert-Asset "$custom/package_text/manifest.json" 'A9C9CF7A7F80E750A33AC38693C8FE83D7CD32A93B798EE2607A54CE68F6D9C1' 698
Assert-Asset "$custom/package_text/model.ms" '25E35BA4F0AC6B2B03212463AAAF7ED38D91ADC2C051C22AB996DA7E4CDC9616' 1568
Assert-Asset "$custom/package_text/labels.txt" '05D0289DE2955DE2DB74DE252F42E4FCA15F90313DC0F79310CC3F3CDC3D3493' 11
Assert-Asset "$custom/package_text/tokenizer.ttok" '67A878144B949ECC33BF122B213B654690D3002CEC5BAA5DDF08321A70AE9048' 387
Assert-Asset "$fixtures/custom_model/custom_image_package.zip" 'BAC3A321D4B0D3C631FE71BE30F3D85A459BB90C9A9F1EF169D417A00F458BDB' 1024
Assert-Asset "$fixtures/custom_model/custom_text_package.zip" '06075F09DB7602412656F16F9CE45CA2EF4D63ECA54D98FCD86BDE4B97221087' 1620

# Test samples retain their reference hashes and attribution.
Assert-Asset "$raw/posenet/skeleton_image.JPG" '034E369C0DE1578FBCC0EB12E524D546405CA46AE45F340280971EB2577DFD98' 589317
Assert-Asset "$raw/posenet/man_standing_indoor.jpg" 'CC1575DA1C5CE13EC1ED67A548C67A210B033A99D4DA2DDF0CF72272498AE7A6' 132375
Assert-Asset "$fixtures/gesture/four.jpg" '197F8A11CB74A2ECFF8AA106271E5D3088A64C8FEA691DC081385FB8BA4A6AA0' 22147
Assert-Asset "$fixtures/gesture/solid_gray.png" '69A6B38DBE20F182F658D7DE3C545F6BECCF892C951BC008532543517D2C8DFE' 1173
Assert-Asset "$fixtures/classification/yellow_labrador.jpg" 'D4CB12EA8A768582562E1F1C0C930EA6FC4757F5B66551B986B41498EFD75CA1'
Assert-Asset "$fixtures/segmentation/person.jpg" 'D203D1DACD8E5976D27405E2932BBAF4E6FD1CD3B0F026FE6EC8AEF72E2E72AE'
Assert-Asset "$fixtures/segmentation/person_mask.png" '12E92A228615D333E5791AF039A61842044DFEF43DC1DE963F9F56D71B10CAF7'
Assert-Notice "$raw/posenet/NOTICE.md" @('Visitor7', 'Creative Commons Attribution-ShareAlike 3.0 Unported', 'CharlieCLC', 'public domain')
Assert-Notice "$fixtures/classification/NOTICE.md" @('CC BY-SA 3.0', 'https://creativecommons.org/licenses/by-sa/3.0/', 'Original photograph by Elf', 'derivative work by Djmirko', 'retouched by FT2')
Assert-Notice "$fixtures/gesture/NOTICE.md" @('License: Apache License 2.0', '0ad5a71bcdff3d756dc5b07f93765aaeb4152538')
if (Test-Path -LiteralPath "$fixtures/gesture/open_palm.png") { throw 'Unexpected unlicensed gesture fixture.' }
Assert-Notice "$fixtures/segmentation/NOTICE.md" @('JSC2016-E-016505', 'PD-USGov-NASA', 'oldid=948780982')

$ocr = Get-Content -Raw -Encoding UTF8 -LiteralPath "$fixtures/ocr/manifest.json" | ConvertFrom-Json
$names = @('chinese.png', 'chinese_sentence.png', 'english.png', 'multiline.png')
if ($ocr.maximumCharacterErrorRate -gt 0.10 -or (Compare-Object $names @($ocr.fixtures.file) -CaseSensitive)) {
  throw 'Invalid OCR fixture list or error threshold.'
}
foreach ($item in $ocr.fixtures) {
  if ([string]::IsNullOrWhiteSpace($item.groundTruth)) { throw "Missing OCR reference text for $($item.file)" }
  Assert-Asset "$fixtures/ocr/$($item.file)" $item.sha256
}

$labels = Get-Content -Raw -LiteralPath "$fixtures/posenet/labels.json" | ConvertFrom-Json
if ($labels.annotationMethod -notlike 'Manually placed*' -or $labels.fixtures.Count -ne 2) {
  throw 'exactly two manually labelled fixtures are required.'
}
$expectedFixtures = @{
  'posenet/skeleton_image.JPG' = @{ Width = 762; Height = 952; Sha256 = '034E369C0DE1578FBCC0EB12E524D546405CA46AE45F340280971EB2577DFD98' }
  'posenet/man_standing_indoor.jpg' = @{ Width = 500; Height = 752; Sha256 = 'CC1575DA1C5CE13EC1ED67A548C67A210B033A99D4DA2DDF0CF72272498AE7A6' }
}
foreach ($fixture in $labels.fixtures) {
  $expected = $expectedFixtures[$fixture.rawfilePath]
  if ($null -eq $expected -or $fixture.width -ne $expected.Width -or $fixture.height -ne $expected.Height -or
      $fixture.sha256 -cne $expected.Sha256 -or $fixture.keypoints.Count -lt 12) {
    throw "invalid label contract for $($fixture.rawfilePath)."
  }
  $indices = @($fixture.keypoints | ForEach-Object { $_.index })
  if (($indices | Select-Object -Unique).Count -ne $indices.Count -or
      @($fixture.keypoints | Where-Object { $_.x -lt 0 -or $_.x -ge $fixture.width -or $_.y -lt 0 -or $_.y -ge $fixture.height }).Count -ne 0) {
    throw "invalid labelled coordinates for $($fixture.rawfilePath)."
  }
}
Write-Host 'Verified model files, labels, sources, notices and test samples.'

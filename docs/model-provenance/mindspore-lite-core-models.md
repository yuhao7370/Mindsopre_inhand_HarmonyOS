# Core MindSpore Lite model provenance

## Scope

These assets are committed to a private repository for reproducible local
learning and development. This record does not claim production suitability,
model quality, commercial permission, or verified HarmonyOS device behavior.

## Original assets

The table records the original import. For current model names, versions,
and conversion details, see the [packaged notice](../../Mindspore_inhand_HarmonyOS/entry/src/main/resources/rawfile/model/NOTICE.md).
The build uses the hashes in [the model verifier](../../Mindspore_inhand_HarmonyOS/scripts/ensure-mindspore-models.ps1).

| File | Purpose | Bytes | SHA-256 | Official source |
| --- | --- | ---: | --- | --- |
| `mobilenetv2.ms` | Image classification | 14014408 | `F88C8C410D1148F5614994038680C245E1788C80E578D093E536572D08ECC514` | https://download.mindspore.cn/model_zoo/official/lite/mobilenetv2_imagenet/mobilenetv2.ms |
| `ssd.ms` | Object detection | 17515528 | `0AAB891E297109836120F4F0A43C1547F813D4B530948F2926DE171FFF91B553` | https://download.mindspore.cn/model_zoo/official/lite/ssd_mobilenetv2_lite/ssd.ms |
| `style_predict_quant.ms` | Style embedding | 3022576 | `6737696ACC9B2F3ACF7460FEE986614B0107DF347EC9947D9D346D085AFCFBCC` | https://download.mindspore.cn/model_zoo/official/lite/style_lite/style_predict_quant.ms |
| `style_transfer_quant.ms` | Style transfer | 256864 | `AEB4963C3906B90F9480E96CC29C39F6BC9CF9DE1ED84C370308E5A0B5B82682` | https://download.mindspore.cn/model_zoo/official/lite/style_lite/style_transfer_quant.ms |
| `resnet18-place365.ms` | Scene recognition | 45448504 | `286F2C85249FD51F6C437986E1C2C1F4EC10358A9B0EB97C886F2DC1AC63ECD9` | https://gitee.com/harmonyos_samples/MSLiteSceneRecognition at `af40795ebb2a295d87cd6dcd1383782a78776cda` |

The first four files are official MindSpore Model Zoo trained-model assets.
The Model Zoo repository uses Apache-2.0, while its model README restricts
trained models to non-commercial research and educational use. The private
local-learning scope of this project stays within that narrower boundary; a
fresh licensing review is required before any broader distribution or use.

The pinned `MSLiteSceneRecognition` commit contains an Apache-2.0 `LICENSE`
with `Copyright 2025 Huawei Device Co., Ltd.` and no additional NOTICE file.
The complete Apache-2.0 text is stored beside the models as
`LICENSE-Apache-2.0.txt`; the packaged summary is `NOTICE.md`.

## Current build checks

Run `scripts/ensure-mindspore-models.ps1` from the HarmonyOS project to check
the bundled model files, source hashes, labels, notices and test fixtures.
The five `download-*.ps1` scripts are manual recovery tools. The build never
invokes them.

`scripts/build-hap.ps1` also runs the Python translation package verifier
and checks the native libraries for both ABIs. After packaging,
`scripts/verify-ai-runtime-haps.ps1` checks the payload against the source
files. `scripts/build-ai-runtime-acceptance.ps1` adds ELF checks and builds
the test HAP to verify that it excludes production models and native libraries.

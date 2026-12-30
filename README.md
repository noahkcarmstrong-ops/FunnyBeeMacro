# Funny Bee Macro: files for the token AI

The macro downloads these once (lib/Sight.ahk on `main` pins the exact commit and SHA-256 of each file).

- `tokens.onnx`, `tokens.json`: the token network of [Honeywise Macro](https://github.com/AndrewStrong615/BSSMACRO) by AndrewStrong615, GPL-3.0. A YOLO11 trained with [Ultralytics](https://github.com/ultralytics/ultralytics), whose code and models are AGPL-3.0. Unchanged. How it was trained is in that repository.
- `onnxruntime.dll`, `DirectML.dll`: Microsoft's [ONNX Runtime](https://github.com/microsoft/onnxruntime) 1.24.4 with DirectML, from the official `onnxruntime-directml` package on PyPI. Unchanged. License and notices are in this folder; DirectML has [its own license](https://www.nuget.org/packages/Microsoft.AI.DirectML).

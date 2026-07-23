# AI model

Place your trained monkey-detection ONNX model here as `monkey_detector.onnx`.

Expected format: YOLOv8-style export with output shape `[1, 4 + num_classes, num_boxes]`
(the default `yolo export format=onnx` layout). Train/fine-tune on a `monkey` class
(e.g. with Ultralytics YOLOv8n for Raspberry Pi 4 CPU performance), then export:

```bash
yolo export model=best.pt format=onnx imgsz=640
cp best.onnx ai_pi/models/monkey_detector.onnx
```

If your class list or output layout differs, adjust `CLASS_NAMES` / `MODEL_INPUT_SIZE`
in `ai_pi/.env` and `detector.py`'s `_preprocess`/`detect` methods accordingly.

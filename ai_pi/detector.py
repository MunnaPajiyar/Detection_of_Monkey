"""ONNX Runtime object detector for the monkey-detection model.

Expects a YOLOv8-style ONNX export (output shape [1, 4+num_classes, num_boxes]),
which is what `yolo export format=onnx` produces from a model trained/fine-tuned
on a "monkey" class. Swap MODEL_PATH / CLASS_NAMES in .env to use a different
export as long as its output shape matches.
"""
import logging
import cv2
import numpy as np
import onnxruntime as ort

logger = logging.getLogger("monkey_detector.detector")


class Detection:
    __slots__ = ("class_name", "confidence", "box")

    def __init__(self, class_name: str, confidence: float, box):
        self.class_name = class_name
        self.confidence = confidence
        self.box = box  # (x1, y1, x2, y2) in original-frame pixel coordinates

    def __repr__(self):
        return f"Detection({self.class_name}, {self.confidence:.2f}, {self.box})"


class OnnxMonkeyDetector:
    def __init__(self, model_path: str, input_size: int, class_names: list[str],
                 conf_threshold: float, iou_threshold: float):
        self.input_size = input_size
        self.class_names = class_names
        self.conf_threshold = conf_threshold
        self.iou_threshold = iou_threshold

        providers = ["CPUExecutionProvider"]
        try:
            self.session = ort.InferenceSession(model_path, providers=providers)
        except Exception:
            logger.exception("Failed to load ONNX model from %s", model_path)
            raise
        self.input_name = self.session.get_inputs()[0].name
        logger.info("Loaded ONNX model %s (input=%s, classes=%s)", model_path, self.input_name, class_names)

    def _preprocess(self, frame: np.ndarray):
        h, w = frame.shape[:2]
        scale = self.input_size / max(h, w)
        nh, nw = int(round(h * scale)), int(round(w * scale))
        resized = cv2.resize(frame, (nw, nh))

        padded = np.full((self.input_size, self.input_size, 3), 114, dtype=np.uint8)
        pad_top = (self.input_size - nh) // 2
        pad_left = (self.input_size - nw) // 2
        padded[pad_top:pad_top + nh, pad_left:pad_left + nw] = resized

        blob = padded[:, :, ::-1].astype(np.float32) / 255.0  # BGR -> RGB, normalize
        blob = blob.transpose(2, 0, 1)[np.newaxis, ...]  # HWC -> NCHW
        return np.ascontiguousarray(blob), scale, pad_left, pad_top

    def detect(self, frame: np.ndarray) -> list[Detection]:
        blob, scale, pad_left, pad_top = self._preprocess(frame)
        outputs = self.session.run(None, {self.input_name: blob})[0]  # (1, 4+C, N)

        preds = outputs[0].transpose(1, 0)  # (N, 4+C)
        boxes_xywh = preds[:, :4]
        class_scores = preds[:, 4:]
        class_ids = np.argmax(class_scores, axis=1)
        confidences = class_scores[np.arange(len(class_scores)), class_ids]

        keep = confidences >= self.conf_threshold
        boxes_xywh, class_ids, confidences = boxes_xywh[keep], class_ids[keep], confidences[keep]
        if len(boxes_xywh) == 0:
            return []

        # center-xywh (model space) -> corner-xyxy (original frame space)
        cx, cy, bw, bh = boxes_xywh[:, 0], boxes_xywh[:, 1], boxes_xywh[:, 2], boxes_xywh[:, 3]
        x1 = (cx - bw / 2 - pad_left) / scale
        y1 = (cy - bh / 2 - pad_top) / scale
        x2 = (cx + bw / 2 - pad_left) / scale
        y2 = (cy + bh / 2 - pad_top) / scale
        boxes_xyxy = np.stack([x1, y1, x2, y2], axis=1)

        nms_boxes = [[b[0], b[1], b[2] - b[0], b[3] - b[1]] for b in boxes_xyxy]
        indices = cv2.dnn.NMSBoxes(nms_boxes, confidences.tolist(), self.conf_threshold, self.iou_threshold)
        indices = np.array(indices).flatten() if len(indices) else []

        detections = []
        for i in indices:
            class_id = int(class_ids[i])
            name = self.class_names[class_id] if class_id < len(self.class_names) else str(class_id)
            detections.append(Detection(name, float(confidences[i]), tuple(boxes_xyxy[i].astype(int))))
        return detections

    def detect_monkey(self, frame: np.ndarray):
        """Returns the highest-confidence 'monkey' detection in the frame, or None."""
        monkeys = [d for d in self.detect(frame) if d.class_name.lower() == "monkey"]
        if not monkeys:
            return None
        return max(monkeys, key=lambda d: d.confidence)

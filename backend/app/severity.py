"""Leaf severity: the share of leaf tissue that shows symptoms.

The image is segmented by colour in HSV space:

* green pixels are healthy tissue;
* yellow, orange and brown pixels are chlorotic or necrotic tissue;
* everything else (sky, soil in shadow, a white table) is background.

Only the symptomatic pixels inside the leaf outline count, so brown soil around
the leaf does not raise the score. This is an estimate from colour, not a
diagnosis. lib/services/severity_analyzer.dart applies the same colour ranges on
the phone.
"""

from dataclasses import asdict, dataclass

import cv2
import numpy as np

MAX_SIDE = 512
MIN_LEAF_FRACTION = 0.03

# OpenCV HSV: H 0-179, S 0-255, V 0-255
GREEN = (np.array([33, 40, 40]), np.array([90, 255, 255]))
YELLOW_BROWN = (np.array([8, 50, 40]), np.array([32, 255, 255]))


class InvalidImageError(ValueError):
    """The bytes are not an image that can be decoded."""


@dataclass(frozen=True)
class SeverityResult:
    leaf_detected: bool
    severity_percentage: float
    severity_level: str
    healthy_pixels: int
    symptomatic_pixels: int
    leaf_fraction: float

    def to_dict(self) -> dict:
        return asdict(self)


def severity_level(percentage: float) -> str:
    if percentage < 1:
        return "healthy"
    if percentage <= 5:
        return "low"
    if percentage <= 20:
        return "medium"
    if percentage <= 50:
        return "high"
    return "critical"


def _leaf_outline(leaf: np.ndarray, green: np.ndarray) -> np.ndarray:
    """Keep the connected region that holds the most green tissue."""
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7))
    closed = cv2.morphologyEx(leaf, cv2.MORPH_CLOSE, kernel)
    count, labels = cv2.connectedComponents(closed)
    if count <= 1:
        return closed
    # A fully yellow leaf has no green pixels: fall back to the region size.
    weights = np.bincount(labels[green > 0], minlength=count)
    weights[0] = 0
    if weights.max() == 0:
        weights = np.bincount(labels.ravel(), minlength=count)
        weights[0] = 0
    return np.where(labels == int(weights.argmax()), 255, 0).astype(np.uint8)


def analyze(image_bytes: bytes) -> SeverityResult:
    buffer = np.frombuffer(image_bytes, np.uint8)
    image = cv2.imdecode(buffer, cv2.IMREAD_COLOR) if buffer.size else None
    if image is None:
        raise InvalidImageError("The file is not a readable image")

    height, width = image.shape[:2]
    scale = MAX_SIDE / max(height, width)
    if scale < 1:
        size = (max(1, round(width * scale)), max(1, round(height * scale)))
        image = cv2.resize(image, size, interpolation=cv2.INTER_AREA)

    hsv = cv2.cvtColor(image, cv2.COLOR_BGR2HSV)
    green = cv2.inRange(hsv, *GREEN)
    symptomatic = cv2.inRange(hsv, *YELLOW_BROWN)
    outline = _leaf_outline(cv2.bitwise_or(green, symptomatic), green)

    healthy = cv2.countNonZero(cv2.bitwise_and(green, outline))
    sick = cv2.countNonZero(cv2.bitwise_and(symptomatic, outline))
    leaf_pixels = healthy + sick
    fraction = leaf_pixels / (image.shape[0] * image.shape[1])
    detected = fraction >= MIN_LEAF_FRACTION
    percentage = round(100 * sick / leaf_pixels, 2) if detected else 0.0

    return SeverityResult(
        leaf_detected=detected,
        severity_percentage=percentage,
        severity_level=severity_level(percentage) if detected else "unknown",
        healthy_pixels=healthy,
        symptomatic_pixels=sick,
        leaf_fraction=round(fraction, 4),
    )

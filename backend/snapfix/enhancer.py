import cv2
import numpy as np
from skimage import exposure


def enhance_contrast_clahe(image_bgr: np.ndarray, clip_limit: float = 3.0) -> np.ndarray:
    lab = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2LAB)
    l, a, b = cv2.split(lab)
    clahe = cv2.createCLAHE(clipLimit=clip_limit, tileGridSize=(8, 8))
    l = clahe.apply(l)
    merged = cv2.merge((l, a, b))
    return cv2.cvtColor(merged, cv2.COLOR_LAB2BGR)


def enhance_white_balance(image_bgr: np.ndarray) -> np.ndarray:
    result = image_bgr.astype(np.float64)
    avg_b = np.mean(result[:, :, 0])
    avg_g = np.mean(result[:, :, 1])
    avg_r = np.mean(result[:, :, 2])
    avg_gray = (avg_b + avg_g + avg_r) / 3.0

    if avg_b > 0:
        result[:, :, 0] *= avg_gray / avg_b
    if avg_g > 0:
        result[:, :, 1] *= avg_gray / avg_g
    if avg_r > 0:
        result[:, :, 2] *= avg_gray / avg_r

    return np.clip(result, 0, 255).astype(np.uint8)


def enhance_gamma(image_bgr: np.ndarray, gamma: float = 1.0) -> np.ndarray:
    if gamma == 1.0:
        gray = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2GRAY)
        mean_brightness = np.mean(gray)
        if mean_brightness < 85:
            gamma = 0.6
        elif mean_brightness < 128:
            gamma = 0.8
        elif mean_brightness > 200:
            gamma = 1.5
        else:
            gamma = 1.0

    adjusted = exposure.adjust_gamma(image_bgr.astype(np.float64) / 255.0, gamma)
    return (adjusted * 255).astype(np.uint8)


def enhance_denoise(image_bgr: np.ndarray, strength: int = 10) -> np.ndarray:
    return cv2.fastNlMeansDenoisingColored(image_bgr, None, strength, strength, 7, 21)


def enhance_sharpen(image_bgr: np.ndarray, strength: float = 1.0) -> np.ndarray:
    blurred = cv2.GaussianBlur(image_bgr, (5, 5), 1.0)
    sharpened = cv2.addWeighted(image_bgr, 1.0 + strength, blurred, -strength, 0)
    return np.clip(sharpened, 0, 255).astype(np.uint8)

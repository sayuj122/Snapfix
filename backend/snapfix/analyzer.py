import cv2
import numpy as np


def analyze_image(image_bgr: np.ndarray) -> dict:
    gray = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2GRAY)
    lab = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2LAB)
    l_channel = lab[:, :, 0]

    brightness = _score_brightness(l_channel)
    contrast = _score_contrast(l_channel)
    noise = _score_noise(gray)
    color_cast = _score_color_cast(lab)
    sharpness = _score_sharpness(gray)

    overall = int(
        brightness * 0.2 + contrast * 0.2 + (100 - noise) * 0.2
        + (100 - color_cast) * 0.2 + sharpness * 0.2
    )

    return {
        "brightness": brightness,
        "contrast": contrast,
        "noise": noise,
        "color_cast": color_cast,
        "sharpness": sharpness,
        "overall": max(0, min(100, overall)),
    }


def detect_issues(scores: dict) -> list[str]:
    issues = []
    if scores["brightness"] < 40:
        issues.append("underexposed")
    elif scores["brightness"] > 80:
        issues.append("overexposed")
    if scores["contrast"] < 40:
        issues.append("low_contrast")
    if scores["noise"] > 50:
        issues.append("noisy")
    if scores["color_cast"] > 40:
        issues.append("color_cast")
    if scores["sharpness"] < 40:
        issues.append("soft")
    return issues


def _score_brightness(l_channel: np.ndarray) -> int:
    mean_l = np.mean(l_channel)
    return int((mean_l / 255.0) * 100)


def _score_contrast(l_channel: np.ndarray) -> int:
    std_l = np.std(l_channel)
    return int(min(100, (std_l / 80.0) * 100))


def _score_noise(gray: np.ndarray) -> int:
    laplacian = cv2.Laplacian(gray, cv2.CV_64F)
    noise_var = laplacian.var()
    if noise_var > 1500:
        return 90
    elif noise_var > 500:
        return int(50 + (noise_var - 500) / 1000 * 40)
    else:
        return int(noise_var / 500 * 50)


def _score_color_cast(lab: np.ndarray) -> int:
    a_mean = np.mean(lab[:, :, 1].astype(np.float32)) - 128
    b_mean = np.mean(lab[:, :, 2].astype(np.float32)) - 128
    cast_magnitude = np.sqrt(a_mean**2 + b_mean**2)
    return int(min(100, (cast_magnitude / 20.0) * 100))


def _score_sharpness(gray: np.ndarray) -> int:
    laplacian = cv2.Laplacian(gray, cv2.CV_64F)
    sharpness_var = laplacian.var()
    if sharpness_var > 500:
        return 90
    elif sharpness_var > 100:
        return int(40 + (sharpness_var - 100) / 400 * 50)
    else:
        return int(sharpness_var / 100 * 40)

import time
import cv2
import numpy as np

from snapfix.analyzer import analyze_image, detect_issues
from snapfix import enhancer


def _try_rust_import():
    try:
        from snapfix import snapfix_rs
        return snapfix_rs
    except ImportError:
        return None


def run_pipeline(image_bgr: np.ndarray, use_rust: bool = True) -> dict:
    before_scores = analyze_image(image_bgr)
    issues = detect_issues(before_scores)

    if not issues:
        issues = ["low_contrast"]

    rust_mod = _try_rust_import() if use_rust else None

    rust_time = 0.0
    python_time = 0.0
    applied_fixes = []
    result = image_bgr.copy()

    fix_map = _build_fix_map(issues)

    for fix_name, fix_func in fix_map:
        if rust_mod:
            t0 = time.perf_counter()
            rust_result = _apply_rust_fix(rust_mod, fix_name, result)
            rust_time += time.perf_counter() - t0

        t0 = time.perf_counter()
        result = fix_func(result)
        python_time += time.perf_counter() - t0

        applied_fixes.append(fix_name)

    if rust_mod:
        result_rust = image_bgr.copy()
        for fix_name, _ in fix_map:
            result_rust = _apply_rust_fix(rust_mod, fix_name, result_rust)
        result = result_rust

    after_scores = analyze_image(result)

    rust_ms = round(rust_time * 1000, 1) if rust_mod else None
    python_ms = round(python_time * 1000, 1)
    speedup = None
    if rust_ms and rust_ms > 0:
        speedup = f"{python_ms / rust_ms:.1f}x"

    return {
        "enhanced_image": result,
        "scores": {
            "before": before_scores,
            "after": after_scores,
        },
        "applied_fixes": applied_fixes,
        "speed": {
            "python_ms": python_ms,
            "rust_ms": rust_ms,
            "speedup": speedup,
        },
    }


def _build_fix_map(issues: list[str]) -> list[tuple[str, callable]]:
    fixes = []
    if "low_contrast" in issues:
        fixes.append(("clahe", enhancer.enhance_contrast_clahe))
    if "color_cast" in issues:
        fixes.append(("white_balance", enhancer.enhance_white_balance))
    if "underexposed" in issues or "overexposed" in issues:
        fixes.append(("gamma", enhancer.enhance_gamma))
    if "noisy" in issues:
        fixes.append(("denoise", enhancer.enhance_denoise))
    if "soft" in issues:
        fixes.append(("sharpen", enhancer.enhance_sharpen))
    return fixes


def _apply_rust_fix(rust_mod, fix_name: str, image_bgr: np.ndarray) -> np.ndarray:
    h, w = image_bgr.shape[:2]
    rgb = cv2.cvtColor(image_bgr, cv2.COLOR_BGR2RGB)
    pixels = list(rgb.flatten().astype(int))

    if fix_name == "clahe":
        result_pixels = rust_mod.apply_clahe(pixels, w, h, 3.0, 8)
    elif fix_name == "white_balance":
        result_pixels = rust_mod.white_balance_gray_world(pixels, w, h)
    elif fix_name == "gamma":
        mean_brightness = np.mean(cv2.cvtColor(image_bgr, cv2.COLOR_BGR2GRAY))
        gamma = 0.6 if mean_brightness < 85 else 0.8 if mean_brightness < 128 else 1.0
        result_pixels = rust_mod.apply_gamma(pixels, gamma)
    elif fix_name == "sharpen":
        result_pixels = rust_mod.sharpen_unsharp_mask(pixels, w, h, 1.0)
    else:
        return image_bgr

    result_rgb = np.frombuffer(bytes(result_pixels), dtype=np.uint8).reshape((h, w, 3))
    return cv2.cvtColor(result_rgb, cv2.COLOR_RGB2BGR)

import base64
import io

import cv2
import numpy as np
from fastapi import APIRouter, File, UploadFile
from PIL import Image

from snapfix.analyzer import analyze_image
from snapfix.pipeline import run_pipeline

router = APIRouter(prefix="/api")


@router.post("/enhance")
async def enhance_image(image: UploadFile = File(...)):
    contents = await image.read()
    nparr = np.frombuffer(contents, np.uint8)
    img_bgr = cv2.imdecode(nparr, cv2.IMREAD_COLOR)

    if img_bgr is None:
        return {"error": "Could not decode image"}

    max_dim = 1920
    h, w = img_bgr.shape[:2]
    if max(h, w) > max_dim:
        scale = max_dim / max(h, w)
        img_bgr = cv2.resize(img_bgr, (int(w * scale), int(h * scale)))

    result = run_pipeline(img_bgr, use_rust=True)

    enhanced_rgb = cv2.cvtColor(result["enhanced_image"], cv2.COLOR_BGR2RGB)
    pil_img = Image.fromarray(enhanced_rgb)
    buffer = io.BytesIO()
    pil_img.save(buffer, format="JPEG", quality=92)
    encoded = base64.b64encode(buffer.getvalue()).decode("utf-8")

    return {
        "enhanced_image": encoded,
        "scores": result["scores"],
        "applied_fixes": result["applied_fixes"],
        "speed": result["speed"],
    }


@router.post("/analyze")
async def analyze_only(image: UploadFile = File(...)):
    contents = await image.read()
    nparr = np.frombuffer(contents, np.uint8)
    img_bgr = cv2.imdecode(nparr, cv2.IMREAD_COLOR)

    if img_bgr is None:
        return {"error": "Could not decode image"}

    scores = analyze_image(img_bgr)
    return {"scores": scores}

# SnapFix

Auto-enhance photos from budget phone cameras using AI-powered image processing.

SnapFix analyzes what's wrong with your photo — low contrast, color cast, noise, bad exposure, soft details — and fixes it automatically. The heavy lifting runs in **Rust** for speed, with a **Python** fallback for comparison.

## Architecture

```
Flutter Mobile App  →  FastAPI Backend  →  Rust (PyO3) Engine
     (Dart)              (Python)           (Image Processing)
```

| Layer | Tech | Purpose |
|-------|------|---------|
| Mobile | Flutter | Photo picker, before/after slider, quality scores |
| API | FastAPI | REST endpoints, orchestration |
| Analysis | OpenCV, scikit-image | Quality scoring (5 metrics) |
| Processing | Rust via PyO3 | CLAHE, white balance, gamma, sharpen |
| Fallback | OpenCV, Pillow | Python reference implementations |

## What It Fixes

- **Low contrast** — CLAHE in LAB color space
- **Color cast** — Gray-world white balance
- **Under/overexposure** — Adaptive gamma correction
- **Noise** — Non-local means denoising (Python) / bilateral filter (Rust)
- **Soft details** — Unsharp mask sharpening

## Quality Scores

Each photo gets scored 0–100 on five metrics:
- Brightness, Contrast, Noise level, Color cast, Sharpness → Overall score

## Speed Comparison

Both Python and Rust process the same image. The app shows a bar chart comparing their times — Rust is typically **2–4x faster**.

## Setup

### Backend

```bash
cd backend
python -m venv .venv
.venv\Scripts\activate      # Windows
pip install -r requirements.txt
maturin develop             # Build Rust extension
uvicorn main:app --host 0.0.0.0 --port 8000
```

### Mobile

```bash
cd mobile
flutter pub get
flutter run                 # With device connected
```

## API

**POST /api/enhance** — Upload image, get enhanced version + scores + speed data

```json
{
  "enhanced_image": "<base64>",
  "scores": {
    "before": { "brightness": 35, "contrast": 42, "overall": 38 },
    "after":  { "brightness": 62, "contrast": 71, "overall": 74 }
  },
  "applied_fixes": ["clahe", "white_balance", "gamma"],
  "speed": { "python_ms": 1240, "rust_ms": 180, "speedup": "6.9x" }
}
```

**POST /api/analyze** — Quality scores only (no enhancement)

## Tech Stack

- **Flutter 3.32** — Material 3, image_picker, fl_chart
- **FastAPI** — Python 3.12, OpenCV, scikit-image
- **Rust** — PyO3 0.23, maturin, image crate
- **Build** — maturin (Rust → Python wheel)

## Project Structure

```
snapFix/
├── backend/
│   ├── main.py              # FastAPI entry
│   ├── src/lib.rs           # Rust image processing
│   ├── Cargo.toml           # Rust config
│   └── snapfix/
│       ├── analyzer.py      # Quality scoring
│       ├── enhancer.py      # Python enhancements
│       ├── pipeline.py      # Orchestrator
│       └── api/routes.py    # API routes
└── mobile/
    └── lib/
        ├── main.dart
        ├── screens/         # Home + Result screens
        ├── services/        # API client
        ├── widgets/         # Before/after, scores, speed chart
        └── models/          # Data models
```

## License

MIT

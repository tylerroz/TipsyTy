# App icon

`gen_final.py` writes `final.svg` and the dark-mode options `final-dark-orange.svg` (used) and `final-dark-charcoal.svg` (it reuses helpers from `gen_b.py`).
Render opaque 1024px PNGs, then make the tinted version:

    python3 gen_final.py
    swift render-opaque.swift final.svg AppIcon.png 1024
    swift render-opaque.swift final-dark-orange.svg AppIcon-Dark.png 1024
    sips -m "/System/Library/ColorSync/Profiles/Generic Gray Profile.icc" AppIcon-Dark.png --out AppIcon-Tinted.png

Copy the three PNGs into `TipsyTy/Assets.xcassets/AppIcon.appiconset/`.

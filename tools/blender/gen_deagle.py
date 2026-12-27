"""Classic Desert Eagle-style heavy semi-auto pistol (original Switchyard model).

Iconic features: unmistakable wide, heavy triangular-top brushed stainless slide,
matte dark charcoal alloy frame, bold rear/front slide serrations, checkered
wraparound rubber grip, visible hammer, and boxy muzzle crown.
"""

import math
import sys
from pathlib import Path

import bmesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
import weapon_common as wc


def build_deagle():
    wc.reset_scene()
    mat = wc.make_tactical_material()
    bm = bmesh.new()

    # --- 1. Iconic Fixed Triangular-Profile Heavy Barrel Shroud (brushed steel!) ---
    barrel_prof = [
        (-0.132, 0.014),
        (-0.005, 0.014),
        (-0.005, 0.050),
        (-0.132, 0.050),
    ]
    wc.add_extruded_profile(bm, barrel_prof, -0.017, 0.017, wc.TILE_STEEL_BRUSH, bevel=0.0038, segs=1)
    # Iconic top rib with clean flat facets
    wc.add_box(bm, -0.068, 0.0, 0.052, 0.128, 0.024, 0.008, wc.TILE_CHROME_BOLT, bevel=0.0018)
    # Dark deep muzzle bore
    wc.add_cylinder_x(bm, -0.135, -0.129, 0.0, 0.032, 0.0078, 0.0078, wc.TILE_BORE_DARK, segs=12)

    # --- 2. Heavy Brushed Steel Rear Slide (classic two-tone contrast!) ---
    slide_prof = [
        (-0.008, 0.014),
        (0.118, 0.014),
        (0.114, 0.051),
        (-0.008, 0.051),
    ]
    wc.add_extruded_profile(bm, slide_prof, -0.0185, 0.0185, wc.TILE_STEEL_BRUSH, bevel=0.0036, segs=1)
    # Wide flat-top slide rib + angled bevel look
    wc.add_box(bm, 0.054, 0.0, 0.052, 0.118, 0.025, 0.006, wc.TILE_CHROME_BOLT, bevel=0.0015)
    # Deep angled rear cocking serrations (reads strongly in first-person!)
    for sx in (0.062, 0.072, 0.082, 0.092, 0.102):
        for sy in (-0.0192, 0.0192):
            wc.add_box(bm, sx, sy, 0.031, 0.0045, 0.0025, 0.026, wc.TILE_GUNMETAL, rot_euler=(0, -0.18, 0))
    # Ambidextrous safety lever wings
    for sy in (-0.0205, 0.0205):
        wc.add_box(bm, 0.086, sy, 0.041, 0.024, 0.006, 0.009, wc.TILE_STEEL_DARK, bevel=0.0012)
    # Exposed dark chamber ejection cutout on top-right
    wc.add_box(bm, -0.012, 0.008, 0.044, 0.048, 0.022, 0.016, wc.TILE_BORE_DARK)

    # --- 3. Bold Front Blade & Rear Novak-Style Iron Sights ---
    wc.add_box(bm, -0.118, 0.0, 0.060, 0.014, 0.0055, 0.012, wc.TILE_STEEL_DARK, bevel=0.0008)
    wc.add_box(bm, 0.098, -0.009, 0.060, 0.018, 0.006, 0.012, wc.TILE_STEEL_DARK, bevel=0.0008)
    wc.add_box(bm, 0.098, 0.009, 0.060, 0.018, 0.006, 0.012, wc.TILE_STEEL_DARK, bevel=0.0008)
    # Rear white/silver sight dots (subtle classic aiming aid)
    for sy in (-0.009, 0.009):
        wc.add_box(bm, 0.107, sy, 0.060, 0.0018, 0.0024, 0.0024, wc.TILE_CHROME_BOLT)

    # --- 4. Matte Dark Alloy Lower Frame & Dust Cover ---
    frame_prof = [
        (-0.128, -0.006),
        (-0.022, -0.006),
        (0.056, -0.008),
        (0.116, -0.008),
        (0.130, 0.010),
        (0.120, 0.018),
        (-0.130, 0.018),
    ]
    wc.add_extruded_profile(bm, frame_prof, -0.0172, 0.0172, wc.TILE_GUNMETAL, bevel=0.0026, segs=1)
    # Under-barrel accessory/dust rail step
    wc.add_box(bm, -0.072, 0.0, -0.006, 0.108, 0.024, 0.007, wc.TILE_STEEL_DARK, bevel=0.0012)
    # Exposed rear serrated hammer
    wc.add_box(bm, 0.118, 0.0, 0.026, 0.016, 0.011, 0.026, wc.TILE_STEEL_DARK, bevel=0.0015, rot_euler=(0, 0.38, 0))
    # Slide stop & mag release button (left side facing player!)
    wc.add_box(bm, 0.022, -0.0195, 0.011, 0.032, 0.005, 0.008, wc.TILE_SLATE_GRAY, bevel=0.001)
    wc.add_cylinder_y(bm, 0.050, -0.012, -0.020, -0.015, 0.0055, 0.0055, wc.TILE_ALUM_LIGHT, segs=8)

    # --- 5. Square Tactical Trigger Guard + Trigger ---
    tg_prof = [
        (-0.026, -0.044),
        (0.044, -0.046),
        (0.052, -0.006),
        (0.042, -0.006),
        (0.036, -0.037),
        (-0.016, -0.035),
        (-0.024, -0.006),
        (-0.034, -0.006),
    ]
    wc.add_extruded_profile(bm, tg_prof, -0.0075, 0.0075, wc.TILE_GUNMETAL, bevel=0.0012)
    wc.add_box(bm, 0.016, 0.0, -0.020, 0.007, 0.006, 0.026, wc.TILE_STEEL_BRUSH, bevel=0.001, rot_euler=(0, -0.24, 0))

    # --- 6. Chunky Magnum Grip with Wraparound Knurled Rubber Panels ---
    grip_prof = [
        (0.046, -0.004),
        (0.112, -0.002),
        (0.136, -0.112),
        (0.068, -0.116),
    ]
    wc.add_extruded_profile(bm, grip_prof, -0.0165, 0.0165, wc.TILE_GUNMETAL, bevel=0.0032, segs=2)
    # Dark knurled grip side sleeves
    grip_pad = [
        (0.058, -0.016),
        (0.106, -0.014),
        (0.128, -0.104),
        (0.076, -0.106),
    ]
    wc.add_extruded_profile(bm, grip_pad, -0.0185, 0.0185, wc.TILE_RUBBER_RIB, bevel=0.0028, segs=1)
    # Steel magazine floorplate
    wc.add_box(bm, 0.102, 0.0, -0.118, 0.070, 0.031, 0.010, wc.TILE_STEEL_DARK, bevel=0.0016, rot_euler=(0, -0.06, 0))

    obj = wc.finalize_mesh("deagle_std", bm, mat, sharp_angle_deg=35.0)
    pivots = {
        "Muzzle":        (-0.132, 0.0, 0.032),
        "Grip":          (0.095,  0.0, -0.062),
        "Support":       (0.088,  -0.020, -0.095),
        "MagPivot":      (0.096,  0.0, -0.092),
        "BoltPivot":     (0.048,  0.0, 0.034),
        "ScopeMount":    (-0.045, 0.0, 0.056),
        "SilencerMount": (-0.132, 0.0, 0.032),
        "EjectPort":     (-0.012, 0.022, 0.044),
    }

    stats, norm_pivots = wc.export_weapon("deagle_std", obj, pivots)
    wc.render_preview_sheet("deagle_std", obj, norm_pivots, fp_hip_offset=(0.155, -0.118, -0.305), fp_length=0.175)
    return stats


if __name__ == "__main__":
    build_deagle()

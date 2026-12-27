"""Classic SPAS-12-style pump combat shotgun (original Switchyard model).

Iconic features: perforated steel upper heat shield, heavy ribbed polymer pump
fore-end, twin barrel + extended magazine tube, chunky slab receiver with bright
ejection bolt, and classic folding-look combat stock with hook contour.
"""

import math
import sys
from pathlib import Path

import bmesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
import weapon_common as wc


def build_spas12():
    wc.reset_scene()
    mat = wc.make_tactical_material()
    bm = bmesh.new()

    # --- 1. Heavy Slab Receiver ---
    rec_prof = [
        (-0.105, -0.028),
        (0.118, -0.026),
        (0.132, 0.024),
        (-0.105, 0.028),
    ]
    wc.add_extruded_profile(bm, rec_prof, -0.020, 0.020, wc.TILE_GUNMETAL, bevel=0.0032, segs=1)
    # Right side ejection port + chrome bolt
    wc.add_box(bm, -0.012, 0.020, 0.006, 0.074, 0.004, 0.018, wc.TILE_BORE_DARK)
    wc.add_box(bm, -0.008, 0.0195, 0.006, 0.056, 0.0035, 0.015, wc.TILE_CHROME_BOLT, bevel=0.0008)
    wc.add_cylinder_y(bm, 0.016, 0.006, 0.018, 0.036, 0.005, 0.005, wc.TILE_STEEL_DARK, segs=8)
    # Left side takedown pins & shell-stop accent
    wc.add_box(bm, -0.016, -0.021, -0.008, 0.095, 0.003, 0.012, wc.TILE_SLATE_GRAY, bevel=0.0008)
    # Rear sight blade
    wc.add_box(bm, 0.088, 0.0, 0.032, 0.026, 0.022, 0.012, wc.TILE_STEEL_DARK, bevel=0.0012)

    # --- 2. Perforated Steel Heat Shield (signature SPAS-12 silhouette!) ---
    wc.add_box(bm, -0.258, 0.0, 0.026, 0.308, 0.038, 0.016, wc.TILE_STEEL_PERF, bevel=0.003)
    # Rounded side skirts on heat shield
    for sy in (-0.019, 0.019):
        wc.add_box(bm, -0.258, sy, 0.012, 0.304, 0.0035, 0.028, wc.TILE_STEEL_PERF, bevel=0.001)
    # Front sight blade atop muzzle clamp
    wc.add_box(bm, -0.402, 0.0, 0.041, 0.018, 0.007, 0.018, wc.TILE_STEEL_DARK, bevel=0.001)

    # --- 3. Heavy Barrel + Under-Barrel Extended Magazine Tube ---
    wc.add_cylinder_x(bm, -0.448, -0.100, 0.0, 0.010, 0.0135, 0.0145, wc.TILE_STEEL_DARK, segs=16)
    wc.add_cylinder_x(bm, -0.451, -0.446, 0.0, 0.010, 0.010, 0.010, wc.TILE_BORE_DARK, segs=12)
    wc.add_cylinder_x(bm, -0.415, -0.100, 0.0, -0.019, 0.0128, 0.0128, wc.TILE_GUNMETAL, segs=14, bevel=0.001)
    # Magazine tube barrel clamp
    wc.add_box(bm, -0.402, 0.0, -0.004, 0.022, 0.030, 0.056, wc.TILE_STEEL_DARK, bevel=0.0018)

    # --- 4. Chunky Ribbed Pump Fore-End ---
    wc.add_ribbed_cylinder_x(bm, -0.340, -0.175, 0.0, -0.018, 0.026, 0.0215, 7, wc.TILE_POLY_BLACK, segs=16)
    # Action bar steel rail hint connecting pump to receiver
    for sy in (-0.016, 0.016):
        wc.add_box(bm, -0.140, sy, -0.016, 0.080, 0.004, 0.007, wc.TILE_ALUM_LIGHT)

    # --- 5. Trigger Guard + Pistol Grip ---
    tg_prof = [(-0.004, -0.054), (0.052, -0.056), (0.062, -0.026), (0.054, -0.026), (0.046, -0.049), (0.002, -0.049)]
    wc.add_extruded_profile(bm, tg_prof, -0.0065, 0.0065, wc.TILE_STEEL_DARK, bevel=0.001)
    wc.add_box(bm, 0.026, 0.0, -0.038, 0.0065, 0.0055, 0.022, wc.TILE_STEEL_BRUSH, bevel=0.0008, rot_euler=(0, -0.22, 0))
    grip_prof = [
        (0.068, -0.024),
        (0.116, -0.022),
        (0.148, -0.122),
        (0.098, -0.128),
        (0.080, -0.078),
    ]
    wc.add_extruded_profile(bm, grip_prof, -0.016, 0.016, wc.TILE_RUBBER_RIB, bevel=0.0038, segs=2)

    # --- 6. Classic Heavy Combat Stock ---
    stock_prof = [
        (0.116, -0.024),
        (0.372, -0.094),
        (0.376, 0.014),
        (0.116, 0.022),
    ]
    wc.add_extruded_profile(bm, stock_prof, -0.0175, 0.0175, wc.TILE_POLY_BLACK, bevel=0.0036, segs=2)
    wc.add_box(bm, 0.378, 0.0, -0.040, 0.014, 0.036, 0.112, wc.TILE_RUBBER_RIB, bevel=0.0025)

    obj = wc.finalize_mesh("spas12_std", bm, mat, sharp_angle_deg=35.0)
    pivots = {
        "Muzzle":        (-0.448, 0.0, 0.010),
        "Grip":          (0.112,  0.0, -0.076),
        "Support":       (-0.258, 0.0, -0.024),
        "MagPivot":      (-0.140, 0.0, -0.024),
        "BoltPivot":     (-0.008, 0.022, 0.006),
        "ScopeMount":    (0.000,  0.0, 0.030),
        "SilencerMount": (-0.448, 0.0, 0.010),
        "EjectPort":     (-0.012, 0.024, 0.006),
    }

    stats, norm_pivots = wc.export_weapon("spas12_std", obj, pivots)
    wc.render_preview_sheet("spas12_std", obj, norm_pivots, fp_hip_offset=(0.185, -0.152, -0.395), fp_length=0.43)
    return stats


if __name__ == "__main__":
    build_spas12()

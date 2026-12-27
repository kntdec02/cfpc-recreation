"""Classic AWM-style bolt-action sniper rifle (original Switchyard model).

Iconic features: olive-drab thumbhole chassis polymer, long free-floating matte
black fluted barrel with rectangular muzzle brake, elevated black telescopic
scope with blue-tinted glass lens & twin turrets, bolt handle, and folded bipod.
"""

import math
import sys
from pathlib import Path

import bmesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
import weapon_common as wc


def build_awm():
    wc.reset_scene()
    mat = wc.make_tactical_material()
    bm = bmesh.new()

    # --- 1. Iconic Olive-Drab Thumbhole Chassis ---
    # Fore-end stock channel
    fore_prof = [
        (-0.295, -0.016),
        (-0.278, -0.036),
        (-0.080, -0.044),
        (0.048, -0.044),
        (0.056, -0.004),
        (-0.295, 0.000),
    ]
    wc.add_extruded_profile(bm, fore_prof, -0.0215, 0.0215, wc.TILE_OLIVE_DRAB, bevel=0.004, segs=2)

    # Rear stock frame with genuine thumbhole cutout! (top cheek bridge + lower grip bridge)
    # Upper cheek bridge
    cheek_prof = [
        (0.052, -0.010),
        (0.398, -0.004),
        (0.398, 0.028),
        (0.180, 0.024),
        (0.052, -0.002),
    ]
    wc.add_extruded_profile(bm, cheek_prof, -0.0185, 0.0185, wc.TILE_OLIVE_DRAB, bevel=0.0035, segs=2)
    # Raised black adjustable cheek rest pad
    wc.add_box(bm, 0.295, 0.0, 0.030, 0.130, 0.034, 0.018, wc.TILE_POLY_BLACK, bevel=0.0035, segs=2)
    # Lower pistol grip section
    grip_prof = [
        (0.046, -0.040),
        (0.118, -0.040),
        (0.145, -0.126),
        (0.095, -0.128),
        (0.068, -0.072),
    ]
    wc.add_extruded_profile(bm, grip_prof, -0.017, 0.017, wc.TILE_OLIVE_DRAB, bevel=0.0038, segs=2)
    # Lower rear buttstock strut + heel plate
    strut_prof = [
        (0.120, -0.122),
        (0.402, -0.106),
        (0.402, -0.064),
        (0.142, -0.096),
    ]
    wc.add_extruded_profile(bm, strut_prof, -0.017, 0.017, wc.TILE_OLIVE_DRAB, bevel=0.003)
    # Rear buttstock vertical web + black rubber recoil pad
    wc.add_box(bm, 0.382, 0.0, -0.040, 0.044, 0.037, 0.132, wc.TILE_OLIVE_DRAB, bevel=0.003)
    wc.add_box(bm, 0.412, 0.0, -0.038, 0.018, 0.040, 0.138, wc.TILE_RUBBER_RIB, bevel=0.0028)
    # Chassis steel side accent plates (gives rich classic two-tone contrast!)
    for ry in (-0.0222, 0.0222):
        wc.add_box(bm, -0.045, ry, -0.020, 0.180, 0.002, 0.024, wc.TILE_GUNMETAL, bevel=0.0005)
    # Folded bipod under fore-end tip
    for by in (-0.016, 0.016):
        wc.add_cylinder_x(bm, -0.292, -0.130, by, -0.045, 0.0075, 0.0075, wc.TILE_STEEL_DARK, segs=10)
        wc.add_box(bm, -0.126, by, -0.046, 0.016, 0.018, 0.020, wc.TILE_RUBBER_RIB, bevel=0.0015)

    # --- 2. Steel Receiver Action, Bolt & Magazine ---
    wc.add_cylinder_x(bm, -0.095, 0.090, 0.0, 0.018, 0.020, 0.020, wc.TILE_GUNMETAL, segs=16, bevel=0.0015)
    wc.add_box(bm, -0.002, 0.0, 0.004, 0.185, 0.038, 0.026, wc.TILE_GUNMETAL, bevel=0.002)
    # Ejection port cutout + shiny bolt cylinder inside
    wc.add_box(bm, -0.008, 0.018, 0.018, 0.068, 0.005, 0.018, wc.TILE_BORE_DARK)
    wc.add_cylinder_x(bm, -0.040, 0.026, 0.015, 0.018, 0.009, 0.009, wc.TILE_CHROME_BOLT, segs=12)
    # Iconic bolt handle + round knob (right side +Y)
    wc.add_cylinder_y(bm, 0.056, 0.018, 0.016, 0.048, 0.005, 0.0045, wc.TILE_STEEL_BRUSH, segs=8)
    wc.add_box(bm, 0.062, 0.050, 0.006, 0.014, 0.014, 0.026, wc.TILE_STEEL_DARK, bevel=0.003, rot_euler=(0.25, 0.25, 0))
    # Rear bolt shroud
    wc.add_cylinder_x(bm, 0.088, 0.114, 0.0, 0.018, 0.0145, 0.0125, wc.TILE_STEEL_DARK, segs=12)
    # Detachable 5/10-round steel box magazine
    wc.add_box(bm, -0.035, 0.0, -0.062, 0.082, 0.026, 0.046, wc.TILE_STEEL_DARK, bevel=0.0018)
    wc.add_box(bm, -0.035, 0.0, -0.084, 0.086, 0.029, 0.008, wc.TILE_SLATE_GRAY, bevel=0.001)
    # Trigger guard + trigger
    tg_prof = [(-0.002, -0.062), (0.048, -0.062), (0.056, -0.038), (0.048, -0.038), (0.042, -0.056), (0.004, -0.056)]
    wc.add_extruded_profile(bm, tg_prof, -0.006, 0.006, wc.TILE_STEEL_DARK, bevel=0.0008)
    wc.add_box(bm, 0.024, 0.0, -0.044, 0.006, 0.005, 0.022, wc.TILE_STEEL_BRUSH, bevel=0.0008, rot_euler=(0, -0.22, 0))

    # --- 3. Long Free-Floating Barrel + Iconic Baffled Muzzle Brake ---
    wc.add_cylinder_x(bm, -0.530, -0.092, 0.0, 0.018, 0.0122, 0.0155, wc.TILE_STEEL_DARK, segs=16)
    # Crisp rectangular dual-chamber muzzle brake
    wc.add_box(bm, -0.562, 0.0, 0.018, 0.066, 0.030, 0.028, wc.TILE_GUNMETAL, bevel=0.0025)
    for mx in (-0.548, -0.576):
        wc.add_box(bm, mx, 0.0, 0.018, 0.012, 0.032, 0.018, wc.TILE_BORE_DARK)
    wc.add_cylinder_x(bm, -0.598, -0.592, 0.0, 0.018, 0.009, 0.009, wc.TILE_BORE_DARK, segs=12)

    # --- 4. Elevated Classic Black Sniper Scope + Blue Glass Lenses ---
    # Picatinny mount rail + twin scope rings
    wc.add_picatinny_rail(bm, -0.088, 0.082, 0.0, 0.036, width=0.022, height=0.007, tile=wc.TILE_STEEL_DARK, pitch=0.015)
    for rx in (-0.056, 0.048):
        wc.add_box(bm, rx, 0.0, 0.058, 0.020, 0.028, 0.030, wc.TILE_STEEL_DARK, bevel=0.0018)
        wc.add_cylinder_x(bm, rx - 0.012, rx + 0.012, 0.0, 0.072, 0.021, 0.021, wc.TILE_GUNMETAL, segs=14, bevel=0.001)
    # Main 30mm tube
    wc.add_cylinder_x(bm, -0.105, 0.095, 0.0, 0.072, 0.0175, 0.0175, wc.TILE_STEEL_DARK, segs=18)
    # Front tapered objective bell (big iconic silhouette!)
    wc.add_cylinder_x(bm, -0.168, -0.104, 0.0, 0.072, 0.0295, 0.0175, wc.TILE_STEEL_DARK, segs=20)
    wc.add_cylinder_x(bm, -0.228, -0.166, 0.0, 0.072, 0.0305, 0.0305, wc.TILE_GUNMETAL, segs=20, bevel=0.0018)
    # Rear ocular eyepiece bell (classic crisp gleaming lens facing FPS player!)
    wc.add_cylinder_x(bm, 0.094, 0.132, 0.0, 0.072, 0.0175, 0.0265, wc.TILE_STEEL_DARK, segs=20)
    wc.add_cylinder_x(bm, 0.130, 0.172, 0.0, 0.072, 0.027, 0.027, wc.TILE_RUBBER_RIB, segs=20, bevel=0.0018)
    # Anti-reflective blue-tinted glass lenses at both ends
    wc.add_cylinder_x(bm, 0.170, 0.1735, 0.0, 0.072, 0.0215, 0.0215, wc.TILE_SCOPE_GLASS, segs=18)
    wc.add_cylinder_x(bm, -0.230, -0.226, 0.0, 0.072, 0.0245, 0.0245, wc.TILE_SCOPE_GLASS, segs=18)
    # Elevation, windage & parallax turrets
    wc.add_box(bm, -0.004, 0.0, 0.074, 0.032, 0.032, 0.032, wc.TILE_GUNMETAL, bevel=0.002)
    wc.add_cylinder_z(bm, -0.004, 0.0, 0.088, 0.114, 0.014, 0.013, wc.TILE_SLATE_GRAY, segs=14, bevel=0.0015)
    wc.add_cylinder_y(bm, -0.004, 0.072, -0.034, 0.034, 0.013, 0.013, wc.TILE_SLATE_GRAY, segs=14)

    obj = wc.finalize_mesh("awm_std", bm, mat, sharp_angle_deg=35.0)
    pivots = {
        "Muzzle":        (-0.595, 0.0, 0.018),
        "Grip":          (0.106,  0.0, -0.076),
        "Support":       (-0.185, 0.0, -0.036),
        "MagPivot":      (-0.035, 0.0, -0.056),
        "BoltPivot":     (0.056,  0.042, 0.018),
        "ScopeMount":    (-0.004, 0.0, 0.045),
        "SilencerMount": (-0.530, 0.0, 0.018),
        "EjectPort":     (-0.008, 0.024, 0.018),
    }

    stats, norm_pivots = wc.export_weapon("awm_std", obj, pivots)
    wc.render_preview_sheet("awm_std", obj, norm_pivots, fp_hip_offset=(0.17, -0.15, -0.405), fp_length=0.60)
    return stats


if __name__ == "__main__":
    build_awm()

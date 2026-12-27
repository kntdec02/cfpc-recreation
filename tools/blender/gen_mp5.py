"""Classic MP5-style submachine gun (original Switchyard model).

Iconic features: compact stamped steel receiver, ribbed round forearm, hooded
circular front sight ring, drum rear diopter sight, slim curved 30-rd magazine,
and collapsible twin-rail buttstock.
"""

import math
import sys
from pathlib import Path

import bmesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
import weapon_common as wc


def build_mp5():
    wc.reset_scene()
    mat = wc.make_tactical_material()
    bm = bmesh.new()

    # --- 1. Compact Stamped Receiver + Upper Cocking Tube ---
    rec_prof = [
        (-0.115, -0.022),
        (0.115, -0.022),
        (0.115, 0.022),
        (-0.115, 0.022),
    ]
    wc.add_extruded_profile(bm, rec_prof, -0.0165, 0.0165, wc.TILE_GUNMETAL, bevel=0.0028, segs=1)
    # Upper cylindrical cocking tube extending forward (classic MP5 signature!)
    wc.add_cylinder_x(bm, -0.258, 0.110, 0.0, 0.024, 0.0135, 0.0135, wc.TILE_STEEL_DARK, segs=14, bevel=0.001)
    # Charging handle knob sticking out left (-Y) facing FPS camera!
    wc.add_box(bm, -0.205, -0.016, 0.028, 0.012, 0.018, 0.009, wc.TILE_ALUM_LIGHT, bevel=0.0012)
    wc.add_cylinder_y(bm, -0.205, 0.028, -0.030, -0.018, 0.006, 0.006, wc.TILE_STEEL_DARK, segs=10)

    # Rear diopter drum sight
    wc.add_cylinder_z(bm, 0.072, 0.0, 0.028, 0.049, 0.012, 0.012, wc.TILE_STEEL_DARK, segs=12, bevel=0.001)
    wc.add_box(bm, 0.072, 0.0, 0.042, 0.032, 0.024, 0.016, wc.TILE_GUNMETAL, bevel=0.0018)

    # Polymer lower trigger pack
    low_prof = [
        (-0.025, -0.040),
        (0.095, -0.036),
        (0.112, -0.012),
        (-0.028, -0.012),
    ]
    wc.add_extruded_profile(bm, low_prof, -0.0145, 0.0145, wc.TILE_POLY_BLACK, bevel=0.0022)
    # Selector switch left side
    wc.add_box(bm, 0.068, -0.0175, -0.022, 0.022, 0.005, 0.006, wc.TILE_SLATE_GRAY, bevel=0.0008, rot_euler=(0, 0.4, 0))
    # Right side ejection port
    wc.add_box(bm, -0.022, 0.017, 0.010, 0.052, 0.004, 0.014, wc.TILE_BORE_DARK)

    # --- 2. Contoured Polymer Tropical Handguard ---
    hg_prof = [
        (-0.245, -0.020),
        (-0.105, -0.026),
        (-0.105, 0.016),
        (-0.245, 0.014),
    ]
    wc.add_extruded_profile(bm, hg_prof, -0.020, 0.020, wc.TILE_POLY_BLACK, bevel=0.006, segs=2)
    wc.add_cylinder_x(bm, -0.252, -0.240, 0.0, 0.008, 0.014, 0.014, wc.TILE_STEEL_DARK, segs=12)

    # --- 3. Barrel, Tri-Lug Muzzle & Iconic Circular Hooded Front Sight ---
    wc.add_cylinder_x(bm, -0.320, -0.240, 0.0, 0.006, 0.0105, 0.0105, wc.TILE_STEEL_DARK, segs=14)
    wc.add_cylinder_x(bm, -0.325, -0.312, 0.0, 0.006, 0.0125, 0.0125, wc.TILE_GUNMETAL, segs=12)
    wc.add_cylinder_x(bm, -0.327, -0.323, 0.0, 0.006, 0.0065, 0.0065, wc.TILE_BORE_DARK, segs=10)
    # Front sight tower + iconic ring hood
    wc.add_box(bm, -0.268, 0.0, 0.032, 0.022, 0.014, 0.044, wc.TILE_STEEL_DARK, bevel=0.0014)
    # Circular hood built from thin segments
    segs = 14
    for i in range(segs):
        a0 = 2.0 * math.pi * i / segs
        a1 = 2.0 * math.pi * (i + 1) / segs
        am = (a0 + a1) * 0.5
        r = 0.0135
        wc.add_box(bm, -0.268, math.cos(am) * r, 0.056 + math.sin(am) * r, 0.018, 0.0032, 0.0062, wc.TILE_STEEL_DARK, rot_euler=(am, 0, 0))
    wc.add_cylinder_z(bm, -0.268, 0.0, 0.044, 0.056, 0.0018, 0.0016, wc.TILE_ALUM_LIGHT, segs=6)

    # --- 4. Slim Curved 30-Round 9mm Magazine ---
    wc.add_box(bm, -0.072, 0.0, -0.032, 0.052, 0.036, 0.024, wc.TILE_GUNMETAL, bevel=0.0018)
    mag_prof = [
        (-0.092, -0.038),
        (-0.052, -0.038),
        (-0.060, -0.096),
        (-0.088, -0.158),
        (-0.126, -0.144),
        (-0.100, -0.092),
    ]
    wc.add_extruded_profile(bm, mag_prof, -0.0105, 0.0105, wc.TILE_SLATE_GRAY, bevel=0.0016)
    wc.add_box(bm, -0.106, 0.0, -0.151, 0.042, 0.023, 0.008, wc.TILE_STEEL_DARK, bevel=0.001, rot_euler=(0, 0.34, 0))

    # --- 5. Trigger Guard + Pistol Grip ---
    tg_prof = [(-0.022, -0.056), (0.040, -0.056), (0.050, -0.032), (0.042, -0.032), (0.034, -0.050), (-0.016, -0.050)]
    wc.add_extruded_profile(bm, tg_prof, -0.006, 0.006, wc.TILE_POLY_BLACK, bevel=0.001)
    wc.add_box(bm, 0.016, 0.0, -0.040, 0.006, 0.005, 0.022, wc.TILE_STEEL_BRUSH, bevel=0.0008, rot_euler=(0, -0.22, 0))
    grip_prof = [
        (0.046, -0.034),
        (0.092, -0.032),
        (0.118, -0.118),
        (0.072, -0.124),
        (0.058, -0.076),
    ]
    wc.add_extruded_profile(bm, grip_prof, -0.0145, 0.0145, wc.TILE_RUBBER_RIB, bevel=0.0036, segs=2)

    # --- 6. Endcap + Collapsible Twin-Rail Buttstock ---
    wc.add_box(bm, 0.122, 0.0, 0.002, 0.024, 0.038, 0.052, wc.TILE_POLY_BLACK, bevel=0.003)
    for sy in (-0.020, 0.020):
        wc.add_box(bm, 0.212, sy, 0.006, 0.175, 0.006, 0.012, wc.TILE_STEEL_DARK, bevel=0.001)
    # Curved rubberized buttplate
    butt_prof = [
        (0.292, 0.022),
        (0.312, 0.022),
        (0.316, -0.068),
        (0.290, -0.062),
    ]
    wc.add_extruded_profile(bm, butt_prof, -0.022, 0.022, wc.TILE_RUBBER_RIB, bevel=0.0035, segs=2)

    obj = wc.finalize_mesh("mp5_std", bm, mat, sharp_angle_deg=35.0)
    pivots = {
        "Muzzle":        (-0.325, 0.0, 0.006),
        "Grip":          (0.082,  0.0, -0.074),
        "Support":       (-0.175, 0.0, -0.020),
        "MagPivot":      (-0.072, 0.0, -0.044),
        "BoltPivot":     (-0.205, -0.020, 0.028),
        "ScopeMount":    (-0.010, 0.0, 0.038),
        "SilencerMount": (-0.312, 0.0, 0.006),
        "EjectPort":     (-0.022, 0.022, 0.010),
    }

    stats, norm_pivots = wc.export_weapon("mp5_std", obj, pivots)
    wc.render_preview_sheet("mp5_std", obj, norm_pivots, fp_hip_offset=(0.18, -0.154, -0.395), fp_length=0.33)
    return stats


if __name__ == "__main__":
    build_mp5()

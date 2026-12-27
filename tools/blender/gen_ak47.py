"""Classic AK-47-style rifle (original Switchyard model).

Iconic features: warm laminated wood stock & dual-piece handguard, dark stamped
steel receiver with ribbed dust cover, strongly curved steel magazine, angled
gas block, hooded front sight tower, and slanted compensator muzzle.
"""

import math
import sys
from pathlib import Path

import bmesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
import weapon_common as wc


def build_ak47():
    wc.reset_scene()
    mat = wc.make_tactical_material()
    bm = bmesh.new()

    # --- 1. Stamped Steel Receiver ---
    rec_prof = [
        (-0.145, -0.032),
        (0.118, -0.032),
        (0.118, 0.020),
        (-0.145, 0.020),
    ]
    wc.add_extruded_profile(bm, rec_prof, -0.0175, 0.0175, wc.TILE_GUNMETAL, bevel=0.0022)

    # Domed stamped dust cover
    cover_prof = [
        (-0.118, 0.018),
        (0.116, 0.018),
        (0.110, 0.044),
        (-0.105, 0.044),
    ]
    wc.add_extruded_profile(bm, cover_prof, -0.0168, 0.0168, wc.TILE_STEEL_DARK, bevel=0.0055, segs=2)
    # Dust cover top stiffening ribs (classic AK detail facing player eye!)
    for rx in (-0.065, -0.025, 0.015, 0.055):
        wc.add_box(bm, rx, 0.0, 0.0435, 0.012, 0.026, 0.003, wc.TILE_SLATE_GRAY, bevel=0.0008)
    # Rear cover release button
    wc.add_box(bm, 0.122, 0.0, 0.025, 0.014, 0.013, 0.013, wc.TILE_ALUM_LIGHT, bevel=0.001)

    # Right side (+Y): bright steel bolt carrier + charging handle + fire selector lever
    wc.add_box(bm, -0.026, 0.0178, 0.020, 0.082, 0.005, 0.016, wc.TILE_STEEL_BRUSH, bevel=0.001)
    wc.add_cylinder_y(bm, -0.048, 0.022, 0.016, 0.040, 0.006, 0.007, wc.TILE_CHROME_BOLT, segs=8)
    wc.add_box(bm, 0.040, 0.0205, 0.006, 0.072, 0.0035, 0.011, wc.TILE_SLATE_GRAY, bevel=0.0008, rot_euler=(0, -0.06, 0))
    # Left side (-Y): scope rail bracket + rivets (crisp camera-facing detail!)
    wc.add_box(bm, 0.032, -0.020, 0.002, 0.095, 0.005, 0.016, wc.TILE_STEEL_DARK, bevel=0.001)
    for rx, rz in ((-0.128, -0.012), (-0.112, 0.004), (0.098, -0.014), (0.082, 0.006)):
        wc.add_cylinder_y(bm, rx, rz, -0.020, 0.020, 0.0038, 0.0038, wc.TILE_ALUM_LIGHT, segs=6)

    # --- 2. Rear Sight Block & Tangent Leaf ---
    rs_prof = [
        (-0.158, 0.018),
        (-0.104, 0.018),
        (-0.110, 0.056),
        (-0.152, 0.052),
    ]
    wc.add_extruded_profile(bm, rs_prof, -0.0145, 0.0145, wc.TILE_GUNMETAL, bevel=0.0015)
    wc.add_box(bm, -0.128, 0.0, 0.056, 0.044, 0.015, 0.007, wc.TILE_SLATE_GRAY, bevel=0.0008, rot_euler=(0, 0.06, 0))

    # --- 3. Classic Laminated Wood Handguards (upper & lower, big color pop!) ---
    hg_low = [
        (-0.296, -0.018),
        (-0.145, -0.028),
        (-0.145, 0.010),
        (-0.296, 0.008),
    ]
    wc.add_extruded_profile(bm, hg_low, -0.0195, 0.0195, wc.TILE_WOOD_LAM, bevel=0.0045, segs=2)
    # Side vent swells on lower handguard
    for ry in (-0.020, 0.020):
        wc.add_box(bm, -0.220, ry, -0.006, 0.110, 0.004, 0.016, wc.TILE_WOOD_LAM, bevel=0.0015)
    # Upper gas-tube wood handguard
    wc.add_cylinder_x(bm, -0.280, -0.156, 0.0, 0.032, 0.0155, 0.0155, wc.TILE_WOOD_LAM, segs=12, bevel=0.002)
    # Dark steel retaining ferrules
    wc.add_cylinder_x(bm, -0.304, -0.292, 0.0, -0.004, 0.021, 0.021, wc.TILE_STEEL_DARK, segs=12)
    wc.add_box(bm, -0.150, 0.0, 0.028, 0.012, 0.026, 0.026, wc.TILE_STEEL_DARK, bevel=0.001)

    # --- 4. Barrel, Cleaning Rod, Gas Block & Hooded Front Sight ---
    wc.add_cylinder_x(bm, -0.455, -0.145, 0.0, 0.006, 0.0112, 0.0125, wc.TILE_STEEL_DARK, segs=14)
    # Iconic gas tube & 45-degree gas block
    wc.add_cylinder_x(bm, -0.342, -0.152, 0.0, 0.032, 0.0105, 0.0105, wc.TILE_STEEL_DARK, segs=12)
    gb_prof = [
        (-0.356, 0.002),
        (-0.326, 0.002),
        (-0.312, 0.044),
        (-0.338, 0.044),
    ]
    wc.add_extruded_profile(bm, gb_prof, -0.0115, 0.0115, wc.TILE_STEEL_DARK, bevel=0.0012)
    # Under-barrel cleaning rod
    wc.add_cylinder_x(bm, -0.435, -0.296, 0.0, -0.010, 0.003, 0.003, wc.TILE_ALUM_LIGHT, segs=8)
    # Slanted AKM muzzle compensator
    wc.add_cylinder_x(bm, -0.486, -0.452, 0.0, 0.006, 0.0125, 0.012, wc.TILE_GUNMETAL, segs=12, bevel=0.001)
    wc.add_cylinder_x(bm, -0.488, -0.483, 0.0, 0.006, 0.007, 0.007, wc.TILE_BORE_DARK, segs=10)
    # Front sight tower with hooded protective ears + post
    fs_prof = [
        (-0.440, 0.004),
        (-0.410, 0.004),
        (-0.414, 0.070),
        (-0.436, 0.070),
    ]
    wc.add_extruded_profile(bm, fs_prof, -0.0085, 0.0085, wc.TILE_STEEL_DARK, bevel=0.001)
    wc.add_box(bm, -0.425, -0.008, 0.075, 0.020, 0.0035, 0.018, wc.TILE_STEEL_DARK, bevel=0.0006)
    wc.add_box(bm, -0.425, 0.008, 0.075, 0.020, 0.0035, 0.018, wc.TILE_STEEL_DARK, bevel=0.0006)
    wc.add_cylinder_z(bm, -0.425, 0.0, 0.064, 0.080, 0.002, 0.0018, wc.TILE_ALUM_LIGHT, segs=6)

    # --- 5. Classic Strongly-Curved 30-Round Banana Magazine ---
    mag_prof = [
        (-0.118, -0.028),
        (-0.044, -0.028),
        (-0.048, -0.084),
        (-0.066, -0.146),
        (-0.104, -0.205),
        (-0.168, -0.180),
        (-0.136, -0.130),
        (-0.122, -0.078),
    ]
    wc.add_extruded_profile(bm, mag_prof, -0.0135, 0.0135, wc.TILE_GUNMETAL, bevel=0.0022, segs=1)
    # Curved stamped side stiffening ribs
    for ry in (-0.0144, 0.0144):
        rib = [(-0.088, -0.044), (-0.078, -0.044), (-0.086, -0.105), (-0.122, -0.180), (-0.132, -0.176), (-0.096, -0.102)]
        wc.add_extruded_profile(bm, rib, ry - 0.0008, ry + 0.0008, wc.TILE_SLATE_GRAY, bevel=0.0)
    wc.add_box(bm, -0.136, 0.0, -0.193, 0.068, 0.029, 0.009, wc.TILE_STEEL_DARK, bevel=0.0012, rot_euler=(0, 0.37, 0))
    # Mag release paddle
    wc.add_box(bm, -0.034, 0.0, -0.048, 0.012, 0.014, 0.026, wc.TILE_SLATE_GRAY, bevel=0.0008, rot_euler=(0, 0.16, 0))

    # --- 6. Open Trigger Guard + Trigger ---
    tg_prof = [
        (-0.028, -0.056),
        (0.044, -0.058),
        (0.056, -0.030),
        (0.048, -0.030),
        (0.038, -0.051),
        (-0.022, -0.049),
    ]
    wc.add_extruded_profile(bm, tg_prof, -0.0055, 0.0055, wc.TILE_STEEL_DARK, bevel=0.0008)
    wc.add_box(bm, 0.012, 0.0, -0.042, 0.0065, 0.0055, 0.024, wc.TILE_STEEL_BRUSH, bevel=0.0008, rot_euler=(0, -0.25, 0))

    # --- 7. Classic Wood Pistol Grip ---
    grip_prof = [
        (0.054, -0.028),
        (0.098, -0.028),
        (0.128, -0.128),
        (0.084, -0.134),
        (0.068, -0.084),
    ]
    wc.add_extruded_profile(bm, grip_prof, -0.0145, 0.0145, wc.TILE_WOOD_DARK, bevel=0.0036, segs=2)

    # --- 8. Angled Fixed Laminated Wood Buttstock ---
    stock_prof = [
        (0.114, -0.030),
        (0.362, -0.106),
        (0.366, 0.006),
        (0.114, 0.018),
    ]
    wc.add_extruded_profile(bm, stock_prof, -0.018, 0.018, wc.TILE_WOOD_LAM, bevel=0.0045, segs=2)
    # Metal buttplate
    wc.add_box(bm, 0.366, 0.0, -0.050, 0.010, 0.034, 0.112, wc.TILE_STEEL_DARK, bevel=0.0018)
    # Sling loop
    wc.add_box(bm, 0.320, -0.020, -0.072, 0.018, 0.006, 0.018, wc.TILE_ALUM_LIGHT, bevel=0.001)

    obj = wc.finalize_mesh("ak47_std", bm, mat, sharp_angle_deg=35.0)
    pivots = {
        "Muzzle":        (-0.486, 0.0, 0.006),
        "Grip":          (0.092,  0.0, -0.078),
        "Support":       (-0.215, 0.0, -0.014),
        "MagPivot":      (-0.082, 0.0, -0.036),
        "BoltPivot":     (-0.026, 0.022, 0.020),
        "ScopeMount":    (0.015,  0.0, 0.048),
        "SilencerMount": (-0.455, 0.0, 0.006),
        "EjectPort":     (-0.026, 0.024, 0.020),
    }

    stats, norm_pivots = wc.export_weapon("ak47_std", obj, pivots)
    wc.render_preview_sheet("ak47_std", obj, norm_pivots, fp_hip_offset=(0.185, -0.152, -0.40), fp_length=0.42)
    return stats


if __name__ == "__main__":
    build_ak47()

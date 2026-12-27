"""Classic M4A1-style military carbine (v2 refined silhouette, proportions & details).

Run:
  blender --background --gpu-backend opengl --python tools/blender/gen_m4a1.py
"""

import math
import sys
from pathlib import Path

import bmesh
import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
import weapon_common as wc


def build_m4a1():
    wc.reset_scene()
    wc.generate_atlas(force=True)
    mat = wc.make_tactical_material()
    bm = bmesh.new()

    # --- 1. Lower & Upper Receiver (authentic slim stepped AR profile) ---
    lower_prof = [
        (-0.106, -0.022),  # magwell front upper
        (-0.102, -0.068),  # magwell front lip
        (-0.024, -0.068),  # magwell rear lip
        (-0.016, -0.036),  # crisp step up into trigger deck!
        (0.056, -0.032),   # trigger deck
        (0.072, -0.034),   # grip mount heel
        (0.116, -0.028),   # rear lower slope
        (0.134, -0.008),   # buffer tower neck
        (0.134, 0.012),    # top rear
        (-0.106, 0.012),   # top front
    ]
    wc.add_extruded_profile(bm, lower_prof, -0.016, 0.016, wc.TILE_GUNMETAL, bevel=0.0022, segs=1)

    # Flared magwell collar rim
    wc.add_box(bm, -0.063, 0.0, -0.064, 0.082, 0.036, 0.010, wc.TILE_GUNMETAL, bevel=0.0018)

    # Upper receiver housing (clean flat-top profile with rounded shoulder bulge)
    upper_prof = [
        (-0.108, 0.008),
        (0.128, 0.008),
        (0.128, 0.039),
        (-0.108, 0.039),
    ]
    wc.add_extruded_profile(bm, upper_prof, -0.017, 0.017, wc.TILE_GUNMETAL, bevel=0.0024, segs=1)
    wc.add_cylinder_x(bm, -0.110, 0.126, 0.0, 0.021, 0.0195, 0.0195, wc.TILE_GUNMETAL, segs=14, bevel=0.0015)

    # Top flat-top Picatinny rail
    wc.add_picatinny_rail(bm, -0.100, 0.118, 0.0, 0.039, width=0.022, height=0.007, tile=wc.TILE_STEEL_DARK, pitch=0.014)

    # --- 2. Classic Detachable Carry Handle (longer, sleeker CF silhouette!) ---
    ch_arch = [
        (-0.092, 0.045),
        (-0.072, 0.080),
        (0.098, 0.080),
        (0.112, 0.045),
        (0.082, 0.045),
        (0.072, 0.066),
        (-0.048, 0.066),
        (-0.064, 0.045),
    ]
    wc.add_extruded_profile(bm, ch_arch, -0.011, 0.011, wc.TILE_GUNMETAL, bevel=0.0018, segs=1)
    # Rear sight protective wings & aperture drum
    wc.add_box(bm, 0.088, -0.0115, 0.086, 0.028, 0.0045, 0.016, wc.TILE_STEEL_DARK, bevel=0.0008)
    wc.add_box(bm, 0.088, 0.0115, 0.086, 0.028, 0.0045, 0.016, wc.TILE_STEEL_DARK, bevel=0.0008)
    wc.add_cylinder_x(bm, 0.084, 0.092, 0.0, 0.087, 0.0068, 0.0068, wc.TILE_STEEL_DARK, segs=10)
    wc.add_cylinder_y(bm, 0.090, 0.078, -0.022, 0.022, 0.0068, 0.0068, wc.TILE_SLATE_GRAY, segs=10)
    # Left-side carry handle clamping thumb nuts
    for nx in (-0.056, 0.062):
        wc.add_cylinder_y(bm, nx, 0.050, -0.023, -0.011, 0.008, 0.008, wc.TILE_SLATE_GRAY, segs=10)
        wc.add_cylinder_y(bm, nx, 0.050, -0.025, -0.022, 0.0038, 0.0038, wc.TILE_ALUM_LIGHT, segs=8)

    # Charging handle T-latch
    wc.add_box(bm, 0.128, 0.0, 0.036, 0.024, 0.044, 0.009, wc.TILE_SLATE_GRAY, bevel=0.0014)
    wc.add_box(bm, 0.118, -0.023, 0.036, 0.017, 0.008, 0.007, wc.TILE_ALUM_LIGHT, bevel=0.0008)

    # --- 3. Receiver Surface Details ---
    # Left side (FPS camera -Y): bolt catch paddle, fire selector, takedown pins, recessed panel
    wc.add_box(bm, -0.016, -0.0195, -0.002, 0.014, 0.0045, 0.028, wc.TILE_SLATE_GRAY, bevel=0.0008)
    wc.add_box(bm, 0.054, -0.0195, -0.010, 0.030, 0.005, 0.0065, wc.TILE_SLATE_GRAY, bevel=0.0008)
    wc.add_cylinder_y(bm, 0.056, -0.010, -0.022, 0.022, 0.0055, 0.0055, wc.TILE_ALUM_LIGHT, segs=8)
    for px, pz in ((-0.095, -0.008), (0.096, -0.006)):
        wc.add_cylinder_y(bm, px, pz, -0.020, 0.020, 0.0052, 0.0052, wc.TILE_ALUM_LIGHT, segs=8)
    # Recessed decorative upper panel on left receiver for crisp value contrast
    wc.add_box(bm, -0.022, -0.0182, 0.020, 0.088, 0.0025, 0.014, wc.TILE_STEEL_DARK, bevel=0.0006)

    # Open Trigger Guard Loop (clear daylight opening!) + curved trigger blade
    tg_prof = [
        (-0.016, -0.062),
        (0.058, -0.064),
        (0.072, -0.034),
        (0.063, -0.034),
        (0.052, -0.057),
        (-0.012, -0.055),
    ]
    wc.add_extruded_profile(bm, tg_prof, -0.0055, 0.0055, wc.TILE_STEEL_DARK, bevel=0.0008)
    wc.add_box(bm, -0.016, 0.0, -0.052, 0.007, 0.011, 0.024, wc.TILE_STEEL_DARK, bevel=0.0008)
    wc.add_box(bm, 0.024, 0.0, -0.044, 0.0065, 0.0055, 0.024, wc.TILE_STEEL_BRUSH, bevel=0.0008, rot_euler=(0, -0.26, 0))

    # Right side (+Y): shell deflector, forward assist, ejection port dust cover
    wc.add_box(bm, 0.046, 0.021, 0.018, 0.024, 0.012, 0.024, wc.TILE_GUNMETAL, bevel=0.002)
    wc.add_cylinder_x(bm, 0.052, 0.098, 0.026, 0.017, 0.0078, 0.0088, wc.TILE_STEEL_DARK, segs=10, bevel=0.001)
    wc.add_box(bm, -0.020, 0.019, 0.018, 0.074, 0.004, 0.017, wc.TILE_STEEL_DARK, bevel=0.0008)
    wc.add_box(bm, -0.020, 0.0175, 0.020, 0.064, 0.0022, 0.012, wc.TILE_BORE_DARK)
    wc.add_box(bm, -0.014, 0.0195, -0.022, 0.018, 0.005, 0.009, wc.TILE_ALUM_LIGHT, bevel=0.0008)

    # --- 4. Delta Ring & Iconic Ribbed Handguard ---
    wc.add_cylinder_x(bm, -0.128, -0.106, 0.0, 0.014, 0.027, 0.030, wc.TILE_STEEL_DARK, segs=18, bevel=0.0014)
    wc.add_ribbed_cylinder_x(bm, -0.298, -0.126, 0.0, 0.014, 0.0285, 0.0235, 9, wc.TILE_POLY_BLACK, segs=16, taper=1.10)
    wc.add_cylinder_x(bm, -0.308, -0.296, 0.0, 0.014, 0.024, 0.025, wc.TILE_STEEL_DARK, segs=16, bevel=0.001)
    for sz in (0.041, -0.013):
        wc.add_box(bm, -0.212, 0.0, sz, 0.162, 0.011, 0.0045, wc.TILE_GUNMETAL, bevel=0.001)

    # --- 5. Barrel, Gas Tube, Bold Triangular Front Sight & Birdcage Flash Hider ---
    wc.add_cylinder_x(bm, -0.338, -0.298, 0.0, 0.014, 0.013, 0.013, wc.TILE_STEEL_DARK, segs=14)
    wc.add_cylinder_x(bm, -0.436, -0.336, 0.0, 0.014, 0.0112, 0.0112, wc.TILE_STEEL_DARK, segs=14)
    wc.add_cylinder_x(bm, -0.418, -0.398, 0.0, 0.014, 0.009, 0.009, wc.TILE_BORE_DARK, segs=12)
    wc.add_cylinder_x(bm, -0.474, -0.436, 0.0, 0.014, 0.0145, 0.0138, wc.TILE_STEEL_DARK, segs=14, bevel=0.0012)
    wc.add_cylinder_x(bm, -0.477, -0.472, 0.0, 0.014, 0.0076, 0.0076, wc.TILE_BORE_DARK, segs=10)
    # Recessed flash hider slots
    for k in range(5):
        ang = math.pi * 0.12 + k * (math.pi * 0.36)
        wc.add_box(bm, -0.456, math.cos(ang) * 0.0132, 0.014 + math.sin(ang) * 0.0132, 0.020, 0.0045, 0.0045, wc.TILE_BORE_DARK)

    # Front sight A-frame tower (stronger iconic triangular taper)
    fs_base = [
        (-0.348, 0.004),
        (-0.304, 0.004),
        (-0.314, 0.092),
        (-0.328, 0.092),
    ]
    wc.add_extruded_profile(bm, fs_base, -0.0085, 0.0085, wc.TILE_STEEL_DARK, bevel=0.0012)
    wc.add_cylinder_x(bm, -0.346, -0.304, 0.0, 0.014, 0.0155, 0.0155, wc.TILE_STEEL_DARK, segs=12)
    wc.add_box(bm, -0.325, 0.0, -0.006, 0.024, 0.012, 0.014, wc.TILE_STEEL_DARK, bevel=0.001)
    # Protective ears + post
    wc.add_box(bm, -0.321, -0.008, 0.096, 0.018, 0.0035, 0.018, wc.TILE_GUNMETAL, bevel=0.0006)
    wc.add_box(bm, -0.321, 0.008, 0.096, 0.018, 0.0035, 0.018, wc.TILE_GUNMETAL, bevel=0.0006)
    wc.add_cylinder_z(bm, -0.321, 0.0, 0.084, 0.100, 0.002, 0.0018, wc.TILE_ALUM_LIGHT, segs=6)
    wc.add_cylinder_x(bm, -0.306, -0.110, 0.0, 0.030, 0.0038, 0.0038, wc.TILE_CHROME_BOLT, segs=8)

    # --- 6. Clean Curved 30-Round STANAG Magazine (ZERO z-fighting!) ---
    mag_prof = [
        (-0.093, -0.062),
        (-0.031, -0.062),
        (-0.037, -0.122),
        (-0.055, -0.186),
        (-0.115, -0.172),
        (-0.099, -0.116),
    ]
    wc.add_extruded_profile(bm, mag_prof, -0.0115, 0.0115, wc.TILE_SLATE_GRAY, bevel=0.0018, segs=1)
    # Raised outer stamping ribs aligned cleanly INSIDE both vertical faces (no overlap)
    for ry in (-0.0124, 0.0124):
        rib1 = [(-0.052, -0.072), (-0.044, -0.072), (-0.050, -0.124), (-0.064, -0.168), (-0.072, -0.166), (-0.058, -0.122)]
        rib2 = [(-0.074, -0.072), (-0.066, -0.072), (-0.072, -0.122), (-0.086, -0.162), (-0.094, -0.160), (-0.080, -0.120)]
        wc.add_extruded_profile(bm, rib1, ry - 0.0008, ry + 0.0008, wc.TILE_GUNMETAL, bevel=0.0)
        wc.add_extruded_profile(bm, rib2, ry - 0.0008, ry + 0.0008, wc.TILE_GUNMETAL, bevel=0.0)
    # Magazine floorplate lip
    wc.add_box(bm, -0.085, 0.0, -0.180, 0.064, 0.026, 0.008, wc.TILE_STEEL_DARK, bevel=0.0012, rot_euler=(0, 0.23, 0))

    # --- 7. Full-Bodied Angled M4 Pistol Grip (no more skinny peg!) ---
    grip_prof = [
        (0.062, -0.028),
        (0.114, -0.024),
        (0.148, -0.126),
        (0.100, -0.138),
        (0.080, -0.090),
        (0.066, -0.066),
    ]
    wc.add_extruded_profile(bm, grip_prof, -0.0155, 0.0155, wc.TILE_RUBBER_RIB, bevel=0.0038, segs=2)
    # Subtle grip heel cap
    wc.add_box(bm, 0.125, 0.0, -0.133, 0.052, 0.032, 0.008, wc.TILE_POLY_BLACK, bevel=0.0015, rot_euler=(0, -0.26, 0))

    # --- 8. Buffer Tube & Collapsible Carbine Buttstock ---
    wc.add_cylinder_x(bm, 0.130, 0.146, 0.0, 0.014, 0.021, 0.020, wc.TILE_SLATE_GRAY, segs=12, bevel=0.001)
    wc.add_cylinder_x(bm, 0.144, 0.348, 0.0, 0.014, 0.017, 0.017, wc.TILE_GUNMETAL, segs=16)
    stock_prof = [
        (0.205, 0.027),
        (0.354, 0.030),
        (0.360, -0.096),
        (0.330, -0.096),
        (0.215, -0.022),
    ]
    wc.add_extruded_profile(bm, stock_prof, -0.0165, 0.0165, wc.TILE_POLY_BLACK, bevel=0.003, segs=1)
    wc.add_cylinder_x(bm, 0.200, 0.358, 0.0, 0.014, 0.0215, 0.0215, wc.TILE_POLY_BLACK, segs=16, bevel=0.0015)
    wc.add_box(bm, 0.360, 0.0, -0.033, 0.013, 0.036, 0.130, wc.TILE_RUBBER_RIB, bevel=0.0022)
    wc.add_box(bm, 0.268, 0.0, -0.024, 0.072, 0.013, 0.018, wc.TILE_SLATE_GRAY, bevel=0.0014, rot_euler=(0, 0.22, 0))
    wc.add_box(bm, 0.324, 0.0, -0.092, 0.018, 0.010, 0.016, wc.TILE_ALUM_LIGHT, bevel=0.001)

    obj = wc.finalize_mesh("m4a1_std", bm, mat, sharp_angle_deg=35.0)

    pivots = {
        "Muzzle":        (-0.476, 0.0, 0.014),
        "Grip":          (0.105,  0.0, -0.080),
        "Support":       (-0.208, 0.0, -0.018),
        "MagPivot":      (-0.062, 0.0, -0.065),
        "BoltPivot":     (0.012,  0.0, 0.024),
        "ScopeMount":    (0.010,  0.0, 0.047),
        "SilencerMount": (-0.436, 0.0, 0.014),
        "EjectPort":     (-0.020, 0.022, 0.020),
    }

    stats, norm_pivots = wc.export_weapon("m4a1_std", obj, pivots)
    wc.render_preview_sheet("m4a1_std", obj, norm_pivots, fp_hip_offset=(0.18, -0.142, -0.41), fp_length=0.42)
    return stats


if __name__ == "__main__":
    build_m4a1()

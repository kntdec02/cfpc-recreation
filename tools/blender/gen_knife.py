"""Classic Combat Knife (original Switchyard standalone melee model).

Iconic features: clip-point brushed steel blade with dark bevel spine, serrated
sawback teeth, recessed fuller groove, heavy steel crossguard, ribbed rubberized
handle with steel spacer rings, and chamfered pommel.
"""

import math
import sys
from pathlib import Path

import bmesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
import weapon_common as wc


def build_knife():
    wc.reset_scene()
    mat = wc.make_tactical_material()
    bm = bmesh.new()

    # --- 1. Clip-Point Combat Blade (muzzle tip at -X) ---
    blade_prof = [
        (-0.168, 0.002),   # needle tip
        (-0.118, 0.016),   # clip-point swedge
        (0.024, 0.019),    # blade spine root
        (0.024, -0.017),   # choil heel
        (-0.098, -0.017),  # straight belly
        (-0.145, -0.008),  # curved upsweep
    ]
    wc.add_extruded_profile(bm, blade_prof, -0.0032, 0.0032, wc.TILE_STEEL_BRUSH, bevel=0.0014, segs=1)
    # Razor edge gleaming highlight strip along bottom cutting belly
    edge_prof = [
        (-0.165, 0.000),
        (-0.145, -0.009),
        (-0.098, -0.019),
        (0.018, -0.018),
        (0.018, -0.012),
        (-0.098, -0.012),
        (-0.142, -0.004),
    ]
    wc.add_extruded_profile(bm, edge_prof, -0.0012, 0.0012, wc.TILE_CHROME_BOLT, bevel=0.0004)
    # Dark recessed fuller groove on both sides
    for fy in (-0.0034, 0.0034):
        wc.add_box(bm, -0.042, fy, 0.005, 0.092, 0.0014, 0.0065, wc.TILE_GUNMETAL)
    # Serrated sawback teeth along rear spine
    for i in range(6):
        tx = -0.056 + i * 0.012
        wc.add_box(bm, tx, 0.0, 0.0172, 0.006, 0.0052, 0.008, wc.TILE_STEEL_DARK, rot_euler=(0, 0.45, 0))

    # --- 2. Steel Crossguard ---
    wc.add_box(bm, 0.028, 0.0, 0.001, 0.012, 0.028, 0.068, wc.TILE_STEEL_DARK, bevel=0.0022)

    # --- 3. Ribbed Rubberized Tactical Handle ---
    wc.add_ribbed_cylinder_x(bm, 0.034, 0.140, 0.0, 0.0, 0.0165, 0.0135, 6, wc.TILE_RUBBER_RIB, segs=14)
    # Brass/steel subtle spacer rings (classic military knife accent)
    wc.add_cylinder_x(bm, 0.034, 0.040, 0.0, 0.0, 0.017, 0.017, wc.TILE_SLATE_GRAY, segs=14)
    wc.add_cylinder_x(bm, 0.136, 0.142, 0.0, 0.0, 0.017, 0.017, wc.TILE_SLATE_GRAY, segs=14)

    # --- 4. Heavy Steel Pommel Buttcap + Lanyard Hole Boss ---
    wc.add_cylinder_x(bm, 0.142, 0.162, 0.0, 0.0, 0.0165, 0.0145, wc.TILE_STEEL_DARK, segs=12, bevel=0.0015)

    obj = wc.finalize_mesh("knife_std", bm, mat, sharp_angle_deg=35.0)
    pivots = {
        "Muzzle":        (-0.168, 0.0, 0.002),
        "Grip":          (0.088,  0.0, 0.0),
        "Support":       (0.088,  0.0, -0.02),
        "MagPivot":      (0.088,  0.0, 0.0),
        "BoltPivot":     (0.028,  0.0, 0.001),
        "ScopeMount":    (0.028,  0.0, 0.020),
        "SilencerMount": (-0.168, 0.0, 0.002),
        "EjectPort":     (0.0,    0.008, 0.0),
    }

    stats, norm_pivots = wc.export_weapon("knife_std", obj, pivots)
    wc.render_preview_sheet("knife_std", obj, norm_pivots, fp_hip_offset=(0.14, -0.11, -0.27), fp_length=0.18)
    return stats


if __name__ == "__main__":
    build_knife()

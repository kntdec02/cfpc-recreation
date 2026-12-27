"""Reusable Blender 5.x procedural weapon pipeline for Switchyard (Phase 7A).

Coordinate convention (matches Godot WeaponModels.gd directly after glTF Y-up export):
  Blender -X  -> glTF -X  -> Godot -Z (muzzle forward after -90 deg Y rot)
  Blender +X  -> glTF +X  -> Godot +Z (stock / rear)
  Blender +Z  -> glTF +Y  -> Godot +Y (top / optic)
  Blender -Z  -> glTF -Y  -> Godot -Y (bottom / magazine & grip)
  Blender +Y  -> glTF -Z  -> Godot +X (right side of gun / ejection port)
  Blender -Y  -> glTF +Z  -> Godot -X (left side of gun, facing FPS player camera)

Every weapon exports:
  - 1 single shared tactical PBR material atlas (1 draw call on mobile!)
  - Vertex-color baked ambient occlusion + top-light readability (COLOR_0)
  - Clean manifold beveled geometry with weighted normals / sharp-edge splits
  - Normalized length along X to [-0.95, +0.95] (WeaponModels.SOURCE_HALF)
  - Named attachment pivots (Muzzle, Grip, Support, MagPivot, BoltPivot, etc.)
  - Editable .blend source, optimized .glb runtime, and 2x2 EEVEE preview sheet
"""

import json
import math
import os
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

REPO_ROOT = Path(__file__).resolve().parents[2]
SRC_DIR = REPO_ROOT / "art" / "weapons" / "src"
OUT_DIR = REPO_ROOT / "art" / "weapons" / "tactical"
PREVIEW_DIR = REPO_ROOT / "build" / "weapon_previews"
ATLAS_ALBEDO = OUT_DIR / "tactical_atlas_albedo.png"
ATLAS_MR = OUT_DIR / "tactical_atlas_mr.png"
ATLAS_NORMAL = OUT_DIR / "tactical_atlas_normal.png"

SOURCE_HALF = 0.95
GRID = 4  # 4x4 = 16 tactical material swatches

# Tile indices
TILE_GUNMETAL = 0       # Classic CF parkerized dark blue-gray metal (receivers)
TILE_STEEL_DARK = 1     # Forged dark barrel steel
TILE_STEEL_BRUSH = 2    # Brushed stainless/silver (Deagle slide, knife blade, bolts)
TILE_POLY_BLACK = 3     # Matte black tactical polymer (stock, rails, frames)
TILE_RUBBER_RIB = 4     # Ribbed/knurled dark rubber grip & handguard
TILE_OLIVE_DRAB = 5     # Iconic AWM olive-drab chassis polymer
TILE_WOOD_LAM = 6       # Classic AK warm orange-brown laminated wood
TILE_WOOD_DARK = 7      # Rich walnut wood (Dragunov/classic stock)
TILE_SCOPE_GLASS = 8    # Deep blue-gray anti-reflective optic lens
TILE_BRASS = 9          # Subtle brass/bronze accent (pins, cartridge/detail)
TILE_ALUM_LIGHT = 10    # Lighter machined aluminum / edge highlight tone
TILE_BORE_DARK = 11     # Near-black interior bore / cavity recess
TILE_TAN_POLY = 12      # Tactical khaki/tan polymer
TILE_CHROME_BOLT = 13   # High-sheen bolt carrier / silver accent
TILE_STEEL_PERF = 14    # Perforated dark steel (heat shield / vent accents)
TILE_SLATE_GRAY = 15    # Mid tactical slate gray (two-tone frames / controls)


def ensure_dirs():
    for d in (SRC_DIR, OUT_DIR, PREVIEW_DIR):
        d.mkdir(parents=True, exist_ok=True)


def _save_png(path: Path, arr_rgba: np.ndarray, colorspace="sRGB"):
    h, w, c = arr_rgba.shape
    img = bpy.data.images.new(name=path.stem, width=w, height=h, alpha=(c == 4))
    img.colorspace_settings.name = colorspace
    # Blender image pixels are bottom-to-top
    flat = np.flipud(arr_rgba).astype(np.float32) / 255.0
    if c == 3:
        rgba = np.ones((h, w, 4), dtype=np.float32)
        rgba[:, :, :3] = flat
        img.pixels.foreach_set(rgba.ravel())
    else:
        img.pixels.foreach_set(flat.ravel())
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def _noise2d(rng, h, w, blur_passes=1):
    n = rng.normal(0.0, 1.0, (h, w)).astype(np.float32)
    for _ in range(blur_passes):
        n = (
            n
            + np.roll(n, 1, 0)
            + np.roll(n, -1, 0)
            + np.roll(n, 1, 1)
            + np.roll(n, -1, 1)
        ) / 5.0
    std = float(np.std(n)) + 1e-6
    return n / std


def _height_to_normal(height: np.ndarray, strength: float = 2.0) -> np.ndarray:
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * strength
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * strength
    nx = -dx
    ny = dy
    nz = np.ones_like(height)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    rgb = np.stack([(nx / norm) * 0.5 + 0.5, (ny / norm) * 0.5 + 0.5, (nz / norm) * 0.5 + 0.5], axis=-1)
    return np.clip(rgb * 255.0, 0, 255).astype(np.uint8)


def generate_atlas(force: bool = False):
    """Create shared 1024x1024 4x4 tactical PBR atlas (albedo, metallic-roughness, normal)."""
    ensure_dirs()
    if not force and ATLAS_ALBEDO.exists() and ATLAS_MR.exists() and ATLAS_NORMAL.exists():
        return

    rng = np.random.default_rng(7070)
    tile_px = 256
    size = tile_px * GRID
    albedo = np.zeros((size, size, 3), dtype=np.float32)
    mr = np.zeros((size, size, 3), dtype=np.float32)  # glTF: R=AO(1), G=Roughness, B=Metallic
    mr[:, :, 0] = 255.0
    height = np.zeros((size, size), dtype=np.float32)

    yy, xx = np.mgrid[0:tile_px, 0:tile_px].astype(np.float32) / tile_px

    # (base_rgb, metallic, roughness, pattern, strength)
    specs = {
        TILE_GUNMETAL:    ((64, 72, 84),    0.58, 0.38, "metal_grain", 0.55),
        TILE_STEEL_DARK:  ((42, 47, 54),    0.72, 0.34, "brushed_x",   0.60),
        TILE_STEEL_BRUSH: ((178, 184, 194), 0.88, 0.24, "brushed_x",   0.70),
        TILE_POLY_BLACK:  ((34, 37, 42),    0.04, 0.58, "stipple",     0.45),
        TILE_RUBBER_RIB:  ((26, 28, 32),    0.03, 0.72, "knurl",       1.40),
        TILE_OLIVE_DRAB:  ((84, 100, 68),   0.04, 0.54, "stipple",     0.55),
        TILE_WOOD_LAM:    ((172, 92, 40),   0.03, 0.42, "wood_lam",    0.95),
        TILE_WOOD_DARK:   ((108, 60, 32),   0.03, 0.46, "wood_dark",   0.85),
        TILE_SCOPE_GLASS: ((34, 62, 104),   0.25, 0.06, "glass",       0.10),
        TILE_BRASS:       ((196, 158, 76),  0.88, 0.28, "brushed_x",   0.45),
        TILE_ALUM_LIGHT:  ((108, 118, 132), 0.68, 0.32, "metal_grain", 0.50),
        TILE_BORE_DARK:   ((12, 13, 15),    0.20, 0.80, "stipple",     0.20),
        TILE_TAN_POLY:    ((158, 138, 104), 0.04, 0.56, "stipple",     0.50),
        TILE_CHROME_BOLT: ((212, 218, 228), 0.92, 0.16, "brushed_x",   0.50),
        TILE_STEEL_PERF:  ((48, 53, 60),    0.72, 0.36, "perf",        1.80),
        TILE_SLATE_GRAY:  ((86, 94, 106),   0.42, 0.40, "metal_grain", 0.50),
    }

    for idx, (rgb, metal, rough, pat, h_str) in specs.items():
        r = idx // GRID
        c = idx % GRID
        y0, y1 = r * tile_px, (r + 1) * tile_px
        x0, x1 = c * tile_px, (c + 1) * tile_px

        base = np.array(rgb, dtype=np.float32)[None, None, :]
        fine = _noise2d(rng, tile_px, tile_px, 0)
        med = _noise2d(rng, tile_px, tile_px, 2)
        h_map = np.zeros((tile_px, tile_px), dtype=np.float32)

        if pat == "metal_grain":
            streak = _noise2d(rng, tile_px, 32, 1)
            streak = np.repeat(streak, tile_px // 32, axis=1)
            mod = 1.0 + 0.022 * fine + 0.020 * med + 0.022 * streak
            col = base * mod[:, :, None]
            r_map = rough + 0.025 * med - 0.015 * streak
            h_map = (0.18 * fine + 0.14 * streak) * 0.18 * h_str
        elif pat == "brushed_x":
            line_n = rng.normal(0.0, 1.0, (tile_px, 1)).astype(np.float32)
            line_n = np.repeat(line_n, tile_px, axis=1)
            mod = 1.0 + 0.022 * line_n + 0.012 * fine + 0.015 * med
            col = base * mod[:, :, None]
            r_map = rough + 0.022 * line_n + 0.015 * med
            h_map = (0.28 * line_n + 0.10 * fine) * 0.14 * h_str
        elif pat == "stipple":
            mod = 1.0 + 0.028 * fine + 0.018 * med
            col = base * mod[:, :, None]
            r_map = rough + 0.025 * fine
            h_map = fine * 0.16 * h_str
        elif pat == "knurl":
            u = np.sin((xx + yy) * math.pi * 24.0)
            v = np.sin((xx - yy) * math.pi * 24.0)
            diamond = np.clip(u * v, -1.0, 1.0)
            mod = 0.85 + 0.22 * diamond + 0.04 * fine
            col = base * mod[:, :, None]
            r_map = rough - 0.08 * diamond
            h_map = diamond * 0.35 * h_str
        elif pat in ("wood_lam", "wood_dark"):
            warp = med * 0.08
            rings = np.sin((yy * 18.0 + warp * 12.0 + xx * 1.8) * math.pi)
            grain = 0.5 + 0.5 * rings
            fiber = _noise2d(rng, tile_px, 16, 1)
            fiber = np.repeat(fiber, tile_px // 16, axis=1)
            if pat == "wood_lam":
                c_dark = np.array([108, 52, 22], dtype=np.float32)
                c_lite = np.array([196, 114, 52], dtype=np.float32)
            else:
                c_dark = np.array([62, 34, 18], dtype=np.float32)
                c_lite = np.array([134, 78, 42], dtype=np.float32)
            t = np.clip(grain * 0.72 + 0.16 * fiber + 0.12, 0.0, 1.0)
            col = c_dark[None, None, :] * (1.0 - t[:, :, None]) + c_lite[None, None, :] * t[:, :, None]
            r_map = rough + 0.08 * (1.0 - grain)
            h_map = (0.4 * rings + 0.2 * fiber) * 0.20 * h_str
        elif pat == "glass":
            grad = 0.75 + 0.55 * (1.0 - np.sqrt((xx - 0.32) ** 2 + (yy - 0.30) ** 2))
            col = base * grad[:, :, None]
            r_map = np.full((tile_px, tile_px), rough, dtype=np.float32)
            h_map = np.zeros_like(xx)
        elif pat == "perf":
            gx = np.abs((xx * 6.0) % 1.0 - 0.5)
            gy = np.abs((yy * 6.0) % 1.0 - 0.5)
            hole = (gx * gx + gy * gy) < 0.065
            mod = 1.0 + 0.06 * fine + 0.04 * med
            col = base * mod[:, :, None]
            col[hole] = np.array([10, 11, 13], dtype=np.float32)
            r_map = np.where(hole, 0.92, rough)
            h_map = np.where(hole, -0.6 * h_str, 0.05 * fine)
        else:
            col = base
            r_map = np.full((tile_px, tile_px), rough, dtype=np.float32)

        albedo[y0:y1, x0:x1] = np.clip(col, 0, 255)
        mr[y0:y1, x0:x1, 1] = np.clip(r_map * 255.0, 0, 255)
        mr[y0:y1, x0:x1, 2] = np.clip(metal * 255.0, 0, 255)
        height[y0:y1, x0:x1] = h_map

    normal = _height_to_normal(height, strength=1.1)
    _save_png(ATLAS_ALBEDO, albedo.astype(np.uint8), "sRGB")
    _save_png(ATLAS_MR, mr.astype(np.uint8), "Non-Color")
    _save_png(ATLAS_NORMAL, normal, "Non-Color")
    print(f"Generated shared tactical atlas: {ATLAS_ALBEDO}")


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_tactical_material(name: str = "TacticalAtlas"):
    """Single shared Principled BSDF reading atlas + vertex color AO."""
    generate_atlas()
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (520, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (220, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    # Albedo texture
    tex_col = nt.nodes.new("ShaderNodeTexImage")
    tex_col.location = (-360, 220)
    img_col = bpy.data.images.load(str(ATLAS_ALBEDO), check_existing=True)
    img_col.colorspace_settings.name = "sRGB"
    tex_col.image = img_col
    tex_col.extension = "CLIP"

    # Vertex color (baked AO + directional cavity shading)
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.location = (-360, -20)
    vc.layer_name = "Col"

    mix = nt.nodes.new("ShaderNodeMix")
    mix.location = (-40, 140)
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    nt.links.new(tex_col.outputs["Color"], mix.inputs["A"])
    nt.links.new(vc.outputs["Color"], mix.inputs["B"])
    nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])

    # Metallic-Roughness texture (glTF convention: G=Roughness, B=Metallic)
    tex_mr = nt.nodes.new("ShaderNodeTexImage")
    tex_mr.location = (-360, -260)
    img_mr = bpy.data.images.load(str(ATLAS_MR), check_existing=True)
    img_mr.colorspace_settings.name = "Non-Color"
    tex_mr.image = img_mr

    sep = nt.nodes.new("ShaderNodeSeparateColor")
    sep.location = (-60, -240)
    nt.links.new(tex_mr.outputs["Color"], sep.inputs["Color"])
    nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
    nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])

    # Normal map
    tex_nrm = nt.nodes.new("ShaderNodeTexImage")
    tex_nrm.location = (-360, -520)
    img_nrm = bpy.data.images.load(str(ATLAS_NORMAL), check_existing=True)
    img_nrm.colorspace_settings.name = "Non-Color"
    tex_nrm.image = img_nrm
    nrm_node = nt.nodes.new("ShaderNodeNormalMap")
    nrm_node.location = (-40, -480)
    nrm_node.inputs["Strength"].default_value = 0.65
    nt.links.new(tex_nrm.outputs["Color"], nrm_node.inputs["Color"])
    nt.links.new(nrm_node.outputs["Normal"], bsdf.inputs["Normal"])

    return mat


def _tile_uv(tile: int, u: float, v: float, pad: float = 0.06) -> tuple:
    r = tile // GRID
    c = tile % GRID
    v_row = (GRID - 1) - r
    uu_c = max(0.0, min(1.0, u))
    vv_c = max(0.0, min(1.0, v))
    uu = (c + pad + (1.0 - 2.0 * pad) * uu_c) / GRID
    vv = (v_row + pad + (1.0 - 2.0 * pad) * vv_c) / GRID
    return (uu, vv)


def assign_box_uv_for_faces(bm: bmesh.types.BMesh, faces, tile: int, uv_scale: float = 2.4, pad: float = 0.06):
    """Per-face planar projection anchored inside the tile (ZERO modulo wrap streaks!)."""
    uv_layer = bm.loops.layers.uv.verify()
    for f in faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        raw = []
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                raw.append((co.x * uv_scale, co.y * uv_scale))
            elif ax >= ay:
                raw.append((co.y * uv_scale, co.z * uv_scale))
            else:
                raw.append((co.x * uv_scale, co.z * uv_scale))
        us = [p[0] for p in raw]
        vs = [p[1] for p in raw]
        u0, u1 = min(us), max(us)
        v0, v1 = min(vs), max(vs)
        du = max(u1 - u0, 1e-4)
        dv = max(v1 - v0, 1e-4)
        # Keep physical texel density when face fits inside swatch; otherwise fit cleanly inside [0.06..0.94]
        su = 1.0 if du <= 0.88 else 0.88 / du
        sv = 1.0 if dv <= 0.88 else 0.88 / dv
        for loop, (ru, rv) in zip(f.loops, raw):
            ul = 0.5 + (ru - (u0 + u1) * 0.5) * su
            vl = 0.5 + (rv - (v0 + v1) * 0.5) * sv
            loop[uv_layer].uv = _tile_uv(tile, ul, vl, pad=pad)


def _tag_and_bevel(bm, geom_verts, geom_edges, tile: int, bevel: float = 0.0, segs: int = 1, uv_scale: float = 2.8, prev_faces=None):
    vset = set(geom_verts)
    faces = [f for f in bm.faces if all(v in vset for v in f.verts)]
    if bevel > 0.0 and geom_edges:
        bmesh.ops.bevel(
            bm,
            geom=list(geom_edges),
            offset=bevel,
            offset_type="OFFSET",
            segments=segs,
            profile=0.5,
            affect="EDGES",
            clamp_overlap=True,
        )
    if prev_faces is not None:
        faces = [f for f in bm.faces if f.is_valid and f not in prev_faces]
    else:
        faces = [f for f in faces if f.is_valid]
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    assign_box_uv_for_faces(bm, faces, tile, uv_scale=uv_scale)
    return faces


def add_box(bm, cx, cy, cz, sx, sy, sz, tile, bevel=0.0, segs=1, rot_euler=(0.0, 0.0, 0.0), uv_scale=2.8):
    prev = set(bm.faces)
    mat = Matrix.Translation((cx, cy, cz)) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((sx, sy, sz, 1.0))
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = ret["verts"]
    vset = set(verts)
    edges = [e for e in bm.edges if e.verts[0] in vset and e.verts[1] in vset]
    return _tag_and_bevel(bm, verts, edges, tile, bevel=bevel, segs=segs, uv_scale=uv_scale, prev_faces=prev)


def add_cylinder_x(bm, x0, x1, cy, cz, r0, r1=None, tile=TILE_STEEL_DARK, segs=16, cap=True, bevel=0.0, uv_scale=3.0):
    prev = set(bm.faces)
    if r1 is None:
        r1 = r0
    length = abs(x1 - x0)
    cx = (x0 + x1) * 0.5
    mat = Matrix.Translation((cx, cy, cz)) @ Matrix.Rotation(math.pi * 0.5, 4, "Y")
    rad1, rad2 = (r0, r1) if x1 >= x0 else (r1, r0)
    ret = bmesh.ops.create_cone(
        bm,
        cap_ends=cap,
        cap_tris=False,
        segments=segs,
        radius1=rad1,
        radius2=rad2,
        depth=length,
        matrix=mat,
    )
    verts = ret["verts"]
    vset = set(verts)
    cap_edges = []
    if bevel > 0.0:
        for e in bm.edges:
            if e.verts[0] in vset and e.verts[1] in vset:
                if abs(e.verts[0].co.x - e.verts[1].co.x) < 1e-4:
                    cap_edges.append(e)
    return _tag_and_bevel(bm, verts, cap_edges, tile, bevel=bevel, segs=1, uv_scale=uv_scale, prev_faces=prev)


def add_cylinder_z(bm, cx, cy, z0, z1, r0, r1=None, tile=TILE_STEEL_DARK, segs=12, cap=True, bevel=0.0, uv_scale=3.0):
    prev = set(bm.faces)
    if r1 is None:
        r1 = r0
    length = abs(z1 - z0)
    cz = (z0 + z1) * 0.5
    mat = Matrix.Translation((cx, cy, cz))
    rad1, rad2 = (r0, r1) if z1 >= z0 else (r1, r0)
    ret = bmesh.ops.create_cone(
        bm, cap_ends=cap, cap_tris=False, segments=segs, radius1=rad1, radius2=rad2, depth=length, matrix=mat
    )
    verts = ret["verts"]
    vset = set(verts)
    cap_edges = []
    if bevel > 0.0:
        for e in bm.edges:
            if e.verts[0] in vset and e.verts[1] in vset:
                if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-4:
                    cap_edges.append(e)
    return _tag_and_bevel(bm, verts, cap_edges, tile, bevel=bevel, segs=1, uv_scale=uv_scale, prev_faces=prev)


def add_cylinder_y(bm, cx, cz, y0, y1, r0, r1=None, tile=TILE_GUNMETAL, segs=12, cap=True, uv_scale=3.0):
    prev = set(bm.faces)
    if r1 is None:
        r1 = r0
    length = abs(y1 - y0)
    cy = (y0 + y1) * 0.5
    mat = Matrix.Translation((cx, cy, cz)) @ Matrix.Rotation(math.pi * 0.5, 4, "X")
    rad1, rad2 = (r1, r0) if y1 >= y0 else (r0, r1)
    ret = bmesh.ops.create_cone(
        bm, cap_ends=cap, cap_tris=False, segments=segs, radius1=rad1, radius2=rad2, depth=length, matrix=mat
    )
    verts = ret["verts"]
    return _tag_and_bevel(bm, verts, [], tile, bevel=0.0, uv_scale=uv_scale, prev_faces=prev)


def add_extruded_profile(bm, profile_xz, y_min, y_max, tile, bevel=0.0, segs=1, uv_scale=2.8):
    """Build a crisp closed solid by extruding a 2D (x, z) polygon from y_min to y_max."""
    prev = set(bm.faces)
    front = [bm.verts.new((x, y_min, z)) for (x, z) in profile_xz]
    back = [bm.verts.new((x, y_max, z)) for (x, z) in profile_xz]
    n = len(profile_xz)
    faces = []
    faces.append(bm.faces.new(front))
    faces.append(bm.faces.new(list(reversed(back))))
    for i in range(n):
        j = (i + 1) % n
        faces.append(bm.faces.new([front[i], back[i], back[j], front[j]]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    verts = front + back
    edges = []
    if bevel > 0.0:
        vset = set(verts)
        edges = [e for e in bm.edges if e.verts[0] in vset and e.verts[1] in vset]
    return _tag_and_bevel(bm, verts, edges, tile, bevel=bevel, segs=segs, uv_scale=uv_scale, prev_faces=prev)


def add_ribbed_cylinder_x(bm, x0, x1, cy, cz, r_outer, r_groove, num_ribs, tile, segs=16, taper=1.0):
    """Classic handguard with real geometric ring grooves (reads dramatically in FP!)."""
    step = (x1 - x0) / num_ribs
    uv_layer = bm.loops.layers.uv.verify()
    rings = []
    xs = []
    for i in range(num_ribs):
        xa = x0 + i * step
        t_a = i / max(num_ribs, 1)
        t_b = (i + 0.5) / max(num_ribs, 1)
        ra = r_outer * (1.0 + (taper - 1.0) * t_a)
        rb = r_groove * (1.0 + (taper - 1.0) * t_b)
        xs.extend([
            (xa, rb),
            (xa + step * 0.18, ra),
            (xa + step * 0.72, ra),
            (xa + step * 0.90, rb),
        ])
    xs.append((x1, r_groove * taper))

    for x, r in xs:
        ring = []
        for s in range(segs):
            ang = (2.0 * math.pi * s) / segs
            ring.append(bm.verts.new((x, cy + math.cos(ang) * r, cz + math.sin(ang) * r)))
        rings.append(ring)

    faces = []
    for i in range(len(rings) - 1):
        ra, rb = rings[i], rings[i + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            faces.append(bm.faces.new([ra[s], ra[sn], rb[sn], rb[s]]))
    faces.append(bm.faces.new(list(reversed(rings[0]))))
    faces.append(bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    assign_box_uv_for_faces(bm, faces, tile, uv_scale=3.2)
    return faces


def add_picatinny_rail(bm, x0, x1, cy, z_base, width=0.022, height=0.008, tile=TILE_GUNMETAL, pitch=0.015):
    """Crisp machined top Picatinny rail with real slot teeth."""
    add_box(bm, (x0 + x1) * 0.5, cy, z_base + height * 0.35, x1 - x0, width * 0.88, height * 0.7, tile, bevel=0.0008)
    x = x0 + pitch * 0.45
    tooth_w = pitch * 0.52
    while x + tooth_w * 0.5 <= x1 - 0.002:
        add_box(bm, x, cy, z_base + height * 0.82, tooth_w, width, height * 0.45, tile, bevel=0.0008)
        x += pitch


def add_tube_curved(bm, points_xyz, radii, tile, segs=12):
    """Lofted tube along 3D polyline (handles, slings, curved pipes)."""
    rings = []
    for idx, (pt, rad) in enumerate(zip(points_xyz, radii)):
        p = Vector(pt)
        if idx == 0:
            tangent = (Vector(points_xyz[1]) - p).normalized()
        elif idx == len(points_xyz) - 1:
            tangent = (p - Vector(points_xyz[idx - 1])).normalized()
        else:
            tangent = (Vector(points_xyz[idx + 1]) - Vector(points_xyz[idx - 1])).normalized()
        up = Vector((0, 0, 1)) if abs(tangent.z) < 0.9 else Vector((0, 1, 0))
        side = tangent.cross(up).normalized()
        up = side.cross(tangent).normalized()
        ring = []
        for s in range(segs):
            ang = 2.0 * math.pi * s / segs
            offset = side * (math.cos(ang) * rad) + up * (math.sin(ang) * rad)
            ring.append(bm.verts.new(p + offset))
        rings.append(ring)

    faces = []
    for i in range(len(rings) - 1):
        ra, rb = rings[i], rings[i + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            faces.append(bm.faces.new([ra[s], ra[sn], rb[sn], rb[s]]))
    faces.append(bm.faces.new(list(reversed(rings[0]))))
    faces.append(bm.faces.new(rings[-1]))
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    assign_box_uv_for_faces(bm, faces, tile, uv_scale=3.0)
    return faces


def finalize_mesh(name: str, bm: bmesh.types.BMesh, mat, sharp_angle_deg: float = 36.0) -> bpy.types.Object:
    """Convert bmesh to clean object with crisp flat/smooth shading split at hard edges."""
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)

    # Set smooth shading then mark sharp edges via Edge Split modifier so glTF normals are razor-crisp
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mod = obj.modifiers.new("EdgeSplit", "EDGE_SPLIT")
    mod.split_angle = math.radians(sharp_angle_deg)
    mod.use_edge_angle = True
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.select_set(False)
    return obj


def bake_vertex_ao(obj: bpy.types.Object, samples: int = 18, max_dist: float = 0.14):
    """Fast deterministic BVHTree AO + subtle top-down classic-CF readability gradient."""
    mesh = obj.data
    bvh = BVHTree.FromObject(obj, bpy.context.evaluated_depsgraph_get())

    # Golden-angle hemisphere sample directions
    dirs = []
    for i in range(samples):
        t = (i + 0.5) / samples
        phi = math.acos(1.0 - t * 0.92)
        theta = i * 2.39996323
        dirs.append(Vector((math.sin(phi) * math.cos(theta), math.sin(phi) * math.sin(theta), math.cos(phi))))

    v_ao = np.ones(len(mesh.vertices), dtype=np.float32)
    zs = np.array([v.co.z for v in mesh.vertices], dtype=np.float32)
    z_min, z_max = float(zs.min()), float(zs.max())
    z_span = max(z_max - z_min, 1e-4)

    for idx, v in enumerate(mesh.vertices):
        n = v.normal.normalized() if v.normal.length > 1e-5 else Vector((0, 0, 1))
        up = Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((1, 0, 0))
        t1 = n.cross(up).normalized()
        t2 = n.cross(t1).normalized()
        origin = v.co + n * 0.0025
        occ = 0.0
        for d in dirs:
            ray_dir = (t1 * d.x + t2 * d.y + n * d.z).normalized()
            loc, hnorm, hidx, dist = bvh.ray_cast(origin, ray_dir, max_dist)
            if loc is not None:
                occ += 1.0 - (dist / max_dist) * 0.72
        ao = 1.0 - (occ / samples) * 0.62
        # Subtle top-down gradient so top bevels/carry handle read crisply (classic CF look)
        top_bias = 0.88 + 0.20 * ((v.co.z - z_min) / z_span)
        n_lift = 0.94 + 0.10 * max(n.z, 0.0)
        val = max(0.36, min(1.06, ao * top_bias * n_lift))
        v_ao[idx] = val

    if "Col" in mesh.color_attributes:
        mesh.color_attributes.remove(mesh.color_attributes["Col"])
    ca = mesh.color_attributes.new(name="Col", type="BYTE_COLOR", domain="CORNER")
    for poly in mesh.polygons:
        for li in poly.loop_indices:
            vi = mesh.loops[li].vertex_index
            c = float(v_ao[vi])
            ca.data[li].color = (c, c, c, 1.0)


def normalize_object_and_pivots(obj: bpy.types.Object, pivots: dict, target_half: float = SOURCE_HALF):
    """Scale & shift weapon so its X bounds are exactly [-target_half, +target_half]."""
    xs = [v.co.x for v in obj.data.vertices]
    x_min, x_max = min(xs), max(xs)
    length = x_max - x_min
    cx = (x_min + x_max) * 0.5
    ys = [v.co.y for v in obj.data.vertices]
    cy = (min(ys) + max(ys)) * 0.5
    # Keep vertical origin anchored near barrel axis (z=0 in authoring coords)
    s = (target_half * 2.0) / max(length, 1e-5)

    for v in obj.data.vertices:
        v.co.x = (v.co.x - cx) * s
        v.co.y = (v.co.y - cy) * s
        v.co.z = v.co.z * s
    obj.data.update()

    norm_pivots = {}
    for k, pt in pivots.items():
        norm_pivots[k] = (
            (pt[0] - cx) * s,
            (pt[1] - cy) * s,
            pt[2] * s,
        )
    return norm_pivots, s


def add_pivot_empties(pivots: dict, parent: bpy.types.Object):
    empties = []
    for name, loc in pivots.items():
        emp = bpy.data.objects.new(name, None)
        emp.empty_display_type = "PLAIN_AXES"
        emp.empty_display_size = 0.08
        emp.location = loc
        bpy.context.collection.objects.link(emp)
        emp.parent = parent
        empties.append(emp)
    return empties


def _weapon_stats(obj: bpy.types.Object) -> dict:
    mesh = obj.data
    tris = sum(max(0, len(p.vertices) - 2) for p in mesh.polygons)
    xs = [v.co.x for v in mesh.vertices]
    ys = [v.co.y for v in mesh.vertices]
    zs = [v.co.z for v in mesh.vertices]
    return {
        "verts": len(mesh.vertices),
        "tris": tris,
        "materials": len(mesh.materials),
        "bbox_min": [round(min(xs), 4), round(min(ys), 4), round(min(zs), 4)],
        "bbox_max": [round(max(xs), 4), round(max(ys), 4), round(max(zs), 4)],
    }


def _pivot_to_weapon_models_pair(pt):
    """Convert normalized Blender pivot to WeaponModels (frac_from_muzzle, height)."""
    frac = (pt[0] + SOURCE_HALF) / (2.0 * SOURCE_HALF)
    return [round(frac, 4), round(pt[2], 4)]


def export_weapon(weapon_id: str, obj: bpy.types.Object, pivots: dict, export_blend: bool = True):
    ensure_dirs()
    norm_pivots, scale_factor = normalize_object_and_pivots(obj, pivots)
    # Bake AO after normalization so max_dist is consistent across every weapon
    bake_vertex_ao(obj, samples=18, max_dist=0.22)
    empties = add_pivot_empties(norm_pivots, obj)

    blend_path = SRC_DIR / f"{weapon_id}.blend"
    glb_path = OUT_DIR / f"{weapon_id}.glb"

    if export_blend:
        bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))

    # Select only weapon mesh + pivot empties for GLB export
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    for e in empties:
        e.select_set(True)
    bpy.context.view_layer.objects.active = obj

    bpy.ops.export_scene.gltf(
        filepath=str(glb_path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_tangents=False,
        export_vertex_color="ACTIVE",
        export_materials="NONE",
        export_extras=False,
    )

    stats = _weapon_stats(obj)
    stats["id"] = weapon_id
    stats["glb_bytes"] = glb_path.stat().st_size
    stats["scale_to_norm"] = round(scale_factor, 4)
    stats["pivots_norm"] = {k: [round(c, 4) for c in v] for k, v in norm_pivots.items()}
    stats["weapon_models_muzzle"] = _pivot_to_weapon_models_pair(norm_pivots["Muzzle"])
    stats["weapon_models_handle"] = _pivot_to_weapon_models_pair(norm_pivots["Grip"])
    stats["weapon_models_support"] = _pivot_to_weapon_models_pair(norm_pivots["Support"])

    meta_path = SRC_DIR / f"{weapon_id}_metrics.json"
    meta_path.write_text(json.dumps(stats, indent=2), encoding="utf-8")
    print(f"[{weapon_id}] tris={stats['tris']} verts={stats['verts']} glb={stats['glb_bytes']/1024:.1f}KB "
          f"muzzle={stats['weapon_models_muzzle']} grip={stats['weapon_models_handle']} support={stats['weapon_models_support']}")
    return stats, norm_pivots


def _look_at(cam_obj, eye: Vector, target: Vector, up=Vector((0, 0, 1))):
    direction = (target - eye).normalized()
    quat = direction.to_track_quat("-Z", "Y")
    cam_obj.location = eye
    cam_obj.rotation_euler = quat.to_euler()


def _setup_studio_lighting():
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    if hasattr(scene, "eevee") and hasattr(scene.eevee, "taa_render_samples"):
        scene.eevee.taa_render_samples = 8
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.exposure = 0.35

    world = bpy.data.worlds.new("PreviewWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.20, 0.22, 0.26, 1.0)
        bg.inputs["Strength"].default_value = 0.9

    lights = [
        ("Key",  "SUN", 3.6, (0.94, 0.97, 1.0),  (math.radians(48), math.radians(15), math.radians(-130))),
        ("Fill", "SUN", 2.1, (0.80, 0.88, 1.0),  (math.radians(65), 0.0, math.radians(40))),
        ("Rim",  "SUN", 2.4, (0.96, 0.98, 1.0),  (math.radians(125), 0.0, math.radians(15))),
    ]
    for name, ltype, energy, col, rot in lights:
        ld = bpy.data.lights.new(name, ltype)
        ld.energy = energy
        ld.color = col
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = rot
        bpy.context.collection.objects.link(lo)


def render_preview_sheet(weapon_id: str, obj: bpy.types.Object, norm_pivots: dict, fp_hip_offset=(0.18, -0.142, -0.41), fp_length=0.40):
    """Render 4 views with BLENDER_EEVEE and stitch into a 2x2 PNG contact sheet."""
    _setup_studio_lighting()
    scene = bpy.context.scene
    scene.render.resolution_x = 640
    scene.render.resolution_y = 360
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"

    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.clip_start = 0.01
    cam_data.clip_end = 50.0
    cam = bpy.data.objects.new("PreviewCam", cam_data)
    bpy.context.collection.objects.link(cam)
    scene.camera = cam

    views = [
        ("side",  Vector((0.0, -2.75, -0.02)), Vector((0.0, 0.0, -0.02)), 42.0),
        ("hero",  Vector((-1.48, 2.05, 0.80)), Vector((0.02, 0.0, -0.02)), 46.0),
        ("rear",  Vector((1.72, -1.02, 0.62)), Vector((-0.12, 0.0, 0.02)), 50.0),
    ]
    rendered = []
    for tag, eye, target, fov in views:
        cam_data.lens_unit = "FOV"
        cam_data.angle = math.radians(fov)
        _look_at(cam, eye, target)
        out_p = PREVIEW_DIR / f"{weapon_id}_{tag}.png"
        scene.render.filepath = str(out_p)
        bpy.ops.render.render(write_still=True)
        rendered.append(out_p)

    # 4th panel: True first-person gameplay perspective matching Switchyard camera & cant!
    # Re-position camera relative to weapon grip so it mimics WeaponModels + FirstPersonView exactly.
    # In Blender coords: muzzle is -X, player camera sits behind +X and slightly left (-Y) and above (+Z).
    grip = Vector(norm_pivots["Grip"])
    cam_data.angle = math.radians(68.0)
    scale_fp = (fp_length / (SOURCE_HALF * 2.0)) * 1.75 * 0.85
    # Inverse of hip offset (weapon at (+x right, -y down, -z forward) in Godot camera space)
    # In Blender: forward=-X, right=+Y, up=+Z
    ox, oy, oz = fp_hip_offset[0] * 0.85, fp_hip_offset[1] * 0.85, fp_hip_offset[2] * 0.85
    # Camera eye relative to Grip in Blender coords
    eye_fp = grip + Vector((-oz / scale_fp, -ox / scale_fp, -oy / scale_fp))
    # Slight inward cant toward crosshair (rotate look slightly to -Y, +Z)
    target_fp = eye_fp + Vector((-1.0, 0.055, -0.02)) * 2.0
    _look_at(cam, eye_fp, target_fp)
    out_fp = PREVIEW_DIR / f"{weapon_id}_fp.png"
    scene.render.filepath = str(out_fp)
    bpy.ops.render.render(write_still=True)
    rendered.append(out_fp)

    # Stitch 2x2 contact sheet using Blender image buffers (no PIL required!)
    w, h = 640, 360
    sheet = np.zeros((h * 2, w * 2, 4), dtype=np.float32)
    positions = [(0, 0), (0, w), (h, 0), (h, w)]
    for p, (y0, x0) in zip(rendered, positions):
        img = bpy.data.images.load(str(p))
        px = np.array(img.pixels[:], dtype=np.float32).reshape((h, w, 4))
        px = np.flipud(px)
        sheet[y0:y0 + h, x0:x0 + w] = px
        bpy.data.images.remove(img)

    sheet_path = PREVIEW_DIR / f"{weapon_id}_sheet.png"
    _save_png(sheet_path, np.clip(sheet * 255.0, 0, 255).astype(np.uint8), "sRGB")
    print(f"Saved preview sheet: {sheet_path}")
    return sheet_path

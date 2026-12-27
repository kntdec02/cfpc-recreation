"""Batch build all Phase 7A classic tactical weapon assets and write metrics report."""

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import gen_ak47
import gen_awm
import gen_deagle
import gen_knife
import gen_m4a1
import gen_mp5
import gen_spas12
import weapon_common as wc


def main():
    builders = [
        gen_m4a1.build_m4a1,
        gen_ak47.build_ak47,
        gen_awm.build_awm,
        gen_deagle.build_deagle,
        gen_mp5.build_mp5,
        gen_spas12.build_spas12,
        gen_knife.build_knife,
    ]
    report = []
    for fn in builders:
        stats = fn()
        report.append(stats)

    out_json = wc.SRC_DIR / "phase7a_metrics.json"
    out_json.write_text(json.dumps(report, indent=2), encoding="utf-8")
    total_kb = sum(s["glb_bytes"] for s in report) / 1024.0
    print(f"=== PHASE 7A BUILD COMPLETE: {len(report)} weapons, {total_kb:.1f} KB total GLB ===")
    for s in report:
        print(f"  {s['id']:12s} tris={s['tris']:5d} verts={s['verts']:5d} glb={s['glb_bytes']/1024:6.1f}KB")


if __name__ == "__main__":
    main()

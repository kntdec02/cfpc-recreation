#!/usr/bin/env python3
"""Reference footage frame-by-frame analyzer for Switchyard (CrossFire PC study).

Operates strictly on local reference video files (kept outside the repo).
Outputs:
  - Contact sheets (PNG) with exact frame index & timestamp stamps
  - Motion curves (PNG + JSON): background optical flow (camera pan/tilt/recoil),
    HUD-masked weapon ROI motion (sway/reload/switch/kick), brightness flashes
    (muzzle flash / scope transitions), and audio onset peaks (shot cadence,
    reload/switch clicks, footsteps).

Usage:
  python tools/ref_analysis/analyze_clip.py <video.mp4> --id <ref_id> \
      --out-dir <out_dir> [--start 0 --end 10] [--cols 5 --rows 4] [--step 2]
"""
from __future__ import annotations

import argparse
import json
import subprocess
import wave
from pathlib import Path

import cv2
import imageio_ffmpeg
import matplotlib
import numpy as np

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from scipy.signal import find_peaks  # noqa: E402


def probe_video(path: Path) -> dict:
    cap = cv2.VideoCapture(str(path))
    if not cap.isOpened():
        raise RuntimeError(f"Cannot open video: {path}")
    fps = float(cap.get(cv2.CAP_PROP_FPS) or 0.0)
    frames = int(cap.get(cv2.CAP_PROP_FRAME_COUNT) or 0)
    width = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH) or 0)
    height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT) or 0)
    cap.release()
    return {
        "file": path.name,
        "width": width,
        "height": height,
        "fps": round(fps, 4),
        "frame_count": frames,
        "duration_s": round(frames / fps, 3) if fps > 0 else 0.0,
    }


def extract_audio_envelope(video_path: Path, wav_path: Path, start_s: float, end_s: float | None):
    ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
    cmd = [ffmpeg, "-y", "-hide_banner", "-loglevel", "error", "-ss", f"{start_s:.3f}"]
    if end_s is not None:
        cmd += ["-t", f"{max(0.1, end_s - start_s):.3f}"]
    cmd += ["-i", str(video_path), "-vn", "-ac", "1", "-ar", "16000", str(wav_path)]
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0 or not wav_path.exists():
        return None
    with wave.open(str(wav_path), "rb") as wf:
        sr = wf.getframerate()
        raw = wf.readframes(wf.getnframes())
    samples = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
    if samples.size < sr // 20:
        return None
    hop = max(1, int(sr * 0.01))  # 10 ms resolution
    win = hop * 2
    n = max(1, (samples.size - win) // hop)
    rms = np.array([
        float(np.sqrt(np.mean(samples[i * hop : i * hop + win] ** 2) + 1e-12))
        for i in range(n)
    ])
    times = start_s + np.arange(n) * (hop / sr)
    # Onset strength: positive first derivative of RMS
    flux = np.maximum(0.0, np.diff(rms, prepend=rms[0]))
    threshold = max(0.02, float(np.percentile(flux, 92)))
    peaks, props = find_peaks(flux, height=threshold, distance=6)  # >= 60 ms apart
    peak_times = [round(float(times[p]), 3) for p in peaks]
    intervals = [round(peak_times[i + 1] - peak_times[i], 3) for i in range(len(peak_times) - 1)]
    return {
        "times": times,
        "rms": rms,
        "flux": flux,
        "peak_times_s": peak_times,
        "peak_heights": [round(float(h), 4) for h in props.get("peak_heights", [])],
        "peak_intervals_s": intervals,
    }


def make_contact_sheet(frames: list[tuple[int, float, np.ndarray]], out_path: Path, cols: int = 5):
    if not frames:
        return
    h, w = frames[0][2].shape[:2]
    tw = 320
    th = max(120, int(round(h * (tw / w))))
    rows = (len(frames) + cols - 1) // cols
    sheet = np.zeros((rows * th, cols * tw, 3), dtype=np.uint8)
    for idx, (fnum, ts, img) in enumerate(frames):
        r, c = divmod(idx, cols)
        tile = cv2.resize(img, (tw, th), interpolation=cv2.INTER_AREA)
        label = f"f{fnum}  {ts:.3f}s"
        cv2.rectangle(tile, (0, 0), (155, 22), (0, 0, 0), -1)
        cv2.putText(tile, label, (5, 16), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 255, 180), 1, cv2.LINE_AA)
        sheet[r * th : (r + 1) * th, c * tw : (c + 1) * tw] = tile
    cv2.imwrite(str(out_path), sheet)


def analyze_segment(video_path: Path, out_dir: Path, ref_id: str,
                    start_s: float, end_s: float | None, step: int, max_tiles: int, cols: int):
    meta = probe_video(video_path)
    fps = meta["fps"] or 30.0
    total_dur = meta["duration_s"]
    end_s = min(total_dur, end_s) if end_s is not None else total_dur
    start_s = max(0.0, start_s)
    f_start = int(round(start_s * fps))
    f_end = int(round(end_s * fps))

    cap = cv2.VideoCapture(str(video_path))
    cap.set(cv2.CAP_PROP_POS_FRAMES, f_start)

    sample_frames = []
    # Pick evenly spaced indices if segment has more than max_tiles * step frames
    span = max(1, f_end - f_start)
    tile_stride = max(step, int(np.ceil(span / max(1, max_tiles))))

    prev_gray = None
    times = []
    bg_dx, bg_dy, bg_mag = [], [], []
    wpn_dx, wpn_dy, wpn_mag = [], [], []
    center_luma = []
    edge_darkness = []  # detects sniper black scope overlay
    scene_diff = []

    fnum = f_start
    while fnum < f_end:
        ok, frame = cap.read()
        if not ok:
            break
        ts = fnum / fps
        if (fnum - f_start) % tile_stride == 0 and len(sample_frames) < max_tiles:
            sample_frames.append((fnum, ts, frame.copy()))

        small = cv2.resize(frame, (320, 180), interpolation=cv2.INTER_AREA)
        gray = cv2.cvtColor(small, cv2.COLOR_BGR2GRAY)
        h, w = gray.shape

        # Center brightness (muzzle flash / hit flash / explosion)
        c_roi = gray[int(h * 0.35):int(h * 0.65), int(w * 0.35):int(w * 0.65)]
        center_luma.append(float(np.mean(c_roi)))

        # Outer border darkness (sniper scope overlay detector)
        border = np.concatenate([
            gray[:, :int(w * 0.14)].ravel(),
            gray[:, int(w * 0.86):].ravel(),
        ])
        edge_darkness.append(float(np.mean(border < 18)))

        if prev_gray is not None:
            diff = float(np.mean(np.abs(gray.astype(np.float32) - prev_gray.astype(np.float32))))
            scene_diff.append(diff)
            flow = cv2.calcOpticalFlowFarneback(
                prev_gray, gray, None, 0.5, 2, 13, 2, 5, 1.1, 0
            )
            # Upper-center background ROI (camera motion proxy)
            bg_flow = flow[int(h * 0.12):int(h * 0.55), int(w * 0.2):int(w * 0.8)]
            bdx = float(np.median(bg_flow[..., 0]))
            bdy = float(np.median(bg_flow[..., 1]))
            bg_dx.append(bdx)
            bg_dy.append(bdy)
            bg_mag.append(float(np.hypot(bdx, bdy)))

            # Lower-right viewmodel ROI (CF right-handed weapon placement)
            w_flow = flow[int(h * 0.5):int(h * 0.98), int(w * 0.45):int(w * 0.98)]
            wdx = float(np.median(w_flow[..., 0])) - bdx
            wdy = float(np.median(w_flow[..., 1])) - bdy
            wpn_dx.append(wdx)
            wpn_dy.append(wdy)
            wpn_mag.append(float(np.hypot(wdx, wdy)))
        else:
            scene_diff.append(0.0)
            bg_dx.append(0.0)
            bg_dy.append(0.0)
            bg_mag.append(0.0)
            wpn_dx.append(0.0)
            wpn_dy.append(0.0)
            wpn_mag.append(0.0)

        times.append(round(ts, 4))
        prev_gray = gray
        fnum += 1
    cap.release()

    out_dir.mkdir(parents=True, exist_ok=True)
    sheet_path = out_dir / f"{ref_id}_sheet.png"
    make_contact_sheet(sample_frames, sheet_path, cols=cols)

    wav_tmp = out_dir / f"_{ref_id}_tmp.wav"
    audio = extract_audio_envelope(video_path, wav_tmp, start_s, end_s)
    if wav_tmp.exists():
        wav_tmp.unlink()

    # Plot curves
    fig, axes = plt.subplots(4, 1, figsize=(11, 8), sharex=True)
    t = np.array(times)
    axes[0].plot(t, bg_dx, label="cam dx (px/frame)", linewidth=1.0)
    axes[0].plot(t, bg_dy, label="cam dy (px/frame)", linewidth=1.0)
    axes[0].set_ylabel("BG Flow")
    axes[0].legend(loc="upper right", fontsize=8)
    axes[0].set_title(f"{ref_id} ({meta['file']}  {start_s:.2f}s–{end_s:.2f}s @ {fps:.2f} fps)")
    axes[0].grid(alpha=0.3)

    axes[1].plot(t, wpn_dx, label="wpn dx-bg", linewidth=1.0)
    axes[1].plot(t, wpn_dy, label="wpn dy-bg", linewidth=1.0)
    axes[1].plot(t, wpn_mag, label="|wpn|", linewidth=0.9, alpha=0.7)
    axes[1].set_ylabel("Wpn ROI")
    axes[1].legend(loc="upper right", fontsize=8)
    axes[1].grid(alpha=0.3)

    axes[2].plot(t, center_luma, label="center luma", color="orange", linewidth=1.0)
    ax2r = axes[2].twinx()
    ax2r.plot(t, edge_darkness, label="edge dark (scope)", color="purple", linewidth=1.0, alpha=0.8)
    ax2r.set_ylabel("Scope mask", color="purple")
    axes[2].set_ylabel("Luma")
    axes[2].grid(alpha=0.3)

    if audio is not None:
        axes[3].plot(audio["times"], audio["rms"], label="audio RMS", color="teal", linewidth=0.9)
        for pt in audio["peak_times_s"][:40]:
            axes[3].axvline(pt, color="red", alpha=0.35, linewidth=0.8)
        axes[3].legend(loc="upper right", fontsize=8)
    axes[3].set_ylabel("Audio RMS")
    axes[3].set_xlabel("Timestamp (s)")
    axes[3].grid(alpha=0.3)

    plot_path = out_dir / f"{ref_id}_curves.png"
    fig.tight_layout()
    fig.savefig(plot_path, dpi=120)
    plt.close(fig)

    # Detect scope segments (border darkness > 0.75)
    scope_arr = np.array(edge_darkness) > 0.75
    scope_ranges = []
    in_seg = False
    seg_s = 0.0
    for i, val in enumerate(scope_arr):
        if val and not in_seg:
            in_seg = True
            seg_s = times[i]
        elif not val and in_seg:
            in_seg = False
            if times[i] - seg_s >= 0.08:
                scope_ranges.append([round(seg_s, 3), round(times[i], 3), round(times[i] - seg_s, 3)])
    if in_seg and times:
        scope_ranges.append([round(seg_s, 3), round(times[-1], 3), round(times[-1] - seg_s, 3)])

    # Detect sharp visual cut / transition frames
    diff_arr = np.array(scene_diff)
    cut_indices = [i for i in range(1, len(diff_arr)) if diff_arr[i] > max(28.0, float(np.percentile(diff_arr, 98.5)))]

    summary = {
        "ref_id": ref_id,
        "video": meta,
        "segment": {
            "start_s": round(start_s, 3),
            "end_s": round(end_s, 3),
            "frame_start": f_start,
            "frame_end": f_end,
            "frames_analyzed": len(times),
            "tile_stride_frames": tile_stride,
        },
        "motion_stats": {
            "bg_flow_mag_mean": round(float(np.mean(bg_mag)), 3) if bg_mag else 0.0,
            "bg_flow_mag_p95": round(float(np.percentile(bg_mag, 95)), 3) if bg_mag else 0.0,
            "bg_dy_min": round(float(np.min(bg_dy)), 3) if bg_dy else 0.0,
            "bg_dy_max": round(float(np.max(bg_dy)), 3) if bg_dy else 0.0,
            "wpn_flow_mag_mean": round(float(np.mean(wpn_mag)), 3) if wpn_mag else 0.0,
            "wpn_flow_mag_p95": round(float(np.percentile(wpn_mag, 95)), 3) if wpn_mag else 0.0,
            "center_luma_mean": round(float(np.mean(center_luma)), 2) if center_luma else 0.0,
            "center_luma_max": round(float(np.max(center_luma)), 2) if center_luma else 0.0,
        },
        "scope_segments_s": scope_ranges[:25],
        "high_motion_or_cut_times_s": [round(times[i], 3) for i in cut_indices[:25]],
        "audio_onsets": {
            "count": len(audio["peak_times_s"]) if audio else 0,
            "peak_times_s": audio["peak_times_s"][:40] if audio else [],
            "peak_intervals_s": audio["peak_intervals_s"][:39] if audio else [],
        },
        "artifacts": {
            "contact_sheet": sheet_path.name,
            "curves_plot": plot_path.name,
        },
    }
    json_path = out_dir / f"{ref_id}_metrics.json"
    json_path.write_text(json.dumps(summary, indent=2), encoding="utf-8")
    print(f"Analyzed {ref_id}: {len(times)} frames, {len(sample_frames)} tiles -> {out_dir}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("video", type=Path)
    ap.add_argument("--id", required=True)
    ap.add_argument("--out-dir", type=Path, required=True)
    ap.add_argument("--start", type=float, default=0.0)
    ap.add_argument("--end", type=float, default=None)
    ap.add_argument("--step", type=int, default=2)
    ap.add_argument("--max-tiles", type=int, default=25)
    ap.add_argument("--cols", type=int, default=5)
    args = ap.parse_args()
    analyze_segment(args.video, args.out_dir, args.id, args.start, args.end, args.step, args.max_tiles, args.cols)


if __name__ == "__main__":
    main()

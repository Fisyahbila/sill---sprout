#!/usr/bin/env python3
"""
Sill & Sprout — Automated Game Trailer Builder
==============================================
Merakit video trailer 1280x720 @ 30fps (H.264 + AAC) dari seluruh klip di:
  D:\\Kuliah\\Semester 5\\Generative AI\\Sill & Sprout\\Trailer Clips

Fitur Utama:
1. Scan & urutkan seluruh klip video secara otomatis (clip1_menu .. clip5_bloom_shop).
2. Auto-crop area black bar rekaman layar (x=62..1857, y=0..1009) & normalisasi ke 1280x720 (16:9), 30 fps, tanpa audio mentah.
3. Trim bagian awal/akhir klip yang diam serta gabungkan seluruh segmen dengan transisi crossfade halus (0.5 detik / 15 frame).
4. Tambahkan Title Card pembuka & End Card penutup bergaya Cozy Lo-Fi Pastel menggunakan aset asli game,
   serta badge caption tipis di pojok kanan bawah yang tidak menutupi area gameplay utama.
5. Pasang musik latar BGM dari proyek (res://assets/audio/bgm/bgm_day.ogg & bgm_night.ogg) dengan loop/crossfade mulus,
   volume nyaman (0.85), fade-in (1.2s) di awal, dan fade-out lembut (2.0s) di akhir.
6. Simpan hasil akhir ke:
   - D:\\Kuliah\\Semester 5\\Generative AI\\Sill & Sprout\\Trailer Clips\\SillAndSprout_Trailer.mp4
   - D:\\Godot\\sill-&-sprout\\builds\\SillAndSprout_Trailer.mp4
"""

from collections import deque
import json
import os
import re
import shutil
import subprocess
import sys
from typing import Dict, Iterator, List, Tuple

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

CLIPS_DIR = r"D:\Kuliah\Semester 5\Generative AI\Sill & Sprout\Trailer Clips"
PROJECT_ROOT = r"D:\Godot\sill-&-sprout"
OUTPUT_TRAILER_PRIMARY = os.path.join(CLIPS_DIR, "SillAndSprout_Trailer.mp4")
OUTPUT_TRAILER_BUILDS = os.path.join(PROJECT_ROOT, "builds", "SillAndSprout_Trailer.mp4")

TARGET_W = 1280
TARGET_H = 720
TARGET_FPS = 30
CROSSFADE_DUR = 0.50
CROSSFADE_FRAMES = int(round(CROSSFADE_DUR * TARGET_FPS))  # 15 frames
FRAME_BYTES = TARGET_W * TARGET_H * 3


def find_binary(name: str) -> str:
    candidates = [
        rf"C:\Program Files\Synfig\bin\{name}.exe",
        rf"C:\Program Files\Krita (x64)\bin\{name}.exe",
    ]
    for c in candidates:
        if os.path.isfile(c):
            return c
    found = shutil.which(name)
    if found:
        return found
    raise FileNotFoundError(f"Binary tidak ditemukan: {name}")


def natural_sort_key(filename: str):
    return [int(t) if t.isdigit() else t.lower() for t in re.split(r"(\d+)", filename)]


def probe_video(ffprobe_bin: str, path: str) -> Dict:
    out = subprocess.check_output(
        [ffprobe_bin, "-v", "quiet", "-print_format", "json", "-show_format", "-show_streams", path]
    ).decode("utf-8")
    return json.loads(out)


def detect_active_crop_and_trim(
    ffmpeg_bin: str,
    ffprobe_bin: str,
    path: str,
    total_dur: float,
) -> Tuple[Tuple[int, int, int, int], float, float]:
    """
    Deteksi area non-hitam (viewport game aktif) dan rentang waktu aktif (tanpa jeda diam di awal/akhir).
    Mengembalikan: ((crop_w, crop_h, crop_x, crop_y), trim_start, trim_end)
    """
    info_probe = probe_video(ffprobe_bin, path)
    v_stream = next(s for s in info_probe["streams"] if s.get("codec_type") == "video")
    src_w = int(v_stream["width"])
    src_h = int(v_stream["height"])

    mid_t = max(0.2, min(total_dur * 0.5, 2.0))
    cmd_frame = [
        ffmpeg_bin,
        "-v",
        "quiet",
        "-ss",
        f"{mid_t:.2f}",
        "-i",
        path,
        "-vframes",
        "1",
        "-f",
        "rawvideo",
        "-pix_fmt",
        "rgb24",
        "-",
    ]
    raw_f = subprocess.check_output(cmd_frame)
    frame = np.frombuffer(raw_f, dtype=np.uint8).reshape(src_h, src_w, 3)
    row_means = frame.mean(axis=(1, 2))
    col_means = frame.mean(axis=(0, 2))
    non_black_y = np.where(row_means > 15.0)[0]
    non_black_x = np.where(col_means > 15.0)[0]

    if len(non_black_x) > 100 and len(non_black_y) > 100:
        x0, x1 = int(non_black_x.min()), int(non_black_x.max())
        y0, y1 = int(non_black_y.min()), int(non_black_y.max())
        cw = ((x1 - x0 + 1) // 2) * 2
        ch = ((y1 - y0 + 1) // 2) * 2
        crop_box = (cw, ch, x0, y0)
    else:
        crop_box = (src_w, src_h, 0, 0)

    cmd_mot = [
        ffmpeg_bin,
        "-v",
        "quiet",
        "-i",
        path,
        "-vf",
        "fps=4,scale=320:180",
        "-f",
        "rawvideo",
        "-pix_fmt",
        "rgb24",
        "-",
    ]
    raw_m = subprocess.check_output(cmd_mot)
    frames = np.frombuffer(raw_m, dtype=np.uint8).reshape(-1, 180, 320, 3).astype(np.float32)
    if len(frames) > 2:
        diffs = np.abs(frames[1:] - frames[:-1]).mean(axis=(1, 2, 3))
        active_idx = np.where(diffs > 0.35)[0]
        if len(active_idx) > 0:
            t_start = max(0.0, (active_idx[0] * 0.25) - 0.25)
            t_end = min(total_dur, ((active_idx[-1] + 1) * 0.25) + 0.45)
        else:
            t_start, t_end = 0.0, total_dur
    else:
        t_start, t_end = 0.0, total_dur

    if total_dur <= 3.0 or (t_end - t_start) < 2.2:
        t_start = 0.0
        t_end = total_dur

    return crop_box, round(t_start, 2), round(t_end, 2)


def load_font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    font_candidates = [
        r"C:\Windows\Fonts\segoeuib.ttf" if bold else r"C:\Windows\Fonts\segoeui.ttf",
        r"C:\Windows\Fonts\arialbd.ttf" if bold else r"C:\Windows\Fonts\arial.ttf",
        r"C:\Windows\Fonts\calibrib.ttf" if bold else r"C:\Windows\Fonts\calibri.ttf",
    ]
    for fp in font_candidates:
        if os.path.isfile(fp):
            return ImageFont.truetype(fp, size)
    return ImageFont.load_default()


def build_card_rgb_array(is_opening: bool) -> np.ndarray:
    """
    Buat frame RGB (720, 1280, 3) bergaya Cozy Lo-Fi Pastel untuk Title Card pembuka / End Card penutup.
    """
    bg_path = os.path.join(PROJECT_ROOT, "assets", "art", "environment", "bg_home_screen.png")
    title_path = os.path.join(PROJECT_ROOT, "assets", "art", "ui", "title_game.png")

    if os.path.isfile(bg_path):
        bg = Image.open(bg_path).convert("RGBA").resize((TARGET_W, TARGET_H), Image.Resampling.LANCZOS)
        bg = bg.filter(ImageFilter.GaussianBlur(radius=1.5))
    else:
        bg = Image.new("RGBA", (TARGET_W, TARGET_H), (230, 237, 221, 255))

    veil = Image.new("RGBA", (TARGET_W, TARGET_H), (250, 243, 230, 72 if is_opening else 96))
    canvas = Image.alpha_composite(bg, veil)

    if os.path.isfile(title_path):
        logo = Image.open(title_path).convert("RGBA")
        lw, lh = 660, 264
        logo_res = logo.resize((lw, lh), Image.Resampling.LANCZOS)
        lx = (TARGET_W - lw) // 2
        ly = 135 if is_opening else 115
        canvas.alpha_composite(logo_res, (lx, ly))

    overlay = Image.new("RGBA", (TARGET_W, TARGET_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    font_main = load_font(26, bold=True)
    font_sub = load_font(19, bold=False)

    if is_opening:
        pill_rect = [370, 442, 910, 526]
        draw.rounded_rectangle(pill_rect, radius=22, fill=(250, 243, 230, 238), outline=(140, 109, 83, 255), width=3)
        draw.text((TARGET_W // 2, 469), "Cozy Lo-Fi Plant Puzzle", font=font_main, fill=(74, 55, 40, 255), anchor="mm")
        draw.text((TARGET_W // 2, 503), "Merge Seeds · Shape Weather · Nurture Your Windowsill", font=font_sub, fill=(140, 109, 83, 255), anchor="mm")
    else:
        pill_rect = [330, 415, 950, 535]
        draw.rounded_rectangle(pill_rect, radius=24, fill=(250, 243, 230, 242), outline=(140, 109, 83, 255), width=3)
        draw.text((TARGET_W // 2, 452), "Grow Your Cozy Window Garden", font=font_main, fill=(74, 55, 40, 255), anchor="mm")
        draw.text((TARGET_W // 2, 495), "5 Plant Species · 5 Pot Varieties · Day & Night Lo-Fi Cycle", font=font_sub, fill=(140, 109, 83, 255), anchor="mm")

    final_img = Image.alpha_composite(canvas, overlay).convert("RGB")
    return np.array(final_img, dtype=np.uint8)


def build_caption_overlay(caption_text: str) -> Tuple[np.ndarray, np.ndarray, Tuple[int, int, int, int]]:
    """
    Buat potongan kecil RGBA untuk pill caption di pojok kanan bawah agar blending per-frame sangat cepat.
    Mengembalikan: (rgb_patch float32, alpha_patch float32, (y0, y1, x0, x1))
    """
    img = Image.new("RGBA", (TARGET_W, TARGET_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    font = load_font(18, bold=True)
    bbox = draw.textbbox((0, 0), caption_text, font=font)
    tw = bbox[2] - bbox[0]
    pad_x = 22
    pill_w = tw + pad_x * 2
    pill_h = 38
    x1 = TARGET_W - 24
    x0 = x1 - pill_w
    y1 = TARGET_H - 18
    y0 = y1 - pill_h

    draw.rounded_rectangle([x0, y0, x1, y1], radius=14, fill=(250, 243, 230, 225), outline=(140, 109, 83, 245), width=2)
    draw.text(((x0 + x1) // 2, (y0 + y1) // 2), caption_text, font=font, fill=(74, 55, 40, 255), anchor="mm")

    arr = np.array(img.crop((x0, y0, x1 + 1, y1 + 1)), dtype=np.float32)
    rgb_patch = arr[:, :, :3]
    alpha_patch = arr[:, :, 3:4] / 255.0
    return rgb_patch, alpha_patch, (y0, y1 + 1, x0, x1 + 1)


def caption_for_clip(filename: str) -> str:
    low = filename.lower()
    if "menu" in low:
        return "Cozy Lo-Fi Aesthetic"
    if "nursery" in low:
        return "2048 Nursery Mode — Merge Seeds into Ready Seedlings"
    if "weather" in low:
        return "2048 Weather Mode — Harvest Rain Clouds & Full Suns"
    if "windowsill" in low:
        return "Windowsill Garden — Plant, Water & Bask in Sunlight"
    if "bloom" in low or "shop" in low:
        return "Full Bloom Harvest, Pot Shop & Complete Collection"
    return "Sill & Sprout Gameplay"


def iter_static_card_frames(card_rgb: np.ndarray, num_frames: int, fade_edge: str = "") -> Iterator[np.ndarray]:
    for i in range(num_frames):
        frame = card_rgb
        if fade_edge == "in" and i < 18:
            alpha = float(i + 1) / 18.0
            frame = (card_rgb.astype(np.float32) * alpha).astype(np.uint8)
        elif fade_edge == "out" and i >= num_frames - 24:
            rem = num_frames - 1 - i
            alpha = max(0.0, float(rem) / 24.0)
            frame = (card_rgb.astype(np.float32) * alpha).astype(np.uint8)
        yield frame


def iter_clip_frames(
    ffmpeg_bin: str,
    src_path: str,
    t_start: float,
    used_dur: float,
    crop_box: Tuple[int, int, int, int],
    caption_text: str,
) -> Iterator[np.ndarray]:
    cw, ch, cx, cy = crop_box
    vf_str = (
        f"crop={cw}:{ch}:{cx}:{cy},"
        f"scale={TARGET_W}:{TARGET_H}:force_original_aspect_ratio=decrease:flags=lanczos,"
        f"pad={TARGET_W}:{TARGET_H}:(ow-iw)/2:(oh-ih)/2:color=0xFAF3E6,"
        f"fps={TARGET_FPS}"
    )
    cmd = [
        ffmpeg_bin,
        "-v",
        "quiet",
        "-ss",
        f"{t_start:.2f}",
        "-t",
        f"{used_dur:.2f}",
        "-i",
        src_path,
        "-vf",
        vf_str,
        "-f",
        "rawvideo",
        "-pix_fmt",
        "rgb24",
        "-",
    ]
    rgb_patch, alpha_patch, (y0, y1, x0, x1) = build_caption_overlay(caption_text)
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, bufsize=FRAME_BYTES * 2)
    try:
        while True:
            buf = proc.stdout.read(FRAME_BYTES)
            if not buf or len(buf) < FRAME_BYTES:
                break
            frame = np.frombuffer(buf, dtype=np.uint8).reshape(TARGET_H, TARGET_W, 3).copy()
            roi = frame[y0:y1, x0:x1].astype(np.float32)
            frame[y0:y1, x0:x1] = (roi * (1.0 - alpha_patch) + rgb_patch * alpha_patch).astype(np.uint8)
            yield frame
    finally:
        if proc.stdout:
            proc.stdout.close()
        proc.wait()


def stream_segments_with_crossfade(segments: List[Iterator[np.ndarray]], out_pipe) -> int:
    """
    Alirkan seluruh segmen ke stdin encoder FFmpeg sambil melakukan crossfade 15 frame (0.50 detik)
    di antara setiap pasangan segmen berturut-turut.
    """
    total_written = 0
    tail_buffer: deque = deque()

    for seg_idx, seg_iter in enumerate(segments):
        if seg_idx > 0 and len(tail_buffer) > 0:
            n_xfade = len(tail_buffer)
            for i in range(n_xfade):
                prev_f = tail_buffer.popleft().astype(np.float32)
                try:
                    next_f = next(seg_iter).astype(np.float32)
                except StopIteration:
                    out_pipe.write(prev_f.astype(np.uint8).tobytes())
                    total_written += 1
                    continue
                alpha = float(i + 1) / float(n_xfade + 1)
                blended = ((1.0 - alpha) * prev_f + alpha * next_f).astype(np.uint8)
                out_pipe.write(blended.tobytes())
                total_written += 1

        for frame in seg_iter:
            tail_buffer.append(frame)
            if len(tail_buffer) > CROSSFADE_FRAMES:
                oldest = tail_buffer.popleft()
                out_pipe.write(oldest.tobytes())
                total_written += 1

    while tail_buffer:
        out_pipe.write(tail_buffer.popleft().tobytes())
        total_written += 1

    return total_written


def build_trailer() -> int:
    ffmpeg_bin = find_binary("ffmpeg")
    ffprobe_bin = find_binary("ffprobe")

    if not os.path.isdir(CLIPS_DIR):
        print(f"[ERR] Folder klip tidak ditemukan: {CLIPS_DIR}")
        return 1

    raw_files = [
        fn
        for fn in os.listdir(CLIPS_DIR)
        if fn.lower().endswith((".mp4", ".mov", ".mkv", ".avi", ".webm"))
        and "trailer" not in fn.lower()
    ]
    raw_files.sort(key=natural_sort_key)

    if not raw_files:
        print("[ERR] Tidak ada file klip video ditemukan.")
        return 1

    print(f"=== DITEMUKAN {len(raw_files)} KLIP SUMBER ===")
    clip_specs: List[Dict] = []
    for fn in raw_files:
        src_path = os.path.join(CLIPS_DIR, fn)
        info = probe_video(ffprobe_bin, src_path)
        v_str = next((s for s in info.get("streams", []) if s.get("codec_type") == "video"), {})
        src_dur = float(info.get("format", {}).get("duration", v_str.get("duration", 0.0)))
        crop_box, t_start, t_end = detect_active_crop_and_trim(ffmpeg_bin, ffprobe_bin, src_path, src_dur)
        used_dur = round(max(1.8, t_end - t_start), 2)
        cap_text = caption_for_clip(fn)
        cw, ch, cx, cy = crop_box
        clip_specs.append(
            {
                "name": fn,
                "path": src_path,
                "src_dur": round(src_dur, 2),
                "t_start": t_start,
                "t_end": t_end,
                "used_dur": used_dur,
                "crop_box": crop_box,
                "caption": cap_text,
            }
        )
        print(f"  [OK] {fn:22s} | {src_dur:5.2f}s -> {used_dur:5.2f}s ({t_start:.2f}s..{t_end:.2f}s) | crop={cw}x{ch}+{cx}+{cy}")

    open_dur = 2.20
    close_dur = 2.60
    num_segments = len(clip_specs) + 2
    est_total_dur = (
        open_dur
        + sum(c["used_dur"] for c in clip_specs)
        + close_dur
        - (num_segments - 1) * CROSSFADE_DUR
    )

    open_card_rgb = build_card_rgb_array(is_opening=True)
    close_card_rgb = build_card_rgb_array(is_opening=False)

    segments: List[Iterator[np.ndarray]] = [
        iter_static_card_frames(open_card_rgb, int(round(open_dur * TARGET_FPS)), fade_edge="in")
    ]
    for cs in clip_specs:
        segments.append(
            iter_clip_frames(
                ffmpeg_bin,
                cs["path"],
                cs["t_start"],
                cs["used_dur"],
                cs["crop_box"],
                cs["caption"],
            )
        )
    segments.append(
        iter_static_card_frames(close_card_rgb, int(round(close_dur * TARGET_FPS)), fade_edge="out")
    )

    bgm_day_ogg = os.path.join(PROJECT_ROOT, "assets", "audio", "bgm", "bgm_day.ogg")
    bgm_night_ogg = os.path.join(PROJECT_ROOT, "assets", "audio", "bgm", "bgm_night.ogg")
    chosen_bgm = bgm_night_ogg if os.path.isfile(bgm_night_ogg) else bgm_day_ogg

    aud_fade_out = round(max(1.0, est_total_dur - 2.0), 2)
    af_str = f"volume=0.85,afade=t=in:st=0:d=1.20,afade=t=out:st={aud_fade_out:.2f}:d=2.00"

    os.makedirs(os.path.dirname(OUTPUT_TRAILER_PRIMARY), exist_ok=True)
    cmd_encode = [
        ffmpeg_bin,
        "-y",
        "-v",
        "error",
        "-f",
        "rawvideo",
        "-pix_fmt",
        "rgb24",
        "-s",
        f"{TARGET_W}x{TARGET_H}",
        "-r",
        str(TARGET_FPS),
        "-i",
        "-",
        "-stream_loop",
        "-1",
        "-i",
        chosen_bgm,
        "-map",
        "0:v:0",
        "-map",
        "1:a:0",
        "-af",
        af_str,
        "-c:v",
        "libx264",
        "-preset",
        "medium",
        "-crf",
        "19",
        "-pix_fmt",
        "yuv420p",
        "-c:a",
        "aac",
        "-b:a",
        "192k",
        "-ar",
        "44100",
        "-shortest",
        "-movflags",
        "+faststart",
        OUTPUT_TRAILER_PRIMARY,
    ]

    print("=== MERENDER TRAILER FINAL (1280x720 @ 30fps) ===")
    enc_proc = subprocess.Popen(cmd_encode, stdin=subprocess.PIPE)
    total_frames = stream_segments_with_crossfade(segments, enc_proc.stdin)
    if enc_proc.stdin:
        enc_proc.stdin.close()
    ret = enc_proc.wait()
    if ret != 0:
        print(f"[ERR] FFmpeg keluar dengan kode {ret}")
        return ret

    os.makedirs(os.path.dirname(OUTPUT_TRAILER_BUILDS), exist_ok=True)
    shutil.copyfile(OUTPUT_TRAILER_PRIMARY, OUTPUT_TRAILER_BUILDS)

    final_info = probe_video(ffprobe_bin, OUTPUT_TRAILER_PRIMARY)
    v_out = next((s for s in final_info.get("streams", []) if s.get("codec_type") == "video"), {})
    a_out = next((s for s in final_info.get("streams", []) if s.get("codec_type") == "audio"), {})
    final_dur = float(final_info.get("format", {}).get("duration", total_frames / float(TARGET_FPS)))
    size_mb = os.path.getsize(OUTPUT_TRAILER_PRIMARY) / (1024.0 * 1024.0)

    print("=== TRAILER BERHASIL DIBUAT ===")
    print(f"Output Utama  : {OUTPUT_TRAILER_PRIMARY}")
    print(f"Salinan Build : {OUTPUT_TRAILER_BUILDS}")
    print(f"Resolusi/FPS  : {v_out.get('width')}x{v_out.get('height')} @ {v_out.get('r_frame_rate')} fps ({v_out.get('codec_name')})")
    print(f"Audio Stream  : {a_out.get('codec_name')} {a_out.get('sample_rate')} Hz ({a_out.get('channels')} ch)")
    print(f"Total Frame   : {total_frames} frames ({final_dur:.2f} detik)")
    print(f"Ukuran File   : {size_mb:.2f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(build_trailer())

#!/usr/bin/env python3
"""
Sill & Sprout — Fase 5 Asset Processing & Import Pipeline
=========================================================
Mengolah seluruh aset visual (Art) dan audio (BGM & SFX) dari folder sumber lokal:
- Art   : D:\\Kuliah\\Semester 5\\Generative AI\\Sill & Sprout\\Art
- Audio : D:\\Kuliah\\Semester 5\\Generative AI\\Sill & Sprout\\Audio

Menuju struktur proyek Godot:
- res://assets/art/tiles/       (256x256 PNG transparan)
- res://assets/art/plants/      (512x512 PNG transparan)
- res://assets/art/pots/        (512x512 PNG transparan)
- res://assets/art/environment/ (1280x720 PNG; window_frame.png dengan kaca transparan)
- res://assets/art/ui/          (256x256 PNG transparan untuk ikon, panel proporsional untuk UI box)
- res://assets/audio/bgm/       (bgm_day & bgm_night)
- res://assets/audio/sfx/       (sfx_tile_slide, sfx_dewdrop, sfx_petal_chime, sfx_bloom, sfx_ui_click)
"""

import os
import shutil
import sys
from collections import deque
from typing import Dict, List, Optional, Tuple

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SOURCE_ART_DIR = r"D:\Kuliah\Semester 5\Generative AI\Sill & Sprout\Art"
SOURCE_AUDIO_DIR = r"D:\Kuliah\Semester 5\Generative AI\Sill & Sprout\Audio"
PROJECT_ROOT = r"D:\Godot\sill-&-sprout"
ASSETS_ROOT = os.path.join(PROJECT_ROOT, "assets")


def find_source_file(base_dir: str, candidates: List[str]) -> Optional[str]:
    """Cari file sumber dari daftar kandidat path relatif (termasuk variasi ekstensi .png.jpg / .jpg / .png / .wav)."""
    for rel in candidates:
        full = os.path.join(base_dir, rel)
        if os.path.isfile(full):
            return full
        for ext in [".png.jpg", ".jpg", ".jpeg", ".png", ".ogg.wav", ".wav", ".ogg"]:
            if os.path.isfile(full + ext):
                return full + ext
    # Fallback pencarian nama file secara rekursif (case-insensitive)
    target_basenames = {os.path.basename(c).lower() for c in candidates}
    for root, _, files in os.walk(base_dir):
        for fname in files:
            fl = fname.lower()
            for tb in target_basenames:
                if fl == tb or fl.startswith(tb + "."):
                    return os.path.join(root, fname)
    return None


def flood_fill_exterior_background(mask_candidate: np.ndarray, seed_points: List[Tuple[int, int]]) -> np.ndarray:
    """BFS flood-fill pada boolean array 2D dari titik-titik seed."""
    h, w = mask_candidate.shape
    visited = np.zeros((h, w), dtype=bool)
    q = deque()
    for sx, sy in seed_points:
        if 0 <= sx < w and 0 <= sy < h and mask_candidate[sy, sx] and not visited[sy, sx]:
            visited[sy, sx] = True
            q.append((sx, sy))

    while q:
        x, y = q.popleft()
        if x > 0 and mask_candidate[y, x - 1] and not visited[y, x - 1]:
            visited[y, x - 1] = True
            q.append((x - 1, y))
        if x + 1 < w and mask_candidate[y, x + 1] and not visited[y, x + 1]:
            visited[y, x + 1] = True
            q.append((x + 1, y))
        if y > 0 and mask_candidate[y - 1, x] and not visited[y - 1, x]:
            visited[y - 1, x] = True
            q.append((x, y - 1))
        if y + 1 < h and mask_candidate[y + 1, x] and not visited[y + 1, x]:
            visited[y + 1, x] = True
            q.append((x, y + 1))
    return visited


def find_interior_white_holes(
    r: np.ndarray,
    g: np.ndarray,
    b: np.ndarray,
    exterior_bg: np.ndarray,
) -> np.ndarray:
    """
    Deteksi kantong latar putih (#FFFFFF) yang terperangkap di dalam loop tertutup
    (seperti sela-sela ranting/daun tanaman, lubang gagang cangkir pot_vintage,
    lubang tengah roda gigi icon_settings, atau lengkungan gagang keranjang icon_shop)
    tanpa menghapus kelopak bunga krem atau kilau glasir pot keramik.
    """
    min_rgb = np.minimum(np.minimum(r, g), b)
    max_rgb = np.maximum(np.maximum(r, g), b)
    sat = max_rgb - min_rgb

    cand = (min_rgb >= 236.0) & (sat <= 15.0) & (~exterior_bg)
    core = (min_rgb >= 251.0) & (sat <= 4.0) & (~exterior_bg)

    h, w = cand.shape
    visited = np.zeros((h, w), dtype=bool)
    holes = np.zeros((h, w), dtype=bool)

    ys, xs = np.where(core)
    for sy, sx in zip(ys, xs):
        if visited[sy, sx]:
            continue
        q = deque([(int(sx), int(sy))])
        visited[sy, sx] = True
        pts_x: List[int] = [int(sx)]
        pts_y: List[int] = [int(sy)]
        core_cnt = 0
        border_green_or_dark = 0
        border_total = 0

        while q:
            cx, cy = q.popleft()
            if core[cy, cx]:
                core_cnt += 1
            for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                if 0 <= nx < w and 0 <= ny < h:
                    if not cand[ny, nx]:
                        border_total += 1
                        if g[ny, nx] >= r[ny, nx] - 6.0 or max_rgb[ny, nx] < 192.0:
                            border_green_or_dark += 1
                    elif not visited[ny, nx]:
                        visited[ny, nx] = True
                        pts_x.append(nx)
                        pts_y.append(ny)
                        q.append((nx, ny))

        area = len(pts_x)
        if area < 12 or core_cnt < 8:
            continue
        ratio = core_cnt / float(area)
        green_dark_ratio = border_green_or_dark / float(max(1, border_total))

        # Lubang latar belakang sejati memiliki proporsi piksel #FFFFFF murni yang tinggi
        # dan dibatasi oleh garis outline gelap atau daun hijau.
        is_hole = (
            (core_cnt >= 450 and ratio >= 0.72)
            or (ratio >= 0.56 and green_dark_ratio >= 0.48)
            or (ratio >= 0.78 and green_dark_ratio >= 0.40)
        )
        if is_hole:
            holes[pts_y, pts_x] = True

    return holes


def remove_white_background_standalone(
    img: Image.Image,
    target_size: Tuple[int, int],
    align_bottom: bool = False,
    padding_ratio: float = 0.06,
    remove_interior_holes: bool = True,
    scale_factor: float = 1.0,
    center_by_bottom_stem: bool = False,
) -> Image.Image:
    """
    Hapus latar putih solid (#FFFFFF) pada bagian luar sprite (dan kantong putih tertutup di sela ranting/gagang)
    menggunakan flood-fill, haluskan tepi anti-aliasing & dekontaminasi warna putih (tanpa halo putih),
    lalu crop & resize proporsional.
    """
    # Perkecil dulu ke maks 1024px jika gambar sangat besar agar BFS cepat & hemat memori
    work_w, work_h = img.size
    max_work = 1024
    if max(work_w, work_h) > max_work:
        scale = max_work / float(max(work_w, work_h))
        img = img.resize((int(work_w * scale), int(work_h * scale)), Image.Resampling.LANCZOS)

    rgba = img.convert("RGBA")
    arr = np.array(rgba, dtype=np.float32)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]

    min_rgb = np.minimum(np.minimum(r, g), b)
    max_rgb = np.maximum(np.maximum(r, g), b)
    sat = max_rgb - min_rgb

    # Piksel dianggap kandidat latar putih jika sangat terang dan saturasinya rendah
    bg_candidate = (min_rgb >= 232.0) & (sat <= 22.0)

    h, w = bg_candidate.shape
    seeds: List[Tuple[int, int]] = []
    for x in range(w):
        seeds.append((x, 0))
        seeds.append((x, h - 1))
    for y in range(h):
        seeds.append((0, y))
        seeds.append((w - 1, y))

    exterior_bg = flood_fill_exterior_background(bg_candidate, seeds)
    if remove_interior_holes:
        interior_holes = find_interior_white_holes(r, g, b, exterior_bg)
        full_bg = exterior_bg | interior_holes
    else:
        full_bg = exterior_bg

    # Ekspansi 1-2 piksel ke tepi luar untuk menghilangkan halo putih akibat kompresi JPEG
    bg_float = full_bg.astype(np.uint8) * 255
    bg_pil = Image.fromarray(bg_float, mode="L")
    bg_dilated = np.array(bg_pil.filter(ImageFilter.MaxFilter(3)), dtype=np.float32) / 255.0

    # Hitung alpha: 0 di full_bg, transisi halus pada piksel tepi yang sangat terang
    whiteness = np.clip((min_rgb - 208.0) / 47.0, 0.0, 1.0) * np.clip(1.0 - (sat / 34.0), 0.0, 1.0)
    alpha = 1.0 - np.where(full_bg, 1.0, bg_dilated * whiteness * 0.94)
    alpha = np.clip(alpha, 0.0, 1.0)

    # Haluskan alpha sedikit dengan GaussianBlur tipis pada zona perbatasan
    alpha_img = Image.fromarray((alpha * 255.0).astype(np.uint8), mode="L")
    alpha_smooth = np.array(alpha_img.filter(ImageFilter.GaussianBlur(radius=0.65)), dtype=np.float32) / 255.0
    # Pastikan bagian dalam objek tetap 100% opaque dan bagian latar luar 100% transparan
    alpha_final = np.where(full_bg, 0.0, np.where(bg_dilated > 0.1, alpha_smooth, 1.0))

    # Color decontamination: kurangi kontribusi putih pada piksel semi-transparan di pinggiran
    edge_mask = (alpha_final > 0.02) & (alpha_final < 0.95)
    for c_idx in range(3):
        ch = arr[:, :, c_idx]
        decontam = np.clip((ch - (1.0 - alpha_final) * 255.0) / np.maximum(alpha_final, 0.15), 0.0, 255.0)
        arr[:, :, c_idx] = np.where(edge_mask, decontam, ch)

    arr[:, :, 3] = np.clip(alpha_final * 255.0, 0.0, 255.0)
    clean_img = Image.fromarray(arr.astype(np.uint8), mode="RGBA")

    # Crop ke bounding box non-transparan lalu tempatkan secara proporsional di kanvas target_size
    bbox = clean_img.getbbox()
    if bbox is None:
        return clean_img.resize(target_size, Image.Resampling.LANCZOS)

    cropped = clean_img.crop(bbox)
    tw, th = target_size
    pad_x = int(tw * padding_ratio)
    pad_y = int(th * padding_ratio)
    avail_w = max(1, int(round((tw - 2 * pad_x) * scale_factor)))
    avail_h = max(1, int(round((th - 2 * pad_y) * scale_factor)))

    cw, ch = cropped.size
    scale = min(avail_w / float(cw), avail_h / float(ch))
    new_w = max(1, int(round(cw * scale)))
    new_h = max(1, int(round(ch * scale)))
    resized = cropped.resize((new_w, new_h), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    paste_x = (tw - new_w) // 2
    if center_by_bottom_stem:
        res_arr = np.array(resized)[:, :, 3]
        rys, rxs = np.where(res_arr > 30)
        if len(rys) > 0:
            ry_max = int(rys.max())
            band = max(12, int(round(new_h * 0.12)))
            bot_xs = rxs[rys >= ry_max - band]
            if len(bot_xs) > 0:
                stem_cx = 0.5 * float(int(bot_xs.min()) + int(bot_xs.max()))
                desired_x = int(round((tw * 0.5) - stem_cx))
                paste_x = max(8, min(tw - new_w - 8, desired_x))

    if align_bottom:
        paste_y = th - pad_y - new_h
    else:
        paste_y = (th - new_h) // 2
    canvas.paste(resized, (paste_x, paste_y), resized)
    return canvas


def remove_white_background_ui_box(img: Image.Image, target_size: Tuple[int, int]) -> Image.Image:
    """
    Hapus latar putih solid (#FFFFFF) di luar kotak UI box, crop tepat ke bounding box garis tepi luar,
    lalu resize ke ukuran eksak target_size agar mengisi penuh (edge-to-edge) tanpa margin kosong.
    """
    work_w, work_h = img.size
    max_work = 1280
    if max(work_w, work_h) > max_work:
        scale = max_work / float(max(work_w, work_h))
        img = img.resize((int(work_w * scale), int(work_h * scale)), Image.Resampling.LANCZOS)

    rgba = img.convert("RGBA")
    arr = np.array(rgba, dtype=np.float32)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]

    min_rgb = np.minimum(np.minimum(r, g), b)
    max_rgb = np.maximum(np.maximum(r, g), b)
    sat = max_rgb - min_rgb
    bg_candidate = (min_rgb >= 232.0) & (sat <= 22.0)

    h, w = bg_candidate.shape
    seeds: List[Tuple[int, int]] = []
    for x in range(w):
        seeds.append((x, 0))
        seeds.append((x, h - 1))
    for y in range(h):
        seeds.append((0, y))
        seeds.append((w - 1, y))

    exterior_bg = flood_fill_exterior_background(bg_candidate, seeds)
    bg_float = exterior_bg.astype(np.uint8) * 255
    bg_pil = Image.fromarray(bg_float, mode="L")
    bg_dilated = np.array(bg_pil.filter(ImageFilter.MaxFilter(3)), dtype=np.float32) / 255.0

    whiteness = np.clip((min_rgb - 210.0) / 45.0, 0.0, 1.0) * np.clip(1.0 - (sat / 32.0), 0.0, 1.0)
    alpha = 1.0 - np.where(exterior_bg, 1.0, bg_dilated * whiteness * 0.92)
    alpha = np.clip(alpha, 0.0, 1.0)

    alpha_img = Image.fromarray((alpha * 255.0).astype(np.uint8), mode="L")
    alpha_smooth = np.array(alpha_img.filter(ImageFilter.GaussianBlur(radius=0.65)), dtype=np.float32) / 255.0
    alpha_final = np.where(exterior_bg, 0.0, np.where(bg_dilated > 0.1, alpha_smooth, 1.0))

    edge_mask = (alpha_final > 0.02) & (alpha_final < 0.95)
    for c_idx in range(3):
        ch = arr[:, :, c_idx]
        decontam = np.clip((ch - (1.0 - alpha_final) * 255.0) / np.maximum(alpha_final, 0.15), 0.0, 255.0)
        arr[:, :, c_idx] = np.where(edge_mask, decontam, ch)

    arr[:, :, 3] = np.clip(alpha_final * 255.0, 0.0, 255.0)
    clean_img = Image.fromarray(arr.astype(np.uint8), mode="RGBA")
    bbox = clean_img.getbbox()
    if bbox is not None:
        clean_img = clean_img.crop(bbox)
    return clean_img.resize(target_size, Image.Resampling.LANCZOS)


def process_window_frame(src_path: str, dest_path: str) -> None:
    """
    Resize window_frame ke 1280x720 (full-bleed) dan lubangi ke-3 area kaca putih solid (#FFFFFF)
    menjadi transparan dengan tepi halus agar sky_day.png / sky_night.png di belakangnya terlihat jelas.
    """
    img = Image.open(src_path).convert("RGBA")
    img = img.resize((1280, 720), Image.Resampling.LANCZOS)
    arr = np.array(img, dtype=np.float32)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]

    min_rgb = np.minimum(np.minimum(r, g), b)
    max_rgb = np.maximum(np.maximum(r, g), b)
    sat = max_rgb - min_rgb

    # Kaca jendela berada di area tengah (X: 390..895, Y: 165..540) dan berwarna putih bersih
    glass_candidate = (min_rgb >= 225.0) & (sat <= 26.0)
    region_mask = np.zeros_like(glass_candidate, dtype=bool)
    region_mask[165:540, 390:895] = True
    glass_candidate = glass_candidate & region_mask

    # Titik tengah 3 panel kaca pada resolusi 1280x720:
    # Panel 1: X~463, Y~350 | Panel 2: X~640, Y~350 | Panel 3: X~816, Y~350
    seeds = [(463, 350), (640, 350), (816, 350)]
    for sx, sy in list(seeds):
        for dx in (-15, 0, 15):
            for dy in (-60, 0, 60):
                seeds.append((sx + dx, sy + dy))

    glass_hole = flood_fill_exterior_background(glass_candidate, seeds)

    # Haluskan tepi lubang kaca
    hole_uint8 = glass_hole.astype(np.uint8) * 255
    hole_pil = Image.fromarray(hole_uint8, mode="L")
    hole_dilated = np.array(hole_pil.filter(ImageFilter.MaxFilter(3)), dtype=np.float32) / 255.0

    whiteness = np.clip((min_rgb - 205.0) / 48.0, 0.0, 1.0)
    alpha = 1.0 - np.where(glass_hole, 1.0, hole_dilated * whiteness * 0.9)
    alpha_pil = Image.fromarray((np.clip(alpha, 0.0, 1.0) * 255.0).astype(np.uint8), mode="L")
    alpha_smooth = np.array(alpha_pil.filter(ImageFilter.GaussianBlur(radius=0.6)), dtype=np.float32) / 255.0
    alpha_final = np.where(glass_hole, 0.0, np.where(hole_dilated > 0.1, alpha_smooth, 1.0))

    arr[:, :, 3] = np.clip(alpha_final * 255.0, 0.0, 255.0)
    os.makedirs(os.path.dirname(dest_path), exist_ok=True)
    Image.fromarray(arr.astype(np.uint8), mode="RGBA").save(dest_path, "PNG")


def process_environment_bg(src_path: str, dest_path: str) -> None:
    """Resize gambar environment (sky_day, sky_night, bg_puzzle_desk) ke 1280x720 full-bleed PNG."""
    img = Image.open(src_path).convert("RGBA")
    # Crop sedikit 1% tepi jika ada artefak garis batas, lalu resize ke 1280x720
    w, h = img.size
    target_aspect = 1280.0 / 720.0
    curr_aspect = w / float(h)
    if abs(curr_aspect - target_aspect) > 0.02:
        if curr_aspect > target_aspect:
            new_w = int(h * target_aspect)
            left = (w - new_w) // 2
            img = img.crop((left, 0, left + new_w, h))
        else:
            new_h = int(w / target_aspect)
            top = (h - new_h) // 2
            img = img.crop((0, top, w, top + new_h))
    img = img.resize((1280, 720), Image.Resampling.LANCZOS)
    os.makedirs(os.path.dirname(dest_path), exist_ok=True)
    img.save(dest_path, "PNG")


def trim_wav_to_duration(src_path: str, dest_path: str, max_seconds: float = 1.0) -> None:
    """Potong file WAV menjadi maksimal max_seconds (1.0 detik) dengan fade-out lembut di ujung."""
    import wave

    with wave.open(src_path, "rb") as w:
        nch = w.getnchannels()
        sw = w.getsampwidth()
        fr = w.getframerate()
        nf = w.getnframes()
        target_frames = min(nf, int(round(fr * max_seconds)))
        raw = w.readframes(target_frames)

    if sw == 2 and target_frames > 0:
        samples = np.frombuffer(raw, dtype=np.int16).astype(np.float32).reshape(-1, nch)
        fade_len = min(int(fr * 0.05), len(samples))
        if fade_len > 0:
            fade = np.linspace(1.0, 0.0, fade_len, dtype=np.float32)[:, None]
            samples[-fade_len:] *= fade
        raw = np.clip(samples, -32768, 32767).astype(np.int16).tobytes()

    os.makedirs(os.path.dirname(dest_path), exist_ok=True)
    with wave.open(dest_path, "wb") as out_w:
        out_w.setnchannels(nch)
        out_w.setsampwidth(sw)
        out_w.setframerate(fr)
        out_w.writeframes(raw)


def generate_switch_screen_icon(dest_path: str) -> None:
    """Buat ikon switch_screen (256x256 PNG transparan) bergaya cozy hand-drawn jika tidak tersedia di folder sumber."""
    img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    # Latar kartu bulat krem hangat dengan border cokelat
    draw.rounded_rectangle([24, 36, 156, 168], radius=20, fill=(250, 243, 230, 255), outline=(140, 109, 83, 255), width=6)
    # Siluet jendela kecil di kartu belakang
    draw.line([(90, 42), (90, 162)], fill=(140, 109, 83, 255), width=5)
    draw.line([(30, 102), (150, 102)], fill=(140, 109, 83, 255), width=5)
    # Kartu depan (grid 2048)
    draw.rounded_rectangle([100, 88, 232, 220], radius=20, fill=(243, 228, 204, 255), outline=(74, 55, 40, 255), width=6)
    draw.rounded_rectangle([116, 104, 160, 148], radius=8, fill=(168, 198, 159, 255), outline=(140, 109, 83, 255), width=4)
    draw.rounded_rectangle([172, 104, 216, 148], radius=8, fill=(234, 214, 155, 255), outline=(140, 109, 83, 255), width=4)
    draw.rounded_rectangle([116, 160, 160, 204], radius=8, fill=(168, 205, 230, 255), outline=(140, 109, 83, 255), width=4)
    draw.rounded_rectangle([172, 160, 216, 204], radius=8, fill=(235, 185, 195, 255), outline=(140, 109, 83, 255), width=4)
    os.makedirs(os.path.dirname(dest_path), exist_ok=True)
    img.save(dest_path, "PNG")


def run_pipeline() -> int:
    report_success: List[str] = []
    report_fallback: List[str] = []
    report_errors: List[str] = []

    for sub in ["art/tiles", "art/plants", "art/pots", "art/environment", "art/ui", "audio/bgm", "audio/sfx"]:
        os.makedirs(os.path.join(ASSETS_ROOT, sub), exist_ok=True)

    # 1. ENVIRONMENT (1280x720)
    env_specs = [
        ("window_frame.png", ["environment/window_frame.png.jpg", "environment/window_frame.png"], True),
        ("sky_day.png", ["environment/sky_day.png.jpg", "environment/sky_day.png"], False),
        ("sky_night.png", ["environment/sky_night.png.jpg", "environment/sky_night.png"], False),
        ("bg_puzzle_desk.png", ["environment/bg_puzzle_desk.png.jpg", "environment/bg_puzzle_desk.png"], False),
        ("bg_home_screen.png", ["Home Screen/Background home Screen.jpg", "Home Screen/Background home Screen.png"], False),
    ]
    for out_name, candidates, is_window in env_specs:
        src = find_source_file(SOURCE_ART_DIR, candidates)
        dest = os.path.join(ASSETS_ROOT, "art", "environment", out_name)
        if src:
            try:
                if is_window:
                    process_window_frame(src, dest)
                else:
                    process_environment_bg(src, dest)
                report_success.append(f"environment/{out_name} <- {os.path.basename(src)}")
            except Exception as exc:
                report_errors.append(f"environment/{out_name}: {exc}")
        else:
            report_fallback.append(f"environment/{out_name} (tidak ditemukan)")

    # 2. TILES (16 sprite -> 256x256 PNG transparan)
    tile_specs: List[Tuple[str, List[str]]] = []
    for lvl in [2, 4, 8, 16, 32, 64]:
        tile_specs.append((
            f"tile_nursery_{lvl}.png",
            [f"tiles/Mode A_Meja Pembibitan/tile_nursery_{lvl}.png.jpg", f"tiles/tile_nursery_{lvl}.png"],
        ))
    for lvl in [2, 4, 8, 16, 32]:
        tile_specs.append((
            f"tile_water_{lvl}.png",
            [f"tiles/Mode B_Jalur Air/tile_water_{lvl}.png.jpg", f"tiles/tile_water_{lvl}.png"],
        ))
        tile_specs.append((
            f"tile_sun_{lvl}.png",
            [f"tiles/Mode B_Jalur Matahari/tile_sun_{lvl}.png.jpg", f"tiles/tile_sun_{lvl}.png"],
        ))

    for out_name, candidates in tile_specs:
        src = find_source_file(SOURCE_ART_DIR, candidates)
        dest = os.path.join(ASSETS_ROOT, "art", "tiles", out_name)
        if src:
            try:
                im = Image.open(src)
                clean = remove_white_background_standalone(im, (256, 256), align_bottom=False, padding_ratio=0.07)
                clean.save(dest, "PNG")
                # Simpan juga alias tanpa prefix "tile_" agar kompatibel dengan path lama maupun baru
                alias_name = out_name.replace("tile_", "", 1)
                alias_dest = os.path.join(ASSETS_ROOT, "art", "tiles", alias_name)
                if alias_dest != dest:
                    shutil.copyfile(dest, alias_dest)
                report_success.append(f"tiles/{out_name} (256x256)")
            except Exception as exc:
                report_errors.append(f"tiles/{out_name}: {exc}")
        else:
            report_fallback.append(f"tiles/{out_name}")

    # 3. PLANTS (15 sprite: 5 spesies x 3 tahap -> 512x512 PNG transparan, rata bawah & lurus di tengah mulut pot)
    plant_folders = [
        ("kaktus", "cactus", "Kaktus"),
        ("anggrek", "orchid", "Anggrek Bulan Mini"),
        ("lavender", "lavender", "Lavender"),
        ("melati", "jasmine", "Melati"),
        ("violet", "violet", "African Violet"),
    ]
    stage_aliases = {1: "seedling", 2: "growing", 3: "bloomed"}
    stage_scales_default = {1: 0.62, 2: 0.80, 3: 0.95}
    stage_scales_cactus = {1: 0.50, 2: 0.66, 3: 0.80}
    for id_indo, id_eng, folder_name in plant_folders:
        for stage_num in [1, 2, 3]:
            out_name = f"plant_{id_indo}_{stage_num}.png"
            candidates = [
                f"plants/{folder_name}/plant_{id_indo}_{stage_num}.png.jpg",
                f"plants/{folder_name}/plant_{id_eng}_{stage_num}.png.jpg",
                f"plants/plant_{id_indo}_{stage_num}.png",
            ]
            src = find_source_file(SOURCE_ART_DIR, candidates)
            dest = os.path.join(ASSETS_ROOT, "art", "plants", out_name)
            if src:
                try:
                    im = Image.open(src)
                    sc = stage_scales_cactus[stage_num] if id_indo == "kaktus" else stage_scales_default[stage_num]
                    clean = remove_white_background_standalone(
                        im,
                        (512, 512),
                        align_bottom=True,
                        padding_ratio=0.03,
                        remove_interior_holes=True,
                        scale_factor=sc,
                        center_by_bottom_stem=True,
                    )
                    clean.save(dest, "PNG")
                    # Simpan juga alias bahasa Inggris (<species>_<stage>.png)
                    eng_alias = f"{id_eng}_{stage_aliases[stage_num]}.png"
                    shutil.copyfile(dest, os.path.join(ASSETS_ROOT, "art", "plants", eng_alias))
                    report_success.append(f"plants/{out_name} & {eng_alias} (512x512, scale={sc:.2f})")
                except Exception as exc:
                    report_errors.append(f"plants/{out_name}: {exc}")
            else:
                report_fallback.append(f"plants/{out_name}")

    # 4. POTS (5 sprite -> 512x512 PNG transparan, rata bawah agar bertumpu tepat di atas ambang jendela)
    pot_specs = [
        ("pot_terakota.png", "terracotta.png", ["pots/pot_terakota.png.jpg", "pots/pot_terakota.png"], False, 0.90),
        ("pot_keramik.png", "ceramic_white.png", ["pots/pot_keramik.png.jpg", "pots/pot_keramik.png"], False, 0.90),
        ("pot_vintage.png", "vintage_teacup.png", ["pots/pot_vintage.png.jpg", "pots/pot_vintage.png"], True, 0.98),
        ("pot_rotan.png", "rattan_knit.png", ["pots/pot_rotan.png.jpg", "pots/pot_rotan.png"], False, 0.92),
        ("pot_kucing.png", "pastel_cat.png", ["pots/pot_kucing.png.jpg", "pots/pot_kucing.png"], False, 0.94),
    ]
    for out_name, eng_alias, candidates, punch_holes, pot_scale in pot_specs:
        src = find_source_file(SOURCE_ART_DIR, candidates)
        dest = os.path.join(ASSETS_ROOT, "art", "pots", out_name)
        if src:
            try:
                im = Image.open(src)
                clean = remove_white_background_standalone(
                    im,
                    (512, 512),
                    align_bottom=True,
                    padding_ratio=0.03,
                    remove_interior_holes=punch_holes,
                    scale_factor=pot_scale,
                    center_by_bottom_stem=False,
                )
                clean.save(dest, "PNG")
                shutil.copyfile(dest, os.path.join(ASSETS_ROOT, "art", "pots", eng_alias))
                report_success.append(f"pots/{out_name} & {eng_alias} (512x512)")
            except Exception as exc:
                report_errors.append(f"pots/{out_name}: {exc}")
        else:
            report_fallback.append(f"pots/{out_name}")

    # 5. UI ICONS & UI BOX PANELS
    ui_icon_specs = [
        ("icon_dewdrop.png", (256, 256), ["ui/icon_dewdrop.png.jpg", "ui/icon_dewdrop.png"]),
        ("icon_petal.png", (256, 256), ["ui/icon_petal.png.jpg", "ui/icon_petal.png"]),
        ("icon_shop.png", (256, 256), ["ui/icon_shop.png.jpg", "ui/icon_shop.png"]),
        ("icon_catalog.png", (256, 256), ["ui/icon_catalog.png.jpg", "ui/icon_catalog.png"]),
        ("icon_settings.png", (256, 256), ["ui/icon_settings.png.jpg", "ui/icon_settings.png"]),
        ("icon_inventory.png", (256, 256), ["ui/icon_inventory.png.jpg", "ui/icon_inventory.png"]),
        ("icon_day.png", (256, 256), ["ui/icon_day.png.jpg", "ui/icon_day.png"]),
        ("icon_night.png", (256, 256), ["ui/icon_night.png.jpg", "ui/icon_night.png"]),
        ("icon_switch_screen.png", (256, 256), ["ui/icon_switch_screen.png.jpg", "ui/icon_switch_screen.png"]),
        ("ui_card_weather.png", (136, 156), ["ui/ui_card_weather.png.jpg", "ui/ui_card_weather.png"]),
        ("ui_panel_hud_topleft.png", (265, 175), ["ui/ui_panel_hud_topleft.png.jpg", "ui/ui_panel_hud_topleft.png"]),
        ("ui_panel_shelf_bottom.png", (720, 150), ["ui/ui_panel_shelf_bottom.png.jpg", "ui/ui_panel_shelf_bottom.png"]),
        ("ui_panel_sidebar_puzzle.png", (265, 470), ["ui/ui_panel_sidebar_puzzle.png.jpg", "ui/ui_panel_sidebar_puzzle.png"]),
        ("title_game.png", (900, 360), ["Home Screen/Title Game.jpg", "Home Screen/Title Game.png"]),
    ]
    for out_name, target_sz, candidates in ui_icon_specs:
        src = find_source_file(SOURCE_ART_DIR, candidates)
        dest = os.path.join(ASSETS_ROOT, "art", "ui", out_name)
        if src:
            try:
                im = Image.open(src)
                if out_name.startswith("ui_"):
                    clean = remove_white_background_ui_box(im, target_sz)
                else:
                    clean = remove_white_background_standalone(im, target_sz, align_bottom=False, padding_ratio=0.06)
                clean.save(dest, "PNG")
                report_success.append(f"ui/{out_name} ({target_sz[0]}x{target_sz[1]})")
            except Exception as exc:
                report_errors.append(f"ui/{out_name}: {exc}")
        elif out_name == "icon_switch_screen.png":
            generate_switch_screen_icon(dest)
            report_fallback.append("ui/icon_switch_screen.png (dibuat otomatis bergaya cozy hand-drawn 256x256)")
        else:
            report_fallback.append(f"ui/{out_name}")

    # 6. AUDIO (BGM & SFX)
    bgm_specs = [
        ("bgm_day", ["bgm/bgm_day.ogg.wav", "bgm/bgm_day.ogg", "bgm/bgm_day.wav"]),
        ("bgm_night", ["bgm/bgm_night.ogg.wav", "bgm/bgm_night.ogg", "bgm/bgm_night.wav"]),
    ]
    ffmpeg_candidates = [
        r"C:\Program Files\Synfig\bin\ffmpeg.exe",
        r"C:\Program Files\Krita (x64)\bin\ffmpeg.exe",
    ]
    ffmpeg_bin = next((p for p in ffmpeg_candidates if os.path.isfile(p)), shutil.which("ffmpeg"))
    for base_name, candidates in bgm_specs:
        src = find_source_file(SOURCE_AUDIO_DIR, candidates)
        if src:
            try:
                with open(src, "rb") as fp:
                    hdr = fp.read(4)
                dest_ogg = os.path.join(ASSETS_ROOT, "audio", "bgm", f"{base_name}.ogg")
                dest_wav = os.path.join(ASSETS_ROOT, "audio", "bgm", f"{base_name}.wav")
                if hdr == b"OggS":
                    shutil.copyfile(src, dest_ogg)
                    report_success.append(f"audio/bgm/{base_name}.ogg <- {os.path.basename(src)}")
                elif ffmpeg_bin:
                    import subprocess
                    subprocess.run(
                        [ffmpeg_bin, "-y", "-i", src, "-c:a", "libvorbis", "-q:a", "4", dest_ogg],
                        check=True,
                        stdout=subprocess.DEVNULL,
                        stderr=subprocess.DEVNULL,
                    )
                    if os.path.isfile(dest_wav):
                        os.remove(dest_wav)
                    if os.path.isfile(dest_wav + ".import"):
                        os.remove(dest_wav + ".import")
                    report_success.append(f"audio/bgm/{base_name}.ogg (compressed Ogg Vorbis)")
                else:
                    shutil.copyfile(src, dest_wav)
                    report_success.append(f"audio/bgm/{base_name}.wav <- {os.path.basename(src)}")
            except Exception as exc:
                report_errors.append(f"audio/bgm/{base_name}: {exc}")
        else:
            report_fallback.append(f"audio/bgm/{base_name}")

    sfx_specs = [
        ("sfx_tile_slide.wav", "wood_slide.wav", ["sfx/sfx_tile_slide.wav"]),
        ("sfx_dewdrop.wav", "water_drop.wav", ["sfx/sfx_dewdrop.wav"]),
        ("sfx_petal_chime.wav", "petal_chime.wav", ["sfx/sfx_petal_chime.wav"]),
        ("sfx_bloom.wav", "", ["sfx/sfx_bloom.wav"]),
        ("sfx_ui_click.wav", "", ["sfx/sfx_ui_click.wav"]),
    ]
    for out_name, legacy_alias, candidates in sfx_specs:
        src = find_source_file(SOURCE_AUDIO_DIR, candidates)
        dest = os.path.join(ASSETS_ROOT, "audio", "sfx", out_name)
        if src:
            try:
                if out_name == "sfx_ui_click.wav":
                    trim_wav_to_duration(src, dest, max_seconds=1.0)
                else:
                    shutil.copyfile(src, dest)
                if legacy_alias:
                    shutil.copyfile(dest, os.path.join(ASSETS_ROOT, "audio", "sfx", legacy_alias))
                report_success.append(f"audio/sfx/{out_name}")
            except Exception as exc:
                report_errors.append(f"audio/sfx/{out_name}: {exc}")
        else:
            report_fallback.append(f"audio/sfx/{out_name}")

    print(f"=== PIPELINE SELESAI ===")
    print(f"Berhasil diproses : {len(report_success)} item")
    for item in report_success:
        print(f"  [OK] {item}")
    if report_fallback:
        print(f"Fallback / Generated : {len(report_fallback)} item")
        for item in report_fallback:
            print(f"  [FALLBACK] {item}")
    if report_errors:
        print(f"Error : {len(report_errors)} item")
        for item in report_errors:
            print(f"  [ERR] {item}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(run_pipeline())

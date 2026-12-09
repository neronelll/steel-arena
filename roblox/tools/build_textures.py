"""Cook the Steel Arena albedo atlas into tileable texture assets and Luau data.

Requires Python, Pillow, NumPy, SciPy, and the zstd command-line utility.
Usage: python tools/build_textures.py ATLAS.png OUTPUT_DIRECTORY
"""

from __future__ import annotations

import argparse
import base64
import json
from pathlib import Path
import subprocess

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter


# Atlas order, roughness, metalness, and normal intensity. The last three
# values are art-direction settings, independent from the albedo exposure.
MATERIALS = (
    ("basalt_pavers", 0.80, 0.00, 2.35),
    ("bluestone_wall", 0.86, 0.00, 2.65),
    ("honed_slate", 0.74, 0.00, 1.65),
    ("ceramic_roof", 0.56, 0.00, 1.95),
    ("torii_lacquer", 0.48, 0.00, 1.02),
    ("smoked_timber", 0.85, 0.00, 1.53),
    ("brass_patina", 0.56, 0.83, 0.65),
    ("hammered_iron", 0.68, 0.93, 1.04),
    ("blade_steel", 0.32, 1.00, 0.42),
    ("shinobi_twill", 0.96, 0.00, 0.72),
    ("black_leather", 0.73, 0.00, 0.91),
    ("silk_brocade", 0.80, 0.00, 0.80),
    ("ash_leaves", 0.84, 0.00, 1.33),
    ("charcoal_bark", 0.92, 0.00, 1.73),
    ("olive_bamboo", 0.66, 0.00, 1.20),
    ("lantern_paper", 0.93, 0.00, 0.52),
)

TILE_SIZE = 256
RUNTIME_SIZE = 192
PROJECT = Path(__file__).resolve().parents[1]
MODULE = PROJECT / "src/client/Materials/AtlasData"


def image_from(values: np.ndarray) -> Image.Image:
    return Image.fromarray(np.uint8(np.rint(np.clip(values, 0, 1) * 255)))


def periodic_component(image: np.ndarray) -> np.ndarray:
    """Periodic-plus-smooth decomposition removes boundary exposure steps."""
    height, width, _ = image.shape
    border = np.zeros_like(image)
    border[0] = image[-1] - image[0]
    border[-1] = image[0] - image[-1]
    border[:, 0] += image[:, -1] - image[:, 0]
    border[:, -1] += image[:, 0] - image[:, -1]
    denominator = (
        2 * np.cos(2 * np.pi * np.arange(height)[:, None] / height)
        + 2 * np.cos(2 * np.pi * np.arange(width)[None, :] / width)
        - 4
    )
    denominator[0, 0] = 1
    spectrum = np.fft.fft2(border, axes=(0, 1)) / denominator[:, :, None]
    spectrum[0, 0] = 0
    smooth = np.fft.ifft2(spectrum, axes=(0, 1)).real
    return np.clip(image - smooth, 0, 1)


def match_edges(image: np.ndarray) -> np.ndarray:
    """Blend opposite texels within the final four pixels of each edge."""
    output = image.copy()
    for axis in (0, 1):
        edge_first = np.moveaxis(output, axis, 0)
        for offset in range(4):
            alpha = 0.5 * (1 - offset / 4) ** 2
            first = edge_first[offset].copy()
            last = edge_first[-1 - offset].copy()
            edge_first[offset] = first + (last - first) * alpha
            edge_first[-1 - offset] = last + (first - last) * alpha
    return output


def tiles(atlas: Image.Image):
    width, height = atlas.size
    if width != height or width < 1024:
        raise ValueError(f"Expected a square atlas at least 1024px wide, got {atlas.size}")
    for index, (name, roughness, metalness, strength) in enumerate(MATERIALS):
        row, col = divmod(index, 4)
        # Exclude two pixels on each border to keep adjacent cells out of the texture.
        bounds = (
            round(width * col / 4) + 2,
            round(height * row / 4) + 2,
            round(width * (col + 1) / 4) - 2,
            round(height * (row + 1) / 4) - 2,
        )
        crop = atlas.crop(bounds).resize((TILE_SIZE, TILE_SIZE), Image.Resampling.LANCZOS)
        source = np.asarray(crop, dtype=np.float64) / 255
        yield name, match_edges(periodic_component(source)), roughness, metalness, strength


def normal_and_roughness(albedo: np.ndarray, roughness: float, strength: float):
    luma = albedo @ np.array((0.2126, 0.7152, 0.0722))
    local = gaussian_filter(luma, 0.8, mode="wrap")
    macro = gaussian_filter(luma, 8, mode="wrap")
    height = (local - macro * 0.62) * strength
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.95
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 0.95
    # OpenGL tangent-space normal map: image-space +Y is world tangent -Y.
    vectors = np.stack((-dx, dy, np.ones_like(dx)), axis=2)
    vectors /= np.linalg.norm(vectors, axis=2, keepdims=True)
    normal = match_edges(vectors * 0.5 + 0.5)
    rough = match_edges(np.clip(roughness + (macro - local) * 0.40, 0.04, 0.99))
    return normal, rough


def rgba_runtime(tile: Image.Image) -> bytes:
    # Preserve own material hue; dark base parts show through via Roblox Texture.Transparency.
    mip = np.asarray(tile.resize((RUNTIME_SIZE, RUNTIME_SIZE), Image.Resampling.LANCZOS), dtype=np.float64) / 255
    luma = mip @ np.array((0.2126, 0.7152, 0.0722))
    center = max(float(np.median(luma)), 0.08)
    gain = min(1.45, max(0.94, 0.37 / center))
    pixels = image_from(match_edges(np.clip(mip * gain, 0, 1))).convert("RGBA")
    return pixels.tobytes()


def compressed_text(raw: bytes) -> str:
    # A regular zstd frame with an explicit decoded byte count is required by Roblox.
    result = subprocess.run(
        ["zstd", "-q", "-19", f"--stream-size={len(raw)}", "-c"],
        input=raw,
        check=True,
        stdout=subprocess.PIPE,
    ).stdout
    return base64.b64encode(result).decode("ascii")


def build(atlas_path: Path, destination: Path, module: Path) -> None:
    maps = destination / "Maps"
    maps.mkdir(parents=True, exist_ok=True)
    with Image.open(atlas_path) as atlas_file:
        atlas = atlas_file.convert("RGB")
    module.mkdir(parents=True, exist_ok=True)
    (module / "init.luau").write_text(
        f"--!strict\n-- Generated by tools/build_textures.py.\nreturn {{ Size = {RUNTIME_SIZE} }}\n",
        encoding="utf-8",
    )
    metadata = {}
    for name, albedo, roughness, metalness, strength in tiles(atlas):
        target = maps / name
        target.mkdir(exist_ok=True)
        color = image_from(albedo)
        normal, rough = normal_and_roughness(albedo, roughness, strength)
        color.save(target / "Color.png", optimize=True)
        image_from(normal).save(target / "Normal.png", optimize=True)
        image_from(rough).save(target / "Roughness.png", optimize=True)
        Image.new("L", color.size, round(metalness * 255)).save(target / "Metalness.png", optimize=True)
        payload = compressed_text(rgba_runtime(color))
        (module / f"{name}.luau").write_text(f"return [=[{payload}]=]\n", encoding="ascii")
        metadata[name] = {
            "resolution": [TILE_SIZE, TILE_SIZE],
            "color_space": "sRGB",
            "normal_convention": "OpenGL",
            "normal_source": "periodic height estimated from albedo",
            "metalness_value": metalness,
        }
    (destination / "Texture-Manifest.json").write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("atlas", type=Path)
    parser.add_argument("destination", type=Path)
    parser.add_argument("--module", type=Path, default=MODULE)
    args = parser.parse_args()
    build(args.atlas, args.destination, args.module)


if __name__ == "__main__":
    main()

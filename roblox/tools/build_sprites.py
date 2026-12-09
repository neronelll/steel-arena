"""Bake alpha sprites for combat sparks, vents and weather into PNG files."""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter


def bake(directory: Path) -> None:
    directory.mkdir(parents=True, exist_ok=True)
    size = 192
    xy = np.linspace(-1, 1, size)
    x, y = np.meshgrid(xy, xy)
    r = np.hypot(x, y)
    angle = np.arctan2(y, x)
    random = np.random.default_rng(13279)
    turbulence = gaussian_filter(random.normal(size=(size, size)), 7)
    turbulence /= turbulence.std()
    fades = np.clip(1 - r, 0, 1)

    diamond = np.clip(1 - (np.abs(x) * 2.4 + np.abs(y) * 1.65), 0, 1)
    streak = np.exp(-(x * 15) ** 2) * np.clip(1 - np.abs(y) * 1.32, 0, 1) ** 1.8
    spark = np.clip(diamond ** 0.8 + streak * 0.65, 0, 1)
    smoke = np.clip((fades + turbulence * 0.06) * (fades * 2.05) - 0.02, 0, 1) ** 1.58 * 0.85
    ember_radius = np.hypot(x * 1.42, (y + 0.08) * 0.92)
    ember = np.clip(0.72 - ember_radius + 0.09 * np.cos(angle * 4 + 0.4) + 0.045 * turbulence, 0, 1)
    ember = np.clip(ember * 1.75, 0, 1) ** 0.88 * np.clip((1 - r) * 4, 0, 1)
    rain = np.exp(-((x + y * 0.07) * 17) ** 2) * np.clip(1 - np.abs(y) * 1.22, 0, 1)
    ash = np.clip(0.62 - np.hypot((x + y * 0.24) * 1.1, y * 1.58) + 0.07 * np.cos(angle * 6), 0, 1)
    ash = np.clip(ash * 2.15, 0, 1) * np.clip(0.82 + turbulence * 0.1, 0.4, 1)

    for name, alpha in {
        "combat_spark": spark, "vent_smoke": smoke, "ember_flake": ember,
        "rain_streak": rain, "ash_flake": ash,
    }.items():
        rgb = np.full((size, size, 4), 255, dtype=np.uint8)
        rgb[:, :, 3] = np.uint8(np.rint(np.clip(alpha * np.clip((1 - r) * 8, 0, 1), 0, 1) * 255))
        Image.fromarray(rgb).save(directory / f"{name}.png", optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path)
    bake(parser.parse_args().destination)


if __name__ == "__main__":
    main()

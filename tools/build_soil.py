"""Bake the periodic soil relief data shared by the ground, mound and tunnel.

Run with Python and NumPy. Red and blue encode local slopes, green carries
diffuse variation and occlusion so the pores survive shade and web compression.
"""
from pathlib import Path
from struct import pack
import zlib

import numpy as np

N = 512
rng = np.random.default_rng(6941)


def blur(field, sigma):
    # A periodic filter keeps both the height and the slope continuous at edges.
    k = np.fft.fftfreq(N) ** 2
    kernel = np.exp(-2 * np.pi**2 * sigma**2 * (k[None, :] + k[:, None]))
    return np.fft.ifft2(np.fft.fft2(field) * kernel).real


def rough(sigma):
    noise = blur(rng.normal(size=(N, N)), sigma)
    return noise / noise.std()


def relief():
    soil = 2.1 * rough(21) + 0.86 * rough(5) + 0.48 * rough(1.6)
    rock = np.zeros_like(soil)
    tint = np.zeros_like(soil)
    # Convex crumbs, sand grains and slivers of decaying stems.
    for count, size, low, high in [(315, 17, .48, 1), (1850, 5, .55, 1), (82, 21, .07, .16)]:
        for _ in range(count):
            cx, cy = rng.integers(N, size=2)
            angle = rng.uniform(0, np.pi)
            a, b = np.cos(angle), np.sin(angle)
            radius = size * rng.uniform(.4, 1)
            width = radius * rng.uniform(low, high)
            m = int(np.ceil(radius))
            y, x = np.mgrid[-m:m+1, -m:m+1]
            d = ((a*x + b*y) / radius)**2 + ((b*x - a*y) / width)**2
            h = np.maximum(1 - d, 0)**rng.uniform(.35, .9) * width * rng.uniform(.26, .76)
            at = (cy + y) % N, (cx + x) % N
            tint[at] = np.where(h > rock[at], rng.uniform(-.22, .37), tint[at])
            rock[at] = np.maximum(rock[at], h)
    # Warp the outlines as well as the interior, then add fine irregular pits.
    y, x = np.mgrid[:N, :N]
    at = (y + np.rint(1.6 * rough(4)).astype(int)) % N, (x + np.rint(1.6 * rough(4)).astype(int)) % N
    height = blur(soil + rock[at] + .19 * rough(.55), .56)
    shade = .24 * (height - blur(height, 3)) + .035 * (height - blur(height, 16))
    albedo = shade + blur(tint[at], .5) + .045 * rough(4) + .082 * rough(.46)
    slope = [(np.roll(height, 1, i) - np.roll(height, -1, i)) * .52 for i in (1, 0)]
    data = np.stack((slope[0], albedo - albedo.mean(), slope[1]), axis=2)
    return np.clip(np.rint(data * 112 + 127.5), 0, 255).astype('uint8')


def chunk(tag, data):
    return pack('>I', len(data)) + tag + data + pack('>I', zlib.crc32(tag + data))


if __name__ == '__main__':
    path = Path(__file__).resolve().parents[1] / 'assets/textures/sediment.png'
    pixels = b''.join(b'\0' + row.tobytes() for row in relief())
    path.write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', pack('>2I5B', N, N, 8, 2, 0, 0, 0))
                     + chunk(b'IDAT', zlib.compress(pixels, 9)) + chunk(b'IEND', b''))

"""Two tiles for bare surfaces: red and green lean the light, blue is height. Run: python skins.py <models folder>"""
import sys, numpy as np, bpy
N = 512; rng = np.random.default_rng(7)
fx = np.fft.fftfreq(N) * N; F = np.hypot(*np.meshgrid(fx, fx))
def noise(power, low=1, high=N):
    s = np.fft.fft2(rng.normal(size=(N, N))) * np.where((F >= low) & (F <= high), 1 / np.maximum(F, 1) ** power, 0)
    a = np.real(np.fft.ifft2(s)); return (a - a.mean()) / a.std()
def warp(a, x, y):
    j, i = np.meshgrid(np.arange(N), np.arange(N)); return a[(i + y).astype(int) % N, (j + x).astype(int) % N]
def unit(a): return np.clip((a - np.percentile(a, .5)) / (np.percentile(a, 99.5) - np.percentile(a, .5)), 0, 1)
def save(name, h, lean):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * lean; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * lean
    px = np.stack([np.clip(.5 - gx, 0, 1), np.clip(.5 - gy, 0, 1), np.clip(h, 0, 1), np.ones_like(h)], 2)
    img = bpy.data.images.new(name, N, N); img.colorspace_settings.name = 'Non-Color'; img.pixels.foreach_set(px.astype('f4').ravel())
    img.filepath_raw = f'{sys.argv[1]}/{name}.png'; img.file_format = 'PNG'; img.save()
# sandstone: soft layers, pits the wind has eaten, a few cracks, chisel marks
y = np.arange(N)[:, None] / N
layers = np.sin(2 * np.pi * (9 * y + .35 * noise(1.9, 1, 12) * .35)) * .5 + np.sin(2 * np.pi * (23 * y + .10 * noise(1.8, 1, 16))) * .25
pits = np.clip(noise(.7, 14, 90) - 1.05, 0, 2.5); cracks = np.exp(-np.abs(warp(noise(1.7, 2, 40), 9 * noise(1.5, 4, 40), 9 * noise(1.5, 4, 40))) / .035)
crack_here = np.clip(noise(2, 1, 6) - .3, 0, 1)
stone = .55 + .10 * layers + .10 * noise(1.35, 3) + .035 * noise(.6, 40) - .16 * pits - .34 * cracks * crack_here
save('stone', unit(stone), 2.6)
# cloth: over and under, with threads of uneven thickness
j, i = np.meshgrid(np.arange(N), np.arange(N)); k = 2 * np.pi * 64 / N
weave = np.maximum(np.abs(np.sin(j * k / 2)) * (np.sin(i * k / 2) * np.sin(j * k / 2) > 0), np.abs(np.sin(i * k / 2)) * (np.sin(i * k / 2) * np.sin(j * k / 2) <= 0))
save('cloth', unit(.5 + .28 * weave + .10 * noise(1.6, 2, 30) + .05 * noise(.5, 60)), .8)

"""Draws triangles into numpy pictures: for carrying a picture from one
texture layout to another. Used by the bakes; never shipped with the game."""
import numpy as np


def bary(tris, points, width, height):
    """Where every pixel of a [width] x [height] picture lies in a mesh laid
    out flat ([points], in pixels, y down): (the triangle over each pixel or
    -1, its three weights). Of two over the same pixel the later wins."""
    which = np.full((height, width), -1, dtype=np.int32)
    share = np.zeros((height, width, 3), dtype=np.float32)
    for k, t in enumerate(tris):
        a, b, c = points[t]
        area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(area) < 1e-9:
            continue
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c) - 0.5).astype(int)
        x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c) + 0.5).astype(int)
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, width - 1), min(y1, height - 1)
        if x0 > x1 or y0 > y1:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        w1 = ((gx - a[0]) * (c[1] - a[1]) - (gy - a[1]) * (c[0] - a[0])) / area
        w2 = ((b[0] - a[0]) * (gy - a[1]) - (b[1] - a[1]) * (gx - a[0])) / area
        w0 = 1.0 - w1 - w2
        on = (w0 >= -1e-6) & (w1 >= -1e-6) & (w2 >= -1e-6)
        rows, cols = np.nonzero(on)
        which[rows + y0, cols + x0] = k
        share[rows + y0, cols + x0] = np.stack([w0[on], w1[on], w2[on]], axis=1)
    return which, share


def carry(which, share, tris, values):
    """[values] of the mesh's vertices at every pixel (see bary); 0 off it."""
    v = np.asarray(values, dtype=np.float64)
    out = (v[tris[np.maximum(which, 0)]] * share[..., None]).sum(axis=2) if v.ndim > 1 \
        else (v[tris[np.maximum(which, 0)]] * share).sum(axis=2)
    out[which < 0] = 0.0
    return out


def sample(img, x, y):
    """Picture [img] at points ([x], [y]) in pixels, between its pixels."""
    h, w = img.shape[:2]
    x = np.clip(np.asarray(x) - 0.5, 0.0, w - 1.001)
    y = np.clip(np.asarray(y) - 0.5, 0.0, h - 1.001)
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - x0, y - y0
    if img.ndim > 2:
        fx, fy = fx[..., None], fy[..., None]
    return (img[y0, x0] * (1 - fx) * (1 - fy) + img[y0, x0 + 1] * fx * (1 - fy)
            + img[y0 + 1, x0] * (1 - fx) * fy + img[y0 + 1, x0 + 1] * fx * fy)

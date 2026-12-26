#!/usr/bin/env python3
"""Проверка STL: замкнутость меша и габариты не больше стола принтера (220 мм).

Запуск из корня репозитория:  python3 tests/check_stl.py
Код возврата ненулевой, если хоть один файл битый или больше 220 мм.
"""
import collections
import glob
import os
import struct
import sys

MAX_MM = 220.0


def triangles(path):
    data = open(path, "rb").read()
    tris = []
    if len(data) >= 84:
        n = struct.unpack("<I", data[80:84])[0]
        if 84 + n * 50 == len(data):
            off = 84
            for _ in range(n):
                v = struct.unpack("<12fH", data[off:off + 50])
                off += 50
                tris.append([tuple(round(x, 4) for x in v[3 + j * 3:6 + j * 3])
                             for j in range(3)])
            return tris
    cur = []
    for line in data.decode(errors="ignore").splitlines():
        line = line.strip()
        if line.startswith("vertex"):
            cur.append(tuple(round(float(x), 4) for x in line.split()[1:4]))
            if len(cur) == 3:
                tris.append(cur)
                cur = []
    return tris


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    files = sorted(glob.glob(os.path.join(root, "models", "**", "*.stl"), recursive=True))
    bad = 0
    for path in files:
        tris = triangles(path)
        edges = collections.Counter()
        for tri in tris:
            for a, b in ((tri[0], tri[1]), (tri[1], tri[2]), (tri[2], tri[0])):
                edges[tuple(sorted((a, b)))] += 1
        open_edges = sum(1 for c in edges.values() if c != 2)
        size = [0.0, 0.0, 0.0]
        if tris:
            for a in range(3):
                vals = [v[a] for tri in tris for v in tri]
                size[a] = max(vals) - min(vals)
        problems = []
        if open_edges:
            problems.append(f"не замкнут (рёбер не по 2: {open_edges})")
        if max(size) > MAX_MM:
            problems.append(f"больше стола: {max(size):.1f} мм")
        rel = os.path.relpath(path, root)
        if problems:
            bad += 1
            print(f"FAIL {rel}: " + "; ".join(problems))
        else:
            print(f"OK   {rel:38} {len(tris):6} треугольников, "
                  f"{size[0]:.1f}x{size[1]:.1f}x{size[2]:.1f} мм")
    print(f"\nПроверено файлов: {len(files)}, битых: {bad}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())

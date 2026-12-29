#!/usr/bin/env python3
"""Sample a damped spring into a QML easing curve.

The desktop's motion is specified the way Apple specifies springs: a
response (seconds for one undamped oscillation) and a damping fraction
(1 = no overshoot). hyprland.lua turns those into real physics springs.
QML animations can't run Hyprland's physics, so this prints the same
spring as an Easing.BezierSpline (Hermite fit through points on the exact
curve, error < 1 %) plus the time it needs to settle, for Theme.qml.

Usage: spring-curve.py <response> <damping-fraction>
"""
import math
import sys


def spring(resp, zeta):
    w0 = 2 * math.pi / resp
    g = zeta * w0
    if zeta < 1:
        wd = w0 * math.sqrt(1 - zeta * zeta)
        x = lambda t: 1 - math.exp(-g * t) * (math.cos(wd * t) + g / wd * math.sin(wd * t))
        v = lambda t: math.exp(-g * t) * (w0 * w0 / wd) * math.sin(wd * t)
    else:
        x = lambda t: 1 - (1 + w0 * t) * math.exp(-w0 * t)
        v = lambda t: w0 * w0 * t * math.exp(-w0 * t)
    return x, v


def settle_time(x, v, eps=0.002):
    """Last moment the spring is visibly away from rest (0.2 %)."""
    last, t = 0.0, 0.0
    while t < 5:
        if abs(1 - x(t)) > eps or abs(v(t)) * 0.05 > eps:
            last = t
        t += 0.001
    return last


def bezier_spline(resp, zeta):
    x, v = spring(resp, zeta)
    T = settle_time(x, v)
    # Knots dense where the curve bends most (the rise and the first peak)
    knots = [0, 0.08, 0.2, 0.36, 0.55, 1] if zeta < 0.85 else [0, 0.1, 0.25, 0.5, 1]
    pts = []
    for a, b in zip(knots, knots[1:]):
        xa, va = x(a * T), v(a * T) * T
        xb, vb = (1.0, 0.0) if b == 1 else (x(b * T), v(b * T) * T)
        d = (b - a) / 3
        c1, c2 = xa + va * d, xb - vb * d
        if zeta >= 1:  # an overdamped spring never passes its target
            c1, c2 = min(c1, 1.0), min(c2, 1.0)
        pts += [a + d, c1, b - d, c2, b, xb]
    return round(T * 1000), [round(p, 4) for p in pts]


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    ms, curve = bezier_spline(float(sys.argv[1]), float(sys.argv[2]))
    print(f"duration {ms}")
    print("curve [" + ", ".join(f"{p:g}" for p in curve) + "]")

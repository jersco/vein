"""The people and their beasts, posed by their joints. A figure faces +x; `step` of `STEPS` goes once through a motion.
An angle of a limb is 0 hanging down and grows as it swings forward."""
import numpy as np

import parts as P
from mesh import Model, rng, unit, v, UP

PI = np.pi
STEPS = 8
TALL = 0.50


def _limb(a, angle, length, side=0.0):
    return a + v(np.sin(angle) * length, -np.cos(angle) * length, side * length)


def _keys(frames, step):
    """A motion given as one tuple for each step."""
    return frames[step % len(frames)]


# For each step: arm raised, elbow, body lean.
CHOP = [(2.3, 0.9, 0.10), (2.75, 1.0, 0.16), (2.9, 1.1, 0.18), (2.2, 0.6, -0.05), (1.0, 0.25, -0.30), (0.75, 0.2, -0.36),
        (1.05, 0.5, -0.24), (1.7, 0.8, -0.04)]
HOE = [(1.9, 0.7, -0.14), (2.15, 0.8, -0.08), (1.6, 0.5, -0.24), (0.9, 0.25, -0.46), (0.55, 0.2, -0.56), (0.62, 0.35, -0.52),
       (0.95, 0.55, -0.38), (1.45, 0.7, -0.24)]
# spear arm, elbow, lean, how far the spear is thrust.
STAB = [(0.2, 1.3, -0.08, -0.05), (-0.15, 1.6, -0.02, -0.09), (-0.3, 1.7, 0.02, -0.11), (0.7, 0.9, -0.18, 0.04),
        (1.35, 0.25, -0.30, 0.17), (1.45, 0.15, -0.32, 0.19), (1.0, 0.6, -0.20, 0.09), (0.5, 1.1, -0.12, 0.0)]
# drawing hand back (0..1), arrow on the string.
SHOOT = [(0.05, False), (0.2, True), (0.55, True), (0.85, True), (1.0, True), (1.0, True), (0.0, False), (0.02, False)]


def man(pose, step, locks=False, seed=0):
    """One person in a pose: villagers `walk logs sack chop hoe push idle sit`, soldiers `spear stab bow shoot`, the
    mounted `ride charge`, `fall`, and `lie` asleep under a cover. With `locks` the hair is the part that takes a tint and the coat is not."""
    m = Model()
    coat = 'wool' if locks else 'own'
    hair = 'locks' if locks else 'hair'
    soldier = pose in ('spear', 'stab', 'ride', 'charge')
    archer = pose in ('bow', 'shoot')
    mounted = pose in ('ride', 'charge')
    walking = pose in ('walk', 'logs', 'sack', 'spear', 'bow', 'push')
    phase = 2 * PI * step / STEPS if walking else 0.0

    lean, bob, fall = 0.0, 0.0, 0.0
    hips = 0.235
    if walking:
        bob = abs(np.cos(phase)) * 0.012 - 0.006
    legs = []
    for side, shift in ((-1, 0.0), (1, PI)):
        if walking:
            swing = 0.55 * np.sin(phase + shift)
            bend = 0.95 * max(0.0, np.cos(phase + shift)) ** 1.5
        elif mounted:
            swing, bend = 0.95, 1.3
        elif pose == 'sit':
            swing, bend = 1.45, 1.4
        elif pose == 'fall':
            t = step / (STEPS - 1)
            swing = (0.5 if side < 0 else -0.25) * np.sin(PI * min(t * 1.2, 1)) + 0.12 * side
            bend = 1.3 * np.sin(PI * min(t * 1.15, 1)) + 0.15
        elif pose in ('idle', 'lie'):
            swing, bend = 0.04 * side, 0.02
        else:
            swing, bend = (0.34, 0.16) if side < 0 else (-0.26, 0.2)
        legs.append((side, swing, bend))

    arm = {-1: (0.1, 0.25), 1: (0.1, 0.25)}
    thrust, draw, nocked = 0.0, 0.0, False
    if walking:
        for side, shift in ((-1, PI), (1, 0.0)):
            arm[side] = (0.45 * np.sin(phase + shift), 0.3 + 0.2 * max(0, np.sin(phase + shift)))
    if pose == 'logs':
        arm[1] = (2.5, 1.5)
        lean = -0.12
    elif pose == 'sack':
        arm = {-1: (-0.2, 2.3), 1: (-0.2, 2.3)}
        lean = -0.34
    elif pose == 'push':
        arm = {-1: (1.15, 0.2), 1: (1.15, 0.2)}
        lean = -0.32
    elif pose == 'sit':
        arm = {-1: (0.3, 1.2), 1: (0.3, 1.2)}
        hips = 0.205
    elif pose == 'lie':
        arm = {-1: (0.06, 0.06), 1: (0.06, 0.06)}
        fall = PI / 2
    elif pose == 'spear':
        arm[1] = (0.25, 1.15)
        arm[-1] = (0.55, 1.0)
    elif pose == 'bow':
        arm[-1] = (0.35, 0.7)
    elif pose == 'chop':
        a, e, lean = _keys(CHOP, step)
        arm = {-1: (a * 0.95, e), 1: (a, e)}
    elif pose == 'hoe':
        a, e, lean = _keys(HOE, step)
        arm = {-1: (a * 0.9, e), 1: (a, e)}
    elif pose == 'stab':
        a, e, lean, thrust = _keys(STAB, step)
        arm = {1: (a, e), -1: (0.95, 0.8)}
    elif pose == 'shoot':
        draw, nocked = _keys(SHOOT, step)
        arm = {-1: (1.57, 0.05), 1: (1.55 - 0.45 * draw, 0.2 + 2.1 * draw)}
    elif pose == 'ride':
        arm = {1: (0.35, 1.2), -1: (0.7, 0.9)}
        bob = 0.018 * np.sin(2 * PI * step / STEPS * 1)
    elif pose == 'charge':
        arm = {1: (0.55, 0.9), -1: (0.8, 0.9)}
        lean = -0.34
        bob = 0.026 * np.sin(2 * PI * step / STEPS)
    elif pose == 'fall':
        t = step / (STEPS - 1)
        fall = (t ** 1.7) * (PI / 2)
        arm = {-1: (-1.0 * np.sin(PI * t) - 0.3 * t + 2.2 * t * t, 0.4), 1: (1.9 * np.sin(PI * t * 0.8) + 2.6 * t * t, 0.5)}
        lean = 0.3 * np.sin(PI * t)

    q = Model()
    hip = v(0, hips + bob, 0)
    for side, swing, bend in legs:
        root = hip + v(0, 0, side * 0.036)
        knee = _limb(root, swing, 0.108)
        ankle = _limb(knee, swing - bend, 0.108)
        q.capsule('wool_dark', root, knee, 0.031, 0.025)
        q.capsule('leather' if soldier or archer else 'linen', knee, ankle, 0.024, 0.02)
        q.capsule('leather', ankle + v(0, -0.004, 0), ankle + v(0.036, -0.008, 0), 0.022, 0.018)

    up = v(-np.sin(lean), np.cos(lean), 0)
    fwd = v(np.cos(lean), np.sin(lean), 0)
    chest = hip + up * 0.125
    neck = hip + up * 0.158
    # the tunic: a skirt, a chest that widens to the shoulders, a belt
    q.lathe(coat, hip - v(0, 0.035, 0), [(0.066, 0), (0.052, 0.055)], 10, True, squash=(0.82, 1.05))
    q.capsule(coat, hip + up * 0.02, chest - up * 0.012, 0.047, 0.058, sides=10)
    q.capsule(coat, chest + v(0, 0, -0.038), chest + v(0, 0, 0.038), 0.032, 0.032)
    q.lathe('leather', hip + up * 0.012 - v(0, 0.006, 0), [(0.054, 0), (0.054, 0.016)], 10, True, squash=(0.9, 1.08))
    if soldier:
        q.capsule('iron', hip + up * 0.06, chest - up * 0.008, 0.05, 0.06, sides=10)
        for s in (-1, 1):
            q.ball('iron', chest + v(0, 0.008, s * 0.066), 0.028, 0.022, 0.026)
        q.poly(coat, [hip + fwd * 0.062 + v(0, -0.04, -0.03), hip + fwd * 0.062 + v(0, -0.04, 0.03),
                      chest + fwd * 0.064 + v(0, 0, 0.032), chest + fwd * 0.064 + v(0, 0, -0.032)], out=fwd)
        q.poly(coat, [hip - fwd * 0.062 + v(0, -0.04, -0.03), hip - fwd * 0.062 + v(0, -0.04, 0.03),
                      chest - fwd * 0.064 + v(0, 0, 0.032), chest - fwd * 0.064 + v(0, 0, -0.032)], out=-fwd)

    head = neck + up * 0.048 + fwd * 0.004
    q.capsule('skin', neck - up * 0.01, neck + up * 0.02, 0.02)
    q.ball('skin', head, 0.043, 0.048, 0.041, sides=12, rings=9)
    q.ball('skin', head + fwd * 0.041, 0.01, 0.012, 0.009, sides=6, rings=4)
    q.ball(hair, head + up * 0.011 - fwd * 0.009, 0.048, 0.043, 0.047, sides=12, rings=8)
    q.ball(hair, head - up * 0.012 - fwd * 0.02, 0.034, 0.034, 0.04, sides=10, rings=7)
    if soldier:
        q.ball('steel', head + up * 0.018 - fwd * 0.002, 0.052, 0.043, 0.05, sides=12, rings=8)
        q.lathe('steel', head + up * 0.008, [(0.058, 0), (0.05, 0.012)], 12)
        q.cone(coat, head + up * 0.055, 0.015, 0.045, 7)
    elif archer:
        q.ball(coat, head + up * 0.016 - fwd * 0.014, 0.054, 0.048, 0.053, sides=12, rings=8)
        q.cone(coat, head + up * 0.04 - fwd * 0.04, 0.02, 0.04, 7)
    elif seed % 3 == 1 and pose != 'lie':
        q.lathe('hay', head + up * 0.026, [(0.085, 0), (0.042, 0.012), (0.032, 0.042), (0.0, 0.048)], 12)
    elif seed % 3 == 2 and pose != 'lie':
        q.ball('linen', head + up * 0.02 - fwd * 0.006, 0.051, 0.04, 0.05, sides=12, rings=8)

    hands = {}
    for side in (-1, 1):
        a, elbow = arm[side]
        root = chest + v(0, 0.004, side * 0.068)
        mid = _limb(root, a, 0.082, side * 0.12)
        hand = _limb(mid, a + elbow, 0.078, -side * 0.06)
        q.capsule(coat if not soldier else 'iron', root, mid, 0.022, 0.018)
        q.capsule('skin' if not soldier else 'leather', mid, hand, 0.017, 0.014)
        q.ball('skin', hand, 0.017, sides=8, rings=5)
        hands[side] = hand

    if pose in ('chop', 'hoe'):
        a, elbow = arm[1]
        d = v(np.sin(a + elbow + 0.35), -np.cos(a + elbow + 0.35), 0)
        long = 0.25 if pose == 'hoe' else 0.17
        start = (hands[1] + hands[-1]) / 2
        end = start + d * long
        q.beam('timber_pale', start - d * 0.03, end, 0.014)
        edge = v(-d[1], d[0], 0)
        if pose == 'chop':
            q.box('steel', end - d * 0.014 - edge * 0.028, (0.052, 0.038, 0.014), yaw=0.0)
        else:
            q.beam('iron', end, end - edge * 0.07, 0.03, 0.012)
    if pose in ('spear', 'stab', 'ride', 'charge'):
        tip = {'spear': v(0.06, 1.0, 0), 'ride': v(0.16, 1.0, 0), 'stab': v(1.0, 0.05, 0), 'charge': v(1.0, -0.06, 0)}[pose]
        tip = unit(tip)
        grip = hands[1] + v(thrust, 0, 0)
        length = 0.56
        a, b = grip - tip * length * (0.42 if pose != 'charge' else 0.3), grip + tip * length * (0.58 if pose != 'charge' else 0.7)
        q.beam('timber_pale', a, b, 0.012)
        q.lathe('steel', v(0, 0, 0), [(0.0, 0)], 3)
        q.capsule('steel', b, b + tip * 0.052, 0.015, 0.001)
        if pose in ('ride', 'charge'):
            P.flag(q, b - tip * 0.1 - v(0, 0.06, 0), 0.07, 0.11, 0.06, PI, step * PI / 4, finial='steel')
        shield_at = chest + v(0.04, -0.035, -0.105) if pose != 'stab' else chest + fwd * 0.09 + v(0, -0.03, -0.06)
        normal = v(0.35, 0.05, -1) if pose != 'stab' else v(1, 0.1, -0.5)
        P.shield(q, shield_at, normal, 0.076)
    if archer:
        grip = hands[-1]
        upright = [grip + v(np.sin(t) * 0.04 - 0.02, np.cos(t) * 0.155, 0) for t in np.linspace(0, PI, 8)]
        for a, b in zip(upright, upright[1:]):
            q.beam('timber', a, b, 0.012)
        string = hands[1] if draw > 0.1 else (upright[0] + upright[-1]) / 2
        q.beam('linen', upright[0], string, 0.003)
        q.beam('linen', string, upright[-1], 0.003)
        if nocked:
            q.beam('timber_pale', string, string + v(0.17, 0, 0), 0.006)
            q.capsule('steel', string + v(0.17, 0, 0), string + v(0.2, 0, 0), 0.008, 0.001)
        quiver_a = chest - fwd * 0.07 + v(0, -0.09, 0.03)
        quiver_b = chest - fwd * 0.085 + v(0, 0.05, -0.02)
        q.capsule('leather', quiver_a, quiver_b, 0.022, 0.026)
        for k in range(4):
            p = quiver_b + v(-0.008 + k * 0.005, 0, -0.012 + k * 0.008)
            q.beam('timber_pale', p, p + v(-0.012, 0.055, 0), 0.006)
            q.ball('linen', p + v(-0.012, 0.058, 0), 0.008, sides=5, rings=4)
    if pose == 'logs':
        base = chest + v(0.01, 0.05, 0.07)
        from props import log
        for k, (dy, dz) in enumerate(((0, 0), (0.048, 0.02), (0.006, 0.052))):
            log(q, base + v(-0.13 + k * 0.01, dy, dz), base + v(0.14 - k * 0.012, dy, dz), 0.027)
    if pose == 'sack':
        q.ball('sack', chest - fwd * 0.085 + v(0, 0.012, 0), 0.066, 0.078, 0.076, lumpy=0.14, seed=4)
        q.ball('sack', chest - fwd * 0.07 + v(0, 0.092, 0), 0.02, 0.025, 0.02)
    if pose in ('idle', 'walk') and seed % 4 == 3:
        q.ball('sack', hip + v(0, 0.005, 0.082), 0.033, 0.04, 0.03, lumpy=0.1, seed=2)

    if pose == 'lie':
        q.ball('linen', v(0.022, 0.165, 0), 0.056, 0.185, 0.098, sides=14, rings=10)
    if fall:
        # turned about the heels, onto the back
        c, s = np.cos(fall), np.sin(fall)
        rot = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
        for mat, (verts, tris, _) in list(q.parts.items()):
            for k, vs in enumerate(verts):
                vs = vs.copy()
                pos = vs[:, 0:3] @ rot.T
                pos[:, 1] = pos[:, 1] + 0.04 * np.sin(fall)
                vs[:, 0:3] = pos
                vs[:, 3:6] = vs[:, 3:6] @ rot.T
                verts[k] = vs
    if mounted:
        m.merge(q, v(-0.035, 0.16 + 0.012 * np.sin(2 * PI * step / STEPS * 1), 0))
        horse(m, v(0, 0, 0), 0.0, step, 'hide' if seed % 2 == 0 else 'hide_dark', 'charge' if pose == 'charge' else 'walk', True)
    else:
        m.merge(q)
    if pose == 'push':
        from props import cart
        cart(m, v(0.56, 0, 0), PI, 'sack', 1.0)
    return m


def horse(m, at, yaw, step, mat='hide', gait='stand', saddled=False):
    q = Model()
    phase = 2 * PI * step / STEPS
    bob = 0.014 * np.sin(phase * 2) if gait != 'stand' else 0.0
    body = v(0, 0.245 + bob, 0)
    for x, lag in ((0.135, 0.0), (-0.135, PI * 0.5)):
        for side, shift in ((-1, 0.0), (1, PI)):
            if gait == 'stand':
                swing, bend = 0.03 * side, 0.02
            else:
                reach = 0.75 if gait == 'charge' else 0.45
                swing = reach * np.sin(phase + lag + shift)
                bend = (1.4 if gait == 'charge' else 0.9) * max(0.0, np.cos(phase + lag + shift)) ** 1.5
            root = body + v(x, -0.012, side * 0.056)
            knee = _limb(root, swing, 0.115)
            foot = _limb(knee, swing - bend * (1 if x > 0 else -0.4), 0.11)
            q.capsule(mat, root, knee, 0.038, 0.022)
            q.capsule(mat, knee, foot, 0.02, 0.016)
            q.capsule('hide_dark', foot, foot + v(0.012, -0.012, 0), 0.022, 0.024)
    q.capsule(mat, body + v(-0.12, 0.012, 0), body + v(0.12, 0.022, 0), 0.098, 0.092, sides=14)
    q.ball(mat, body + v(-0.13, 0.026, 0), 0.098, 0.096, 0.092, sides=14, rings=10)
    nod = 0.02 * np.sin(phase * 2) if gait != 'stand' else 0.0
    low = -0.0
    neck_a = body + v(0.15, 0.04, 0)
    neck_b = body + v(0.265, 0.19 + nod + low, 0)
    q.capsule(mat, neck_a, neck_b, 0.066, 0.036, sides=12)
    q.capsule(mat, neck_b + v(0, 0.004, 0), neck_b + v(0.095, -0.052, 0), 0.043, 0.024, sides=12)
    for s in (-1, 1):
        q.capsule(mat, neck_b + v(-0.006, 0.03, s * 0.022), neck_b + v(-0.01, 0.072, s * 0.028), 0.014, 0.003)
    for i in range(7):
        t = i / 6
        p = neck_a + (neck_b - neck_a) * t + v(-0.045 + t * 0.012, 0.035 - t * 0.008, 0)
        q.capsule('hide_dark', p, p + v(-0.028, -0.03, 0.018 * ((i % 2) * 2 - 1)), 0.022, 0.006)
    tail = body + v(-0.215, 0.05, 0)
    q.capsule('hide_dark', tail, tail + v(-0.07 - (0.04 if gait == 'charge' else 0), -0.06, 0), 0.022, 0.028)
    q.capsule('hide_dark', tail + v(-0.07, -0.06, 0), tail + v(-0.085 - (0.07 if gait == 'charge' else 0), -0.17, 0), 0.028, 0.008)
    if saddled:
        q.ball('own', body + v(-0.02, 0.048, 0), 0.098, 0.066, 0.108, sides=14, rings=10)
        for s in (-1, 1):
            q.poly('own', [body + v(-0.105, 0.045, s * 0.104), body + v(0.075, 0.05, s * 0.104),
                           body + v(0.06, -0.07, s * 0.112), body + v(-0.09, -0.085, s * 0.112)], out=(0, 0, s))
        q.box('leather', body + v(-0.03, 0.112, 0), (0.1, 0.024, 0.085))
        for s in (-1, 1):
            q.beam('leather', neck_b + v(0.06, -0.04, s * 0.03), body + v(0.03, 0.13, s * 0.05), 0.006)
    m.merge(q, at, yaw)


def sheep(m, at, yaw, graze=False, seed=0):
    q = Model()
    q.ball('fleece', v(0, 0.14, 0), 0.115, 0.082, 0.08, sides=14, rings=10, lumpy=0.12, seed=seed)
    q.ball('fleece', v(-0.06, 0.155, 0), 0.075, 0.068, 0.07, lumpy=0.14, seed=seed + 1)
    for x in (-0.065, 0.06):
        for s in (-1, 1):
            q.capsule('wool_dark', v(x, 0.1, s * 0.035), v(x, 0.004, s * 0.038), 0.016, 0.012)
    head = v(0.14, 0.085 if graze else 0.19, 0)
    q.capsule('fleece', v(0.085, 0.15, 0), head + v(-0.02, 0.008, 0), 0.04, 0.026)
    q.capsule('wool_dark', head, head + v(0.045, -0.028, 0), 0.029, 0.018)
    for s in (-1, 1):
        q.capsule('wool_dark', head + v(0, 0.012, s * 0.022), head + v(-0.008, 0.008, s * 0.052), 0.01, 0.006)
    m.merge(q, at, yaw)


def cow(m, at, yaw, graze=False, seed=0):
    q = Model()
    q.capsule('hide' if seed % 2 else 'fleece', v(-0.13, 0.22, 0), v(0.11, 0.225, 0), 0.098, 0.09, sides=14)
    q.ball('hide_dark', v(-0.04, 0.25, 0.05), 0.07, 0.06, 0.055, lumpy=0.2, seed=seed)
    for x in (-0.13, 0.11):
        for s in (-1, 1):
            q.capsule('hide' if seed % 2 else 'fleece', v(x, 0.17, s * 0.056), v(x, 0.012, s * 0.06), 0.028, 0.018)
    head = v(0.25, 0.12 if graze else 0.27, 0)
    q.capsule('hide' if seed % 2 else 'fleece', v(0.14, 0.24, 0), head, 0.056, 0.04)
    q.capsule('hide_dark', head, head + v(0.07, -0.045, 0), 0.043, 0.03)
    for s in (-1, 1):
        q.capsule('linen', head + v(0, 0.035, s * 0.03), head + v(0.012, 0.06, s * 0.07), 0.012, 0.003)
        q.capsule('hide', head + v(-0.01, 0.015, s * 0.035), head + v(-0.02, 0.01, s * 0.07), 0.012, 0.007)
    q.capsule('hide_dark', v(-0.22, 0.25, 0), v(-0.245, 0.08, 0), 0.01, 0.014)
    m.merge(q, at, yaw)

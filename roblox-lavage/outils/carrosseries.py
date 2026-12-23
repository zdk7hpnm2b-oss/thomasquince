"""
Dessine les carrosseries et écrit src/ReplicatedStorage/Carrosseries.luau.
    pip install manifold3d trimesh numpy scipy
    python3 outils/carrosseries.py
Chaque voiture = l'intersection de 3 silhouettes (côté, dessus, face), puis découpée en
peinture / vitres / phares / feux / parties noires. Roblox refait exactement les mêmes découpes.
Avant de la voiture = +Z. Sol = 0.
"""
import json, os, sys
import numpy as np, manifold3d as m3, trimesh
from scipy.interpolate import PchipInterpolator

def courbe(points, n):
    p = np.array(points, float); f = PchipInterpolator(p[:, 0], p[:, 1])
    a, b = p[0, 0], p[-1, 0]
    # plus de points près des bouts, là où ça tourne le plus
    t = np.linspace(0, 1, n); s = 0.5 - 0.5 * np.cos(np.pi * t); u = a + (b - a) * (0.55 * t + 0.45 * s)
    return f, u

X, Y, Z = np.eye(3)
def bloc(cx, cy, cz, sx, sy, sz): return ("B", (sx, sy, sz), (cx, cy, cz), tuple(Y), tuple(Z))
def cyl(cx, cy, cz, long, d): return ("C", (long, d, d), (cx, cy, cz), tuple(Y), tuple(Z))
def coin(taille, centre, haut, plein):
    """Triangle rectangle : 'plein' = côté où la hauteur est entière, 'haut' = sens de la pente."""
    return ("W", taille, centre, tuple(haut), tuple(plein))

def bande(us, hi, lo, axe_u, axe_v, demi, axe_e):
    """Remplit la zone lo(u) < v < hi(u), extrudée de ±demi : des blocs et des coins."""
    out = []
    def pos(u, v): return tuple(axe_u * u + axe_v * v)
    def ajoute_bloc(u0, u1, v0, v1):
        s = np.abs(axe_u) * (u1 - u0) + np.abs(axe_v) * (v1 - v0) + np.abs(axe_e) * 2 * demi
        out.append(bloc(*pos((u0 + u1) / 2, (v0 + v1) / 2), *s))
    for u0, u1 in zip(us[:-1], us[1:]):
        h0, h1, l0, l1 = hi(u0), hi(u1), lo(u0), lo(u1)
        if min(h0, h1) - max(l0, l1) < 0.02: continue
        ajoute_bloc(u0, u1, max(l0, l1), min(h0, h1))
        for a, b, sens in ((h0, h1, 1), (l0, l1, -1)):
            d = abs(a - b)
            if d < 0.004: continue
            plein = axe_u * (1 if (b > a) == (sens > 0) else -1)
            out.append(coin((2 * demi, d, u1 - u0), pos((u0 + u1) / 2, (a + b) / 2), axe_v * sens, plein))
    return out

def solide(prims):
    r = []
    for k, s, c, up, back in prims:
        up, back = np.array(up, float), np.array(back, float); right = np.cross(up, back)
        if k == "B": g = m3.Manifold.cube(s, True)
        elif k == "C":
            g = m3.Manifold.cylinder(s[0], s[1] / 2, s[1] / 2, 40, True).rotate((0, 90, 0))
        else:
            v = np.array([[-1,-1,-1],[1,-1,-1],[-1,-1,1],[1,-1,1],[-1,1,1],[1,1,1]]) * np.array(s) / 2
            g = m3.Manifold.hull_points(v)
        M = np.c_[right, up, back, np.array(c, float)]
        r.append(g.transform(M))
    return m3.Manifold.batch_boolean(r, m3.OpType.Add)

def voiture(nom, L, l, dessus, dessous, plan, face, roue, vitres, parebrise, lunette, phares, feux, calandre, bas, portes=(), nd=26, coffre=None):
    w = l / 2
    fh, zs = courbe([(z * L / 2, y) for z, y in dessus], nd); fb = PchipInterpolator(*np.array([(z * L / 2, y) for z, y in dessous], float).T)
    fp, zp = courbe([(z * L / 2, x * w) for z, x in plan], 20); H = max(y for _, y in dessus)
    fs, ys = courbe([(y, x * w) for y, x in face], 16)
    P = bande(zs, fh, fb, Z, Y, w + 1, X)
    Q = bande(zp, fp, lambda u: -fp(u), Z, X, H + 1, Y)
    R = bande(ys, fs, lambda u: -fs(u), Y, X, L / 2 + 1, Z)
    zr = [L / 2 - roue["av"], -L / 2 + roue["ar"]]; d = roue["d"]
    trous = [cyl(c * (w - 0.35), d / 2 + 0.03, z, 1.9, d + 0.42) for c in (-1, 1) for z in zr]
    zones = {}
    # Vitres : côtés (sous la ligne du toit), pare-brise, lunette
    haut = lambda z: fh(z) - 0.34
    V = []
    for z0, z1 in vitres["cotes"]:
        V += bande(np.linspace(z0, z1, max(4, int((z1 - z0) / 0.7) + 2)), haut, lambda z: vitres["bas"], Z, Y, w + 0.5, X)
    for (z0, z1, y0) in (parebrise, lunette):
        if z1 > z0: V.append(bloc(0, (y0 + H + 1) / 2, (z0 + z1) / 2, 2 * vitres["demi"], H + 1 - y0, z1 - z0))
    zones["verre"] = V
    def coins(z0, z1, x0, x1, y0, y1): return [bloc(c * (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, x1 - x0, y1 - y0, z1 - z0) for c in (-1, 1)]
    a, x0, y0, y1 = phares; zones["phare"] = coins(L / 2 - a, L / 2 + 1, x0 * w, w + 1, y0, y1)
    zones["jour"] = coins(L / 2 - a - 0.02, L / 2 + 1, x0 * w - 0.05, w + 1, y0 - 0.13, y0)
    a, x0, y0, y1 = feux; zones["feu"] = coins(-L / 2 - 1, -L / 2 + a, x0 * w, w + 1, y0, y1)
    N = [bloc(0, bas / 2, 0, l + 2, bas, L + 2)]
    for x, y0, y1 in calandre: N.append(bloc(0, (y0 + y1) / 2, L / 2, 2 * x * w, y1 - y0, 1.6))
    zones["noir"] = N
    # Rainures des portes, du capot et du coffre
    creux = []
    for z in portes:
        for c in (-1, 1): creux.append(bloc(c * w, (bas + 0.35 + vitres["bas"]) / 2, z, 0.5, vitres["bas"] - bas - 0.35, 0.055))
    if portes:
        for c in (-1, 1): creux.append(bloc(c * w, bas + 0.35, (portes[0] + portes[-1]) / 2, 0.5, 0.055, portes[0] - portes[-1]))
        for z in portes[:-1]:
            pass
    zc = parebrise[1] + 0.12
    if zc < L / 2 - 2.2: creux += [bloc(0, fh(zc), zc, 2 * w * 0.8, 0.16, 0.055)] 
    S = solide(P) ^ solide(Q) ^ solide(R)
    if coffre: S = S - solide(coffre)
    S = S - solide(trous)
    parts, reste = {}, S
    ordre = ["verre", "phare", "jour", "feu", "noir"]
    for k in ordre: parts[k] = S ^ solide(zones[k])
    peint = S - solide(sum((zones[k] for k in ordre), []) + creux)
    parts["peinture"] = peint
    return dict(nom=nom, L=L, l=l, H=H, roue=dict(d=d, z=zr, x=w), P=P, Q=Q, R=R, trous=trous, coffre=coffre, zones=zones, creux=creux, parts=parts, S=S, bas=bas,
                poignees=[(z - 0.75, vitres["bas"] - 0.42) for z in portes[1:]], retro=(parebrise[1] - 1.55, vitres["bas"] + 0.25), plaque=(bas + 0.3, L / 2), ceinture=vitres["bas"])

FACE = lambda b, c, t: [(0.3, .9), (b * .55, .985), (c - .55, 1), (c, .965), (c + .3, .92), (t - .45, .735), (t - .12, .62), (t + .01, .5)]
PLAN = [(-1, .74), (-.95, .87), (-.82, .97), (-.4, 1), (.4, 1), (.8, .955), (.93, .83), (1, .6)]
STYLES = {
 "citadine": dict(L=12.6, l=6.2, roue=dict(d=2.35, av=2.35, ar=2.2),
   dessus=[(-1,2.9),(-.97,3.6),(-.9,4.35),(-.78,5.15),(-.4,5.4),(0,5.3),(.18,5.0),(.52,3.6),(.8,3.2),(.94,2.75),(1,2.1)],
   dessous=[(-1,1.15),(-.85,.72),(.85,.72),(1,1.0)], plan=PLAN, face=FACE(.9,3.35,5.4),
   vitres=dict(cotes=[(-4.7,-1.55),(-1.2,2.9)], bas=3.45, demi=2.25), parebrise=(.95,3.25,3.55), lunette=(-6.3,-5.0,3.75),
   phares=(1.7,.5,2.35,2.95), feux=(.95,.62,2.5,3.6), calandre=[(.55,1.35,1.95)], bas=1.05, portes=(2.95,-1.37)),
 "compacte": dict(L=14, l=6.5, roue=dict(d=2.55, av=2.5, ar=2.5),
   dessus=[(-1,2.7),(-.97,3.5),(-.88,4.2),(-.7,5.0),(-.35,5.25),(-.05,5.15),(.12,4.85),(.42,3.65),(.75,3.25),(.93,2.75),(1,2.0)],
   dessous=[(-1,1.15),(-.85,.72),(.85,.72),(1,1.0)], plan=PLAN, face=FACE(.9,3.4,5.25),
   vitres=dict(cotes=[(-5.0,-1.75),(-1.4,2.65)], bas=3.5, demi=2.35), parebrise=(.7,2.95,3.6), lunette=(-7,-5.15,3.7),
   phares=(2.1,.48,2.4,2.95), feux=(1.2,.55,2.65,3.35), calandre=[(.45,2.35,2.75),(.62,1.2,1.85)], bas=1.0, portes=(2.75,-1.55,-4.3)),
 "fourgonnette": dict(L=14, l=6.6, roue=dict(d=2.5, av=2.5, ar=2.6),
   dessus=[(-1,1.6),(-.995,6.1),(-.95,6.45),(-.6,6.55),(.1,6.45),(.24,6.1),(.55,3.95),(.82,3.45),(.95,2.9),(1,2.1)],
   dessous=[(-1,1.1),(-.85,.75),(.85,.75),(1,1.0)], plan=[(-1,.93),(-.96,.98),(-.4,1),(.4,1),(.8,.955),(.93,.84),(1,.62)], face=[(.3,.92),(1,.99),(3.6,1),(4.2,.965),(5.9,.86),(6.35,.79),(6.56,.66)],
   vitres=dict(cotes=[(.35,3.4)], bas=3.85, demi=2.55), parebrise=(1.55,3.8,3.95), lunette=(-7.2,-6.9,4.0),
   phares=(1.6,.55,2.5,3.3), feux=(.4,.78,2.2,3.9), calandre=[(.5,2.45,2.9),(.6,1.3,1.9)], bas=1.1, portes=(3.4,-.1,-4.4)),
 "break": dict(L=15.6, l=6.6, roue=dict(d=2.65, av=2.75, ar=2.8),
   dessus=[(-1,2.7),(-.98,3.5),(-.92,4.2),(-.82,4.85),(-.4,5.1),(-.08,5.02),(.06,4.8),(.35,3.6),(.72,3.25),(.93,2.75),(1,2.0)],
   dessous=[(-1,1.15),(-.85,.72),(.85,.72),(1,1.0)], plan=PLAN, face=FACE(.9,3.35,5.1),
   vitres=dict(cotes=[(-6.5,-4.35),(-4.05,-1.6),(-1.25,2.4)], bas=3.45, demi=2.35), parebrise=(.35,2.7,3.55), lunette=(-7.8,-6.75,3.7),
   phares=(2.2,.46,2.4,2.9), feux=(1.3,.55,2.6,3.3), calandre=[(.42,2.1,2.75),(.65,1.2,1.75)], bas=1.0, portes=(2.55,-1.42,-4.6)),
 "berline": dict(L=16.4, l=6.8, roue=dict(d=2.85, av=2.9, ar=3.2),
   dessus=[(-1,2.5),(-.985,3.35),(-.9,3.65),(-.72,3.75),(-.42,4.7),(-.2,4.95),(-.02,4.88),(.1,4.6),(.36,3.55),(.72,3.2),(.93,2.75),(1,2.0)],
   dessous=[(-1,1.15),(-.85,.7),(.85,.7),(1,.95)], plan=PLAN, face=FACE(.9,3.3,4.95),
   vitres=dict(cotes=[(-4.9,-1.75),(-1.4,2.55)], bas=3.42, demi=2.35), parebrise=(.6,2.95,3.52), lunette=(-5.8,-3.2,3.8),
   phares=(2.3,.44,2.42,2.88), feux=(1.4,.4,2.65,3.15), calandre=[(.36,1.75,2.78),(.72,1.1,1.6)], bas=.95, portes=(2.7,-1.57,-4.5)),
 "suv": dict(L=16.2, l=7.3, roue=dict(d=3.35, av=3.0, ar=3.0),
   dessus=[(-1,3.2),(-.985,4.3),(-.95,5.3),(-.86,6.15),(-.4,6.4),(-.05,6.3),(.1,6.0),(.34,4.6),(.72,4.25),(.95,3.75),(1,2.8)],
   dessous=[(-1,1.6),(-.85,1.1),(.85,1.1),(1,1.4)], plan=[(-1,.8),(-.96,.9),(-.84,.985),(-.4,1),(.4,1),(.84,.97),(.95,.87),(1,.68)], face=[(.3,.92),(1.3,.99),(3.7,1),(4.35,.965),(4.7,.93),(5.95,.8),(6.25,.7),(6.42,.56)],
   vitres=dict(cotes=[(-6.7,-4.6),(-4.3,-1.6),(-1.25,2.45)], bas=4.45, demi=2.7), parebrise=(.65,2.75,4.55), lunette=(-8.1,-7.3,4.6),
   phares=(1.7,.52,3.15,3.7), feux=(.9,.6,3.4,4.4), calandre=[(.46,2.2,3.75),(.7,1.5,1.95)], bas=1.4, portes=(2.6,-1.42,-4.75)),
 "sport": dict(L=15.4, l=7.0, roue=dict(d=2.6, av=2.75, ar=2.95),
   dessus=[(-1,2.35),(-.985,3.05),(-.9,3.35),(-.62,3.75),(-.3,4.3),(-.1,4.4),(.04,4.2),(.34,3.2),(.66,3.02),(.88,2.55),(1,1.6)],
   dessous=[(-1,1.15),(-.85,.55),(.85,.5),(1,.65)], plan=[(-1,.78),(-.94,.9),(-.7,1),(-.35,.985),(.1,.96),(.6,.985),(.85,.9),(.95,.74),(1,.5)], face=FACE(.8,2.95,4.4),
   vitres=dict(cotes=[(-4.1,2.2)], bas=3.02, demi=2.25), parebrise=(.05,2.65,3.08), lunette=(-5.4,-2.6,3.4),
   phares=(2.3,.5,2.0,2.45), feux=(1.1,.3,2.55,2.85), calandre=[(.7,.9,1.6)], bas=.8, portes=(2.2,-2.1)),
 "supercar": dict(L=15.6, l=7.4, roue=dict(d=2.6, av=2.85, ar=2.9),
   dessus=[(-1,2.5),(-.985,3.05),(-.85,3.3),(-.5,3.65),(-.18,4.0),(.02,4.02),(.16,3.75),(.48,3.0),(.72,2.85),(.9,2.2),(1,1.25)],
   dessous=[(-1,1.3),(-.85,.5),(.85,.45),(1,.5)], plan=[(-1,.82),(-.95,.93),(-.7,1),(-.3,.95),(.1,.93),(.6,1),(.84,.92),(.94,.76),(1,.45)], face=FACE(.75,2.75,4.02),
   vitres=dict(cotes=[(-2.6,3.1)], bas=2.85, demi=2.3), parebrise=(.6,3.95,2.8), lunette=(-5.2,-2.3,3.3),
   phares=(2.4,.52,1.8,2.2), feux=(.9,.25,2.6,2.82), calandre=[(.34,.62,1.05),(.9,.62,1.0)], bas=.72, portes=(3.0,-1.7)),
 "limousine": dict(L=23, l=7.2, roue=dict(d=3.0, av=3.0, ar=3.4),
   dessus=[(-1,2.6),(-.985,3.6),(-.9,3.95),(-.8,4.05),(-.6,5.0),(-.45,5.3),(.1,5.28),(.22,5.0),(.42,3.85),(.72,3.5),(.95,3.05),(1,2.1)],
   dessous=[(-1,1.15),(-.88,.72),(.88,.72),(1,.95)], plan=PLAN, face=FACE(.9,3.6,5.3),
   vitres=dict(cotes=[(-8.2,-5.3),(-4.95,-1.6),(-1.25,1.6),(1.95,4.4)], bas=3.75, demi=2.5), parebrise=(2.6,4.8,3.82), lunette=(-9.2,-6.6,4.1),
   phares=(2.0,.48,2.6,3.15), feux=(1.2,.5,2.75,3.4), calandre=[(.34,1.5,3.1),(.72,1.1,1.45)], bas=.95, portes=(4.6,1.78,-5.12,-8.0), nd=30),
 # LA CAMIONNETTE DU LAVEUR : arrière creux, portes ouvertes
 "camion": dict(L=19, l=7.8, roue=dict(d=3.0, av=3.1, ar=3.9),
   dessus=[(-1,1.7),(-.998,8.1),(-.97,8.5),(-.6,8.65),(.22,8.55),(.36,8.05),(.64,4.9),(.86,4.3),(.96,3.7),(1,2.6)],
   dessous=[(-1,1.35),(-.85,1.0),(.85,.95),(1,1.2)], plan=[(-1,.985),(-.96,1),(-.4,1),(.5,1),(.84,.965),(.95,.86),(1,.66)], face=[(.3,.93),(1.2,.99),(4.6,1),(5.4,.97),(7.7,.87),(8.35,.8),(8.66,.68)],
   vitres=dict(cotes=[(3.6,6.0)], bas=4.75, demi=3.0), parebrise=(3.95,6.15,4.85), lunette=(0,0,0),
   phares=(1.9,.55,3.1,4.0), feux=(.3,.86,2.6,4.6), calandre=[(.52,2.9,3.6),(.66,1.5,2.2)], bas=1.4, portes=(5.9,2.3),
   coffre=[bloc(0, 4.95, -4.2, 6.5, 6.3, 12.2)]),
}

def details(v, a):
    """Petites pièces posées exactement sur la carrosserie : optiques, lames de calandre, essuie-glaces, joncs."""
    t = nettoie(v["S"]); T = t.triangles; L, w = v["L"], v["l"] / 2; out = []
    def touche(o, d):
        o, d = np.array(o, float), np.array(d, float); e1, e2 = T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]
        h = np.cross(d, e2); det = np.einsum("ij,ij->i", e1, h); ok = np.abs(det) > 1e-9; inv = np.where(ok, 1 / np.where(ok, det, 1), 0)
        s = o - T[:, 0]; u = inv * np.einsum("ij,ij->i", s, h); q = np.cross(s, e1); k = inv * (q @ d); l = inv * np.einsum("ij,ij->i", e2, q)
        bon = ok & (u >= -1e-6) & (k >= -1e-6) & (u + k <= 1 + 1e-6) & (l > 0)
        if not bon.any(): return None
        i = np.where(bon)[0][np.argmin(l[bon])]
        return o + d * l[i], t.face_normals[i]
    avant = lambda x, y: touche((x, y, L), (0, 0, -1)); arriere = lambda x, y: touche((x, y, -L), (0, 0, 1))
    def pose(role, forme, taille, p, n, haut=(0, 1, 0), sort=0.0):
        n = np.array(n, float); h = np.array(haut, float); h = h - n * h.dot(n); h /= np.linalg.norm(h)
        out.append((role, (forme, taille, tuple(np.array(p) + n * sort), tuple(h), tuple(n))))
    def jonc(role, pts, ep, sort=0.02):
        for (p, n), (q, n2) in zip(pts[:-1], pts[1:]):
            d = q - p; lg = np.linalg.norm(d)
            if lg < 0.05 or lg > 2.5: continue
            z = d / lg; n = n + n2; n = n - z * n.dot(z); n /= np.linalg.norm(n)
            out.append((role, ("B", (ep, ep, lg + ep * 0.6), tuple((p + q) / 2 + n * sort), tuple(n), tuple(z))))
    def ligne(f, xs): return [r for r in (f(x) for x in xs) if r is not None]
    # Phares : deux optiques cerclées, et un fin trait de lumière
    _, x0, y0, y1 = a["phares"]; h = y1 - y0
    for c in (-1, 1):
        for x in (x0 * w + h * .62, x0 * w + h * 1.62):
            r_ = avant(c * min(x, w * .93), (y0 + y1) / 2)
            if r_ is None: continue
            p, _n = r_; face = np.array((c * .12, 0, 1.)); face /= np.linalg.norm(face)
            pose("chrome", "D", (.1, h * .74, h * .74), p, face, sort=-.01)
            pose("noir", "D", (.1, h * .62, h * .62), p, face, sort=.012)
            pose("optique", "D", (.12, h * .46, h * .46), p, face, sort=.03)
        # Feux arrière : bloc sombre et deux barres lumineuses
        _, f0, g0, g1 = a["feux"]
        for k in (.3, .7):
            y = g0 + (g1 - g0) * k
            jonc("led", ligne(lambda x: arriere(c * x, y), np.linspace(max(f0 * w, .3) + .08, w * .9, 4)), .07, .03)
    # Calandre : lames horizontales et cadre
    luxe = v["nom"] in ("berline", "limousine", "suv", "break")
    for i, (x, g0, g1) in enumerate(a["calandre"]):
        nb = max(2, int((g1 - g0) / .17)); role = "chrome" if luxe and i == 0 else "lame"
        xs = np.linspace(-x * w * .97, x * w * .97, 7)
        for k in range(nb): jonc(role, ligne(lambda q: avant(q, g0 + (g1 - g0) * (k + .5) / nb), xs), .06, .03)
        if i == 0 or not luxe:
            for y in (g0 + .02, g1 - .02): jonc("chrome" if luxe else "noir", ligne(lambda q: avant(q, y), xs), .08, .035)
    # Logo devant et derrière
    y = a["calandre"][0][2] + .22 if v["nom"] != "camion" else 4.25
    r_ = avant(0, min(y, a["phares"][3]))
    if r_: pose("chrome", "D", (.06, .34, .34), r_[0], r_[1], sort=.03)
    r_ = arriere(0, a["feux"][2] + .2)
    if r_ and v["nom"] != "camion": pose("chrome", "D", (.06, .32, .32), r_[0], r_[1], sort=.03)
    # Essuie-glaces, joncs sous les vitres, aileron d'antenne
    z0, z1, y0 = a["parebrise"]
    dessus = lambda x, z: touche((x, v["H"] + 3, z), (0, -1, 0))
    for c in (-1, 1):
        jonc("noir", ligne(lambda k: dessus(c * (.25 + 1.5 * k) * (1 if c > 0 else .92), z1 - .35 - .9 * k), np.linspace(0, 1, 3)), .07, .05)
    cotes = a["vitres"]["cotes"]; zz = np.linspace(cotes[0][0] - .05, cotes[-1][1], 7)
    for c in (-1, 1): jonc("chrome" if luxe else "noir", ligne(lambda z: touche((c * (w + 3), a["vitres"]["bas"] - .05, z), (-c, 0, 0)), zz), .07, .015)
    if v["nom"] not in ("camion", "sport", "supercar"):
        zt = cotes[0][0] + .2; r_ = dessus(0, zt)
        if r_: pose("noir", "B", (.14, .34, .5), r_[0], (0, 0, 1), sort=0)
    # Antibrouillards
    if v["nom"] not in ("supercar",):
        for c in (-1, 1):
            r_ = avant(c * w * .74, a["bas"] + .42)
            if r_: pose("noir", "D", (.08, .36, .36), r_[0], (c * .3, 0, .954), sort=0); pose("optique", "D", (.1, .22, .22), r_[0], (c * .3, 0, .954), sort=.02)
    return out

def nettoie(s):
    m = s.to_mesh(); t = trimesh.Trimesh(np.array(m.vert_properties)[:, :3], np.array(m.tri_verts), process=True)
    return t

def repartis(t, ecart):
    """Points espacés d'au moins 'ecart' sur toute la surface."""
    sp, fi = trimesh.sample.sample_surface(t, 9000, seed=4); garde = []
    for i, p in enumerate(sp):
        if not garde or np.min(np.sum((sp[garde] - p) ** 2, 1)) > ecart ** 2: garde.append(i)
    return sp[garde], fi[garde]

def main():
    ici = os.path.dirname(os.path.abspath(__file__)); apercu = {}
    lua = ["-- Fichier fabriqué par outils/carrosseries.py : ne pas modifier à la main.", "-- Forme : { type, taille xyz, centre xyz, haut xyz, arriere xyz }", "return {"]
    f = lambda v: ("%.3f" % v).rstrip("0").rstrip(".").replace("-0", "0") if abs(v) < 5e-4 else ("%.3f" % v).rstrip("0").rstrip(".")
    def P(ps): return "{" + ",".join('{"%s",%s}' % (k, ",".join(f(x) for g in (s, c, u, b) for x in g)) for k, s, c, u, b in ps) + "}"
    for nom, a in STYLES.items():
        v = voiture(nom, **a)
        lua.append("[%r]={L=%s,l=%s,H=%s,bas=%s,ceinture=%s," % (nom, f(v["L"]), f(v["l"]), f(v["H"]), f(v["bas"]), f(v["ceinture"])))
        lua.append(" roue={d=%s,x=%s,av=%s,ar=%s}," % tuple(f(q) for q in (v["roue"]["d"], v["roue"]["x"], *v["roue"]["z"])))
        lua.append(" poignees={%s},retro={%s}," % (",".join("{%s,%s}" % (f(p), f(q)) for p, q in v["poignees"]), ",".join(map(f, v["retro"]))))
        for k in "PQR": lua.append(" %s=%s," % (k, P(v[k])))
        trous = v["trous"] + (v["coffre"] or [])
        lua.append(" trous=%s," % P(trous))
        lua.append(" creux=%s," % P(v["creux"]))
        lua.append(" zones={" + ",".join("%s=%s" % (k, P(z)) for k, z in v["zones"].items()) + "},")
        D = details(v, a)
        lua.append(" details={" + ",".join('{"%s",%s' % (k, P([q])[2:-1]) for k, q in D) + "},")
        # Points de saleté répartis sur la surface visible
        t = nettoie(v["S"]); pts = []
        if nom != "camion":
            sp, fi = repartis(t, 0.55)
            for p, n in zip(sp, t.face_normals[fi]):
                if n[1] < -0.25 or p[1] < v["bas"] * .8: continue
                dans = any(np.hypot(p[1] - (v["roue"]["d"] / 2 + .03), p[2] - z) < (v["roue"]["d"] + .42) / 2 + .03 for z in v["roue"]["z"]) and abs(p[0]) < v["l"] / 2 - .2 and p[1] < v["roue"]["d"] + .3
                if dans and abs(n[0]) < .99: continue
                if abs(p[0]) < v["l"] / 2 - 1.2 and p[1] < v["roue"]["d"] and abs(p[2]) < v["L"] / 2 - 1.2: continue
                pts.append((*p, *n))
        lua.append(" points={%s}}," % ",".join(f(x) if i % 6 < 3 else ("%.2f" % x).rstrip("0").rstrip(".") for i, x in enumerate(np.array(pts).ravel())))
        apercu[nom] = {k: dict(v=np.round(nettoie(s).vertices, 3).tolist(), f=nettoie(s).faces.tolist()) for k, s in v["parts"].items() if s.num_tri()}
        print(nom, "formes", sum(len(v[k]) for k in "PQR"), "triangles", sum(s.num_tri() for s in v["parts"].values()), "points", len(pts))
    lua.append("}")
    open(os.path.join(ici, "../src/ReplicatedStorage/Carrosseries.luau"), "w").write("\n".join(lua) + "\n")
    if len(sys.argv) > 1: json.dump(apercu, open(sys.argv[1], "w"))
main()

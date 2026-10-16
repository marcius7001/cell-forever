"""Zeichnet Cells Entzauber-Symbole (Magie, Fluch, Krankheit, Gift, Blutung)
neu in 64 x 64 statt 16 x 16 -- gleiche Formen und Farben, aber scharf, wenn
die Symbole gross angezeigt werden.

Aufruf (im Ordner Media/Debuffs):  python3 Symbole_erzeugen.py

Die Formen sind als Abstandsfelder in den Koordinaten der alten 16er-Grafik
beschrieben (0..16, y nach unten) und werden fein abgetastet; jede Form
bekommt wie das Original einen schwarzen Rand und einen senkrechten
Farbverlauf. TGA unkomprimiert, 32 Bit, Ursprung unten links -- dasselbe
Format wie Cells uebrige Medien (vgl. Media/Rund/Grafiken_erzeugen.py).
Rhombus.tga bleibt unveraendert (schon 64 x 64).
"""
import struct
import numpy as np

GROESSE = 64        # Texel der neuen Datei
UEBER = 4           # Ueberabtastung je Texel
RAND = 1.0          # schwarzer Rand in Einheiten der alten 16er-Grafik
RAND_DECKUNG = 0.9


def tga_schreiben(name, rgba):
    """rgba: Feld (hoehe, breite, 4) mit Werten 0..1, Zeile 0 = oben."""
    h, w, _ = rgba.shape
    px = np.clip(np.round(rgba * 255), 0, 255).astype(np.uint8)
    kopf = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 8)
    roh = bytearray(kopf)
    for y in range(h - 1, -1, -1):          # Ursprung unten links
        for x in range(w):
            r, g, b, a = px[y, x]
            roh += bytes((b, g, r, a))
    with open(name, "wb") as f:
        f.write(bytes(roh))


# Abtastpunkte in 16er-Koordinaten
_n = GROESSE * UEBER
_k = (np.arange(_n) + 0.5) / _n * 16.0
X, Y = np.meshgrid(_k, _k)


def kreis(cx, cy, r):
    return np.hypot(X - cx, Y - cy) - r


def ring(cx, cy, r_aussen, r_innen):
    m, t = (r_aussen + r_innen) / 2, (r_aussen - r_innen) / 2
    return np.abs(np.hypot(X - cx, Y - cy) - m) - t


def kasten(x0, y0, x1, y1, r=0.0):
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    hx, hy = (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
    qx, qy = np.abs(X - cx) - hx, np.abs(Y - cy) - hy
    aussen = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0))
    return aussen + np.minimum(np.maximum(qx, qy), 0) - r


def vieleck(punkte):
    """Abstandsfeld eines geschlossenen Vielecks (Vorzeichen: innen negativ)."""
    d = np.full(X.shape, np.inf)
    innen = np.zeros(X.shape, bool)
    for (ax, ay), (bx, by) in zip(punkte, punkte[1:] + punkte[:1]):
        ex, ey = bx - ax, by - ay
        t = np.clip(((X - ax) * ex + (Y - ay) * ey) / (ex * ex + ey * ey), 0, 1)
        d = np.minimum(d, np.hypot(X - ax - t * ex, Y - ay - t * ey))
        kreuzt = ((ay > Y) != (by > Y)) & (X < (bx - ax) * (Y - ay) / (by - ay + 1e-12) + ax)
        innen ^= kreuzt
    return np.where(innen, -d, d)


def tropfen(cx, cy, r, spitze_y, r_spitze=0.35):
    """Ungleiche Kapsel (Kreis unten, Spitze oben), nach Inigo Quilez."""
    px, py = np.abs(X - cx), cy - Y          # y nach oben
    h = cy - spitze_y
    b = (r - r_spitze) / h
    a = np.sqrt(1 - b * b)
    k = -b * px + a * py
    return np.where(k < 0, np.hypot(px, py) - r,
                    np.where(k > a * h, np.hypot(px, py - h) - r_spitze,
                             a * px + b * py - r))


def deckung(feld):
    """Abstandsfeld -> Deckung je Texel (fein abgetastet, dann gemittelt)."""
    fein = (feld <= 0).astype(np.float64)
    return fein.reshape(GROESSE, UEBER, GROESSE, UEBER).mean(axis=(1, 3))


def verlauf(stufen):
    """Senkrechter Farbverlauf: stufen = [(y, (r, g, b)), ...] in 16er-y."""
    ys = (np.arange(GROESSE) + 0.5) / GROESSE * 16.0
    farbe = np.zeros((GROESSE, 3))
    for i in range(3):
        farbe[:, i] = np.interp(ys, [s[0] for s in stufen], [s[1][i] / 255 for s in stufen])
    return np.repeat(farbe[:, None, :], GROESSE, axis=1)


def symbol(name, form, stufen, dunkel=None, glanz=None):
    """form: Abstandsfeld der Flaeche; dunkel: Feld fuer dunkle Einzelheiten
    (Augen, Zahnluecken); glanz: (Feld, (r, g, b), Deckung)."""
    rand = deckung(form - RAND) * RAND_DECKUNG
    flaeche = deckung(form)
    farbe = verlauf(stufen)
    rgb = farbe * flaeche[..., None]                 # schwarz ausserhalb
    if dunkel is not None:
        d = deckung(dunkel)[..., None]
        rgb = rgb * (1 - d * 0.92)
    if glanz is not None:
        g = deckung(glanz[0])[..., None] * glanz[2]
        rgb = rgb * (1 - g) + np.array(glanz[1]) / 255 * g
    alpha = np.maximum(rand, flaeche)
    rgba = np.zeros((GROESSE, GROESSE, 4))
    # vormultipliziert gerechnet, fuer die Datei wieder geteilt
    rgba[..., :3] = np.where(alpha[..., None] > 0, rgb / np.maximum(alpha, 1e-6)[..., None], 0)
    rgba[..., 3] = alpha
    tga_schreiben(name + ".tga", rgba)


def stern(cx, cy, r_aussen, r_innen, zacken=6):
    punkte = []
    for i in range(zacken * 2):
        w = -np.pi / 2 + i * np.pi / zacken
        r = r_aussen if i % 2 == 0 else r_innen
        punkte.append((cx + r * np.cos(w), cy + r * np.sin(w)))
    return vieleck(punkte)


if __name__ == "__main__":
    # Magie: Ring mit eingerollter Spirale (zweiter Ring rechts unten innen)
    symbol("Magic",
           np.minimum(ring(8, 8.5, 7.0, 4.9), ring(10.2, 9.9, 4.0, 1.7)),
           [(1.5, (98, 180, 255)), (8, (40, 140, 232)), (15, (4, 112, 220))])
    # Fluch: sechszackiger Stern
    symbol("Curse",
           stern(8, 8.4, 7.4, 3.9),
           [(1, (196, 124, 246)), (10.5, (168, 70, 236)), (15, (100, 36, 146))])
    # Krankheit: Totenkopf -- Schaedel und Kiefer, dunkle Augen und Zahnluecken
    symbol("Disease",
           np.minimum(kasten(2, 2, 15, 11, 1.6), kasten(4, 10, 13, 15, 0.6)),
           [(2, (236, 166, 122)), (7, (226, 138, 84)), (10.5, (212, 103, 38)), (15, (186, 70, 0))],
           dunkel=np.minimum.reduce([kasten(3, 4, 7, 8, 0.8), kasten(10, 4, 14, 8, 0.8),
                                     kasten(6, 11.4, 7.1, 15.2, 0.3), kasten(9.9, 11.4, 11, 15.2, 0.3)]))
    # Gift: gruener Tropfen
    symbol("Poison",
           tropfen(8.5, 10.2, 5.2, 1.2),
           [(1.5, (10, 238, 10)), (8, (36, 222, 36)), (14.5, (52, 178, 52))])
    # Blutung: roter Tropfen mit Glanzlicht
    symbol("Bleed",
           tropfen(7.5, 10.2, 5.2, 1.2),
           [(2, (140, 8, 8)), (6.5, (241, 14, 14)), (9.5, (236, 14, 14)), (14.5, (110, 6, 6))],
           glanz=(kasten(10.4, 9.2, 11.4, 12.4, 0.5), (255, 196, 196), 0.85))
    print("Magic Curse Disease Poison Bleed: %d x %d" % (GROESSE, GROESSE))

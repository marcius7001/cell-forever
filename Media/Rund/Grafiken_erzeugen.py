"""Erzeugt die Grafiken fuer abgerundete Ecken und den Schatten der Rahmen.

Aufruf (im Ordner Media/Rund):  python3 Grafiken_erzeugen.py

Masken sind 32 x 32, Schatten 48 x 48 Texel, TGA unkomprimiert, 32 Bit, Ursprung unten
links -- dasselbe Format wie Cells uebrige Medien. Benutzt werden sie als
Neun-Teile-Grafik (SetTextureSliceMargins): Die Eckzellen behalten ihre Form
bei jeder Rahmengroesse, nur Kanten und Mitte werden gedehnt. Der Client
zeichnet eine Eckzelle so viele UI-Einheiten gross, wie der Rand in Texeln
angibt -- deshalb gibt es je Radius eine eigene Datei.

  RundNN.tga   weisse Flaeche mit Ecken vom Radius NN (Maske: zeigt innen)
  LochNN.tga   1 Texel deckender Rahmen um ein Loch mit Radius NN
               (Maske: zeigt nur ausserhalb des Lochs; der Rahmen sorgt mit
               CLAMP dafuer, dass auch alles jenseits der Maske sichtbar bleibt)
  SchattenRundNN.tga / SchattenEckig.tga
               weicher Schatten um einen Kasten mit Eckradius NN bzw. eckig,
               nach unten versetzt; innen leer, damit durchscheinende Balken
               unveraendert bleiben. Volle Deckkraft -- die eingestellte
               Staerke setzt RaidFrames/Rundung.lua per SetAlpha.
  Balken.tga   fast flache Balkentextur "Cell Modern" (64 x 32): weiss, nach
               unten leicht dunkler; Cell faerbt sie ein
  Haken.tga / Pfeil.tga
               Haken der Kontrollkaestchen und Pfeil der Auswahllisten
               (32 x 32, weiss, Widgets/Widgets.lua faerbt sie)
  Zahnrad.tga / Gruppe.tga
               Symbole der Menueknoepfe ueber den Rahmen (RaidFrames/MainFrame.lua)

Die Werte RADIUS_MAX, KNOPF_RADIEN, SCHATTEN und VERSATZ muessen mit
RaidFrames/Rundung.lua uebereinstimmen.
"""
import struct
import numpy as np

GROESSE = 32
RADIUS_MAX = 16             # groesster Radius fuer RundNN/LochNN
KNOPF_RADIEN = range(2, 11) # einstellbare Eckradien, je eine Schattendatei
SCHATTEN_GROESSE = 48       # Rand bis 7 + 2 + 10 = 19 Texel je Seite
SCHATTEN = 7        # Breite des Schattens in UI-Einheiten
VERSATZ = 2         # Schatten nach unten versetzt
DECKKRAFT = 1.0     # staerkste Deckung des Schattens
AUSDEHNUNG = 1      # Schattenform ragt so weit ueber den Kasten hinaus
UEBER = 8           # Ueberabtastung fuer glatte Kanten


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


def abgerundet(hoehe, breite, x0, y0, x1, y1, r):
    """Deckung (0..1) eines Rechtecks [x0,x1]x[y0,y1] mit Eckradius r, je Texel."""
    ys = (np.arange(hoehe * UEBER) + 0.5) / UEBER
    xs = (np.arange(breite * UEBER) + 0.5) / UEBER
    X, Y = np.meshgrid(xs, ys)
    innen = (X >= x0) & (X <= x1) & (Y >= y0) & (Y <= y1)
    if r > 0:
        cx = np.clip(X, x0 + r, x1 - r)
        cy = np.clip(Y, y0 + r, y1 - r)
        innen &= (X - cx) ** 2 + (Y - cy) ** 2 <= r * r
    fein = innen.astype(np.float64)
    return fein.reshape(hoehe, UEBER, breite, UEBER).mean(axis=(1, 3))


def weiss_mit(alpha):
    rgba = np.ones((alpha.shape[0], alpha.shape[1], 4))
    rgba[..., 3] = alpha
    return rgba


def masken():
    for r in range(RADIUS_MAX + 1):
        tga_schreiben("Rund%02d.tga" % r,
                      weiss_mit(abgerundet(GROESSE, GROESSE, 0, 0, GROESSE, GROESSE, r)))
        loch = abgerundet(GROESSE, GROESSE, 1, 1, GROESSE - 1, GROESSE - 1, r)
        tga_schreiben("Loch%02d.tga" % r, weiss_mit(1.0 - loch))


def weichzeichnen(feld, sigma):
    """Trennbarer Gauss auf dem fein abgetasteten Feld."""
    radius = int(np.ceil(3 * sigma))
    k = np.exp(-0.5 * (np.arange(-radius, radius + 1) / sigma) ** 2)
    k /= k.sum()
    zeilen = np.apply_along_axis(lambda v: np.convolve(v, k, mode="same"), 1, feld)
    return np.apply_along_axis(lambda v: np.convolve(v, k, mode="same"), 0, zeilen)


def schatten(name, r):
    """Gerechnet auf einer grossen Flaeche, dann in Ecken, Kanten und leere
    Mitte zerlegt -- so sind die Kanten beim Dehnen exakt gleichfoermig."""
    s, d = SCHATTEN, VERSATZ
    rand = s + d + r                       # Randbreite der Neun-Teile-Grafik
    gross = 2 * rand + 40
    # Kasten (= Loch) und darunter versetzte Schattenform, in UI-Einheiten
    kx0, ky0, kx1, ky1 = s, s - d, gross - s, gross - (s + d)
    e = AUSDEHNUNG
    sx0, sy0, sx1, sy1 = kx0 - e, ky0 + d - e, kx1 + e, ky1 + d + e
    ys = (np.arange(gross * UEBER) + 0.5) / UEBER
    X, Y = np.meshgrid(ys, ys)
    form = (X >= sx0) & (X <= sx1) & (Y >= sy0) & (Y <= sy1)
    if r > 0:
        cx = np.clip(X, sx0 + r + e, sx1 - r - e)
        cy = np.clip(Y, sy0 + r + e, sy1 - r - e)
        form &= (X - cx) ** 2 + (Y - cy) ** 2 <= (r + e) ** 2
    weich = weichzeichnen(form.astype(np.float64), sigma=(s / 3.0) * UEBER)
    weich = weich.reshape(gross, UEBER, gross, UEBER).mean(axis=(1, 3))
    loch = abgerundet(gross, gross, kx0, ky0, kx1, ky1, r)
    alpha_gross = DECKKRAFT * weich * (1.0 - loch)

    # In die Datei: Ecken aus den Ecken, Kanten aus der Mitte jeder Seite
    g = SCHATTEN_GROESSE
    a = np.zeros((g, g))
    m, G = rand, gross
    mitte_g = G // 2
    a[:m, :m] = alpha_gross[:m, :m]
    a[:m, g - m:] = alpha_gross[:m, G - m:]
    a[g - m:, :m] = alpha_gross[G - m:, :m]
    a[g - m:, g - m:] = alpha_gross[G - m:, G - m:]
    a[:m, m:g - m] = alpha_gross[:m, mitte_g][:, None]
    a[g - m:, m:g - m] = alpha_gross[G - m:, mitte_g][:, None]
    a[m:g - m, :m] = alpha_gross[mitte_g, :m][None, :]
    a[m:g - m, g - m:] = alpha_gross[mitte_g, G - m:][None, :]
    rgba = np.zeros((g, g, 4))
    rgba[..., 3] = a
    tga_schreiben(name, rgba)
    return rand


def balken():
    hoehe, breite = 32, 64
    hell = 1.0 - 0.16 * np.linspace(0.0, 1.0, hoehe)   # oben 100 %, unten 84 %
    rgba = np.ones((hoehe, breite, 4))
    rgba[..., :3] = hell[:, None, None]
    tga_schreiben("Balken.tga", rgba)


def linienzug(punkte, breite, groesse=32):
    """Deckung (0..1) eines Linienzugs mit runden Enden, Strichbreite breite."""
    ys = (np.arange(groesse * UEBER) + 0.5) / UEBER
    X, Y = np.meshgrid(ys, ys)
    abstand = np.full(X.shape, np.inf)
    for (ax, ay), (bx, by) in zip(punkte, punkte[1:]):
        dx, dy = bx - ax, by - ay
        t = np.clip(((X - ax) * dx + (Y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
        abstand = np.minimum(abstand, np.hypot(X - (ax + t * dx), Y - (ay + t * dy)))
    fein = (abstand <= breite / 2).astype(np.float64)
    return fein.reshape(groesse, UEBER, groesse, UEBER).mean(axis=(1, 3))


def zeichen():
    """Haken (Kontrollkaestchen) und Pfeil (Auswahlliste), weiss, 32 x 32.
    Gezeichnet werden sie etwa 10 x 10 UI-Einheiten gross; Cell faerbt sie."""
    tga_schreiben("Haken.tga", weiss_mit(linienzug([(6, 17), (13, 24), (26, 9)], 4.5)))
    tga_schreiben("Pfeil.tga", weiss_mit(linienzug([(7, 12), (16, 21), (25, 12)], 3.5)))
    tga_schreiben("Zahnrad.tga", weiss_mit(zahnrad()))
    tga_schreiben("Gruppe.tga", weiss_mit(gruppe()))
    tga_schreiben("Ziel.tga", weiss_mit(ziel()))


def ziel():
    """Zielkreuz (Zielrahmen-Knopf): Ring mit vier Strichen nach aussen."""
    X, Y = _gitter()
    dx, dy = X - 16, Y - 16
    r = np.hypot(dx, dy)
    fein = (r <= 10.5) & (r >= 7.0)                              # Ring
    fein |= (np.abs(dx) <= 1.6) & (np.abs(dy) >= 10.0) & (np.abs(dy) <= 14.5)
    fein |= (np.abs(dy) <= 1.6) & (np.abs(dx) >= 10.0) & (np.abs(dx) <= 14.5)
    fein |= r <= 2.6                                             # Punkt in der Mitte
    return _mitteln(fein)


def _gitter(groesse=32):
    ys = (np.arange(groesse * UEBER) + 0.5) / UEBER
    return np.meshgrid(ys, ys)


def _mitteln(fein, groesse=32):
    return fein.astype(np.float64).reshape(groesse, UEBER, groesse, UEBER).mean(axis=(1, 3))


def zahnrad():
    """Zahnrad (Optionen-Knopf): 8 Zaehne, Loch in der Mitte."""
    X, Y = _gitter()
    dx, dy = X - 16, Y - 16
    r = np.hypot(dx, dy)
    winkel = (np.arctan2(dy, dx) / (2 * np.pi) * 8) % 1.0     # 8 Zaehne
    zahn = np.abs(winkel - 0.5) < 0.24
    aussen = np.where(zahn, 14.0, 10.5)
    return _mitteln((r <= aussen) & (r >= 4.5))


def gruppe():
    """Zwei Figuren nebeneinander (Schlachtzug-Knopf)."""
    X, Y = _gitter()
    fein = np.zeros(X.shape, bool)
    for cx in (9.5, 22.5):
        fein |= np.hypot(X - cx, Y - 9.5) <= 4.2                 # Kopf
        # Koerper: oben rund (Halbkreis), unten gerade
        koerper = (np.abs(X - cx) <= 6) & (Y >= 21) & (Y <= 29)
        koerper |= (np.hypot(X - cx, Y - 21) <= 6) & (Y <= 21)
        fein |= koerper
    return _mitteln(fein)


if __name__ == "__main__":
    masken()
    balken()
    zeichen()
    for r in KNOPF_RADIEN:
        print("Rand SchattenRund%02d:" % r, schatten("SchattenRund%02d.tga" % r, r))
    print("Rand SchattenEckig:", schatten("SchattenEckig.tga", 0))

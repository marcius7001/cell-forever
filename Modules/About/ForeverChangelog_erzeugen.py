"""Erzeugt ForeverChangelog.lua aus CHANGELOG-Forever.md.

Aufruf (im Ordner Modules/About):  python3 ForeverChangelog_erzeugen.py

Das Fenster "Aenderungsprotokoll" (Changelogs.lua) zeigt Cell.FOREVER_CHANGELOG
als SimpleHTML. Das kennt nur h1, h2, p, br und a -- daher wird das Markdown
vereinfacht: jede Version ("## fX.Y.Z") eine Ueberschrift, neueste zuerst,
Aufzaehlungen als Absaetze mit Punkt, Fett und Code als einfacher Text. Der
Abschnitt "Versionsschema" bleibt der Datei vorbehalten.
"""
import re

QUELLE = "../../CHANGELOG-Forever.md"
ZIEL = "ForeverChangelog.lua"


# Die lateinischen Spielschriften decken Windows-1252 ab; was darueber
# hinausgeht, wird ersetzt (sonst zeigt das Spiel ein leeres Kaestchen).
ERSATZ = {"\u2192": ">", "\u2190": "<"}


def xml(text):
    for zeichen, ersatz in ERSATZ.items():
        text = text.replace(zeichen, ersatz)
    for zeichen in text:
        if ord(zeichen) > 127:
            zeichen.encode("cp1252")    # bricht ab, wenn ein Zeichen fehlt
    return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def inline(text):
    """Fett/kursiv entfernen, Code (`...`) unveraendert lassen."""
    teile = text.split("`")
    for i in range(0, len(teile), 2):
        teile[i] = re.sub(r"\*\*(.+?)\*\*", r"\1", teile[i])
        teile[i] = re.sub(r"(?<!\w)\*(\S.*?)\*(?!\w)", r"\1", teile[i])
    return xml("".join(teile))


def absaetze(zeilen):
    """Zeilen eines Abschnitts -> Liste von Absaetzen (Aufzaehlung mit Punkt)."""
    teile, aktuell = [], None
    for zeile in zeilen:
        s = zeile.strip()
        if not s:
            if aktuell:
                teile.append(aktuell)
            aktuell = None
            continue
        m = re.match(r"^[-*]\s+(.*)", s)
        if m:
            if aktuell:
                teile.append(aktuell)
            aktuell = "• " + m.group(1)
        elif aktuell is None:
            aktuell = s
        else:
            aktuell += " " + s
    if aktuell:
        teile.append(aktuell)
    return teile


def main():
    text = open(QUELLE, encoding="utf-8").read().replace("\r\n", "\n")
    abschnitte = re.split(r"^## ", text, flags=re.M)
    kopf = abschnitte[0].split("\n")[1:]        # Titelzeile "# ..." weglassen
    versionen = []
    for a in abschnitte[1:]:
        zeilen = a.split("\n")
        titel = zeilen[0].strip()
        if titel.startswith("f"):
            versionen.append((titel, zeilen[1:]))
    html = ['<h1>Cell auf Forever</h1>']
    html += ["<p>%s</p>" % inline(p) for p in absaetze(kopf)]
    html.append('<p><a href="recent">Änderungen des Original-Cell anzeigen</a></p>')
    html.append("<br/>")
    for titel, zeilen in reversed(versionen):
        html.append("<h1>%s</h1>" % xml(titel))
        html += ["<p>%s</p>" % inline(p) for p in absaetze(zeilen)]
        html.append("<br/>")
    inhalt = "\n".join("        " + h for h in html)
    assert "]]" not in inhalt
    lua = ("-- Erzeugt von ForeverChangelog_erzeugen.py aus CHANGELOG-Forever.md --\n"
           "-- nicht von Hand bearbeiten.\n"
           "local _, Cell = ...\n\n"
           "Cell.FOREVER_CHANGELOG = [[\n" + inhalt + "\n]]\n")
    with open(ZIEL, "w", encoding="utf-8", newline="\r\n") as f:
        f.write(lua)
    print("%d Versionen, %d Zeichen" % (len(versionen), len(lua)))


if __name__ == "__main__":
    main()

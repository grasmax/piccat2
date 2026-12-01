# piccat2 - Weiterentwicklung von [github/grasmax/piccat](https://github.com/grasmax/piccat) 


# PicCat2 Viewer (`piccat2_viewer_tki.py`)

Ein performanter, datenbankgestützter Bild-Viewer auf Basis von **Python** und **Tkinter** für Windows, entwickelt mit google gemini zur schnellen Durchsicht, Vollbildanzeige und Verwaltung großer, kategorisierter Bildsammlungen.

---

## Hauptfunktionen

* **Maximierter Start & Responsives Layout:** Startet direkt im maximierten Hauptfenster (`zoomed`) mit einem zweigeteilten `PanedWindow` (Kategorieliste links, Vorschaubild-Raster rechts) und weißer Oberfläche.
* **Dynamische Spaltenberechnung:** Passt die Anzahl der Thumbnail-Spalten (`get_dynamic_cols` / `reflow_grid`) beim Ändern der Fenstergröße oder Verschieben des Trennbalkens automatisch und verzögerungsfrei an die verfügbare Breite an.
* **Asynchrones Laden (Multi-Threading):** Lädt und skaliert tausende Vorschaubilder (180×180 px) im Hintergrund über einen separaten Daemon-Thread (`image_loader_thread`) und eine `Queue`, während die GUI alle 30 ms bis zu 25 fertige Bilder nachzieht.
* **Intelligente Duplikat-Gruppierung:** Gruppiert identische Dateinamen aus unterschiedlichen Unterverzeichnissen in einer Hashmap (`file_locations`). Im Raster wird nur der erste Treffer (mit höchstem Confidence-Wert) angezeigt, während alle weiteren Fundorte gespeichert bleiben.
* **Interaktives Kontextmenü & Vollbild-Modus:**
  * **Öffnen:** Zeigt das Originalbild (unter automatischer Bereinigung des `\piccat_cache`-Pfadanteils) in einem rahmenlosen Vollbildfenster mit Schließen-Button und `Escape`-Unterstützung an.
  * **Kopieren:** Überträgt das Originalbild als `CF_DIB`-Bitmap über `Pillow` und `win32clipboard` direkt in die Windows-Zwischenablage.
  * **Explorer-Integration:** Listet im Rechtsklick-Menü dynamisch alle gefundenen Verzeichnisse zum Bild auf und öffnet den Windows-Explorer über die native Shell-API (`SHOpenFolderAndSelectItems`) direkt mit markierter Datei.
* **Komfortable Bedienung:** Durchgängiges Mausrad-Scrollen sowohl in der Kategorieliste als auch im Bilderraster sowie dynamische Tooltips mit Hinweis auf weitere Fundorte (`+ X weitere Fundorte`).

---

## Architektur & Datenbankanbindung

Die Klasse `PicCatApp` erbt von `CBaseApp` (`gmbasis`) für Logging, Fehlerbehandlung und den Verbindungsaufbau zur MariaDB-Datenbank (`VerbindeMitMariaDb`).

Verwendete Tabellen im Schema `piccat`:
* `piccat_tab_category`: Kategorienamen (`sUserText`, `sAiText`) und IDs (`seqCat`)
* `piccat_tab_confidence`: Zuordnung zwischen Kategorien, Ordnern, Dateien und Konfidenzwerten (`iConfidence`)
* `piccat_tab_folder` & `piccat_tab_file`: Verzeichnis- und Dateinamen zur Pfadauflösung

---

## Technische Voraussetzungen

* **Betriebssystem:** Windows (64-Bit, wegen nativer Win32-Shell- und Clipboard-API-Aufrufe)
* **Python:** Python 3.9 oder höher
* **Interne Basisbibliothek:** `gmbasis` (`CBaseApp`)

### Externe Python-Pakete

```bash
pip install pillow pywin32 pycryptodome mariadb
```
*(Standardmodule wie `tkinter`, `threading`, `queue`, `ctypes`, `subprocess`, `os` und `io` sind bereits in Python enthalten.)*

---

## Bedienung

1. **Kategorie auswählen:** In der linken Liste auf eine Kategorie klicken (`[seqNr] Name: Anzahl`), um die zugehörigen Bilder asynchron zu laden.
2. **Durchsuchen:** Mit dem Mausrad oder den Scrollbars durch Kategorien und Vorschaubilder navigieren; die Spaltenanzahl passt sich der Fensterbreite automatisch an.
3. **Bildaktionen (Rechtsklick):**
   * **Öffnen:** Startet die Vollbildansicht (`Escape` oder *✕ Schließen* beendet sie).
   * **Kopieren:** Kopiert das Bild direkt in die Zwischenablage.
   * **Explorer: `<Ordner>`:** Öffnet das jeweilige Fundverzeichnis im Windows-Explorer und selektiert die Bilddatei.
4. **Beenden:** Beim Schließen des Fensters erfolgt eine Sicherheitsabfrage (inklusive Warnung, falls noch Bilder in der Lade-Warteschlange sind) und die Datenbankverbindung wird über `vEndeNormal` sauber beendet.

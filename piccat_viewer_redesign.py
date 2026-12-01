import os
import time
import urllib.request
from google import genai
from google.genai import types
from google.genai.errors import ClientError, ServerError

# 1. API-Client initialisieren
client = genai.Client()

# Pfade zu deinen bestehenden Skripten
viewer_script_path = "piccat_viewer_tki.py"
db_schema_path = "createdb.sql"
output_cat_path = "piccat_viewer_tki.py"
basis_path = "gmbasis.py"

# Liste der Modelle aus deiner Abfrage (werden der Reihe nach durchprobiert)
kandidaten_modelle = [
    "gemini-3.8-flash",
    "gemini-4-hydrogen",
    "gemini-3.7-flash",
    "gemini-3.5-flash-lite",
    "gemma-4-31b-it",
    "gemini-flash-latest"
]

# Konfiguration für Push-Benachrichtigung (ntfy.sh)
# Trage hier einen geheimen, eigenen Kanalnamen ein und abonniere ihn in der ntfy-App auf dem Handy
NTFY_TOPIC = "piccat-grasmax-26" 

def sende_handy_nachricht(nachricht: str):
    """Sendet eine kostenlose Push-Nachricht via ntfy.sh an dein Smartphone."""

    try:
        # Direkte Verbindung ohne System-Proxy erzwingen
        opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
        req = urllib.request.Request(
            f"https://ntfy.sh/{NTFY_TOPIC}",
            data=nachricht.encode("utf-8"),
            headers={"Title": "Piccat Code-Generierung",
                "Priority": "high",      # Erzwingt Pop-up & Klingelton
                "Tags": "white_check_mark" # Fügt ein grünes Häkchen-Symbol hinzu"
            }
        )
        opener.open(req, timeout=10)
        print("-> Push-Benachrichtigung an Handy gesendet.")

    except Exception as e:
        print(f"-> Benachrichtigung konnte nicht gesendet werden: {e}")

print("Lese bestehende Quelldateien ein...")

try:
    with open(viewer_script_path, "r", encoding="utf-8") as f:
        server_code = f.read()
except FileNotFoundError:
    print(f"Fehler: {viewer_script_path} wurde nicht gefunden.")
    exit(1)

try:
    with open(db_schema_path, "r", encoding="utf-8") as f:
        db_schema = f.read()
except FileNotFoundError:
    print(f"Fehler: {db_schema_path} wurde nicht gefunden.")
    exit(1)

try:
    with open(basis_path, "r", encoding="utf-8") as f:
        db_schema = f.read()
except FileNotFoundError:
    print(f"Fehler: {basis_path} wurde nicht gefunden.")
    exit(1)



prompt_cat = f"""Du bist ein erfahrener Software-Architekt für Python und tkinter.
Ich plane ein Refactoring des Viewer-Teils meines Bildanalyse-Projekts "https://github.com/grasmax/piccat".
Der Server-Teil ist bereits erledigt: alle 100000 Bilddateien wurden kategorisiert und das Ergebnis in Datenbanktabellen gespeichert:
=== START DATEI: createdb.sql ===
{db_schema_path}
=== ENDE DATEI: createdb.sql ===

DEINE AUFGABE:
1.Übernimm die gesamte Funktionalität aus "piccat_viewer_tki.py" einschließlich aller import-Anweisungen und Datenbankverbindungsangaben.
=== START DATEI: piccat_viewer_tki.py ===
{viewer_script_path}
=== ENDE DATEI: piccat_viewer_tki.py ===

2. Verwende als Basisklasse für die viewer app PicCatApp weiterhin CBaseApp und alle anderen Objekte aus gmbasis.py
=== START DATEI: gmbasis.h ===
{basis_path}
=== ENDE DATEI: gmbasis.h ===

3. Ergänze die viewer app PicCatApp um folgende Features:
3.1 wenn der Mauszeiger über dem linken Fenster (Liste der Kategorien) steht, soll man mit dem Mausrad das Fenster scrollen können.
3.2 In das rechte Fenster werden alle Bilder zur links ausgewählten Kategorie geladen. Merke dir zu jedem Bild die Zeilen- und Spaltennummer. Fülle beim Laden der Bilder eine hash map: Schlüssel ist das Paar (Zeilennummer, Spaltennummer), Wert ist der vollständige Pfadname (Verzeichnis und Dateiename)
3.3 Wenn der Mauszeiger über einem Bild steht: Suche mit Zeilennummer und Spaltennummer den vollständigen Pfadnamen aus der hash map und zeige dieses als kleines Tippfenster an
3.4. Wenn ein Bild mit der rechten Maustaste angeklickt wird, soll ein Kontextmenü mit folgenden Befehlen angezeigt werden: Öffnen, Kopieren,
3.5. Ergänze einen UI handler für "Öffnen": Suche mit Zeilennummer und Spaltennummer den vollständigen Pfadnamen aus der hash map, öffne ein neues Vollbildfenster mit "SChließen-Taste" in der Titelzeile und zeige das angeklickte Bild in diesem Vollbildfenster an.
3,6. Ergänze einen UI handler für "Kopieren": Suche mit Zeilennummer und Spaltennummer den vollständigen Pfadnamen aus der hash map, öffne das Bild im Speicher und kopiere es in die Zwischenablage.
Kommentiere dabei alle Ergänzungen mit den Nummern 3.1. bis 3.6


FORTSCHRITTSANZEIGE & KONSOLEN-LOGGING (WICHTIG):
- Das Skript darf den Status (fortlaufende I/O-Time und Inference-Time in Millisekunden sowie den Gesamtfortschritt) strikt NUR alle 2 Sekunden auf der Kommandozeile ausgeben ('if time.time() - last_print >= 2:').
- Am Ende des Programms MUSS eine saubere, übersichtliche und MAXIMAL 10 Zeilen lange Zusammenfassung ausgegeben werden. Diese muss mindestens enthalten: Gesamtlaufzeit des KI-Prozesses, Anzahl der erfolgreich kategorisierten Bilder, durchschnittliche Zeit pro Batch sowie Status der Datenbankübertragung.

Gib mir als Ausgabe NUR den finalen, einsatzbereiten Python-Code für "piccat_viewer_tki.py" aus. Antworte ohne umschließende Markdown-Code-Blöcke (keine ```python-Tags)."""

# ==============================================================================
# ENDLOS-SCHLEIFE BIS EIN AUFRUF ERFOLGREICH IST
# ==============================================================================
erfolgreich = False
runde = 0

sende_handy_nachricht("Beginne die Prompt-Schleife")

while not erfolgreich and kandidaten_modelle:
    runde += 1
    print(f"\n--- Starte Durchlauf {runde} ---")
    
    # Kopie der Liste durchlaufen, damit wir 404-Modelle sicher entfernen können
    for aktuelles_modell in list(kandidaten_modelle):
        print(f"Versuche Modell: {aktuelles_modell} ...")
        try:
            response_cat = client.models.generate_content(
                model=aktuelles_modell,
                contents=prompt_cat,
                config=types.GenerateContentConfig(temperature=0.1)
            )
            erfolgreich = True
            print(f"ERFOLG mit Modell: {aktuelles_modell}!")
            break  # Innere Schleife verlassen

        except ServerError as e:
            if e.code == 503:
                print(f"-> {aktuelles_modell} ausgelastet (503). Wechsle zum nächsten Modell...")
            else:
                print(f"-> Serverfehler {e.code} bei {aktuelles_modell}: {e.message}")

        except ClientError as e:
            if e.code == 404:
                print(f"-> {aktuelles_modell} nicht verfügbar (404). Entferne es aus der Liste.")
                kandidaten_modelle.remove(aktuelles_modell)
            elif e.code == 429:
                print(f"-> Rate-Limit (429) bei {aktuelles_modell} erreicht. Wechsle zum nächsten...")
            else:
                print(f"-> Clientfehler {e.code} bei {aktuelles_modell}: {e.message}")

    if not erfolgreich and kandidaten_modelle:
        print("Alle Modelle aktuell belegt. Warte 15 Sekunden vor der nächsten Runde...")
        time.sleep(15)

if not kandidaten_modelle:
    print("Abbruch: Keines der angegebenen Modelle ist für diesen API-Key gültig (alle 404).")
    exit(1)

# Markdown-Tags sicherheitshalber entfernen
clean_code = response_cat.text.strip()
if clean_code.startswith("```python"):
    clean_code = clean_code[9:]
elif clean_code.startswith("```"):
    clean_code = clean_code[3:]
if clean_code.endswith("```"):
    clean_code = clean_code[:-3]

with open(output_cat_path, "w", encoding="utf-8") as f:
    f.write(clean_code.strip())

print(f"\nFertig! Datei [{output_cat_path}] wurde mit [{aktuelles_modell}] erzeugt.")
sende_handy_nachricht(f"Fertig! {output_cat_path} wurde erfolgreich mit {aktuelles_modell} generiert.")



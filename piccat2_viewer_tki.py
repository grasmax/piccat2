import os
import sys
import time
import io
import sqlite3
import tkinter as tk
from tkinter import ttk, messagebox
from PIL import Image, ImageTk

from gmbasis import CBaseApp

# für copy_image_to_clipboard
from io import BytesIO
import win32clipboard

import threading
import queue

import subprocess

import ctypes



# Globale Variablen für Console-Logging & Fortschritt
last_print_time = 0.0
total_io_time = 0.0
total_inference_time = 0.0
total_images_processed = 0
start_time = time.time()

###### class CategoryInfo: ##############################################################################
###### Container für die Kategorien     #################################################################
class CategoryInfo:
    def __init__(self, user_text, ai_text):
        self.sUserText = user_text
        self.sAiText = ai_text

    def __repr__(self):
        return f"CategoryInfo(sUserText='{self.sUserText}', sAiText={self.sAiText})"

def log_progress(io_ms, inf_ms, processed_count):
    global last_print_time, total_io_time, total_inference_time, total_images_processed
    total_io_time += io_ms
    total_inference_time += inf_ms
    total_images_processed = processed_count
    now = time.time()
    if now - last_print_time >= 2.0:
        print(f"[STATUS] I/O-Time: {io_ms:.2f} ms | Inference-Time: {inf_ms:.2f} ms | Fortschritt: {total_images_processed} Bilder")
        last_print_time = now

class ToolTip:
    """3.3 Hilfsklasse für Tooltip-Anzeige bei Hover über Bildern"""
    def __init__(self, widget, text_provider):
        self.widget = widget
        self.text_provider = text_provider
        self.tip_window = None
        self.widget.bind("<Enter>", self.show_tip)
        self.widget.bind("<Leave>", self.hide_tip)

    def show_tip(self, event=None):
        text = self.text_provider()
        if not text or self.tip_window:
            return
        x = self.widget.winfo_rootx() + 20
        y = self.widget.winfo_rooty() + self.widget.winfo_height() + 5
        self.tip_window = tw = tk.Toplevel(self.widget)
        tw.wm_overrideredirect(True)
        tw.wm_geometry(f"+{x}+{y}")
        label = tk.Label(tw, text=text, justify=tk.LEFT,
                         background="#ffffe0", relief=tk.SOLID, borderwidth=1,
                         font=("tahoma", "8", "normal"), padx=4, pady=2)
        label.pack(ipadx=1)

    def hide_tip(self, event=None):
        if self.tip_window:
            self.tip_window.destroy()
            self.tip_window = None


class PicCatApp(CBaseApp):
   ###### __init__(self) ##############################################################################
   def __init__(self):
       super().__init__()
       self.bUseSunSettings = False
       self.vInit('piccat', 'piccat2_viewer_tki.py')

      
   ###### vInit(self, sPrjName, sAppName) ##############################################################################
   def vInit(self, sPrjName, sAppName):
      
      super().vInit(sPrjName, sAppName)

      try:
         self.VerbindeMitMariaDb()  # Verbindung zur DB herstellen, zweite Verbindung fürs Log

         self.root = tk.Tk()

         self.root.title("PicCat Viewer")
         self.root.geometry("1200x800")
         self.root.state("zoomed")
         self.root.configure(bg="white")

         self.root.protocol("WM_DELETE_WINDOW", self.on_closing)
        
         # 3.2 Hash-Map: Schlüssel = (Zeile, Spalte), Wert = vollständiger Pfadname
         self.image_grid_map = {}
         self.thumb_cache = []
         self.current_context_coords = None

         self.image_queue = queue.Queue()
         self.loading_active = False
         self.tiles = {}  # Speichert (row, col) -> Label-Widget
         self.check_queue()  # Startet die regelmäßige Queue-Prüfung

         self.file_locations = {}  # Schlüssel: Dateiname (klein), Wert: Liste aller vollen Dateipfade

         self.create_ui()

         self.dictKat = {}
         self.load_categories()

      except Exception as e:
         self.Exception2Log(f'vInit()',e)


   def create_ui(self):
        # Haupt-PanedWindow
        self.paned = ttk.PanedWindow(self.root, orient=tk.HORIZONTAL)
        self.paned.pack(fill=tk.BOTH, expand=True)

        # Linker Bereich: Kategorien
        self.left_frame = ttk.Frame(self.paned, width=300)
        self.paned.add(self.left_frame, weight=1)

        self.cat_listbox = tk.Listbox(self.left_frame, font=("Segoe UI", 10))
        self.cat_scroll = ttk.Scrollbar(self.left_frame, orient=tk.VERTICAL, command=self.cat_listbox.yview)
        self.cat_listbox.configure(yscrollcommand=self.cat_scroll.set)
        
        self.cat_scroll.pack(side=tk.RIGHT, fill=tk.Y)
        self.cat_listbox.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        self.cat_listbox.bind("<<ListboxSelect>>", self.on_category_select)

        # 3.1: Mausrad-Scrolling über der linken Kategorieliste
        self.cat_listbox.bind("<MouseWheel>", self.on_mousewheel_categories)
        self.cat_listbox.bind("<Button-4>", self.on_mousewheel_categories)
        self.cat_listbox.bind("<Button-5>", self.on_mousewheel_categories)

        # Rechter Bereich: Bilder-Raster mit Canvas & Scrollbar
        self.right_frame = ttk.Frame(self.paned)
        self.paned.add(self.right_frame, weight=4)

        self.canvas = tk.Canvas(self.right_frame, bg="#202020", highlightthickness=0)
        self.canvas_scroll = ttk.Scrollbar(self.right_frame, orient=tk.VERTICAL, command=self.canvas.yview)
        
        self.grid_inner_frame = ttk.Frame(self.canvas)

        self.grid_inner_frame.bind(
            "<Configure>",
            lambda e: self.canvas.configure(scrollregion=self.canvas.bbox("all"))
        )

        self.canvas.bind("<Enter>", self._bind_canvas_mousewheel)
        self.canvas.bind("<Leave>", self._unbind_canvas_mousewheel)

        self.canvas_window = self.canvas.create_window((0, 0), window=self.grid_inner_frame, anchor="nw")
        self.canvas.configure(yscrollcommand=self.canvas_scroll.set)

        self.canvas.configure(bg="white")

        self.canvas_scroll.pack(side=tk.RIGHT, fill=tk.Y)
        
        self.canvas.pack(side=tk.LEFT, fill=tk.BOTH, expand=True)
        # NEU: Auf Größenänderung des rechten Bereichs reagieren
        self.canvas.bind("<Configure>", self.on_canvas_resize)


        # 3.4: Kontextmenü vorbereiten
        self.context_menu = tk.Menu(self.root, tearoff=0)
        self.context_menu.add_command(label="Öffnen", command=self.on_menu_open)
        self.context_menu.add_command(label="Kopieren", command=self.on_menu_copy)

   def get_dynamic_cols(self):
      # Aktuelle Breite des rechten Canvas ermitteln
      self.canvas.update_idletasks()
      canvas_width = self.canvas.winfo_width()
      
      # Falls beim allerersten Start die Breite noch nicht gerendert wurde (<= 1)
      if canvas_width <= 1:
         canvas_width = 900  # Fallback passend zu 1200px Gesamtbreite

      # Breite einer Kachel: 180px Bild + 2*8px padx + ca. 4px Rahmen/Puffer = 200px
      item_width = 200
      return max(1, canvas_width // item_width)

   def on_canvas_resize(self, event):
      new_cols = max(1, event.width // 200)
      # Nur neu anordnen, wenn sich die Spaltenanzahl tatsächlich geändert hat
      if getattr(self, "current_max_cols", None) != new_cols:
         self.reflow_grid(new_cols)

   def reflow_grid(self, max_cols):
      self.current_max_cols = max_cols
      widgets = self.grid_inner_frame.winfo_children()
      if not widgets:
         return

      old_paths = list(self.image_grid_map.values())
      self.image_grid_map.clear()

      row = 0
      col = 0
      for idx, tile in enumerate(widgets):
         pos_key = (row, col)
         if idx < len(old_paths):
            self.image_grid_map[pos_key] = old_paths[idx]

         tile.grid(row=row, column=col, padx=8, pady=8)
         tile.bind("<Button-3>", lambda e, p=pos_key: self.show_context_menu(e, p))

         # Das eigentliche Bild-Label liegt innerhalb des tile-Frames
         children = tile.winfo_children()
         if children:
            inner_lbl = children[0]
            ToolTip(inner_lbl, lambda p=pos_key: self.image_grid_map.get(p, ""))
            inner_lbl.bind("<Button-3>", lambda e, p=pos_key: self.show_context_menu(e, p))

         col += 1
         if col >= max_cols:
            col = 0
            row += 1

   def _bind_canvas_mousewheel(self, event):
      self.canvas.bind_all("<MouseWheel>", self._on_canvas_mousewheel)

   def _unbind_canvas_mousewheel(self, event):
      self.canvas.unbind_all("<MouseWheel>")

   def _on_canvas_mousewheel(self, event):
      # Nur scrollen, wenn der Inhalt höher als das sichtbare Fenster ist
      if self.canvas.yview() != (0.0, 1.0):
         self.canvas.yview_scroll(int(-1 * (event.delta / 120)), "units")



    # 3.1: Handler für Mausrad über Kategorieliste
   def on_mousewheel_categories(self, event):
        if event.num == 4:  # Linux scroll up
            self.cat_listbox.yview_scroll(-1, "units")
        elif event.num == 5:  # Linux scroll down
            self.cat_listbox.yview_scroll(1, "units")
        else:  # Windows / macOS
            self.cat_listbox.yview_scroll(int(-1 * (event.delta / 120)), "units")
        return "break"


   def image_loader_thread(self, tasks):
      """Lädt und verkleinert Bilder im Hintergrund."""
      for lbl, path in tasks:
         if not self.loading_active:
            break
         try:
            if os.path.exists(path):
               im = Image.open(path)
               im.thumbnail((180, 180))
               self.image_queue.put((lbl, "OK", im))
            else:
               self.image_queue.put((lbl, "MISSING", path))
         except Exception:
            self.image_queue.put((lbl, "ERROR", path))

   def check_queue(self):
      """Übernimmt fertige Bilder im Hauptthread in die GUI."""
      try:
         processed = 0
         # Maximal 25 Bilder pro Tick aktualisieren, damit die GUI nicht einfriert
         while not self.image_queue.empty() and processed < 25:
            lbl, status, payload = self.image_queue.get_nowait()
            processed += 1

            # Prüfen, ob das Label noch existiert (falls Kategorie gewechselt wurde)
            if lbl in self.tiles and lbl.winfo_exists():
               if status == "OK":
                  tk_img = ImageTk.PhotoImage(payload)
                  self.thumb_cache.append(tk_img)
                  lbl.config(image=tk_img, text="")
               elif status == "MISSING":
                  lbl.config(text=f"[Fehlt]\n{os.path.basename(payload)}", bg="#333333", fg="white")
               else:
                  lbl.config(text=f"[Fehler]\n{os.path.basename(payload)}", bg="#442222", fg="white")
      except Exception as e:
         print(f"Queue-Fehler: {e}")
      finally:
         self.root.after(30, self.check_queue)




   ###### def getLboxCatName(self) ##############################################################################
   def getLboxCatName(self, sUser, nSeq, nAnz):
      return f"[{nSeq}] {sUser}: {nAnz}"

   def getCatSeqFromLboxName(self, sName):
      # Schneidet alles zwischen Index 1 (nach '[') und der ersten ']' aus
      # Bsp: "[seqNr] Name: Anzahl"
      return int(sName[1:sName.index("]")]) 

   ###### def load_categories(self) ##############################################################################
   def load_categories(self):

      try:
         sStmt = f"""select cat.sAiText AS sAiText, cat.sUserText AS sUserText, cat.seqCat AS seqCat,  COUNT(c.seqCategory) AS Anzahl
                     FROM {self.MariaDbName}.piccat_tab_confidence c 
                     JOIN {self.MariaDbName}.piccat_tab_category cat ON cat.seqCat = c.seqCategory
                     GROUP BY c.seqCategory"""


         cur = self.mdb.cursor()
         cur.execute( sStmt)
         rec = cur.fetchone()
         if rec == None:
            self.Info2Log(f'Keine Kategorien gefunden in piccat_tab_category')
            return True   

         self.cat_listbox.delete(0, tk.END)

         while rec != None:
            sAi, sUser, nSeq, nAnz = rec  # Entpackt das Tuple in Variablen
            self.dictKat[nSeq] = CategoryInfo(f"{sUser} ({nAnz})", sAi)
            
            self.cat_listbox.insert(tk.END, self.getLboxCatName(sUser, nSeq, nAnz))
            
            rec = cur.fetchone()


#         self.mdb.commit()

      except Exception as e:
         self.Exception2Log(f'LiesKategorien()',e)
      finally:
        cur.close()

   def load_images_for_category(self, CatLboxName):
      # 1. Laufenden Thread stoppen und Queue leeren
      self.loading_active = False
      while not self.image_queue.empty():
         try:
            self.image_queue.get_nowait()
         except queue.Empty:
            break

      # 2. Altes Raster & Caches leeren
      self.canvas.yview_moveto(0)
      for widget in self.grid_inner_frame.winfo_children():
         widget.destroy()

      self.image_grid_map.clear()
      self.thumb_cache.clear()
      self.tiles.clear()
      self.file_locations.clear()

      nCatSeq = self.getCatSeqFromLboxName(CatLboxName)

      # 3. Pfade aus Datenbank laden
      cur = self.mdb.cursor(dictionary=True)
      sStmt = f"""
            SELECT 
               fo.seqFolder AS seqFo, 
               fi.seqFile AS seqFi, 
               CONCAT(fo.sName, '\\\\', fi.sName) AS sFile, 
               c.iConfidence AS Confi
            FROM piccat.piccat_tab_confidence c
            JOIN piccat.piccat_tab_folder fo ON fo.seqFolder = c.seqFolder
            JOIN piccat.piccat_tab_file fi ON fi.seqFile = c.seqFile
            WHERE c.seqCategory = {nCatSeq}
            ORDER BY c.iConfidence DESC
            """
      cur.execute(sStmt)
      try:
         records = cur.fetchall()
      except Exception:
         records = []
      finally:
         cur.close()

      if not records:
         return

      # Alle Treffer nach Dateiname in Hashmap gruppieren
      first_occurrences = []
      for rec in records:
         sFile = rec["sFile"]
         filename = os.path.basename(sFile).lower()

         if filename not in self.file_locations:
            self.file_locations[filename] = []
            first_occurrences.append(sFile)  # Nur das erste Bild für die Anzeige merken

         # Pfad zur Liste hinzufügen (verhindert doppelte identische Pfade)
         if sFile not in self.file_locations[filename]:
            self.file_locations[filename].append(sFile)

      max_cols = self.get_dynamic_cols()
      self.current_max_cols = max_cols
      current_row = 0
      current_col = 0
      tasks = []

      # Platzhalter-Kacheln nur für die eindeutigen Bilder erzeugen
      for sFile in first_occurrences:
         pos_key = (current_row, current_col)
         self.image_grid_map[pos_key] = sFile

         tile = tk.Frame(self.grid_inner_frame, width=180, height=180, bg="white", relief=tk.RAISED, bd=1)
         tile.grid(row=current_row, column=current_col, padx=8, pady=8)
         tile.grid_propagate(False)

         lbl = tk.Label(tile, text="Lade...", bg="white", fg="#666666")
         lbl.pack(fill=tk.BOTH, expand=True)

         self.tiles[lbl] = sFile
         tasks.append((lbl, sFile))

         # Tooltip zeigt nun auch an, falls es mehrere Fundorte gibt
         ToolTip(lbl, lambda p=pos_key: self.get_tooltip_text(p))
         lbl.bind("<Button-3>", lambda e, p=pos_key: self.show_context_menu(e, p))
         tile.bind("<Button-3>", lambda e, p=pos_key: self.show_context_menu(e, p))

         current_col += 1
         if current_col >= max_cols:
            current_col = 0
            current_row += 1

      # Hintergrund-Thread starten
      self.loading_active = True
      threading.Thread(target=self.image_loader_thread, args=(tasks,), daemon=True).start()
            

   def on_category_select(self, event):
        sel = self.cat_listbox.curselection()
        if not sel:
            return
        cat_name = self.cat_listbox.get(sel[0])
        self.load_images_for_category(cat_name)

    # 3.4: Kontextmenü öffnen und Zielkoordinaten merken
   def get_tooltip_text(self, pos_key):
      sFile = self.image_grid_map.get(pos_key, "")
      if not sFile:
         return ""
      filename = os.path.basename(sFile).lower()
      all_paths = self.file_locations.get(filename, [sFile])
      if len(all_paths) > 1:
         return f"{sFile}\n(+ {len(all_paths) - 1} weitere Fundorte)"
      return sFile


   def open_in_explorer(self, file_path):
      norm_path = os.path.normpath(file_path)
      
      if not os.path.exists(norm_path):
         folder = os.path.dirname(norm_path)
         if os.path.exists(folder):
            subprocess.Popen(["explorer", folder])
         return

      try:
         # Direkter Aufruf der Windows Shell API (zuverlässigeres Scrollen & Markieren)
         shell32 = ctypes.windll.shell32
         ole32 = ctypes.windll.ole32

         ole32.CoInitialize(None)
         
         # PIDL (Pointer to an Item Identifier List) für den Dateipfad erzeugen
         pidl = ctypes.c_void_p()
         shell32.ILCreateFromPathW.restype = ctypes.c_void_p
         shell32.ILCreateFromPathW.argtypes = [ctypes.c_wchar_p]
         pidl = shell32.ILCreateFromPathW(norm_path)

         if pidl:
            shell32.SHOpenFolderAndSelectItems.argtypes = [
               ctypes.c_void_p, ctypes.c_uint, ctypes.c_void_p, ctypes.c_ulong
            ]
            # 0, None, 0 -> Öffnet den übergeordneten Ordner und wählt das Item aus
            shell32.SHOpenFolderAndSelectItems(pidl, 0, None, 0)

            shell32.ILFree.argtypes = [ctypes.c_void_p]
            shell32.ILFree(pidl)
      except Exception as e:
         # Fallback auf klassisches explorer /select
         subprocess.Popen(f'explorer /select,"{norm_path}"')


   def show_context_menu(self, event, grid_pos):
      self.current_context_coords = grid_pos
      sFile = self.image_grid_map.get(grid_pos)
      if not sFile:
         return

      # Vorherige dynamische Verzeichnis-Einträge wieder entfernen
      # (Wir merken uns beim ersten Aufruf, wie viele Standard-Einträge das Menü hat)
      if not hasattr(self, "base_menu_end_index"):
         self.base_menu_end_index = self.context_menu.index(tk.END)

      if self.context_menu.index(tk.END) > self.base_menu_end_index:
         self.context_menu.delete(self.base_menu_end_index + 1, tk.END)

      # Alle gefundenen Pfade für diesen Dateinamen holen
      filename = os.path.basename(sFile).lower()
      all_paths = self.file_locations.get(filename, [sFile])

      # Trennlinie und für jeden Ordner einen Befehl anhängen
      self.context_menu.add_separator()
      for path in all_paths:
         folder_path = os.path.dirname(path)
         # Optional: "\piccat_cache" aus dem angezeigten Ordnernamen entfernen, falls gewünscht
         display_folder = folder_path.replace(r"\piccat_cache", "")
         self.context_menu.add_command(
            label=f"Explorer: {display_folder}",
            command=lambda p=path: self.open_in_explorer(p)
         )

      try:
         self.context_menu.tk_popup(event.x_root, event.y_root)
      finally:
         self.context_menu.grab_release()

    # 3.5: UI-Handler für "Öffnen" (Vollbildfenster mit Schließen-Taste)
   def on_menu_open(self):
        if not self.current_context_coords:
            return
        full_path = self.image_grid_map.get(self.current_context_coords)
        if not full_path or not os.path.exists(full_path):
            messagebox.showerror("Fehler", f"Bilddatei existiert nicht:\n{full_path}")
            return

        full_path = full_path.replace(r"\piccat_cache","")

        viewer = tk.Toplevel(self.root)
        viewer.title(f"Vollbildanzeige - {os.path.basename(full_path)}")
        viewer.attributes("-fullscreen", True)
        viewer.configure(bg="black")

        # Titelzeile mit Schließen-Taste
        top_bar = tk.Frame(viewer, bg="#1a1a1a", height=40)
        top_bar.pack(side=tk.TOP, fill=tk.X)

        title_lbl = tk.Label(top_bar, text=full_path, fg="white", bg="#1a1a1a", font=("Segoe UI", 10))
        title_lbl.pack(side=tk.LEFT, padx=10, pady=5)

        btn_close = tk.Button(top_bar, text="✕ Schließen", command=viewer.destroy,
                              bg="#c42b1c", fg="white", activebackground="#e81123",
                              relief=tk.FLAT, font=("Segoe UI", 9, "bold"), padx=10)
        btn_close.pack(side=tk.RIGHT, padx=5, pady=5)

        # Bild skaliert auf Vollbild anzeigen
        img_lbl = tk.Label(viewer, bg="black")
        img_lbl.pack(fill=tk.BOTH, expand=True)

        viewer.update_idletasks()
        sw = viewer.winfo_screenwidth()
        sh = viewer.winfo_screenheight() - 40

        try:
            im = Image.open(full_path)
            im.thumbnail((sw, sh))
            full_tk = ImageTk.PhotoImage(im)
            img_lbl.configure(image=full_tk)
            img_lbl.image = full_tk
        except Exception as e:
            img_lbl.configure(text=f"Bild konnte nicht geladen werden: {e}", fg="white")

        viewer.bind("<Escape>", lambda e: viewer.destroy())

   # 3.6: UI-Handler für "Kopieren" (Bild in Zwischenablage kopieren)
   def copy_image_to_clipboard(self, filepath: str) -> bool:
       try:
           sOrigPath = filepath.replace(r"\piccat_cache","")

           # 1. Bild laden (unterstützt JPG, BMP, PNG, etc.) und in RGB umwandeln
           with Image.open(sOrigPath) as img:
               rgb_img = img.convert("RGB")
            
               # 2. Im Arbeitsspeicher als BMP speichern
               output = BytesIO()
               rgb_img.save(output, format="BMP")
            
               # 3. Die ersten 14 Bytes (BMP-Header) entfernen -> reines CF_DIB-Format
               dib_data = output.getvalue()[14:]

           # 4. In die Windows-Zwischenablage schreiben
           win32clipboard.OpenClipboard()
           try:
               win32clipboard.EmptyClipboard()
               win32clipboard.SetClipboardData(win32clipboard.CF_DIB, dib_data)
               return True
           finally:
               # Stellt sicher, dass die Zwischenablage immer wieder freigegeben wird
               win32clipboard.CloseClipboard()
            
       except Exception as e:
           print(f"Fehler beim Kopieren in die Zwischenablage: {e}")
           return False


   def on_menu_copy(self):
        if not self.current_context_coords:
            return
        full_path = self.image_grid_map.get(self.current_context_coords)
        if not full_path or not os.path.exists(full_path):
            messagebox.showerror("Fehler", f"Datei nicht gefunden:\n{full_path}")
            return

        try:
            copied = self.copy_image_to_clipboard(full_path)

            if not copied:
               self.Error2Log(f"Fehler in copy_image_to_clipboard()")
        except Exception as e:
            self.Exception2Log(f"Ausnahme in copy_image_to_clipboard(): {e}")



   ###### on_closing(self) ##############################################################################
   def on_closing(self):
      # Prüfen, ob noch Bilder in der Warteschlange sind
      active_tasks = not self.image_queue.empty()
    
      if active_tasks:
         # Sicherheitsabfrage anzeigen
         antwort = messagebox.askyesno(
            "Beenden?", 
            "Es werden noch Bilder geladen. Möchten Sie den Viewer wirklich schließen?"
         )
      else:
         antwort = messagebox.askyesno(
            "Beenden?", 
            "Möchten Sie den Viewer wirklich schließen?"
         )
      if not antwort:
        return  # Schließen abbrechen    self.loading_active = False # Threads signalisieren zu stoppen

      self.vEndeNormal("on_closing")
      self.loading_active = False
      self.root.destroy()



if __name__ == "__main__":
    app = PicCatApp()
    app.root.mainloop()

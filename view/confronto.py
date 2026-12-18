"""Tabella delle ricerche sul campo corrente."""
import tkinter as tk
from tkinter import ttk


class Confronto(tk.Toplevel):
    def __init__(self, root, metodi):
        super().__init__(root)
        self.title("Confronto sullo stesso campo")
        self.transient(root)
        self.resizable(False, False)
        self.protocol("WM_DELETE_WINDOW", self.withdraw)
        colonne = ("Metodo", "Esito", "Costo", "Espansi", "Ricerca (ms)", "Precalcolo (ms)")
        self.tabella = ttk.Treeview(self, columns=colonne, show="headings", height=3,
                                    selectmode="none")
        for titolo, larghezza in zip(colonne, (175, 150, 65, 85, 110, 125)):
            self.tabella.heading(titolo, text=titolo)
            self.tabella.column(titolo, width=larghezza, anchor="center")
        self.tabella.pack(padx=16, pady=14)
        for nome in metodi:
            self.tabella.insert("", "end", iid=nome, values=(nome,))
        self.nota = ttk.Label(self)
        self.nota.pack(pady=(0, 14))

    def aggiorna(self, risultati, pendenti):
        costi = set()
        for nome in self.tabella.get_children():
            d = risultati.get(nome, {})
            m = d.get("misure", {})
            esito = d.get("esito", "in attesa" if nome in pendenti else "interrotto")
            if "costo" in d:
                costi.add(d["costo"])
            self.tabella.item(nome, values=(
                nome, esito.replace("_", " ").capitalize(), d.get("costo", "—"),
                m.get("espansi", "—"), m.get("ricerca_ms", "—"), m.get("precalcolo_ms", "—")))
        nota = "Il costo comprende movimenti, raccolte e depositi. I tempi sono separati."
        if pendenti:
            nota = "Ricerca in corso · " + pendenti[0]
        elif len(costi) > 1:
            nota = "Attenzione, i piani completati hanno costi diversi."
        self.nota.config(text=nota)

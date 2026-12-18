"""Avvio dalla radice del progetto con python3 -m view.app."""
import tkinter as tk
from tkinter import ttk
from collections import Counter

from .griglia import Griglia, simbolo, TIPI, SCURO
from .motore import Motore
from .confronto import Confronto

BG, TESTO, TENUE, MENTA = "#09131f", "#edf5fa", "#aac0d2", "#65f4cf"
METODI = {"BFS":dict(algoritmo="bfs"),
          "A* · Manhattan":dict(algoritmo="astar",metodo="manhattan"),
          "A* · Distanze reali":dict(algoritmo="astar",metodo="reale")}


def testo(parent, stringa="", colore=TESTO, size=13, bold=False):
    return tk.Label(parent,text=stringa,bg=parent["bg"],fg=colore,anchor="w",
                    justify="left",font=("Helvetica",size,"bold" if bold else "normal"))


def bottone(parent, nome, comando, principale=False):
    b = tk.Label(parent,text=nome,padx=12,pady=8,cursor="hand2",takefocus=True,
                 bg=MENTA if principale else "#263b51",fg=BG if principale else TESTO,
                 font=("Helvetica",13,"bold"),highlightthickness=1,
                 highlightbackground=parent["bg"],highlightcolor="white")
    for tasto in ("<Button-1>","<Return>","<space>"):
        b.bind(tasto,lambda e: comando())
    b.pack(side="left",padx=3)
    return b


def scelta(parent, valori, larghezza):
    box = ttk.Combobox(parent,values=list(valori),width=larghezza,state="readonly")
    box.current(0)
    box.pack(side="left",padx=5)
    return box


class App:
    def __init__(self, root):
        self.root = root
        root.title("Robot raccoglitore")
        root.geometry("1140x760")
        root.minsize(1000,700)
        root.configure(bg=BG,padx=18,pady=14)
        self.m = Motore()
        self.risultati = {}
        self.pendenti = []
        self.tabella = None
        self.timer = self.piano = self.attesa = None
        self.i = 0
        root.protocol("WM_DELETE_WINDOW", self.chiudi)

        titolo = tk.Frame(root,bg=BG)
        titolo.pack(fill="x")
        testo(titolo,"Robot raccoglitore",TESTO,22,True).pack(side="left")
        self.info = testo(titolo,"Imposta il campo e premi Genera campo",MENTA)
        self.info.pack(side="right")
        barra = tk.Frame(root,bg=BG)
        barra.pack(fill="x",pady=14)
        self.input = []
        for nome,valore in [("Righe","5"),("Colonne","7"),("Oggetti","3")]:
            testo(barra,nome,TENUE).pack(side="left")
            e = ttk.Entry(barra,width=4)
            e.insert(0,valore)
            e.pack(side="left",padx=(4,9))
            self.input.append(e)
        bottone(barra,"Genera campo",self.genera)
        testo(barra,"Rete",TENUE).pack(side="left",padx=(8,0))
        self.rete = scelta(barra,["Nessuna","Tennis","Pallavolo"],10)
        self.rete.bind("<<ComboboxSelected>>",self.cambia_rete)
        self.metodo = scelta(barra,METODI,17)
        bottone(barra,"Avvia",self.avvia,True)

        lato = tk.Frame(root,bg=SCURO,padx=15,pady=12,width=290)
        lato.pack(side="right",fill="y",padx=(14,0))
        lato.pack_propagate(False)

        def riga(s="",accento=False):
            label = testo(lato,s,MENTA if accento else TESTO,13,accento)
            label.config(wraplength=255)
            label.pack(fill="x",pady=(8 if accento else 3,2))
            return label

        riga("ROBOT",True)
        self.robot = riga()
        self.capacita = ttk.Progressbar(lato,maximum=16)
        self.capacita.pack(fill="x",pady=5)
        riga("A BORDO",True)
        self.bordo = tk.Canvas(lato, bg=SCURO, height=26, highlightthickness=0)
        self.bordo.pack(fill="x")
        self.mostra_bordo({})
        riga("RICERCA",True)
        self.misure = riga("In attesa del piano")
        ttk.Button(lato, text="Confronta", command=self.confronta).pack(fill="x", pady=4)
        riga("APPRENDIMENTO",True)
        self.regola = riga("Seleziona un oggetto o un cesto sul campo per leggere la regola.")
        self.ispeziona = tk.BooleanVar()
        tk.Checkbutton(lato,text="Spazio degli stati",variable=self.ispeziona,
                        bg=SCURO,fg=TESTO,activebackground=SCURO,activeforeground=MENTA,
                        selectcolor=SCURO,highlightthickness=0,
                        command=self.alternative).pack(anchor="w",pady=(14,4))
        self.mosse = riga()

        comandi = tk.Frame(root,bg=BG)
        comandi.pack(side="bottom",fill="x",pady=(10,0))
        bottone(comandi,"Inizio",lambda:self.vai(0))
        bottone(comandi,"Indietro",lambda:self.vai(self.i-1))
        self.play = bottone(comandi,"Riprendi",self.riproduci,True)
        bottone(comandi,"Avanti",lambda:self.vai(self.i+1))
        self.velocita = scelta(comandi,["0.5×","1×","2×","4×"],5)
        self.velocita.current(1)
        self.passo = testo(comandi,"Passo 0",TENUE)
        self.passo.pack(side="right")
        legenda = tk.Frame(root,bg=BG)
        legenda.pack(side="bottom",fill="x",pady=(9,0))
        for t in TIPI:
            icona=tk.Canvas(legenda,width=20,height=20,bg=BG,highlightthickness=0)
            icona.pack(side="left")
            simbolo(icona,t,10,10,10)
            nome=testo(legenda,t.capitalize(),TENUE,11)
            nome.pack(side="left",padx=(1,8))
            nome.bind("<Button-1>",lambda e,tipo=t:self.spiega(tipo))
        self.griglia = Griglia(root,self.spiega)
        self.griglia.pack(fill="both",expand=True)
        self.poll()

    def messaggio(self,s,errore=False):
        self.info.config(text=s,fg="#ffa58b" if errore else MENTA)

    def invia(self,op,**dati):
        self.pausa()
        self.m.cambia_passo()
        self.attesa = self.m.invia(op,**dati)
        self.messaggio("Calcolo in corso…" if op=="cerca" else "Preparazione del campo…")

    def genera(self):
        if self.attesa:
            return
        try:
            r,c,n = [e.get().strip() for e in self.input]
            dati = dict(righe=int(r),colonne=int(c))
            if n:
                dati["quantita"] = int(n)
        except ValueError:
            return self.messaggio("Usa numeri interi. Puoi lasciare vuota la quantità.",True)
        if min(dati.values())<0 or min(int(r),int(c))<3:
            return self.messaggio("Almeno 3 righe e colonne, quantità da zero in su.",True)
        self.invia("genera",**dati)

    def cambia_rete(self,event=None):
        if self.m.campo:
            if self.attesa:
                self.rete.set(self.m.campo["scenario"]["rete"].capitalize())
            else:
                self.invia("rete",rete=self.rete.get().lower())

    def avvia(self):
        if self.attesa:
            return
        if not self.m.campo:
            return self.messaggio("Genera prima il campo.",True)
        self.precedente = self.piano,self.i,getattr(self,"nome",""),self.misure["text"]
        self.piano = None
        self.i = 0
        self.nome = self.metodo.get()
        self.misure.config(text=self.nome)
        self.invia("cerca",**METODI[self.nome])
        self.mostra()

    def confronta(self):
        if not self.m.campo:
            return self.messaggio("Genera prima il campo.",True)
        if self.attesa and not self.pendenti:
            return self.messaggio("Attendi la fine del calcolo.")
        self.pausa()
        if self.tabella is None:
            self.tabella = Confronto(self.root, METODI)
        self.tabella.deiconify()
        self.tabella.lift()
        if not self.pendenti:
            self.pendenti = [nome for nome in METODI if nome not in self.risultati]
            self.prossimo()

    def prossimo(self):
        self.tabella.aggiorna(self.risultati, self.pendenti)
        if self.pendenti:
            self.invia("cerca", **METODI[self.pendenti[0]])
        else:
            self.messaggio("Confronto terminato")
            self.alternative()

    def recupera(self):
        if getattr(self,"precedente",None):
            piano,i,nome,misure = self.precedente
            self.precedente = None
            if piano:
                self.piano,self.i,self.nome = piano,i,nome
                self.misure.config(text=misure)
                self.mostra()

    def poll(self):
        evento = self.m.ricevi()
        while evento:
            self.evento(evento)
            evento = self.m.ricevi()
        self.root.after(40,self.poll)

    def evento(self,e):
        d = e["dati"]
        tipo = e["evento"]
        if tipo == "disconnessione" and self.pendenti:
            self.pendenti.clear()
            self.tabella.aggiorna(self.risultati, [])
        if self.pendenti and e["id"] == self.attesa:
            if tipo != "progresso":
                nome = self.pendenti.pop(0)
                self.attesa = None
                self.risultati[nome] = d if tipo == "risultato" else {"esito":"errore"}
                self.prossimo()
            return
        if tipo=="progresso":
            self.statistiche(d)
            return
        principale = self.attesa==e["id"]
        if principale or tipo=="disconnessione":
            self.attesa = None
        if tipo in ("errore","disconnessione"):
            if self.m.campo:
                self.rete.set(self.m.campo["scenario"]["rete"].capitalize())
            self.recupera()
            self.messaggio(d["messaggio"][:85],True)
            return
        if e["operazione"] in ("genera", "rete"):
            self.risultati.clear()
            if self.tabella:
                self.tabella.withdraw()
            s = d["scenario"]
            self.piano,self.i = None,0
            self.misure.config(text="In attesa del piano")
            self.regola.config(text="Seleziona un oggetto o un cesto per leggere la regola.")
            self.mostra()
            if s["rete"]!=self.rete.get().lower():
                self.cambia_rete()
                return
            n=len(s["bloccate"])
            posti=s["righe"]*s["colonne"]-8-n
            self.messaggio(f'{s["righe"]} × {s["colonne"]}   ·   {n} celle bloccate   ·   {posti} posti per oggetti')
        elif e["operazione"] == "successori":
            azione = self.piano["azioni"][self.i] if self.piano and self.i<len(self.piano["azioni"]) else None
            self.mosse.config(text="\n".join(
                f'{"→" if a["azione"]==azione else "  "} {a["azione"]}   {a["posizione"]}   ·   {a["carico"]}/16'
                for a in d["alternative"]) or "Missione completata")
        else:
            self.risultati[self.nome] = d
            if self.tabella:
                self.tabella.aggiorna(self.risultati, [])
            self.statistiche(d["misure"])
            if d["esito"]!="successo":
                self.recupera()
                self.messaggio(d["esito"].replace("_"," ").capitalize()+"  "+str(d.get("limite","")),True)
                return
            self.precedente = None
            self.piano = d
            self.messaggio(f'{self.nome}   ·   Piano di {d["costo"]} azioni')
            self.mostra()
            if d["costo"]:
                self.riproduci()

    def statistiche(self,m):
        s = f'{self.nome}\n{m["espansi"]} espansi   ·   {m["distinti"]} distinti\n{m["pendenti"]} in attesa'
        if "ricerca_ms" in m:
            s+=f'\nRicerca {m["ricerca_ms"]} ms   ·   Tabelle {m["precalcolo_ms"]} ms'
        self.misure.config(text=s)

    def spiega(self,t):
        if self.m.campo:
            s = self.m.campo["scenario"]
            r = s["regole"][t]
            self.regola.config(text=f'{t.capitalize()}   ·   Cesto {s["cesti"][t]}\n{r["attributo"]} = {r["valore"]}')

    def mostra_bordo(self, carico):
        c = self.bordo
        c.delete("all")
        c.config(height=26 * max(1, (len(carico)+1)//2))
        if not carico:
            c.create_text(2, 13, text="Nessun oggetto", anchor="w", fill=TENUE)
        for i, (tipo, quantita) in enumerate(carico.items()):
            x, y = 130*(i%2), 13+26*(i//2)
            simbolo(c, tipo, x+12, y, 12)
            c.create_text(x+27, y, text=f"{tipo.capitalize()} ×{quantita}",
                          anchor="w", fill=TESTO, font=("Helvetica", 12))
            c.addtag_overlapping(tipo, x, y-12, x+128, y+12)
            c.tag_bind(tipo, "<Button-1>", lambda e,t=tipo: self.spiega(t))

    def mostra(self):
        s = self.m.campo["scenario"]
        st = self.piano["stati"][self.i] if self.piano else self.m.campo["stato"]
        self.stato = st
        self.griglia.mostra(s,st)
        self.capacita["value"] = st["carico"]
        self.robot.config(text=f'Posizione {st["posizione"]}   ·   Carico {st["carico"]}/16\n'
                          f'Liberi {st["libero"]}   ·   Consegnati {sum(st["consegnati"].values())}/{len(s["oggetti"])}')
        carico = Counter(o["categoria"] for o in s["oggetti"] if o["id"] in st["a_bordo"])
        self.mostra_bordo(carico)
        azione = self.piano["azioni"][self.i-1] if self.i else "partenza"
        costo = self.piano["costo"] if self.piano else 0
        self.passo.config(text=f"Passo {self.i}/{costo} · {azione}")
        if self.piano and self.i==costo:
            self.messaggio(f"Missione completata   ·   {costo} azioni")
        self.alternative()

    def alternative(self):
        self.m.cambia_passo()
        self.mosse.config(text="")
        if self.ispeziona.get() and self.m.campo and not self.attesa:
            self.mosse.config(text="Lettura azioni…")
            self.m.invia("successori",stato=self.stato,passo=self.i)

    def pausa(self):
        if self.timer is not None:
            self.root.after_cancel(self.timer)
            self.timer = None
        self.play.config(text="Riprendi")

    def vai(self,i):
        if self.piano and not self.attesa:
            self.pausa()
            self.i = max(0,min(i,self.piano["costo"]))
            self.messaggio(self.nome+"   ·   In pausa")
            self.mostra()

    def riproduci(self):
        if self.timer is not None:
            return self.pausa()
        if not self.piano or not self.piano["costo"] or self.attesa:
            return
        if self.i==self.piano["costo"]:
            self.vai(0)
        self.play.config(text="Pausa")
        self.messaggio(self.nome+"   ·   Riproduzione")
        self.programma()

    def programma(self):
        ms = int(650/float(self.velocita.get()[:-1]))
        self.timer = self.root.after(ms,self.avanza)

    def avanza(self):
        self.timer = None
        self.i += 1
        self.mostra()
        if self.i<self.piano["costo"]:
            self.programma()
        else:
            self.pausa()

    def chiudi(self):
        self.pausa()
        self.m.chiudi()
        self.root.destroy()


if __name__=="__main__":
    finestra = tk.Tk()
    App(finestra)
    finestra.mainloop()

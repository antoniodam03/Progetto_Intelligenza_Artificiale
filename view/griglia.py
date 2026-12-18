"""Disegno del campo. Le coordinate del motore partono da 1."""
import tkinter as tk

from pathlib import Path

from .motore import TIPI
ICONE = Path(__file__).with_name("icone")
SCURO = "#101c2c"


def simbolo(c, tipo, x, y, r):
    # Il Canvas deve conservare i riferimenti alle immagini finché sono visibili.
    if not hasattr(c, "icone"):
        c.icone = {}
    lato = max(2, round(2*r))
    chiave = (tipo, lato)
    if chiave not in c.icone:
        c.icone[chiave] = tk.PhotoImage(master=c, file=str(ICONE / (tipo+".svg")),
                                       format=f"svg -scaletowidth {lato}")
    c.create_image(x, y, image=c.icone[chiave])


class Griglia(tk.Canvas):
    def __init__(self, parent, seleziona):
        super().__init__(parent,bg=SCURO,highlightthickness=0,width=400,height=300)
        self.seleziona = seleziona
        self.scenario = None
        self.bind("<Configure>",lambda e: self.disegna())

    def mostra(self, scenario, stato):
        self.scenario, self.stato = scenario, stato
        self.disegna()

    def centro(self, pos):
        i,j = pos
        return self.x+(j-.5)*self.lato, self.y+(i-.5)*self.lato

    def disegna(self):
        self.delete("all")
        s = self.scenario
        if not s:
            return
        st = self.stato
        r,c = s["righe"],s["colonne"]
        w,h = self.winfo_width(),self.winfo_height()
        l = self.lato = max(1,min((w-32)/c,(h-32)/r))
        x,y = self.x,self.y = (w-l*c)/2,(h-l*r)/2
        if getattr(self,"ultimo_lato",None) != l:
            self.icone = {}
            self.ultimo_lato = l
        for j in range(c):
            self.create_rectangle(x+j*l,y,x+(j+1)*l,y+r*l,
                                  fill=("#14644f","#166d55")[j%2],outline="#32836a")
        for i in range(1,r):
            self.create_line(x,y+i*l,x+c*l,y+i*l,fill="#32836a")
        self.create_rectangle(x,y,x+c*l,y+r*l,outline="#a1dbc2",width=2)
        vertical = c>=r
        self.create_line(*( (w/2,y,w/2,h-y) if vertical else (x,h/2,w-x,h/2) ),fill="#a1dbc2")
        a = min(w-2*x,h-2*y)*.14
        self.create_oval(w/2-a,h/2-a,w/2+a,h/2+a,outline="#a1dbc2")
        if s["bloccate"]:
            for pos in s["bloccate"]:
                u,v = self.centro(pos)
                self.create_rectangle(u-l*.47,v-l*.47,u+l*.47,v+l*.47,fill="#a46352",outline="")
            pali = [(w/2,y+1.5*l),(w/2,h-y-1.5*l)] if vertical else [(x+1.5*l,h/2),(w-x-1.5*l,h/2)]
            self.create_line(*pali,fill="#fff2d6",width=3,dash=(6,5) if s["rete"]=="pallavolo" else ())
            for u,v in pali:
                self.create_oval(u-l*.28,v-l*.28,u+l*.28,v+l*.28,fill="#f9ffe9",outline="#0c2527",width=max(1,l*.025))
                self.create_oval(u-l*.15,v-l*.15,u+l*.15,v+l*.15,fill="#0c2527",outline="")
        for tipo,pos in s["cesti"].items():
            u,v = self.centro(pos)
            simbolo(self,"cesto",u,v,l*.48)
            simbolo(self,tipo,u,v+l*.072,l*.288)
            n = st["consegnati"].get(tipo,0)
            if n and l>=22:
                self.create_oval(u+l*.12,v+l*.12,u+l*.48,v+l*.48,fill=SCURO,outline="#65f4cf")
                self.create_text(u+l*.30,v+l*.30,text=n,fill="white",
                                 font=("Helvetica",max(8,int(l*.17)),"bold"))
        terra=set(st["a_terra"])
        for obj in s["oggetti"]:
            if obj["id"] in terra:
                u,v=self.centro(obj["posizione"])
                simbolo(self,obj["categoria"],u,v,l*.395)
        u,v=self.centro(st["posizione"])
        occupata = st["posizione"] in s["cesti"].values() or any(
            o["id"] in terra and o["posizione"]==st["posizione"] for o in s["oggetti"])
        if occupata:
            u+=l*.25
            v-=l*.25
        simbolo(self,"robot",u,v,l*(.25 if occupata else .48))
        self.bind("<Button-1>", self.clic)

    def clic(self,e):
        pos=[int((e.y-self.y)//self.lato)+1,int((e.x-self.x)//self.lato)+1]
        for o in self.scenario["oggetti"]:
            if o["posizione"]==pos and o["id"] in self.stato["a_terra"]:
                self.seleziona(o["categoria"])
                return
        for tipo,p in self.scenario["cesti"].items():
            if p==pos:
                self.seleziona(tipo)

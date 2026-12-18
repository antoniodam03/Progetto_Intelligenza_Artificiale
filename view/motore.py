"""Client asincrono del motore Prolog. La GUI usa invia() e ricevi() sul suo thread."""
import json
import os
import queue
import shutil
import subprocess
import threading
from collections import deque
from pathlib import Path

TIPI = ("calcio", "basket", "tennis", "pallavolo", "vortex", "cerchio", "cinesino")
MAIN = Path(__file__).resolve().parents[1] / "engine" / "main.pl"


def eseguibile():
    percorso = os.environ.get("SWIPL") or shutil.which("swipl")
    if not percorso:
        raise FileNotFoundError("Impostare SWIPL o aggiungere swipl al PATH.")
    return percorso


def naturale(n):
    return type(n) is int and n >= 0


def posizione(p):
    return isinstance(p, list) and len(p) == 2 and all(naturale(i) and i > 0 for i in p)


def stato_completo(s):
    return (isinstance(s, dict) and posizione(s["posizione"])
            and all(isinstance(s[k], list) and all(map(naturale, s[k]))
                    for k in ("a_terra", "a_bordo"))
            and isinstance(s["consegnati"], dict)
            and all(map(naturale, s["consegnati"].values()))
            and naturale(s["carico"]) and naturale(s["libero"]))


def oggetto_completo(o, indice):
    if not isinstance(o, dict):
        return False
    proprieta = o.get("proprieta")
    return (naturale(o.get("id")) and o["id"] == indice
            and o.get("categoria") in TIPI
            and posizione(o.get("posizione")) and posizione(o.get("origine"))
            and naturale(o.get("ingombro")) and o["ingombro"] > 0
            and isinstance(proprieta, dict)
            and set(proprieta) == {"taglia", "forma", "foro", "superficie"}
            and all(isinstance(v, str) and v for v in proprieta.values()))


def scenario_completo(s):
    # Prolog controlla la semantica. Qui proteggiamo i dati letti da Tk.
    return (isinstance(s, dict)
            and all(naturale(s[k]) and s[k] >= 3 for k in ("righe", "colonne"))
            and s["rete"] in ("nessuna", "tennis", "pallavolo")
            and posizione(s["partenza"]) and isinstance(s["bloccate"], list)
            and all(map(posizione, s["bloccate"]))
            and isinstance(s["cesti"], dict) and set(s["cesti"]) == set(TIPI)
            and all(map(posizione, s["cesti"].values()))
            and isinstance(s["regole"], dict)
            and all(isinstance(s["regole"][t][k], str)
                    for t in TIPI for k in ("attributo", "valore"))
            and isinstance(s["oggetti"], list)
            and all(oggetto_completo(o, i) for i, o in enumerate(s["oggetti"], 1)))


def valida(evento, richiesta):
    """Una risposta vecchia viene ignorata. Un protocollo corrotto chiude la sessione."""
    if not isinstance(evento, dict) or any(
        type(evento.get(k)) is not int for k in ("id", "revisione")
    ):
        raise ValueError("Identificativi mancanti")
    if any(evento[k] != richiesta[k] for k in ("id", "revisione")):
        return False
    op = richiesta["operazione"]
    tipo = evento["evento"]
    d = evento["dati"]
    if not isinstance(d, dict):
        raise ValueError("Dati mancanti")
    if "nuova_revisione" in evento and (tipo != "risultato" or op not in ("genera","rete")):
        raise ValueError("Cambio di revisione inatteso")
    if tipo == "errore":
        if isinstance(d["codice"], str) and isinstance(d["messaggio"], str):
            return True
    if tipo == "progresso" and op == "cerca":
        if d["fase"] in ("ricerca", "precalcolo") and all(
            type(d[k]) is int and d[k] >= 0 for k in ("espansi", "distinti", "pendenti")
        ):
            return True
    if tipo == "risultato":
        # Ogni risultato ha una sola forma, determinata dalla richiesta inviata.
        if op in ("genera", "rete"):
            campi = {"scenario", "stato"}
        elif op == "successori":
            campi = {"passo", "alternative"}
        else:
            campi = {"esito", "misure"}
            if d.get("esito") == "successo":
                campi.update(("costo", "azioni", "stati"))
            elif d.get("esito") != "senza_soluzione":
                campi.update(("chiave", "limite"))
        if set(d) != campi:
            raise ValueError("Campi incompatibili con la richiesta " + op)
        if op in ("genera", "rete"):
            if (type(evento["nuova_revisione"]) is int and evento["nuova_revisione"] == richiesta["revisione"] + 1
                    and scenario_completo(d["scenario"])
                    and stato_completo(d["stato"])):
                return True
        elif op == "successori":
            if d["passo"] == richiesta["dati"]["passo"] and isinstance(d["alternative"], list) and all(
                isinstance(a["azione"], str) and posizione(a["posizione"]) and naturale(a["carico"])
                for a in d["alternative"]
            ):
                return True
        elif op == "cerca" and isinstance(d["misure"], dict) and all(
            type(d["misure"][k]) is int and d["misure"][k] >= 0
            for k in ("distinti","espansi","pendenti","ricerca_ms","precalcolo_ms")
        ):
            if d["esito"] == "successo":
                if (isinstance(d["azioni"], list) and isinstance(d["stati"], list)
                        and all(isinstance(a, str) for a in d["azioni"])
                        and type(d["costo"]) is int
                        and len(d["azioni"]) == d["costo"] == len(d["stati"]) - 1
                        and all(map(stato_completo, d["stati"]))):
                    return True
            elif d["esito"] in ("senza_soluzione", "tempo_scaduto", "limite_stati",
                                "limite_distanze") and not {"costo","azioni","stati"} & d.keys():
                return True
    raise ValueError("Evento Prolog incoerente")


class Motore:
    def __init__(self, main=MAIN):
        self.main = Path(main).resolve()
        self.revisione = 0
        self.campo = None
        self.piani = {}
        self.diagnostica = deque(maxlen=30)
        self._richieste = queue.Queue()
        self._eventi = queue.Queue()
        self._pendenti = {}
        self._id = 0
        self._passo = None
        self._processo = None
        self._chiuso = threading.Event()
        self._thread = threading.Thread(target=self._lavora, daemon=True)
        self._thread.start()

    @property
    def occupato(self):
        return bool(self._pendenti)

    def invia(self, operazione, **dati):
        if self._chiuso.is_set():
            raise RuntimeError("Motore chiuso")
        if operazione not in ("genera", "rete", "cerca", "successori"):
            raise ValueError("Operazione sconosciuta")
        if operazione != "genera":
            if self.campo is None:
                raise ValueError("Generare prima un campo")
            dati["scenario"] = self.campo["scenario"]
            if operazione == "cerca":
                dati["stato"] = self.campo["stato"]
        self._id += 1
        q = dict(id=self._id, revisione=self.revisione, operazione=operazione, dati=dati)
        if operazione == "successori":
            self._passo = self._id
        self._pendenti[self._id] = q
        self._richieste.put(q)
        return self._id

    def cambia_passo(self):
        """Chiamare anche quando cambia il piano visualizzato."""
        self._passo = None

    def ricevi(self, timeout=0):
        """Senza timeout ritorna subito. Le modifiche alla vista avvengono solo qui."""
        while True:
            try:
                e = self._eventi.get(timeout=timeout)
            except queue.Empty:
                return None
            if e["evento"] == "disconnessione":
                self._pendenti.clear()
                while True:
                    try:
                        self._richieste.get_nowait()
                    except queue.Empty:
                        break
                self._riparti.set()
                return e
            q = self._pendenti.get(e["id"])
            if not q:
                continue
            if e["evento"] != "progresso":
                del self._pendenti[e["id"]]
            op = q["operazione"]
            e["operazione"] = op  # Associata localmente tramite ID.
            if e["revisione"] != self.revisione or (op == "successori" and self._passo != e["id"]):
                continue
            if e["evento"] == "risultato":
                if op in ("genera", "rete"):
                    self.revisione = e["nuova_revisione"]
                    self.campo = e["dati"]
                    self.piani.clear()
                    self.cambia_passo()
                elif op == "cerca" and e["dati"]["esito"] == "successo":
                    d = q["dati"]
                    self.piani[(self.revisione,d["algoritmo"],d.get("metodo"))] = e["dati"]
            return e

    def _avvia(self):
        p = subprocess.Popen([eseguibile(), "-q", "-f", "none", "-s", str(self.main)],
                             stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                             stderr=subprocess.PIPE, encoding="utf-8")
        self._processo = p
        self._lettore = threading.Thread(target=self.diagnostica.extend, args=(p.stderr,), daemon=True)
        self._lettore.start()

    def _ferma(self):
        p = self._processo
        if p is None:
            return
        if p.poll() is None:
            p.kill()
        p.wait()
        self._lettore.join()
        for canale in (p.stdin, p.stdout, p.stderr):
            canale.close()
        self._processo = None

    def _lavora(self):
        self._riparti = threading.Event()
        try:
            while not self._chiuso.is_set():
                q = self._richieste.get()
                if q is None:
                    return
                try:
                    if self._processo is None:
                        self._avvia()
                    if self._chiuso.is_set():
                        return
                    p = self._processo
                    p.stdin.write(json.dumps(q, allow_nan=False) + "\n")
                    p.stdin.flush()
                    for linea in p.stdout:
                        e = json.loads(linea)
                        if not valida(e,q):
                            continue
                        self._eventi.put(e)
                        if e["evento"] != "progresso":
                            break
                    else:
                        raise EOFError("Connessione a Prolog interrotta")
                except (OSError, EOFError, ValueError, KeyError, TypeError) as exc:
                    self._ferma()
                    self._riparti.clear()
                    self._eventi.put(dict(id=q["id"], revisione=q["revisione"],
                                          evento="disconnessione", dati={"messaggio":str(exc)}))
                    while not self._chiuso.is_set() and not self._riparti.wait(0.1):
                        pass
        finally:
            self._ferma()

    def chiudi(self):
        self._chiuso.set()
        self._richieste.put(None)
        p = self._processo
        if p and p.poll() is None:
            p.kill()
        self._thread.join(timeout=3)

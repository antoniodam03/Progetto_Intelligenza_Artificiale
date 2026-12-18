:- module(mappa, [genera/5, campo_fisso/5, cambia_rete/3, vicina/4, aperta/2,
                  stato_iniziale/2, distanze/3]).
:- use_module(dataset, [esempio/2]).
:- use_module(classificatore, [classifica/3]).
:- use_module(library(random)).
:- use_module(library(pairs)).
:- use_module(library(assoc)).
:- use_module(library(ordsets)).
:- use_module(library(yaml)).

% La matrice è implicita: bastano dimensioni e coordinate delle celle occupate.
genera(R, C, Quantita, Regole, Scenario) :-
    base(R, C, Regole, Base),
    Max is R*C-8,
    quantita(Quantita, Max, N),
    libere(Base, Celle),
    random_permutation(Celle, Mescolate),
    length(Posizioni, N),
    append(Posizioni, _, Mescolate),
    pairs_keys(Base.cesti, Tipi),
    campiona(Tipi, N, Classi),
    maplist(estrai, Classi, Posizioni, Elementi),
    completa(Base, Elementi, Scenario).

% Per i test si specificano direttamente celle e proprietà, senza sorteggi.
campo_fisso(R, C, Elementi, Regole, Scenario) :-
    base(R, C, Regole, Base),
    length(Elementi, N),
    Max is R*C-8,
    quantita(N, Max, N),
    completa(Base, Elementi, Scenario).

errore(Motivo) :- throw(error(Motivo, mappa)).

base(R, C, Regole, Base) :-
    ( integer(R), integer(C), R>=3, C>=3 -> true
    ; errore(dimensioni_non_valide(R,C)) ),
    source_file(mappa:base(_,_,_,_), File),
    file_directory_name(File, Dir),
    directory_file_path(Dir, '../config.yaml', Config),
    yaml_read(Config, Dati),
    ( get_dict(ricerca,Dati,Limiti), get_dict(massimo_celle,Limiti,Max),
      integer(Max), Max>0 -> true
    ; errore(configurazione_non_valida(massimo_celle)) ),
    ( R*C =< Max -> true ; errore(limite_celle(Max)) ),
    I is (R+1)//2, J is (C+1)//2,
    Cesti = [calcio-pos(1,1), basket-pos(1,C), tennis-pos(R,1),
             cinesino-pos(R,C), vortex-pos(1,J), cerchio-pos(R,J),
             pallavolo-pos(I,C)],
    Base = campo{righe:R,colonne:C,partenza:pos(I,J),rete:nessuna,
                 bloccate:[],cesti:Cesti,regole:Regole,oggetti:[]}.

quantita(Q, Max, N) :-
    ( Q == omessa -> N is min(7,Max)
    ; integer(Q), between(0,Max,Q) -> N=Q
    ; errore(quantita_non_valida(Q,Max)) ).

campiona(Tipi, N, Classi) :-
    length(Tipi, K),
    ( N =< K ->
        random_permutation(Tipi, Mescolati),
        length(Classi, N), append(Classi, _, Mescolati)
    ; Extra is N-K,
      length(Aggiunti, Extra),
      maplist(scegli(Tipi), Aggiunti),
      append(Tipi, Aggiunti, Tutti),
      random_permutation(Tutti, Classi)
    ).

scegli(Tipi, T) :- random_member(T, Tipi).

estrai(T, Pos, elemento(T,Pos,P)) :-
    findall(X, esempio(T,X), Esempi),
    ( Esempi=[] -> errore(esempi_assenti(T)) ; random_member(P,Esempi) ).

completa(Base, Elementi, S) :-
    length(Elementi,N), numlist_zero(N,Ids),
    maplist(oggetto(Base), Ids, Elementi, Oggetti),
    S = Base.put(oggetti,Oggetti),
    valida(S).

numlist_zero(0, []) :- !.
numlist_zero(N, L) :- numlist(1,N,L).

oggetto(Base, Id, elemento(T,Pos,P), oggetto(Id,T,Pos,Pos,P)) :-
    classifica(Base.regole, P, Classi),
    ( Classi == [T], memberchk(T-_,Base.cesti) -> true
    ; errore(classificazione_incoerente(Id,T,Classi)) ).

stato_iniziale(S, stato(Partenza,Ids,[],[])) :-
    Partenza = S.partenza,
    findall(Id, member(oggetto(Id,_,_,_,_), S.oggetti), Ids).

libere(S, Celle) :-
    pairs_values(S.cesti, Cesti),
    findall(pos(I,J),
            (between(1,S.righe,I), between(1,S.colonne,J),
             P=pos(I,J), P \== S.partenza, \+ memberchk(P,Cesti),
             \+ memberchk(P,S.bloccate)), Celle).

valida(S) :-
    libere(S, Libere),
    findall(P,member(oggetto(_,_,_,P,_),S.oggetti),Posizioni),
    sort(Posizioni, Ordinate),
    ( same_length(Posizioni,Ordinate), ord_subset(Ordinate,Libere) -> true
    ; errore(posizioni_non_valide) ),
    distanze(S,S.partenza,D),
    pairs_values(S.cesti,Cesti),
    append(Cesti,Posizioni,Obiettivi),
    ( forall(member(P,Obiettivi),get_assoc(P,D,_)) -> true
    ; errore(campo_non_raggiungibile) ).

% Si riparte sempre dalle origini, anche passando da una rete all'altra.
cambia_rete(S, Tipo, Nuovo) :-
    R=S.righe, C=S.colonne,
    geometria(Tipo,R,C,Partenza,Bloccate),
    Base=S.put(_{rete:Tipo,partenza:Partenza,bloccate:Bloccate}),
    libere(Base, Libere),
    length(Libere,Max), length(S.oggetti,N), quantita(N,Max,N),
    findall(O, member(oggetto(_,_,O,_,_),S.oggetti), Origini),
    sort(Origini, Riservate),
    ord_subtract(Libere,Riservate,Disponibili),
    riposiziona(S.oggetti, Partenza, Bloccate, Disponibili, Oggetti),
    Nuovo=Base.put(oggetti,Oggetti),
    valida(Nuovo).

% Le celle rimaste libere si assegnano in ordine di ID, riga e colonna.
riposiziona([], _, _, _, []).
riposiziona([oggetto(Id,T,O,_,P)|Os], Start, B, Celle,
            [oggetto(Id,T,O,A,P)|Nuovi]) :-
    ( (O==Start ; memberchk(O,B)) -> Celle=[A|Restanti]
    ; A=O, Restanti=Celle ),
    riposiziona(Os,Start,B,Restanti,Nuovi).

geometria(T,R,C,Start,B) :-
    I is (R+1)//2, J is (C+1)//2,
    ( T == nessuna -> Start=pos(I,J), B=[]
    ; (T == tennis ; T == pallavolo) ->
        L is min(R,C),
        ( L>=5 -> true ; errore(lato_corto_insufficiente(L)) ),
        Fine is L-1,
        ( T==tennis -> numlist(2,Fine,Indici) ; Indici=[2,Fine] ),
        ( C>=R -> K is J+1, Start=pos(I,K), maplist(verticale(J),Indici,B)
        ; K is I+1, Start=pos(K,J), maplist(orizzontale(I),Indici,B) )
    ; errore(rete_non_valida(T)) ).

verticale(J,I,pos(I,J)).
orizzontale(I,J,pos(I,J)).

delta(nord,-1,0).
delta(sud,1,0).
delta(est,0,1).
delta(ovest,0,-1).

aperta(S,pos(I,J)) :-
    between(1,S.righe,I), between(1,S.colonne,J),
    \+ memberchk(pos(I,J),S.bloccate).

vicina(S,pos(I,J),Dir,pos(X,Y)) :-
    aperta(S,pos(I,J)),
    delta(Dir,DI,DJ),
    X is I+DI, Y is J+DJ,
    aperta(S,pos(X,Y)).

% BFS sulla sola geometria. La coda è una lista differenza.
distanze(S, Da, D) :-
    aperta(S,Da),
    empty_assoc(Vuota), put_assoc(Da,Vuota,0,D0),
    visita([Da|Fine],Fine,S,D0,D).

visita(Coda,Fine,_,D,D) :- Coda==Fine, !.
visita([P|Resto],Fine,S,D0,D) :-
    get_assoc(P,D0,K), K1 is K+1,
    findall(V,vicina(S,P,_,V),Vicine),
    accoda(Vicine,K1,D0,D1,Fine,NuovaFine),
    visita(Resto,NuovaFine,S,D1,D).

accoda([],_,D,D,F,F).
accoda([P|Ps],K,D0,D,F0,F) :-
    ( get_assoc(P,D0,_) -> D1=D0, F1=F0
    ; put_assoc(P,D0,K,D1), F0=[P|F1] ),
    accoda(Ps,K,D1,D,F1,F).

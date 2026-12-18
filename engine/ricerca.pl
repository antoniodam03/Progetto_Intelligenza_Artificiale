:- module(ricerca, [controlla_inizio/2, limiti/1, esegui/5, scoperto/1, espanso/1,
                    estratto/1, riaperto/1, piano/3, verifica_piano/4]).
:- use_module(library(yaml)).
:- use_module(library(time)).
:- use_module(library(assoc)).
:- use_module(azioni, [stato_valido/2, passo/4, obiettivo/1]).

limiti(L) :-
    source_file(ricerca:limiti(_), File),
    file_directory_name(File, Dir),
    directory_file_path(Dir, '../config.yaml', Config),
    yaml_read(Config, Dati),
    L = Dati.ricerca,
    maplist(positivo(L), [tempo_massimo_secondi,massimo_stati,massimo_distanze]).

positivo(L,K) :-
    ( get_dict(K,L,V), integer(V), V>0 -> true
    ; throw(error(configurazione_non_valida(K),ricerca)) ).

% Contatori locali alla chiamata. Gli aggiornamenti sopravvivono al timeout.
:- meta_predicate esegui(+,+,2,-,-).
controlla_inizio(S,I) :-
    ( stato_valido(S,I) -> true ; throw(error(stato_non_valido,ricerca)) ).

esegui(S, I, Metodo, Esito, Misure) :-
    controlla_inizio(S,I),
    limiti(L),
    C = contatori(0,1,1,L.massimo_stati),
    Sec = L.tempo_massimo_secondi,
    statistics(walltime,[Inizio,_]),
    catch(call_with_time_limit(Sec,call(Metodo,C,R)), E, interruzione(E,Sec,R)),
    statistics(walltime,[Fine,_]),
    Ms is Fine-Inizio,
    C = contatori(Espansi,Distinti,Pendenti,_),
    Misure = misure{espansi:Espansi,distinti:Distinti,pendenti:Pendenti,ricerca_ms:Ms,precalcolo_ms:0},
    Esito = R.

interruzione(time_limit_exceeded, Sec, tempo_scaduto(Sec)) :- !.
interruzione(limite_stati(Max), _, limite_stati(Max)) :- !.
interruzione(E, _, _) :- throw(E).

scoperto(C) :-
    C = contatori(_,N,_,Max),
    ( N >= Max -> throw(limite_stati(Max)) ; true ),
    incrementa(C,2,1), riaperto(C).

% Campionamento facoltativo per il processo JSON. Nessuna scrittura sul canale.
:- multifile campione/3.
espanso(C) :-
    incrementa(C,1,1),
    C=contatori(E,D,P,_),
    ( E mod 128 =:= 0 -> ignore(campione(E,D,P)) ; true ).
estratto(C) :- incrementa(C,3,-1).
riaperto(C) :- incrementa(C,3,1).

incrementa(C,I,Delta) :-
    arg(I,C,N), Nuovo is N+Delta, nb_setarg(I,C,Nuovo).

% Entrambi gli algoritmi memorizzano nodo(Costo,Predecessore,Azione,StatoCoda).
piano(Fine, Visitati, successo(Azioni)) :-
    risali(Fine,Visitati,[],Azioni).

risali(Stato,V,Acc,Azioni) :-
    get_assoc(Stato,V,nodo(_,Padre,A,_)),
    ( Padre == inizio -> Azioni=Acc
    ; risali(Padre,V,[A|Acc],Azioni) ).

% La verifica è separata dal tempo di ricerca. Include lo stato iniziale.
verifica_piano(S, I, Azioni, Stati) :-
    stato_valido(S,I),
    scanl(applica(S),Azioni,I,Stati),
    last(Stati,Fine),
    obiettivo(Fine).

applica(S,A,X,Y) :- \+ obiettivo(X), passo(S,X,A,Y).

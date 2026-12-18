:- module(main,[main/0,gestisci/2]).
:- use_module(library(http/json)).
:- use_module(dataset).
:- use_module(classificatore).
:- use_module(mappa).
:- use_module(protocollo).
:- use_module(ricerca).
:- use_module(bfs).
:- use_module(astar).
:- initialization(main,main).

% Una sola richiesta in corso. Il thread principale è l'unico scrittore.
% La coda dei campioni appartiene alla singola ricerca.
:- multifile ricerca:campione/3.
ricerca:campione(E,D,P) :-
    nb_current(coda_progressi, Coda),
    ignore(thread_get_message(Coda, _, [timeout(0)])),
    thread_send_message(Coda, campione(E,D,P)).

main :-
    set_stream(user_input,encoding(utf8)), set_stream(user_output,encoding(utf8)),
    repeat,
    read_line_to_string(user_input,Linea),
    ( Linea==end_of_file -> !
    ; richiesta(Linea), fail ).

scrivi(J) :- json_write_dict(current_output,J,[width(0)]), nl, flush_output.

richiesta(Linea) :-
    ( catch(atom_json_dict(Linea,Q,[value_string_as(atom)]),_,fail),
      is_dict(Q), get_dict(id,Q,I), integer(I), I>0,
      get_dict(revisione,Q,V), integer(V), V>=0 ->
        ( get_dict(operazione,Q,cerca) -> asincrona(Q,R)
        ; gestisci(Q,R) )
    ; errore(null,null,json_non_valido,'JSON non valido.',R) ),
    scrivi(R).

asincrona(Q,R) :-
    setup_call_cleanup(message_queue_create(Progressi),
        con_progressi(Q,Progressi,R),
        message_queue_destroy(Progressi)).

con_progressi(Q,Progressi,R) :-
    setup_call_cleanup(message_queue_create(Finale),
        setup_call_cleanup(thread_create(calcola(Q,Progressi,Finale),Thread,[]),
                           attendi(Finale,Progressi,Q,R),thread_join(Thread,_)),
        message_queue_destroy(Finale)).

calcola(Q,Progressi,Finale) :-
    nb_setval(coda_progressi,Progressi),
    gestisci(Q,R),
    thread_send_message(Finale,R).

attendi(Finale,Progressi,Q,R) :-
    ( thread_get_message(Finale,R,[timeout(0.1)]) -> true
    ; ( thread_get_message(Progressi,campione(E,D,P),[timeout(0)]) ->
          scrivi(_{id:Q.id,revisione:Q.revisione,evento:progresso,
                   dati:_{fase:ricerca,espansi:E,distinti:D,pendenti:P}})
      ; true ),
      attendi(Finale,Progressi,Q,R) ).

errore(I,V,C,M,_{id:I,revisione:V,evento:errore,dati:_{codice:C,messaggio:M}}).

gestisci(Q,R) :-
    catch(( esegui_richiesta(Q,R) -> true
          ; errore(Q.id,Q.revisione,dati_non_validi,'Richiesta incoerente.',R) ),
          E, segnala(Q,E,R)).

segnala(Q,error(rete_non_valida(_),_),R) :- !,
    errore(Q.id,Q.revisione,rete_non_valida,'Tipo di rete non valido.',R).
segnala(Q,error(quantita_non_valida(_,Max),_),R) :- !,
    format(atom(M),'Il campo contiene al massimo ~d oggetti.',[Max]),
    errore(Q.id,Q.revisione,quantita_non_valida,M,R).
segnala(Q,E,R) :-
    ( E=error(T,_) -> functor(T,C,_) ; C=errore_motore ),
    message_to_string(E,M), errore(Q.id,Q.revisione,C,M,R).

esegui_richiesta(Q,R) :-
    is_dict(Q.dati),
    findall(esempio(C,P),esempio(C,P),Esempi), impara(Esempi,Regole),
    Op=Q.operazione,
    operazione(Op,Q.dati,Regole,D),
    Base=_{id:Q.id,revisione:Q.revisione,evento:risultato,dati:D},
    ( memberchk(Op,[genera,rete]) -> N is Q.revisione+1, R=Base.put(nuova_revisione,N)
    ; R=Base ).

operazione(genera,D,Regole,Campo) :-
    ( get_dict(quantita,D,N) -> integer(N) ; N=omessa ),
    genera(D.righe,D.colonne,N,Regole,S), campo(S,Campo).
operazione(rete,D,Regole,Campo) :-
    leggi_scenario(D.scenario,Regole,S), cambia_rete(S,D.rete,T), campo(T,Campo).
operazione(cerca,D,Regole,R) :-
    leggi_scenario(D.scenario,Regole,S), stato_iniziale(S,I),
    stato_json(S,I,J), J = D.stato,
    pianifica(D.algoritmo,D,S,I,Esito,M),
    risultato(Esito,S,I,Dettagli), R=Dettagli.put(misure,M).
operazione(successori,D,Regole,_{passo:N,alternative:As}) :-
    N=D.passo, integer(N), N>=0,
    leggi_scenario(D.scenario,Regole,S), leggi_stato(S,D.stato,X),
    findall(A,alternativa(S,X,A),As).

campo(S,_{scenario:J,stato:St}) :-
    scenario_json(S,J), stato_iniziale(S,I), stato_json(S,I,St).

pianifica(bfs,D,S,I,E,M) :- \+ get_dict(metodo,D,_), bfs(S,I,E,M).
pianifica(astar,D,S,I,E,M) :-
    memberchk(D.metodo,[manhattan,reale]), astar(S,I,D.metodo,E,M).

risultato(successo(A),S,I,_{esito:successo,azioni:A,costo:N,stati:Js}) :-
    verifica_piano(S,I,A,Stati), length(A,N), maplist(stato_json(S),Stati,Js).
risultato(senza_soluzione,_,_,_{esito:senza_soluzione}).
risultato(tempo_scaduto(N),_,_,_{esito:tempo_scaduto,limite:N,chiave:tempo_massimo_secondi}).
risultato(limite_stati(N),_,_,_{esito:limite_stati,limite:N,chiave:massimo_stati}).
risultato(limite_distanze(N),_,_,_{esito:limite_distanze,limite:N,chiave:massimo_distanze}).

:- module(protocollo,[scenario_json/2, leggi_scenario/3, stato_json/3,
                       leggi_stato/3, alternativa/3]).
:- use_module(mappa).
:- use_module(azioni).
:- use_module(dataset).

posizione(pos(R,C),[R,C]).
cesto(T-P,T-J) :- posizione(P,J).
regola(regola(T,A=V),T-_{attributo:A,valore:V}).
coppia(A=V,A-V).

oggetto(oggetto(Id,T,O,P,Attributi), J) :-
    posizione(O,Origine), posizione(P,Pos), ingombro(T,K),
    maplist(coppia,Attributi,Campi), dict_create(Props,_,Campi),
    J=_{id:Id,categoria:T,origine:Origine,posizione:Pos,ingombro:K,proprieta:Props}.

scenario_json(S,J) :-
    posizione(S.partenza,P), maplist(posizione,S.bloccate,B),
    maplist(cesto,S.cesti,Coppie), dict_create(C,_,Coppie),
    maplist(regola,S.regole,Regole), dict_create(R,_,Regole),
    maplist(oggetto,S.oggetti,Oggetti),
    J=_{righe:S.righe,colonne:S.colonne,partenza:P,rete:S.rete,
        bloccate:B,cesti:C,regole:R,oggetti:Oggetti}.

% Ricostruzione dalla disposizione originale. Le regole e le geometrie
% ricevute dalla vista devono coincidere con quelle ricalcolate dal motore.
leggi_scenario(J,Regole,S) :-
    is_list(J.oggetti),
    maplist(elemento,J.oggetti,Elementi),
    campo_fisso(J.righe,J.colonne,Elementi,Regole,Base),
    cambia_rete(Base,J.rete,S),
    scenario_json(S,Atteso), J = Atteso.

elemento(J,elemento(T,O,Props)) :-
    T=J.categoria, posizione(O,J.origine),
    once((esempio(T,Props), maplist(coppia,Props,Coppie),
          dict_create(D,_,Coppie), D = J.proprieta)).

stato_json(S,St,J) :-
    St=stato(P,T,B,C), posizione(P,Pos), dict_create(Contatori,_,C),
    carico(S,St,U), capacita(K), L is K-U,
    J=_{posizione:Pos,a_terra:T,a_bordo:B,consegnati:Contatori,carico:U,libero:L}.

leggi_stato(S,J,St) :-
    posizione(P,J.posizione), dict_pairs(J.consegnati,_,C),
    St=stato(P,J.a_terra,J.a_bordo,C),
    stato_valido(S,St), stato_json(S,St,Atteso), J = Atteso.

alternativa(S,X,_{azione:A,posizione:Pos,carico:U}) :-
    \+ obiettivo(X), passo(S,X,A,Y), Y=stato(P,_,_,_),
    posizione(P,Pos), carico(S,Y,U).

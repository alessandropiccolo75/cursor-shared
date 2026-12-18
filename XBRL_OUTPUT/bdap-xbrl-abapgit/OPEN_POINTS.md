# OPEN POINTS – BDAP/XBRL

Target: S/4HANA **S4D** mandante **100**. Nessuna attivazione on-system in questo workspace.

## Customizing obbligatorio

Il codice non contiene società, WBS, taxonomy, mapping, formule o concetti di controllo. Dopo l’import abapGit caricare tutti i file `customizing/*.csv` con `ZBDAP_XBRL_LOAD`.

## Punti da verificare su sistema

- Policy ACDOCA: i filtri consegnati sono ledger, società ed esercizio. BTTYPE/BLART non sono stati inventati.
- ACDOCP 2026 non è nell’estratto: PREVBUD 2026 resta verificabile solo sul file XBRL storico.
- Reader ECC usa le stesse tabelle; la sorgente ECC va configurata in `ZBDAP_SRC`/`ZBDAP_FILT`.
- `ZBDAP_AMOUNT` è CURR 23,2 senza campo valuta di riferimento: da confermare in attivazione.
- Lock su `ZBDAP_RUN` tramite `ENQUEUE_E_TABLE`; lock object dedicato non creato.
- Comparativo N-1 da snapshot FINAL precedente. Al primo anno lo snapshot è vuoto finché non si importa l’istanza precedente.

## Scarti noti Laimburg, non corretti in automatico

- `E240000200` va in B.10.d; il RENDBIL 2025 trasmesso lo teneva in B.12. Il controllo `B10D_HIST` segnala lo scostamento.
- Immobilizzazioni del file storico arrotondate all’euro: scarto attivo/passivo circa 0,25. Il motore tiene i centesimi; dopo la regola di chiusura attivo = passivo.
- Rendiconto: formule metodo A in `ZBDAP_RFF`. La riclassifica utile 551.716,54 resta a zero finché i conti non sono configurati; lo scarto di liquidità storico non viene quadrato con rettifiche fittizie.
- RF diretto presente in catalogo e lasciato vuoto, coerente con Laimburg.

## Lunghezze DDIC

`ZBDAP_XBRL_CONCEPT` e `ZBDAP_LABEL` sono CHAR 140 perché il concetto più lungo del catalogo è 133 caratteri. Le altre lunghezze non documentate restano provvisorie e vanno confermate su S4D.

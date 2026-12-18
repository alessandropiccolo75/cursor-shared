# XBRL_OUTPUT

Output della generazione BDAP/XBRL per enti economico-patrimoniali.

Target: S/4HANA S4D, mandante 100.  
Pacchetto abapGit: `bdap-xbrl-abapgit.zip`.

## Contenuto

| Percorso | Contenuto |
|----------|-----------|
| `bdap-xbrl-abapgit.zip` | Pacchetto abapGit offline verificato |
| `bdap-xbrl-abapgit/` | Stesso pacchetto scompattato: `src/`, customizing, `OBJECTS.md`, `OPEN_POINTS.md` |
| `bdap-xbrl/` | Sorgenti ABAP, DDIC, customizing CSV, tool, test offline, docs |

I file di input restano nella cartella `XBRL/` di questo repository.

## Regola di sviluppo

Il codice non contiene riferimenti di business hardcoded. Società, WBS, taxonomy, mapping, formule, controlli e decodifiche sono nelle tabelle di customizing (`ZBDAP_CONF`, `ZBDAP_DOC`, `ZBDAP_ENTE`, `ZBDAP_VOCE`, `ZBDAP_CALC`, `ZBDAP_MAP`, `ZBDAP_SRC`, `ZBDAP_FILT`, `ZBDAP_CHK`, `ZBDAP_RULE`, `ZBDAP_RFF`, `ZBDAP_DEC`).

Dopo l’import abapGit caricare `bdap-xbrl-abapgit/customizing/*.csv` con `ZBDAP_XBRL_LOAD`, poi eseguire la transazione `ZBDAP_XBRL`.

## Verifiche offline Laimburg

- Catalogo: 537 voci, 301 archi di calcolo, 268 mapping.
- PREVBUD 2025 da ACDOCP, categoria 10, WBS da customizing: totale 13.371.397,28, allineato all’istanza BDAP.
- RENDBIL 2025 da HC21: utile 608.750,61; attivo = passivo 45.947.843,10 dopo la regola di chiusura.
- `E240000200` mappato in B.10.d; il file storico lo teneva in B.12. Il controllo segnala lo scostamento.
- Zip abapGit: `MASTER_LANGUAGE` I, folder logic `PREFIX`, starting folder `/src/`, XML ben formati, CSV fuori da `src/`.

## Scarti noti, non corretti in automatico

- Immobilizzazioni del RENDBIL 2025 storico arrotondate all’euro: scarto circa 0,25. Il motore tiene i centesimi.
- Rendiconto: formule metodo A in customizing. La riclassifica utile 551.716,54 resta a zero finché i conti non sono configurati. Lo scarto di liquidità storico non viene quadrato con rettifiche fittizie.
- Policy ACDOCA (BTTYPE/BLART) da verificare su sistema. I filtri consegnati sono ledger, società ed esercizio.
- ACDOCP 2026 non è nell’estratto.
- UI5/Fiori fuori da questo output.

Dettagli in `bdap-xbrl-abapgit/OPEN_POINTS.md` e `bdap-xbrl-abapgit/OBJECTS.md`.

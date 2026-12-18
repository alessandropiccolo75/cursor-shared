# Installazione (target SAP)

## Prerequisiti

- SAP ECC e/o S/4HANA con package Z dedicato.
- ADT o SE80 per attivazione.
- Autorizzazioni sviluppo + `F_BKPF_BUK`.
- Tassonomia PCI disponibile (entry point `itcc-ci-ese-2018-11-04.xsd` o versione vigente).

## Passi

1. Creare package di sviluppo (es. `ZBDAP_XBRL`).
2. Attivare oggetti DDIC in `abap/ddic/` (tabelle `ZBDAP_*`, domini, elementi dati).
3. Attivare classi in `abap/classes/`.
4. Attivare report/transazione SAPGUI in `abap/reports/`.
5. Attivare servizio OData in `abap/services/` (V2/V4 secondo release).
6. Caricare textpool IT/DE con `Z_LOAD_TEXTPOOL` da `abap/textpool/*.tsv`.
7. Deploy app UI5 da `ui5/` (BSP / FLP / HTML5 repo secondo landscape).
8. Customizing iniziale `ZBDAP_ENTE` / `ZBDAP_MAP` (seed Laimburg in `testdata/`).
9. Eseguire ABAP Unit e scenari PREVBUD Laimburg.
10. Pubblicare tile Fiori / SAP GUI for HTML.

## Post-installazione

- Verificare CATEGORY, WBS, codice BDAP per ente.
- Non trasportare in produzione senza autorizzazione.

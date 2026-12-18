# BDAP / XBRL – Generazione automatica bilanci

Applicazione SAP per la generazione di bilanci BDAP in formato XBRL  
(enti in contabilità economico-patrimoniale).

**WBS:** P.2609.002.01.10  
**Referente:** Giuliano Paola, SIAG, CoC SAP  
**Mandato:** `../giuliano/XBRL Cursor.txt` (14/12/2026)

## Documenti supportati

| Codice   | Descrizione        | Contenuto                                      |
|----------|--------------------|------------------------------------------------|
| PREVBUD  | Budget economico   | Solo conto economico (77 voci PCI)             |
| RENDBIL  | Bilancio d'esercizio | CE + SP + Rendiconto finanziario (indiretto) |

## Struttura repository

```
bdap-xbrl/
  docs/           documentazione
  abap/           sorgenti ABAP OO (DDIC, classi, report, OData, textpool, test)
  ui5/            SAPUI5 Freestyle Wizard
  testdata/       casi Laimburg e expected values
  artifacts/      output di generazione / log
```

## Stato ambiente

- **ADT/MCP:** non disponibile in questo workspace.
- Compilazione/attivazione SAP: **non eseguibile** qui.
- Verifica offline PREVBUD: sì (`npm test` in `testdata/engine`).

## Avvio verifica offline PREVBUD

```bash
cd testdata/engine
npm test
```

## Installazione su SAP

Vedi `docs/installation.md`.

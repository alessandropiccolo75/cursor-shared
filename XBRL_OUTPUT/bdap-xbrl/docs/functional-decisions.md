# Decisioni funzionali consolidate

Fonte: mandato Giuliano 14/12/2026. Solo decisioni confermate.

## PREVBUD

- Fonte: `ACDOCP` (RLDNR=`0L`, CATEGORY default=`10`, WBS pattern configurabile).
- Aggregazione per `RACCT`.
- Non sommare automaticamente più categorie: parametro multiplo utente.
- Categorie 31 e 32 escluse dal PREVBUD.
- Laimburg: BUKRS `LAIM`, WBS `LAIBD990001`, codice BDAP `227543112942993401`.
- Totali accettati: 2025 = `13371397.28`, 2026 = `15894644.97`.

## Mapping / segni

- Totali ricalcolati dalle foglie (non mantenuti a mano).
- Segni: non invertire indiscriminatamente; regole per concetto.
- Eccezione: conto `E240000200` → XBRL B10d (non B12 HC21). Non modificare HC21.

## Rettifiche

- Solo su foglie; motivazione obbligatoria; ricalcolo totali + controlli.
- Entro/oltre: default tutto entro; spostamento manuale a somma zero.

## Snapshot / comparativo N-1

- Alla finalizzazione: snapshot immutabile.
- N-1 letto da snapshot (non ricalcolato da SAP).
- Primo anno: import file BDAP precedente.

## Rendiconto finanziario

- Modulo separato; default Laimburg metodo A (differenza).
- Non inventare linkbase RF non verificato.
- Fondo svalutazione crediti non tra fondi passivo.

## Trasmissione BDAP

- Output: `.xbrl` + `.zip` + log controlli + snapshot.
- Upload portale: **manuale** (nessuna interfaccia automatica).

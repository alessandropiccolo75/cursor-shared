# Verifiche non eseguibili / aperte

Aggiornato: 14/12/2026 – workspace senza ADT/MCP.

## Non eseguibile in questo ambiente

| Voce | Motivo |
|------|--------|
| Compilazione/attivazione oggetti Z | Nessun sistema SAP collegato |
| Lettura live ACDOCP/ACDOCA | Nessun ADT/MCP |
| Collisioni nomi Z / DDIC | Metadati sistema non accessibili |
| Release S/4, RAP, Gateway, UI5 | Da verificare sul sistema target |
| API ZIP/XML native SAP | Da verificare sul sistema target |
| ATC / ABAP Unit on-system | Nessun runtime ABAP |
| Trasporti | Vietati senza autorizzazione |

## Aperte (mandato §16) – non inventate

- Secondo ente (RENDBIL, Excel, HC21, ACDOCP).
- RF: movimento TFR 192,07; quiescenza 102,25; incassi FI-AA; linkbase RF.
- Configurazioni altri enti: WBS, controllante, mapping, metodi RF.

## Verificabile offline (eseguito)

- Motore PREVBUD su expected Laimburg 2025/2026 (`testdata/engine`).
- Generazione XML PREVBUD e nome file `aaaa{codice}PREVBUD.xbrl`.

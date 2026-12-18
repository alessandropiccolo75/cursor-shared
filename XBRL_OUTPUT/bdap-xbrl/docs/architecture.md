# Architettura

## Decisione definitiva (mandato §3.1)

Backend **ABAP Object Oriented**.  
Motore contabile indipendente dall’interfaccia.

```
SAPGUI  ──┐
          ├──► ZCL_BDAP_XBRL (orchestratore)
SAPUI5 ───┘         │
                    ├── Reader ECC / S/4 (ACDOCP, ACDOCA, …)
                    ├── Mapping HC21 → XBRL
                    ├── Calcoli CE / SP / RF
                    ├── Rettifiche
                    ├── Controlli
                    ├── XML XBRL + ZIP
                    └── Snapshot / storico
```

- SAPGUI richiama direttamente il motore.
- SAPUI5 richiama lo stesso motore via OData.
- **Nessuna logica contabile** in controller UI5 o eventi GUI.

## Classi

| Classe | Ruolo |
|--------|--------|
| `ZCL_BDAP_XBRL` | Orchestratore elaborazione |
| `ZCL_BDAP_XBRL_READER` | Interfaccia lettura SAP |
| `ZCL_BDAP_XBRL_READER_S4` | Implementazione S/4 (ACDOCP/ACDOCA) |
| `ZCL_BDAP_XBRL_READER_ECC` | Implementazione ECC (adapter) |
| `ZCL_BDAP_XBRL_MAPPING` | Mapping HC21 / conti / segni |
| `ZCL_BDAP_XBRL_RF` | Rendiconto finanziario |
| `ZCL_BDAP_XBRL_ADJUST` | Rettifiche manuali |
| `ZCL_BDAP_XBRL_CHECK` | Controlli bloccanti |
| `ZCL_BDAP_XBRL_XML` | Generazione XBRL/ZIP |
| `ZCL_BDAP_XBRL_STORE` | Persistenza run/snapshot |

## Tabelle Z (logiche)

`ZBDAP_ENTE`, `ZBDAP_MAP`, `ZBDAP_RULE`, `ZBDAP_ADJUST`, `ZBDAP_RUN`, `ZBDAP_VALUE`, `ZBDAP_LOG`

Chiavi DDIC definitive da confermare in attivazione sul sistema.

## Limite ambiente corrente

Senza ADT non è possibile attivare oggetti né verificare collisioni di nomi Z.

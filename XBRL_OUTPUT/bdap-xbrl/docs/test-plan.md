# Piano di test

## PREVBUD – criteri di accettazione

| Caso | Expected |
|------|----------|
| Laimburg 2025 totale CE | 13371397.28 |
| Laimburg 2026 totale CE | 15894644.97 |
| Pareggio ricavi/costi | Totale VP = Totale costi |
| Nome file | `{anno}{codiceBdap18}PREVBUD.xbrl` |

## Offline

```bash
cd testdata/engine && npm test
```

## On-system (quando ADT disponibile)

1. ACDOCP LAIM / category 10 / WBS LAIBD990001.
2. Confronto foglie A1, A5, B6–B9e, B13, B14.
3. Generazione XBRL e confronto con file BDAP inviato.
4. Snapshot + ripresa bozza + finalizzazione.
5. Autorizzazioni ruoli consultazione/elaborazione/finalizzazione.

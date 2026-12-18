*"----------------------------------------------------------------------
*" Tabelle: ZBDAP_MAP – Mapping contabile HC21 / conto → XBRL
*" Stato: SORGENTE CREATO – non attivato (senza ADT)
*"----------------------------------------------------------------------
@EndUserText.label : 'BDAP XBRL - Mapping contabile'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zbdap_map {
  key mandt         : mandt not null;
  key map_id        : zbdap_map_id not null;
  key racct_from    : racct not null;
  bukrs             : bukrs;
  racct_to          : racct;
  hc21_node         : zbdap_hc21_node;
  xbrl_concept      : zbdap_xbrl_concept;
  xbrl_voce         : zbdap_xbrl_voce;
  sign_rule         : zbdap_sign_rule;
  period_type       : zbdap_period_type;
  priority          : int4;
  valid_from        : datum;
  valid_to          : datum;
  exception_flag    : abap_bool;
  exception_note    : zbdap_note;
}

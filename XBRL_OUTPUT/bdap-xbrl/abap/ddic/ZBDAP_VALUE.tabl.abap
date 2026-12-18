*"----------------------------------------------------------------------
*" Tabelle: ZBDAP_VALUE – Valori / snapshot
*"----------------------------------------------------------------------
@EndUserText.label : 'BDAP XBRL - Valori elaborazione'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #A
@AbapCatalog.dataMaintenance : #RESTRICTED
define table zbdap_value {
  key mandt         : mandt not null;
  key run_id        : zbdap_run_id not null;
  key line_id       : zbdap_line_id not null;
  xbrl_concept      : zbdap_xbrl_concept;
  xbrl_voce         : zbdap_xbrl_voce;
  context_id        : zbdap_context_id;
  period_type       : zbdap_period_type;
  amount_sap        : zbdap_amount;
  amount_adj        : zbdap_amount;
  amount_final      : zbdap_amount;
  amount_comp       : zbdap_amount;
  is_leaf           : abap_bool;
  is_total          : abap_bool;
  check_status      : zbdap_check_status;
  racct             : racct;
  sheet_id          : zbdap_sheet_id;
  seqnr             : zbdap_seqnr;
  parent_seq        : zbdap_seqnr;
  label             : zbdap_label;
}

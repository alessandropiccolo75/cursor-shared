*"----------------------------------------------------------------------
*" Tabelle: ZBDAP_RULE – Regole particolari per ente
*"----------------------------------------------------------------------
@EndUserText.label : 'BDAP XBRL - Regole ente'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zbdap_rule {
  key mandt      : mandt not null;
  key bukrs      : bukrs not null;
  key rule_id    : zbdap_rule_id not null;
  rule_type      : zbdap_rule_type;
  param_json     : zbdap_note_long;
  active         : abap_bool;
  valid_from     : datum;
  valid_to       : datum;
}

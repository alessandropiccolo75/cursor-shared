@EndUserText.label : 'BDAP XBRL - Formule rendiconto'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zbdap_rff {
  key mandt         : mandt not null;
  key bukrs         : bukrs not null;
  key rf_method     : zbdap_rf_method not null;
  key step_id       : zbdap_step_id not null;
  target_conc       : zbdap_xbrl_concept;
  formula           : zbdap_formula;
  sign_out          : zbdap_sign_rule;
}

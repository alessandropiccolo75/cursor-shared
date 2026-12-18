@EndUserText.label : 'BDAP XBRL - Configurazione globale'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zbdap_conf {
  key mandt       : mandt not null;
  key conf_id     : zbdap_conf_id not null;
  taxonomy_id     : zbdap_taxonomy_id;
  entry_point     : zbdap_entry_point;
  namespace       : zbdap_namespace;
  ns_prefix       : zbdap_ns_prefix;
  id_scheme       : zbdap_id_scheme;
  currency        : waers;
  unit_id         : zbdap_unit_id;
  decimals        : zbdap_decimals;
  omit_zero       : abap_bool;
  tolerance       : zbdap_amount;
  status_draft    : zbdap_run_status;
  status_final    : zbdap_run_status;
  ctx_prefix      : zbdap_ctx_part;
  inst_suffix     : zbdap_ctx_part;
  dur_suffix      : zbdap_ctx_part;
  year_start      : zbdap_mmdd;
  year_end        : zbdap_mmdd;
  reader_s4       : zbdap_reader_id;
  reader_ecc      : zbdap_reader_id;
  active_reader   : zbdap_reader_id;
  is_active       : abap_bool;
}

@EndUserText.label : 'BDAP XBRL - Tabella di decodifica'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zbdap_dec {
  key mandt    : mandt not null;
  key dec_type : zbdap_dec_type not null;
  key dec_key  : zbdap_dec_key not null;
  dec_val      : zbdap_dec_val;
  descr        : zbdap_note;
}

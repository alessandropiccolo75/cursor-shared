@EndUserText.label : 'BDAP XBRL - Catalogo voci gerarchiche'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zbdap_voce {
  key mandt         : mandt not null;
  key taxonomy_id   : zbdap_taxonomy_id not null;
  key doc_type      : zbdap_doc_type not null;
  key sheet_id      : zbdap_sheet_id not null;
  key seqnr         : zbdap_seqnr not null;
  parent_seq        : zbdap_seqnr;
  node_level        : zbdap_node_level;
  xbrl_concept      : zbdap_xbrl_concept;
  label_it          : zbdap_label;
  label_de          : zbdap_label;
  statement         : zbdap_statement;
  period_type       : zbdap_period_type;
  is_leaf           : abap_bool;
  is_total          : abap_bool;
}

@EndUserText.label : 'BDAP XBRL - Calculation linkbase'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zbdap_calc {
  key mandt         : mandt not null;
  key taxonomy_id   : zbdap_taxonomy_id not null;
  key statement     : zbdap_statement not null;
  key arc_id        : zbdap_arc_id not null;
  parent_conc       : zbdap_xbrl_concept;
  child_conc        : zbdap_xbrl_concept;
  weight            : zbdap_weight;
  arc_order         : zbdap_arc_order;
}

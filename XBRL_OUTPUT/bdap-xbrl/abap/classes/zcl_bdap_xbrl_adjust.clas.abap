*"----------------------------------------------------------------------
*" Class: ZCL_BDAP_XBRL_ADJUST
*" Rettifiche solo su foglie, motivazione obbligatoria
*"----------------------------------------------------------------------
CLASS zcl_bdap_xbrl_adjust DEFINITION
  PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS add_adjustment
      IMPORTING iv_run_id     TYPE zbdap_run_id
                iv_concept    TYPE zbdap_xbrl_concept
                iv_amount     TYPE zbdap_amount
                iv_adj_type   TYPE zbdap_adj_type
                iv_motivation TYPE zbdap_note
                it_lines      TYPE zcl_bdap_xbrl_mapping=>tt_mapped
      RAISING   zcx_bdap_xbrl.
ENDCLASS.

CLASS zcl_bdap_xbrl_adjust IMPLEMENTATION.
  METHOD add_adjustment.
    DATA lo_store TYPE REF TO zcl_bdap_xbrl_store.
    DATA ls TYPE zbdap_adjust.
    DATA lv_leaf TYPE abap_bool.

    IF iv_motivation IS INITIAL.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl EXPORTING textid = zcx_bdap_xbrl=>motivation_required.
    ENDIF.

    LOOP AT it_lines INTO DATA(ls_line) WHERE xbrl_concept = iv_concept.
      IF ls_line-is_leaf = abap_true.
        lv_leaf = abap_true.
      ENDIF.
      IF ls_line-is_total = abap_true.
        lv_leaf = abap_false.
        EXIT.
      ENDIF.
    ENDLOOP.
    IF lv_leaf = abap_false.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl EXPORTING textid = zcx_bdap_xbrl=>adjust_not_leaf.
    ENDIF.

    TRY.
        ls-adj_id = cl_system_uuid=>create_uuid_c32_static( ).
      CATCH cx_uuid_error.
        ls-adj_id = |{ sy-datum }{ sy-uzeit }|.
    ENDTRY.
    ls-run_id = iv_run_id.
    ls-xbrl_concept = iv_concept.
    ls-amount = iv_amount.
    ls-adj_type = iv_adj_type.
    ls-motivation = iv_motivation.
    ls-created_by = sy-uname.
    GET TIME STAMP FIELD ls-created_on.
    lo_store = NEW zcl_bdap_xbrl_store( ).
    lo_store->save_adjust( ls ).
  ENDMETHOD.
ENDCLASS.

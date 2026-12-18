*"----------------------------------------------------------------------
*" Class: ZCL_BDAP_XBRL_CHECK
*" Controlli da ZBDAP_CHK / ZBDAP_DEC / ZBDAP_CALC
*"----------------------------------------------------------------------
CLASS zcl_bdap_xbrl_check DEFINITION
  PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_log,
             check_code   TYPE zbdap_check_code,
             severity     TYPE zbdap_severity,
             blocking     TYPE abap_bool,
             message_text TYPE zbdap_note,
             xbrl_concept TYPE zbdap_xbrl_concept,
           END OF ty_log.
    TYPES tt_log TYPE STANDARD TABLE OF ty_log WITH DEFAULT KEY.

    METHODS run
      IMPORTING iv_doc_type  TYPE zbdap_doc_type
                it_lines     TYPE zcl_bdap_xbrl_mapping=>tt_mapped
                it_unmapped  TYPE zcl_bdap_xbrl_mapping=>tt_unmapped
                it_adjust    TYPE STANDARD TABLE
                iv_xml       TYPE string OPTIONAL
      EXPORTING et_log       TYPE tt_log
      RETURNING VALUE(rv_ok) TYPE abap_bool
      RAISING   zcx_bdap_xbrl.
  PRIVATE SECTION.
    METHODS amount_of
      IMPORTING it_lines TYPE zcl_bdap_xbrl_mapping=>tt_mapped
                iv_conc  TYPE zbdap_xbrl_concept
      RETURNING VALUE(rv_amt) TYPE zbdap_amount.
    METHODS append_log
      IMPORTING is_chk  TYPE zbdap_chk
                iv_text TYPE zbdap_note
                iv_conc TYPE zbdap_xbrl_concept OPTIONAL
      CHANGING  ct_log  TYPE tt_log.
ENDCLASS.

CLASS zcl_bdap_xbrl_check IMPLEMENTATION.

  METHOD run.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA ls_conf TYPE zbdap_conf.
    DATA lt_chk TYPE zcl_bdap_xbrl_cust=>tt_chk.
    DATA lt_calc TYPE zcl_bdap_xbrl_cust=>tt_calc.
    DATA lt_parent TYPE SORTED TABLE OF zbdap_xbrl_concept WITH UNIQUE KEY table_line.
    DATA lv_type TYPE zbdap_dec_val.
    DATA lv_parent TYPE zbdap_amount.
    DATA lv_sum TYPE zbdap_amount.
    DATA lv_scope TYPE zbdap_doc_scope.

    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    ls_conf = lo_cust->get_conf( ).
    lt_chk  = lo_cust->get_chk( ).
    lt_calc = lo_cust->get_calc( ls_conf-taxonomy_id ).
    rv_ok = abap_true.
    lv_scope = '*'.

    LOOP AT lt_chk INTO DATA(ls_chk).
      IF ls_chk-doc_scope <> lv_scope AND ls_chk-doc_scope <> iv_doc_type.
        CONTINUE.
      ENDIF.
      lv_type = lo_cust->get_dec( iv_type = 'CHK' iv_key = CONV zbdap_dec_key( ls_chk-chk_type ) ).

      CASE lv_type.
        WHEN 'CHK_UNMAPPED'.
          IF it_unmapped IS NOT INITIAL.
            append_log( EXPORTING is_chk = ls_chk iv_text = ls_chk-descr CHANGING ct_log = et_log ).
          ENDIF.
        WHEN 'CHK_CALC'.
          CLEAR lt_parent.
          LOOP AT lt_calc INTO DATA(ls_calc).
            INSERT ls_calc-parent_conc INTO TABLE lt_parent.
          ENDLOOP.
          LOOP AT lt_parent INTO DATA(lv_pconc).
            CLEAR lv_sum.
            LOOP AT lt_calc INTO ls_calc WHERE parent_conc = lv_pconc.
              lv_sum = lv_sum + amount_of( it_lines = it_lines iv_conc = ls_calc-child_conc ) * ls_calc-weight.
            ENDLOOP.
            lv_parent = amount_of( it_lines = it_lines iv_conc = lv_pconc ).
            IF abs( lv_parent - lv_sum ) > ls_conf-tolerance AND ( lv_parent <> 0 OR lv_sum <> 0 ).
              append_log( EXPORTING is_chk = ls_chk iv_text = ls_chk-descr iv_conc = lv_pconc CHANGING ct_log = et_log ).
            ENDIF.
          ENDLOOP.
        WHEN 'CHK_EQUAL'.
          IF abs( amount_of( it_lines = it_lines iv_conc = ls_chk-conc1 )
                - amount_of( it_lines = it_lines iv_conc = ls_chk-conc2 ) ) > ls_conf-tolerance.
            append_log( EXPORTING is_chk = ls_chk iv_text = ls_chk-descr CHANGING ct_log = et_log ).
          ENDIF.
        WHEN 'CHK_ZERO'.
          IF abs( amount_of( it_lines = it_lines iv_conc = ls_chk-conc1 ) ) > ls_conf-tolerance.
            append_log( EXPORTING is_chk = ls_chk iv_text = ls_chk-descr iv_conc = ls_chk-conc1 CHANGING ct_log = et_log ).
          ENDIF.
        WHEN 'CHK_CASH'.
          DATA(lv_ini) = amount_of( it_lines = it_lines iv_conc = ls_chk-conc1 ).
          DATA(lv_var) = amount_of( it_lines = it_lines iv_conc = ls_chk-conc2 ).
          DATA(lv_fin) = amount_of( it_lines = it_lines iv_conc = ls_chk-conc3 ).
          IF abs( lv_ini + lv_var - lv_fin ) > ls_conf-tolerance AND ( lv_ini <> 0 OR lv_fin <> 0 ).
            append_log( EXPORTING is_chk = ls_chk iv_text = ls_chk-descr CHANGING ct_log = et_log ).
          ENDIF.
        WHEN 'CHK_NONZERO'.
          IF abs( amount_of( it_lines = it_lines iv_conc = ls_chk-conc1 ) ) > ls_conf-tolerance.
            append_log( EXPORTING is_chk = ls_chk iv_text = ls_chk-descr iv_conc = ls_chk-conc1 CHANGING ct_log = et_log ).
          ENDIF.
        WHEN 'CHK_ADJUST'.
          IF it_adjust IS NOT INITIAL.
            append_log( EXPORTING is_chk = ls_chk iv_text = ls_chk-descr CHANGING ct_log = et_log ).
          ENDIF.
        WHEN 'CHK_XML'.
          IF iv_xml IS NOT INITIAL.
            IF iv_xml NS ls_conf-entry_point OR iv_xml NS ls_conf-id_scheme OR iv_xml NS ls_conf-namespace.
              append_log( EXPORTING is_chk = ls_chk iv_text = ls_chk-descr CHANGING ct_log = et_log ).
            ENDIF.
          ENDIF.
      ENDCASE.
    ENDLOOP.

    LOOP AT et_log INTO DATA(ls_log) WHERE blocking = abap_true.
      rv_ok = abap_false.
      EXIT.
    ENDLOOP.
  ENDMETHOD.

  METHOD amount_of.
    LOOP AT it_lines INTO DATA(ls) WHERE xbrl_concept = iv_conc.
      rv_amt = ls-amount_xbrl.
      EXIT.
    ENDLOOP.
  ENDMETHOD.

  METHOD append_log.
    APPEND VALUE #(
      check_code   = is_chk-check_code
      severity     = is_chk-severity
      blocking     = is_chk-blocking
      message_text = iv_text
      xbrl_concept = iv_conc
    ) TO ct_log.
  ENDMETHOD.

ENDCLASS.

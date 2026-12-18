*"----------------------------------------------------------------------
*" Class: ZCL_BDAP_XBRL_CALC
*" Totali da ZBDAP_CALC e catalogo ZBDAP_VOCE
*"----------------------------------------------------------------------
CLASS zcl_bdap_xbrl_calc DEFINITION
  PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS build_lines
      IMPORTING iv_bukrs    TYPE bukrs
                iv_datum    TYPE datum
                iv_doc_type TYPE zbdap_doc_type
                it_concepts TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt
                it_comp     TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt OPTIONAL
      RETURNING VALUE(rt_lines) TYPE zcl_bdap_xbrl_mapping=>tt_mapped
      RAISING   zcx_bdap_xbrl.

    METHODS rollup
      IMPORTING iv_taxonomy TYPE zbdap_taxonomy_id
                it_stmt     TYPE STANDARD TABLE OF zbdap_statement
      CHANGING  ct_concepts TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt
                ct_lines    TYPE zcl_bdap_xbrl_mapping=>tt_mapped
      RAISING   zcx_bdap_xbrl.

    METHODS apply_closure
      IMPORTING iv_bukrs TYPE bukrs
                iv_datum TYPE datum
      CHANGING  ct_concepts TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt
                ct_lines    TYPE zcl_bdap_xbrl_mapping=>tt_mapped
      RAISING   zcx_bdap_xbrl.

    METHODS sync_lines
      IMPORTING it_concepts TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt
      CHANGING  ct_lines    TYPE zcl_bdap_xbrl_mapping=>tt_mapped.
ENDCLASS.

CLASS zcl_bdap_xbrl_calc IMPLEMENTATION.

  METHOD build_lines.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA ls_conf TYPE zbdap_conf.
    DATA lt_voce TYPE zcl_bdap_xbrl_cust=>tt_voce.
    DATA ls_line TYPE zcl_bdap_xbrl_mapping=>ty_mapped_line.

    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    ls_conf = lo_cust->get_conf( ).
    lt_voce = lo_cust->get_voci( iv_taxonomy = ls_conf-taxonomy_id iv_doc_type = iv_doc_type ).

    LOOP AT lt_voce INTO DATA(ls_voce).
      CLEAR ls_line.
      ls_line-xbrl_concept = ls_voce-xbrl_concept.
      ls_line-sheet_id     = ls_voce-sheet_id.
      ls_line-seqnr        = ls_voce-seqnr.
      ls_line-parent_seq   = ls_voce-parent_seq.
      ls_line-node_level   = ls_voce-node_level.
      ls_line-is_leaf      = ls_voce-is_leaf.
      ls_line-is_total     = ls_voce-is_total.
      ls_line-period_type  = ls_voce-period_type.
      ls_line-statement    = ls_voce-statement.
      IF sy-langu = 'D' AND ls_voce-label_de IS NOT INITIAL.
        ls_line-label = ls_voce-label_de.
      ELSE.
        ls_line-label = ls_voce-label_it.
      ENDIF.
      IF ls_voce-xbrl_concept IS NOT INITIAL.
        READ TABLE it_concepts INTO DATA(ls_c) WITH TABLE KEY xbrl_concept = ls_voce-xbrl_concept.
        IF sy-subrc = 0.
          ls_line-amount_sap  = ls_c-amount.
          ls_line-amount_xbrl = ls_c-amount.
        ENDIF.
        READ TABLE it_comp INTO DATA(ls_p) WITH TABLE KEY xbrl_concept = ls_voce-xbrl_concept.
        IF sy-subrc = 0.
          ls_line-amount_comp = ls_p-amount.
        ENDIF.
      ENDIF.
      APPEND ls_line TO rt_lines.
    ENDLOOP.
  ENDMETHOD.

  METHOD rollup.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA lt_calc TYPE zcl_bdap_xbrl_cust=>tt_calc.
    DATA lv_sum TYPE zbdap_amount.
    DATA ls_conc TYPE zcl_bdap_xbrl_mapping=>ty_concept_amt.
    DATA lv_stmt TYPE zbdap_statement.
    DATA lv_pass TYPE i.

    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    lt_calc = lo_cust->get_calc( iv_taxonomy ).

    DO 25 TIMES.
      lv_pass = 0.
      LOOP AT lt_calc INTO DATA(ls_calc).
        READ TABLE it_stmt WITH KEY table_line = ls_calc-statement TRANSPORTING NO FIELDS.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        CLEAR lv_sum.
        LOOP AT lt_calc INTO DATA(ls_sib) WHERE parent_conc = ls_calc-parent_conc
                                            AND statement   = ls_calc-statement.
          READ TABLE ct_concepts INTO DATA(ls_ch) WITH TABLE KEY xbrl_concept = ls_sib-child_conc.
          IF sy-subrc = 0.
            lv_sum = lv_sum + ls_ch-amount * ls_sib-weight.
          ENDIF.
        ENDLOOP.
        READ TABLE ct_concepts ASSIGNING FIELD-SYMBOL(<ls_p>) WITH TABLE KEY xbrl_concept = ls_calc-parent_conc.
        IF sy-subrc = 0.
          IF <ls_p>-amount <> lv_sum.
            <ls_p>-amount = lv_sum.
            lv_pass = lv_pass + 1.
          ENDIF.
        ELSEIF lv_sum <> 0.
          ls_conc-xbrl_concept = ls_calc-parent_conc.
          ls_conc-amount = lv_sum.
          INSERT ls_conc INTO TABLE ct_concepts.
          lv_pass = lv_pass + 1.
        ENDIF.
      ENDLOOP.
      IF lv_pass = 0.
        EXIT.
      ENDIF.
    ENDDO.

    sync_lines( EXPORTING it_concepts = ct_concepts CHANGING ct_lines = ct_lines ).
  ENDMETHOD.

  METHOD apply_closure.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA lt_rule TYPE zcl_bdap_xbrl_cust=>tt_rule.
    DATA lv_type TYPE zbdap_dec_val.
    DATA lv_src TYPE zbdap_xbrl_concept.
    DATA lv_tgt TYPE zbdap_xbrl_concept.
    DATA lv_zero TYPE abap_bool.
    DATA lv_amt TYPE zbdap_amount.
    DATA ls_conc TYPE zcl_bdap_xbrl_mapping=>ty_concept_amt.

    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    lt_rule = lo_cust->get_rule( iv_bukrs = iv_bukrs iv_datum = iv_datum ).
    LOOP AT lt_rule INTO DATA(ls_rule).
      lv_type = lo_cust->get_dec( iv_type = 'RULE' iv_key = CONV zbdap_dec_key( ls_rule-rule_type ) ).
      IF lv_type <> 'RULE_CLOSE'.
        CONTINUE.
      ENDIF.
      FIND REGEX '"source":"([^"]+)"' IN ls_rule-param_json SUBMATCHES lv_src.
      FIND REGEX '"target":"([^"]+)"' IN ls_rule-param_json SUBMATCHES lv_tgt.
      FIND REGEX '"when_target_zero":"X"' IN ls_rule-param_json.
      lv_zero = xsdbool( sy-subrc = 0 ).
      IF lv_src IS INITIAL OR lv_tgt IS INITIAL.
        CONTINUE.
      ENDIF.
      READ TABLE ct_concepts INTO DATA(ls_t) WITH TABLE KEY xbrl_concept = lv_tgt.
      IF lv_zero = abap_true AND sy-subrc = 0 AND abs( ls_t-amount ) > lo_cust->get_conf( )-tolerance.
        CONTINUE.
      ENDIF.
      READ TABLE ct_concepts INTO DATA(ls_s) WITH TABLE KEY xbrl_concept = lv_src.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      lv_amt = ls_s-amount.
      READ TABLE ct_concepts ASSIGNING FIELD-SYMBOL(<ls_u>) WITH TABLE KEY xbrl_concept = lv_tgt.
      IF sy-subrc = 0.
        <ls_u>-amount = lv_amt.
      ELSE.
        ls_conc-xbrl_concept = lv_tgt.
        ls_conc-amount = lv_amt.
        INSERT ls_conc INTO TABLE ct_concepts.
      ENDIF.
    ENDLOOP.
    sync_lines( EXPORTING it_concepts = ct_concepts CHANGING ct_lines = ct_lines ).
  ENDMETHOD.

  METHOD sync_lines.
    LOOP AT ct_lines ASSIGNING FIELD-SYMBOL(<ls>).
      IF <ls>-xbrl_concept IS INITIAL.
        CONTINUE.
      ENDIF.
      READ TABLE it_concepts INTO DATA(ls_c) WITH TABLE KEY xbrl_concept = <ls>-xbrl_concept.
      IF sy-subrc = 0.
        <ls>-amount_xbrl = ls_c-amount + <ls>-amount_adj.
        IF <ls>-is_leaf = abap_true AND <ls>-amount_sap IS INITIAL.
          <ls>-amount_sap = ls_c-amount.
        ENDIF.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

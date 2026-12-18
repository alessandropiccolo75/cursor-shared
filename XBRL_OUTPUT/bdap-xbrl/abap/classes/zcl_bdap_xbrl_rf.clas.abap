*"----------------------------------------------------------------------
*" Class: ZCL_BDAP_XBRL_RF
*" Formule rendiconto da ZBDAP_RFF
*"----------------------------------------------------------------------
CLASS zcl_bdap_xbrl_rf DEFINITION
  PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS calculate
      IMPORTING iv_bukrs     TYPE bukrs
                iv_rf_method TYPE zbdap_rf_method
                it_curr      TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt
                it_prev      TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt
                it_acc       TYPE zif_bdap_xbrl_reader=>tt_account_amount
                it_acc_prev  TYPE zif_bdap_xbrl_reader=>tt_account_amount
      CHANGING  ct_concepts  TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt
      RAISING   zcx_bdap_xbrl.
  PRIVATE SECTION.
    DATA mt_curr TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt.
    DATA mt_prev TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt.
    DATA mt_acc TYPE zif_bdap_xbrl_reader=>tt_account_amount.
    DATA mt_acc_prev TYPE zif_bdap_xbrl_reader=>tt_account_amount.
    METHODS eval_formula
      IMPORTING iv_formula TYPE zbdap_formula
      RETURNING VALUE(rv_amount) TYPE zbdap_amount
      RAISING   zcx_bdap_xbrl.
    METHODS concept_amt
      IMPORTING it_tab TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt
                iv_conc TYPE zbdap_xbrl_concept
      RETURNING VALUE(rv_amt) TYPE zbdap_amount.
    METHODS account_amt
      IMPORTING it_tab TYPE zif_bdap_xbrl_reader=>tt_account_amount
                iv_acc TYPE racct
      RETURNING VALUE(rv_amt) TYPE zbdap_amount.
ENDCLASS.

CLASS zcl_bdap_xbrl_rf IMPLEMENTATION.

  METHOD calculate.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA lo_map TYPE REF TO zcl_bdap_xbrl_mapping.
    DATA lt_rff TYPE zcl_bdap_xbrl_cust=>tt_rff.
    DATA ls_conc TYPE zcl_bdap_xbrl_mapping=>ty_concept_amt.
    DATA lv_amt TYPE zbdap_amount.

    mt_curr = it_curr.
    mt_prev = it_prev.
    mt_acc = it_acc.
    mt_acc_prev = it_acc_prev.
    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    lo_map = NEW zcl_bdap_xbrl_mapping( ).
    lt_rff = lo_cust->get_rff( iv_bukrs = iv_bukrs iv_rf_method = iv_rf_method ).

    LOOP AT lt_rff INTO DATA(ls_rff).
      lv_amt = eval_formula( ls_rff-formula ).
      lv_amt = lo_map->apply_sign( iv_rule = ls_rff-sign_out iv_amount = lv_amt ).
      READ TABLE ct_concepts ASSIGNING FIELD-SYMBOL(<ls>) WITH TABLE KEY xbrl_concept = ls_rff-target_conc.
      IF sy-subrc = 0.
        <ls>-amount = lv_amt.
      ELSE.
        ls_conc-xbrl_concept = ls_rff-target_conc.
        ls_conc-amount = lv_amt.
        INSERT ls_conc INTO TABLE ct_concepts.
      ENDIF.
      " aggiorna base corrente per formule successive
      mt_curr = ct_concepts.
    ENDLOOP.
  ENDMETHOD.

  METHOD eval_formula.
    DATA lv_expr TYPE string.
    DATA lv_token TYPE string.
    DATA lv_rest TYPE string.
    DATA lv_sign TYPE i VALUE 1.
    DATA lv_num TYPE zbdap_amount.
    DATA lv_name TYPE string.

    lv_expr = iv_formula.
    CONDENSE lv_expr NO-GAPS.
    IF lv_expr IS INITIAL.
      RETURN.
    ENDIF.
    IF lv_expr(1) <> '-' AND lv_expr(1) <> '+'.
      lv_expr = |+{ lv_expr }|.
    ENDIF.

    WHILE lv_expr IS NOT INITIAL.
      IF lv_expr(1) = '-'.
        lv_sign = -1.
      ELSE.
        lv_sign = 1.
      ENDIF.
      lv_expr = lv_expr+1.
      FIND REGEX '^([^+-]+)' IN lv_expr SUBMATCHES lv_token.
      IF sy-subrc <> 0.
        EXIT.
      ENDIF.
      lv_expr = lv_expr+strlen( lv_token ).
      CLEAR lv_num.
      IF lv_token CS ':'.
        SPLIT lv_token AT ':' INTO DATA(lv_fn) lv_name.
        CASE lv_fn.
          WHEN 'CONCEPT'.
            lv_num = concept_amt( it_tab = mt_curr iv_conc = CONV zbdap_xbrl_concept( lv_name ) ).
          WHEN 'PREV'.
            lv_num = concept_amt( it_tab = mt_prev iv_conc = CONV zbdap_xbrl_concept( lv_name ) ).
          WHEN 'DELTA'.
            lv_num = concept_amt( it_tab = mt_curr iv_conc = CONV zbdap_xbrl_concept( lv_name ) )
                   - concept_amt( it_tab = mt_prev iv_conc = CONV zbdap_xbrl_concept( lv_name ) ).
          WHEN 'ACC'.
            lv_num = account_amt( it_tab = mt_acc iv_acc = CONV racct( lv_name ) ).
          WHEN 'PREVACC'.
            lv_num = account_amt( it_tab = mt_acc_prev iv_acc = CONV racct( lv_name ) ).
          WHEN OTHERS.
            RAISE EXCEPTION TYPE zcx_bdap_xbrl
              EXPORTING textid = zcx_bdap_xbrl=>cust_missing.
        ENDCASE.
      ELSE.
        lv_num = lv_token.
      ENDIF.
      rv_amount = rv_amount + lv_sign * lv_num.
    ENDWHILE.
  ENDMETHOD.

  METHOD concept_amt.
    READ TABLE it_tab INTO DATA(ls) WITH TABLE KEY xbrl_concept = iv_conc.
    IF sy-subrc = 0.
      rv_amt = ls-amount.
    ENDIF.
  ENDMETHOD.

  METHOD account_amt.
    READ TABLE it_tab INTO DATA(ls) WITH KEY racct = iv_acc.
    IF sy-subrc = 0.
      rv_amt = ls-amount.
    ENDIF.
  ENDMETHOD.

ENDCLASS.

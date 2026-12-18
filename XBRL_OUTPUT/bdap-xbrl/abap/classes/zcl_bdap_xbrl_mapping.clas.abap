*"----------------------------------------------------------------------
*" Class: ZCL_BDAP_XBRL_MAPPING
*" Mapping e segni solo da ZBDAP_MAP e ZBDAP_DEC
*"----------------------------------------------------------------------
CLASS zcl_bdap_xbrl_mapping DEFINITION
  PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_mapped_line,
             racct        TYPE racct,
             xbrl_voce    TYPE zbdap_xbrl_voce,
             xbrl_concept TYPE zbdap_xbrl_concept,
             amount_sap   TYPE zbdap_amount,
             amount_adj   TYPE zbdap_amount,
             amount_xbrl  TYPE zbdap_amount,
             amount_comp  TYPE zbdap_amount,
             is_leaf      TYPE abap_bool,
             is_total     TYPE abap_bool,
             sheet_id     TYPE zbdap_sheet_id,
             seqnr        TYPE zbdap_seqnr,
             parent_seq   TYPE zbdap_seqnr,
             node_level   TYPE zbdap_node_level,
             label        TYPE zbdap_label,
             period_type  TYPE zbdap_period_type,
             statement    TYPE zbdap_statement,
             check_status TYPE zbdap_check_status,
           END OF ty_mapped_line.
    TYPES tt_mapped TYPE STANDARD TABLE OF ty_mapped_line WITH DEFAULT KEY.
    TYPES: BEGIN OF ty_unmapped,
             racct  TYPE racct,
             amount TYPE zbdap_amount,
           END OF ty_unmapped.
    TYPES tt_unmapped TYPE STANDARD TABLE OF ty_unmapped WITH DEFAULT KEY.
    TYPES: BEGIN OF ty_concept_amt,
             xbrl_concept TYPE zbdap_xbrl_concept,
             amount       TYPE zbdap_amount,
           END OF ty_concept_amt.
    TYPES tt_concept_amt TYPE HASHED TABLE OF ty_concept_amt WITH UNIQUE KEY xbrl_concept.

    METHODS map_accounts
      IMPORTING iv_bukrs    TYPE bukrs
                iv_datum    TYPE datum
                it_amounts  TYPE zif_bdap_xbrl_reader=>tt_account_amount
      EXPORTING et_unmapped TYPE tt_unmapped
                et_concepts TYPE tt_concept_amt
      RETURNING VALUE(rt_mapped) TYPE tt_mapped
      RAISING   zcx_bdap_xbrl.

    METHODS apply_sign
      IMPORTING iv_rule   TYPE zbdap_sign_rule
                iv_amount TYPE zbdap_amount
      RETURNING VALUE(rv_amount) TYPE zbdap_amount
      RAISING   zcx_bdap_xbrl.
ENDCLASS.

CLASS zcl_bdap_xbrl_mapping IMPLEMENTATION.

  METHOD map_accounts.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA lt_map TYPE zcl_bdap_xbrl_cust=>tt_map.
    DATA ls_hit TYPE zbdap_map.
    DATA lv_found TYPE abap_bool.
    DATA lv_tol TYPE zbdap_amount.
    DATA ls_conf TYPE zbdap_conf.
    DATA ls_conc TYPE ty_concept_amt.

    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    lt_map  = lo_cust->get_map( iv_bukrs = iv_bukrs iv_datum = iv_datum ).
    ls_conf = lo_cust->get_conf( ).
    lv_tol  = ls_conf-tolerance.

    LOOP AT it_amounts INTO DATA(ls_amt).
      CLEAR: ls_hit, lv_found.
      LOOP AT lt_map INTO DATA(ls_map).
        IF ls_map-racct_to IS INITIAL.
          IF ls_map-racct_from = ls_amt-racct.
            ls_hit = ls_map.
            lv_found = abap_true.
            EXIT.
          ENDIF.
        ELSEIF ls_amt-racct >= ls_map-racct_from AND ls_amt-racct <= ls_map-racct_to.
          ls_hit = ls_map.
          lv_found = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.

      IF lv_found = abap_false.
        IF abs( ls_amt-amount ) >= lv_tol.
          APPEND VALUE #( racct = ls_amt-racct amount = ls_amt-amount ) TO et_unmapped.
        ENDIF.
        CONTINUE.
      ENDIF.

      DATA(lv_xbrl) = apply_sign( iv_rule = ls_hit-sign_rule iv_amount = ls_amt-amount ).
      APPEND VALUE #(
        racct        = ls_amt-racct
        xbrl_concept = ls_hit-xbrl_concept
        xbrl_voce    = ls_hit-xbrl_voce
        amount_sap   = ls_amt-amount
        amount_xbrl  = lv_xbrl
        is_leaf      = abap_true
        period_type  = ls_hit-period_type
      ) TO rt_mapped.

      READ TABLE et_concepts ASSIGNING FIELD-SYMBOL(<ls_c>) WITH TABLE KEY xbrl_concept = ls_hit-xbrl_concept.
      IF sy-subrc = 0.
        <ls_c>-amount = <ls_c>-amount + lv_xbrl.
      ELSE.
        ls_conc-xbrl_concept = ls_hit-xbrl_concept.
        ls_conc-amount = lv_xbrl.
        INSERT ls_conc INTO TABLE et_concepts.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD apply_sign.
    DATA lo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA lv_act TYPE zbdap_dec_val.
    lo_cust = NEW zcl_bdap_xbrl_cust( ).
    lv_act = lo_cust->get_dec( iv_type = 'SIGN' iv_key = CONV zbdap_dec_key( iv_rule ) ).
    CASE lv_act.
      WHEN 'SIGN_NEGATE'.
        rv_amount = iv_amount * -1.
      WHEN 'SIGN_ABS'.
        rv_amount = abs( iv_amount ).
      WHEN 'SIGN_KEEP'.
        rv_amount = iv_amount.
      WHEN OTHERS.
        RAISE EXCEPTION TYPE zcx_bdap_xbrl
          EXPORTING textid = zcx_bdap_xbrl=>cust_missing.
    ENDCASE.
  ENDMETHOD.

ENDCLASS.

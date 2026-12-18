*"----------------------------------------------------------------------
*" Class: ZCL_BDAP_XBRL
*" Orchestratore: nessuna costante di business, solo customizing
*"----------------------------------------------------------------------
CLASS zcl_bdap_xbrl DEFINITION
  PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_create_params,
             bukrs      TYPE bukrs,
             gjahr      TYPE gjahr,
             doc_type   TYPE zbdap_doc_type,
             categories TYPE zbdap_category_list,
             wbs        TYPE ps_posid,
             rf_method  TYPE zbdap_rf_method,
             simulation TYPE abap_bool,
           END OF ty_create_params.

    METHODS create_run
      IMPORTING is_params TYPE ty_create_params
      RETURNING VALUE(rv_run_id) TYPE zbdap_run_id
      RAISING   zcx_bdap_xbrl.

    METHODS open_run
      IMPORTING iv_run_id TYPE zbdap_run_id
      RAISING   zcx_bdap_xbrl.

    METHODS extract_and_map
      RAISING zcx_bdap_xbrl.

    METHODS recalculate
      RAISING zcx_bdap_xbrl.

    METHODS add_adjustment
      IMPORTING iv_concept    TYPE zbdap_xbrl_concept
                iv_amount     TYPE zbdap_amount
                iv_motivation TYPE zbdap_note
      RAISING   zcx_bdap_xbrl.

    METHODS run_checks
      EXPORTING et_log TYPE zcl_bdap_xbrl_check=>tt_log
      RETURNING VALUE(rv_ok) TYPE abap_bool
      RAISING   zcx_bdap_xbrl.

    METHODS finalize
      EXPORTING ev_filename TYPE zbdap_filename
                ev_xml      TYPE string
                ev_zip      TYPE xstring
      RAISING   zcx_bdap_xbrl.

    METHODS get_lines
      RETURNING VALUE(rt_lines) TYPE zcl_bdap_xbrl_mapping=>tt_mapped.

    METHODS get_accounts
      RETURNING VALUE(rt_acc) TYPE zcl_bdap_xbrl_mapping=>tt_mapped.

    METHODS get_run
      RETURNING VALUE(rs_run) TYPE zbdap_run.

    METHODS save_draft
      RAISING zcx_bdap_xbrl.

  PRIVATE SECTION.
    DATA mv_run_id TYPE zbdap_run_id.
    DATA ms_run TYPE zbdap_run.
    DATA ms_ente TYPE zbdap_ente.
    DATA ms_conf TYPE zbdap_conf.
    DATA ms_doc TYPE zbdap_doc.
    DATA mo_reader TYPE REF TO zif_bdap_xbrl_reader.
    DATA mo_mapping TYPE REF TO zcl_bdap_xbrl_mapping.
    DATA mo_calc TYPE REF TO zcl_bdap_xbrl_calc.
    DATA mo_rf TYPE REF TO zcl_bdap_xbrl_rf.
    DATA mo_check TYPE REF TO zcl_bdap_xbrl_check.
    DATA mo_xml TYPE REF TO zcl_bdap_xbrl_xml.
    DATA mo_store TYPE REF TO zcl_bdap_xbrl_store.
    DATA mo_adjust TYPE REF TO zcl_bdap_xbrl_adjust.
    DATA mo_cust TYPE REF TO zcl_bdap_xbrl_cust.
    DATA mt_lines TYPE zcl_bdap_xbrl_mapping=>tt_mapped.
    DATA mt_accounts TYPE zcl_bdap_xbrl_mapping=>tt_mapped.
    DATA mt_unmapped TYPE zcl_bdap_xbrl_mapping=>tt_unmapped.
    DATA mt_concepts TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt.
    DATA mt_prev TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt.
    DATA mt_comp TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt.
    DATA mt_raw TYPE zif_bdap_xbrl_reader=>tt_account_amount.
    DATA mt_raw_prev TYPE zif_bdap_xbrl_reader=>tt_account_amount.
    DATA mt_adjust TYPE STANDARD TABLE OF zbdap_adjust WITH DEFAULT KEY.
    DATA mt_stmt TYPE STANDARD TABLE OF zbdap_statement WITH DEFAULT KEY.
    DATA mv_datum TYPE datum.

    METHODS ensure_objects
      RAISING zcx_bdap_xbrl.
    METHODS create_reader
      RAISING zcx_bdap_xbrl.
    METHODS apply_adjustments.
    METHODS collect_statements
      RAISING zcx_bdap_xbrl.
    METHODS year_end
      IMPORTING iv_gjahr TYPE gjahr
      RETURNING VALUE(rv_datum) TYPE datum.
ENDCLASS.

CLASS zcl_bdap_xbrl IMPLEMENTATION.

  METHOD year_end.
    rv_datum = |{ iv_gjahr }{ ms_conf-year_end }|.
  ENDMETHOD.

  METHOD ensure_objects.
    mo_cust    = NEW zcl_bdap_xbrl_cust( ).
    mo_mapping = NEW zcl_bdap_xbrl_mapping( ).
    mo_calc    = NEW zcl_bdap_xbrl_calc( ).
    mo_rf      = NEW zcl_bdap_xbrl_rf( ).
    mo_check   = NEW zcl_bdap_xbrl_check( ).
    mo_xml     = NEW zcl_bdap_xbrl_xml( ).
    mo_store   = NEW zcl_bdap_xbrl_store( ).
    mo_adjust  = NEW zcl_bdap_xbrl_adjust( ).
    ms_conf    = mo_cust->get_conf( ).
  ENDMETHOD.

  METHOD create_reader.
    DATA lv_reader TYPE zbdap_dec_val.
    lv_reader = mo_cust->get_dec( iv_type = 'READER' iv_key = CONV zbdap_dec_key( ms_conf-active_reader ) ).
    CASE lv_reader.
      WHEN 'READ_ECC'.
        mo_reader = NEW zcl_bdap_xbrl_reader_ecc( ).
      WHEN OTHERS.
        mo_reader = NEW zcl_bdap_xbrl_reader_s4( ).
    ENDCASE.
  ENDMETHOD.

  METHOD create_run.
    ensure_objects( ).
    mv_datum = year_end( is_params-gjahr ).
    ms_ente = mo_cust->get_ente( iv_bukrs = is_params-bukrs iv_datum = mv_datum ).
    ms_doc  = mo_cust->get_doc( is_params-doc_type ).
    create_reader( ).

    ms_run = VALUE #(
      bukrs       = is_params-bukrs
      gjahr       = is_params-gjahr
      doc_type    = is_params-doc_type
      status      = ms_conf-status_draft
      taxonomy_id = ms_ente-taxonomy_id
      codice_bdap = ms_ente-codice_bdap
      categories  = COND #( WHEN is_params-categories IS NOT INITIAL THEN is_params-categories ELSE ms_ente-category_default )
      wbs_pattern = COND #( WHEN is_params-wbs IS NOT INITIAL THEN is_params-wbs ELSE ms_ente-wbs_pattern )
      rf_method   = COND #( WHEN is_params-rf_method IS NOT INITIAL THEN is_params-rf_method ELSE ms_ente-rf_method )
      created_by  = sy-uname ).

    mv_run_id = mo_store->create_run( ms_run ).
    ms_run-run_id = mv_run_id.
    rv_run_id = mv_run_id.
  ENDMETHOD.

  METHOD open_run.
    ensure_objects( ).
    ms_run = mo_store->read_run( iv_run_id ).
    mv_run_id = iv_run_id.
    mv_datum = year_end( ms_run-gjahr ).
    ms_ente = mo_cust->get_ente( iv_bukrs = ms_run-bukrs iv_datum = mv_datum ).
    ms_doc  = mo_cust->get_doc( ms_run-doc_type ).
    create_reader( ).
    mt_lines = mo_store->read_values( mv_run_id ).
    mt_adjust = mo_store->read_adjust( mv_run_id ).
  ENDMETHOD.

  METHOD collect_statements.
    DATA lt_voce TYPE zcl_bdap_xbrl_cust=>tt_voce.
    lt_voce = mo_cust->get_voci( iv_taxonomy = ms_conf-taxonomy_id iv_doc_type = ms_run-doc_type ).
    CLEAR mt_stmt.
    LOOP AT lt_voce INTO DATA(ls_voce).
      READ TABLE mt_stmt WITH KEY table_line = ls_voce-statement TRANSPORTING NO FIELDS.
      IF sy-subrc <> 0 AND ls_voce-statement IS NOT INITIAL.
        APPEND ls_voce-statement TO mt_stmt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD extract_and_map.
    DATA ls_params TYPE zif_bdap_xbrl_reader=>ty_read_params.
    DATA lt_prev_acc TYPE zif_bdap_xbrl_reader=>tt_account_amount.
    DATA lt_prev_map TYPE zcl_bdap_xbrl_mapping=>tt_mapped.
    DATA lt_prev_unmap TYPE zcl_bdap_xbrl_mapping=>tt_unmapped.

    IF ms_run-status = ms_conf-status_final.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl EXPORTING textid = zcx_bdap_xbrl=>run_final.
    ENDIF.

    ls_params = VALUE #(
      bukrs      = ms_run-bukrs
      gjahr      = ms_run-gjahr
      doc_type   = ms_run-doc_type
      rldnr      = ms_ente-rldnr_default
      categories = ms_run-categories
      wbs        = ms_run-wbs_pattern
      reader_id  = ms_conf-active_reader ).

    mt_raw = mo_reader->read_balances( ls_params ).
    CLEAR: mt_unmapped, mt_concepts.
    mt_accounts = mo_mapping->map_accounts(
      EXPORTING iv_bukrs = ms_run-bukrs iv_datum = mv_datum it_amounts = mt_raw
      IMPORTING et_unmapped = mt_unmapped et_concepts = mt_concepts ).

    ls_params-gjahr = ms_run-gjahr - 1.
    TRY.
        mt_raw_prev = mo_reader->read_balances( ls_params ).
        lt_prev_map = mo_mapping->map_accounts(
          EXPORTING iv_bukrs = ms_run-bukrs iv_datum = year_end( ls_params-gjahr ) it_amounts = mt_raw_prev
          IMPORTING et_unmapped = lt_prev_unmap et_concepts = mt_prev ).
      CATCH zcx_bdap_xbrl.
        CLEAR: mt_raw_prev, mt_prev.
    ENDTRY.

    mt_comp = mo_store->read_prev_final(
      iv_bukrs = ms_run-bukrs iv_gjahr = ms_run-gjahr iv_doc_type = ms_run-doc_type ).

    collect_statements( ).
    recalculate( ).
  ENDMETHOD.

  METHOD apply_adjustments.
    LOOP AT mt_adjust INTO DATA(ls_adj).
      LOOP AT mt_concepts ASSIGNING FIELD-SYMBOL(<ls_c>) WHERE xbrl_concept = ls_adj-xbrl_concept.
        <ls_c>-amount = <ls_c>-amount + ls_adj-amount.
      ENDLOOP.
      IF sy-subrc <> 0.
        INSERT VALUE #( xbrl_concept = ls_adj-xbrl_concept amount = ls_adj-amount ) INTO TABLE mt_concepts.
      ENDIF.
      LOOP AT mt_lines ASSIGNING FIELD-SYMBOL(<ls_l>) WHERE xbrl_concept = ls_adj-xbrl_concept.
        <ls_l>-amount_adj = <ls_l>-amount_adj + ls_adj-amount.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD recalculate.
    DATA lt_base TYPE zcl_bdap_xbrl_mapping=>tt_concept_amt.
    lt_base = mt_concepts.
    mt_lines = mo_calc->build_lines(
      iv_bukrs = ms_run-bukrs
      iv_datum = mv_datum
      iv_doc_type = ms_run-doc_type
      it_concepts = lt_base
      it_comp = mt_comp ).
    apply_adjustments( ).
    mo_calc->rollup(
      EXPORTING iv_taxonomy = ms_conf-taxonomy_id it_stmt = mt_stmt
      CHANGING  ct_concepts = mt_concepts ct_lines = mt_lines ).
    mo_calc->apply_closure(
      EXPORTING iv_bukrs = ms_run-bukrs iv_datum = mv_datum
      CHANGING  ct_concepts = mt_concepts ct_lines = mt_lines ).
    mo_calc->rollup(
      EXPORTING iv_taxonomy = ms_conf-taxonomy_id it_stmt = mt_stmt
      CHANGING  ct_concepts = mt_concepts ct_lines = mt_lines ).

    IF ms_doc-has_rf = abap_true.
      " rollup previous year concepts for delta formulas
      IF mt_prev IS NOT INITIAL.
        DATA lt_dummy TYPE zcl_bdap_xbrl_mapping=>tt_mapped.
        mo_calc->rollup(
          EXPORTING iv_taxonomy = ms_conf-taxonomy_id it_stmt = mt_stmt
          CHANGING  ct_concepts = mt_prev ct_lines = lt_dummy ).
      ENDIF.
      mo_rf->calculate(
        EXPORTING iv_bukrs = ms_run-bukrs
                  iv_rf_method = ms_run-rf_method
                  it_curr = mt_concepts
                  it_prev = mt_prev
                  it_acc = mt_raw
                  it_acc_prev = mt_raw_prev
        CHANGING  ct_concepts = mt_concepts ).
      mo_calc->rollup(
        EXPORTING iv_taxonomy = ms_conf-taxonomy_id it_stmt = mt_stmt
        CHANGING  ct_concepts = mt_concepts ct_lines = mt_lines ).
    ENDIF.

    mo_store->save_values( iv_run_id = mv_run_id it_lines = mt_lines ).
  ENDMETHOD.

  METHOD add_adjustment.
    mt_adjust = mo_store->read_adjust( mv_run_id ).
    mo_adjust->add_adjustment(
      iv_run_id = mv_run_id
      iv_concept = iv_concept
      iv_amount = iv_amount
      iv_adj_type = CONV zbdap_adj_type( mo_cust->get_dec( iv_type = 'ADJTYPE' iv_key = 'LEAF' ) )
      iv_motivation = iv_motivation
      it_lines = mt_lines ).
    mt_adjust = mo_store->read_adjust( mv_run_id ).
    " riparte dai concetti originali: extract già fatto, ricalcolo completo
    CLEAR mt_concepts.
    LOOP AT mt_accounts INTO DATA(ls_acc).
      READ TABLE mt_concepts ASSIGNING FIELD-SYMBOL(<ls>) WITH TABLE KEY xbrl_concept = ls_acc-xbrl_concept.
      IF sy-subrc = 0.
        <ls>-amount = <ls>-amount + ls_acc-amount_xbrl.
      ELSE.
        INSERT VALUE #( xbrl_concept = ls_acc-xbrl_concept amount = ls_acc-amount_xbrl ) INTO TABLE mt_concepts.
      ENDIF.
    ENDLOOP.
    recalculate( ).
  ENDMETHOD.

  METHOD run_checks.
    rv_ok = mo_check->run(
      EXPORTING iv_doc_type = ms_run-doc_type
                it_lines = mt_lines
                it_unmapped = mt_unmapped
                it_adjust = mt_adjust
      IMPORTING et_log = et_log ).
    mo_store->save_log( iv_run_id = mv_run_id it_log = et_log ).
  ENDMETHOD.

  METHOD save_draft.
    mo_store->save_values( iv_run_id = mv_run_id it_lines = mt_lines ).
  ENDMETHOD.

  METHOD finalize.
    DATA lt_log TYPE zcl_bdap_xbrl_check=>tt_log.
    DATA lt_facts TYPE zcl_bdap_xbrl_xml=>tt_fact.
    DATA lv_ok TYPE abap_bool.
    DATA lv_prev TYPE gjahr.

    IF ms_run-status = ms_conf-status_final.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl EXPORTING textid = zcx_bdap_xbrl=>run_final.
    ENDIF.

    lv_ok = run_checks( IMPORTING et_log = lt_log ).
    IF lv_ok = abap_false.
      RAISE EXCEPTION TYPE zcx_bdap_xbrl EXPORTING textid = zcx_bdap_xbrl=>checks_failed.
    ENDIF.

    mo_store->lock_run( mv_run_id ).
    lv_prev = ms_run-gjahr - 1.

    LOOP AT mt_lines INTO DATA(ls_line).
      IF ls_line-xbrl_concept IS INITIAL.
        CONTINUE.
      ENDIF.
      APPEND VALUE #(
        concept = ls_line-xbrl_concept
        context_id = mo_xml->context_id( iv_gjahr = ms_run-gjahr iv_period = ls_line-period_type )
        amount = ls_line-amount_xbrl ) TO lt_facts.
      IF ls_line-amount_comp IS NOT INITIAL.
        APPEND VALUE #(
          concept = ls_line-xbrl_concept
          context_id = mo_xml->context_id( iv_gjahr = lv_prev iv_period = ls_line-period_type )
          amount = ls_line-amount_comp ) TO lt_facts.
      ENDIF.
    ENDLOOP.

    ev_xml = mo_xml->build_xbrl( iv_codice = ms_run-codice_bdap iv_gjahr = ms_run-gjahr it_facts = lt_facts ).
    lv_ok = mo_check->run(
      EXPORTING iv_doc_type = ms_run-doc_type it_lines = mt_lines it_unmapped = mt_unmapped
                it_adjust = mt_adjust iv_xml = ev_xml
      IMPORTING et_log = lt_log ).
    ev_filename = mo_xml->build_filename( iv_gjahr = ms_run-gjahr iv_codice = ms_run-codice_bdap iv_suffix = ms_doc-file_suffix ).
    ev_zip = mo_xml->build_zip( iv_xml = ev_xml iv_filename = ev_filename ).
    mo_store->finalize_run( iv_run_id = mv_run_id iv_filename = ev_filename iv_xml = ev_xml ).
    ms_run-status = ms_conf-status_final.
  ENDMETHOD.

  METHOD get_lines.
    rt_lines = mt_lines.
  ENDMETHOD.

  METHOD get_accounts.
    rt_acc = mt_accounts.
  ENDMETHOD.

  METHOD get_run.
    rs_run = ms_run.
  ENDMETHOD.

ENDCLASS.

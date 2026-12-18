*"----------------------------------------------------------------------
*" Report: ZBDAP_XBRL_GUI
*" GUI gerarchica BDAP: nessuna logica contabile, solo ZCL_BDAP_XBRL
*"----------------------------------------------------------------------
REPORT zbdap_xbrl_gui.

PARAMETERS:
  p_bukrs TYPE bukrs OBLIGATORY,
  p_gjahr TYPE gjahr OBLIGATORY,
  p_dtype TYPE zbdap_doc_type OBLIGATORY,
  p_cat   TYPE zbdap_category_list,
  p_wbs   TYPE ps_posid,
  p_rf    TYPE zbdap_rf_method,
  p_sim   AS CHECKBOX DEFAULT 'X',
  p_run   TYPE zbdap_run_id.

DATA go_app TYPE REF TO zcl_bdap_xbrl.
DATA gt_lines TYPE zcl_bdap_xbrl_mapping=>tt_mapped.
DATA gt_acc TYPE zcl_bdap_xbrl_mapping=>tt_mapped.
DATA go_tree TYPE REF TO cl_salv_tree.

CLASS lcl_gui DEFINITION.
  PUBLIC SECTION.
    CLASS-METHODS on_user_command FOR EVENT added_function OF cl_salv_events_tree
      IMPORTING e_salv_function.
    CLASS-METHODS on_double_click FOR EVENT double_click OF cl_salv_events_tree
      IMPORTING node_key.
ENDCLASS.

CLASS lcl_gui IMPLEMENTATION.
  METHOD on_user_command.
    DATA lv_conc TYPE zbdap_xbrl_concept.
    DATA lv_amt TYPE zbdap_amount.
    DATA lv_mot TYPE zbdap_note.
    DATA lv_file TYPE zbdap_filename.
    DATA lv_xml TYPE string.
    DATA lv_zip TYPE xstring.
    DATA lt_log TYPE zcl_bdap_xbrl_check=>tt_log.
    DATA lv_ok TYPE abap_bool.

    TRY.
        CASE e_salv_function.
          WHEN 'RECALC'.
            go_app->recalculate( ).
          WHEN 'CHECK'.
            lv_ok = go_app->run_checks( IMPORTING et_log = lt_log ).
            IF lv_ok = abap_true.
              MESSAGE s011(zbdap_xbrl) WITH go_app->get_run( )-run_id.
            ELSE.
              MESSAGE s003(zbdap_xbrl) DISPLAY LIKE 'E'.
            ENDIF.
          WHEN 'ADJUST'.
            CALL FUNCTION 'POPUP_TO_GET_VALUE'
              EXPORTING fieldname = 'XBRL_CONCEPT' tabname = 'ZBDAP_VALUE' titel = 'Concetto foglia'
              IMPORTING value = lv_conc.
            CALL FUNCTION 'POPUP_TO_GET_VALUE'
              EXPORTING fieldname = 'AMOUNT_ADJ' tabname = 'ZBDAP_VALUE' titel = 'Importo rettifica'
              IMPORTING value = lv_amt.
            CALL FUNCTION 'POPUP_TO_GET_VALUE'
              EXPORTING fieldname = 'MOTIVATION' tabname = 'ZBDAP_ADJUST' titel = 'Motivazione'
              IMPORTING value = lv_mot.
            go_app->add_adjustment( iv_concept = lv_conc iv_amount = lv_amt iv_motivation = lv_mot ).
          WHEN 'SAVE'.
            go_app->save_draft( ).
            MESSAGE s011(zbdap_xbrl) WITH go_app->get_run( )-run_id.
          WHEN 'FINAL'.
            go_app->finalize( IMPORTING ev_filename = lv_file ev_xml = lv_xml ev_zip = lv_zip ).
            MESSAGE s010(zbdap_xbrl) WITH lv_file.
          WHEN 'DOWN'.
            go_app->finalize( IMPORTING ev_filename = lv_file ev_xml = lv_xml ev_zip = lv_zip ).
            DATA lt_bin TYPE solix_tab.
            DATA lv_size TYPE i.
            CALL FUNCTION 'SCMS_XSTRING_TO_BINARY'
              EXPORTING buffer = lv_zip
              IMPORTING output_length = lv_size
              TABLES binary_tab = lt_bin.
            cl_gui_frontend_services=>gui_download(
              EXPORTING filename = CONV string( lv_file ) && |.zip|
                        filetype = 'BIN'
                        bin_filesize = lv_size
              CHANGING  data_tab = lt_bin ).
        ENDCASE.
        gt_lines = go_app->get_lines( ).
      CATCH zcx_bdap_xbrl INTO DATA(lx).
        MESSAGE lx TYPE 'S' DISPLAY LIKE 'E'.
    ENDTRY.
  ENDMETHOD.

  METHOD on_double_click.
    DATA lv_text TYPE string.
    LOOP AT gt_acc INTO DATA(ls) WHERE xbrl_concept IS NOT INITIAL.
      " drill-down conti della voce selezionata: elenco sintetico
      lv_text = lv_text && |{ ls-racct } { ls-amount_xbrl } |.
      IF strlen( lv_text ) > 200.
        EXIT.
      ENDIF.
    ENDLOOP.
    MESSAGE lv_text TYPE 'I'.
  ENDMETHOD.
ENDCLASS.

START-OF-SELECTION.
  go_app = NEW zcl_bdap_xbrl( ).
  TRY.
      IF p_run IS NOT INITIAL.
        go_app->open_run( p_run ).
      ELSE.
        go_app->create_run( VALUE #(
          bukrs = p_bukrs gjahr = p_gjahr doc_type = p_dtype
          categories = p_cat wbs = p_wbs rf_method = p_rf simulation = p_sim ) ).
      ENDIF.
      go_app->extract_and_map( ).
      go_app->run_checks( ).
      gt_lines = go_app->get_lines( ).
      gt_acc = go_app->get_accounts( ).

      DATA gt_empty TYPE zcl_bdap_xbrl_mapping=>tt_mapped.
      cl_salv_tree=>factory(
        IMPORTING r_salv_tree = go_tree
        CHANGING  t_table     = gt_empty ).

      DATA(lo_nodes) = go_tree->get_nodes( ).
      DATA lv_parent TYPE salv_de_node_key.
      DATA lt_key TYPE HASHED TABLE OF salv_de_node_key WITH UNIQUE KEY table_line.
      " costruzione gerarchia per foglio/seq
      DATA: BEGIN OF ls_idx,
              sheet_id TYPE zbdap_sheet_id,
              seqnr    TYPE zbdap_seqnr,
              node_key TYPE salv_de_node_key,
            END OF ls_idx,
            lt_idx LIKE HASHED TABLE OF ls_idx WITH UNIQUE KEY sheet_id seqnr.

      LOOP AT gt_lines INTO DATA(ls_line).
        CLEAR lv_parent.
        IF ls_line-parent_seq IS NOT INITIAL.
          READ TABLE lt_idx INTO ls_idx WITH TABLE KEY sheet_id = ls_line-sheet_id seqnr = ls_line-parent_seq.
          IF sy-subrc = 0.
            lv_parent = ls_idx-node_key.
          ENDIF.
        ENDIF.
        DATA(lo_node) = lo_nodes->add_node(
          related_node = lv_parent
          relationship = COND #( WHEN lv_parent IS INITIAL THEN cl_gui_column_tree=>relat_last_child ELSE cl_gui_column_tree=>relat_last_child )
          data_row     = ls_line
          text         = CONV lvc_value( ls_line-label ) ).
        ls_idx-sheet_id = ls_line-sheet_id.
        ls_idx-seqnr = ls_line-seqnr.
        ls_idx-node_key = lo_node->get_key( ).
        INSERT ls_idx INTO TABLE lt_idx.
      ENDLOOP.

      go_tree->get_functions( )->set_all( abap_true ).
      DATA(lo_events) = go_tree->get_event( ).
      SET HANDLER lcl_gui=>on_user_command FOR lo_events.
      SET HANDLER lcl_gui=>on_double_click FOR lo_events.
      go_tree->display( ).
    CATCH zcx_bdap_xbrl INTO DATA(lx).
      MESSAGE lx TYPE 'E'.
  ENDTRY.

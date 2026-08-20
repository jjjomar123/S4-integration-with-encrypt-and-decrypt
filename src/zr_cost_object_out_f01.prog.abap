*&---------------------------------------------------------------------*
*& Include          ZR_COST_OBJECT_OUT_F01
*&---------------------------------------------------------------------*
*&---------------------------------------------------------------------*
*& Form screen_check
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM screen_check .
  LOOP AT SCREEN.
    IF p_selec EQ abap_true.
      IF screen-group1 EQ 'DOC'.
        screen-required = 2.
      ENDIF.
      CLEAR: s_seldat.
    ELSE.
      IF p_change EQ abap_true.
        IF screen-group1 EQ 'CHG'.
          screen-required = 2.
        ENDIF.
      ENDIF.
      CLEAR: s_wonr, s_sonr, s_ionr.
    ENDIF.
    MODIFY SCREEN.
  ENDLOOP.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form merge_param_value
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM merge_param_value .

  IF s_sovkoc[] IS NOT INITIAL.
    APPEND LINES OF s_sovkoc[] TO so_org.
  ENDIF.

  IF s_sovkom[] IS NOT INITIAL.
    APPEND LINES OF s_sovkom[] TO so_org.
  ENDIF.

  IF s_pstyv[] IS NOT INITIAL.
    APPEND LINES OF s_pstyv[] TO so_category.
  ENDIF.

  IF s_pstyvc[] IS NOT INITIAL.
    APPEND LINES OF s_pstyvc[] TO so_category.
  ENDIF.

  IF p_socrda IS NOT INITIAL.
    APPEND INITIAL LINE TO so_status ASSIGNING FIELD-SYMBOL(<s>).
    <s> = 'IEQ'.
    <s>-low = p_socrda.
  ENDIF.

  IF s_solkda[] IS NOT INITIAL.
    APPEND LINES OF s_solkda[] TO so_status.
  ENDIF.

  IF p_wbsst IS NOT INITIAL.
    APPEND INITIAL LINE TO wbs_status ASSIGNING <s>.
    <s> = 'IEQ'.
    <s>-low = p_wbsst.
  ENDIF.

  IF s_wbsed[] IS NOT INITIAL.
    APPEND LINES OF s_wbsed[] TO wbs_status.
  ENDIF.

  IF p_wocrda IS NOT INITIAL.
    APPEND INITIAL LINE TO srv_status ASSIGNING <s>.
    <s> = 'IEQ'.
    <s>-low = p_wocrda.
  ENDIF.

  IF s_wolkda[] IS NOT INITIAL.
    APPEND LINES OF s_wolkda[] TO srv_status.
  ENDIF.

  IF p_iocrda IS NOT INITIAL.
    APPEND INITIAL LINE TO io_status ASSIGNING <s>.
    <s> = 'IEQ'.
    <s>-low = p_iocrda.
  ENDIF.

  IF s_iolkda[] IS NOT INITIAL.
    APPEND LINES OF s_iolkda[] TO io_status.
  ENDIF.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form display
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM display .
  TRY.
      cl_salv_table=>factory(
        IMPORTING
          r_salv_table = go_alv
        CHANGING
          t_table      = alv_out ).
    CATCH cx_salv_msg INTO gv_msg ##NO_HANDLER.
  ENDTRY.

  PERFORM build_catalog.

  "default PF-STATUS
  go_alv->set_screen_status(
    pfstatus      = 'SALV_TABLE_STANDARD'
    report        = 'SAPLSALV_METADATA_STATUS'
    set_functions = go_alv->c_functions_all ).

  go_alv->display( ).
ENDFORM.
*&---------------------------------------------------------------------*
*& Form build_catalog
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM build_catalog .
  go_cols = go_alv->get_columns( ).
  go_cols->set_optimize( abap_true ).

  PERFORM set_column_attribute USING: 'DIVISION' 'Segment' abap_true,
                                      'DIVISIONTEXT' 'Segment name' abap_true,
                                      'DEPARTMENTTEXT' 'Cost Center Text' abap_true,
                                      'ENTITY' 'Company Code name' abap_true,
                                      'COSTOBJECT' 'Object Type' abap_true,
                                      'DELETED' 'Deleted' abap_true,
                                      'CONTROLLINGAREA' space abap_false.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_column_attribute
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> P_
*&      --> P_
*&---------------------------------------------------------------------*
FORM set_column_attribute  USING    VALUE(p_field)
                                    VALUE(p_text)
                                    VALUE(p_visible).

  TRY.
      go_col ?= go_cols->get_column( p_field ).
      go_col->set_long_text( p_text ).
      go_col->set_visible( p_visible ).
    CATCH cx_salv_not_found ##NO_HANDLER.
  ENDTRY.

ENDFORM.
*&---------------------------------------------------------------------*
*& Form set_default
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*& -->  p1        text
*& <--  p2        text
*&---------------------------------------------------------------------*
FORM set_default .
  PERFORM get_tvarv USING 'Z_SAP_CONCUR_EXCLUDED_MAT'.
ENDFORM.
*&---------------------------------------------------------------------*
*& Form get_tvarv
*&---------------------------------------------------------------------*
*& text
*&---------------------------------------------------------------------*
*&      --> P_
*&---------------------------------------------------------------------*
FORM get_tvarv  USING  VALUE(name).
  SELECT FROM tvarvc
    FIELDS sign,
           opti AS option,
           low,
           high
    WHERE name EQ @name
    INTO TABLE @so_prod.
ENDFORM.

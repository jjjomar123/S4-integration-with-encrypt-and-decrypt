*&---------------------------------------------------------------------*
*& Report ZR_COST_OBJECT_OUT
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT zr_cost_object_out.

INCLUDE: zr_cost_object_out_top,
         zr_cost_object_out_sel,
         zr_cost_object_out_f01.

INITIALIZATION.
  PERFORM set_default.

AT SELECTION-SCREEN OUTPUT.
  PERFORM screen_check.

START-OF-SELECTION.
  PERFORM merge_param_value.

  alv_out = NEW zcl_cost_object_out(
    sel_param = VALUE #(
      triggerapi          = p_send
      init                = p_init
      nlines              = p_nlines

      so_exproduct        = CORRESPONDING #( so_prod[] )

      so_cccostc          = CORRESPONDING #( so_cccc[] )
      so_costcenter       = CORRESPONDING #( so_cosc[] )

      so_companycodes     = CORRESPONDING #( s_cocds[] )
      so_itemcategory     = CORRESPONDING #( so_category[] )
      so_salesorg         = CORRESPONDING #( so_org[] )
      so_type             = CORRESPONDING #( s_soty[] )
      so_status           = CORRESPONDING #( so_status[] )
      so_statst           = p_socrda
      so_statend          = CORRESPONDING #( s_solkda[] )

      wbs_companycodes    = CORRESPONDING #( s_wbscc[] )
      wbs_projecttype     = CORRESPONDING #( s_wbsty[] )
      wbs_status          = CORRESPONDING #( wbs_status[] )
      wbs_statst          = p_wbsst
      wbs_statend         = CORRESPONDING #( s_wbsed[] )

      srv_companycodes    = CORRESPONDING #( s_cocdw[] )
      srv_type            = CORRESPONDING #( s_woty[] )
      srv_status          = CORRESPONDING #( srv_status[] )
      srv_statst          = p_wocrda
      srv_statend         = CORRESPONDING #( s_wolkda[] )

      io_companycodes     = CORRESPONDING #( s_cocdI[] )
      io_type             = CORRESPONDING #( s_ioty[] )
      io_status           = CORRESPONDING #( io_status[] )
      io_statst           = p_iocrda
      io_statend          = CORRESPONDING #( s_iolkda[] )

      is_changed          = p_change
      is_fixed            = p_selec

      selection_date      = COND #( WHEN p_change EQ abap_true THEN CORRESPONDING #( s_seldat[] ) )

      so_number           = COND #( WHEN p_selec EQ abap_true THEN CORRESPONDING #( s_sonr[] ) )
      srv_number          = COND #( WHEN p_selec EQ abap_true THEN CORRESPONDING #( s_wonr[] ) )
      io_number           = COND #( WHEN p_selec EQ abap_true THEN CORRESPONDING #( s_ionr[] ) )
      wbs_number          = COND #( WHEN p_selec EQ abap_true THEN CORRESPONDING #( s_wbsnr[] ) )

  ) )->start_outbound_process( ).

END-OF-SELECTION.

  IF alv_out IS NOT INITIAL.
    IF sy-batch EQ abap_false.
      PERFORM display.
    ENDIF.
  ELSE.
    MESSAGE 'No data found' TYPE 'S' DISPLAY LIKE 'E'.
    LEAVE LIST-PROCESSING.
  ENDIF.

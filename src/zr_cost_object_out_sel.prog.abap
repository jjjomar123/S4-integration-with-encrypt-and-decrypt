*&---------------------------------------------------------------------*
*& Include          ZR_COST_OBJECT_OUT_SEL
*&---------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK settings WITH FRAME TITLE TEXT-t07.
  PARAMETERS: p_send   AS CHECKBOX DEFAULT abap_true,
              p_init   AS CHECKBOX,
              p_nlines TYPE rspmc_record_number DEFAULT 20000.
SELECTION-SCREEN END OF BLOCK settings.

"Product
SELECTION-SCREEN BEGIN OF BLOCK product WITH FRAME TITLE text-prd.
  SELECT-OPTIONS: so_prod FOR gv_product.
SELECTION-SCREEN END OF BLOCK product.


"Cost Center selection
SELECTION-SCREEN BEGIN OF BLOCK costcenter WITH FRAME TITLE text-t08.
  SELECT-OPTIONS: so_cccc FOR t001-bukrs,
                  so_cosc FOR gv_costc.
SELECTION-SCREEN END OF BLOCK costcenter.


"Sales order
SELECTION-SCREEN BEGIN OF BLOCK sales WITH FRAME TITLE TEXT-t01.
  SELECT-OPTIONS:
    s_cocds   FOR t001-bukrs OBLIGATORY, "company codes for salesorders
    s_pstyv   FOR vbap-pstyv, "item cat for main
    s_pstyvc  FOR vbap-pstyv, "item cat for costs
    s_sovkoc  FOR vbak-vkorg,  "so vkorg for cost items
    s_sovkom  FOR vbak-vkorg, " so vkorg for maintain items
    s_soty    FOR vbak-auart. "Sales order types
  PARAMETERS:
    p_socrda TYPE j_status OBLIGATORY. " Status SO start TYPE j_status.
  SELECT-OPTIONS:
    s_solkda FOR jest-stat. "Status SO end dates
*  PARAMETERS:
*  p_soexd  TYPE znumc3sign. "extranumber of days
SELECTION-SCREEN END OF BLOCK sales.


"WBS
SELECTION-SCREEN BEGIN OF BLOCK resp WITH FRAME TITLE TEXT-t02.
  SELECT-OPTIONS:
    s_wbscc FOR t001-bukrs OBLIGATORY,
    s_wbsty FOR prps-prart.
  PARAMETERS:
    p_wbsst TYPE j_status OBLIGATORY. "TYPE j_status.
  SELECT-OPTIONS:
    s_wbsed FOR jest-stat. "Status WO end dates
SELECTION-SCREEN END OF BLOCK resp.


"Service order
SELECTION-SCREEN BEGIN OF BLOCK service WITH FRAME TITLE TEXT-t03.
  SELECT-OPTIONS:
    s_cocdw  FOR aufk-bukrs OBLIGATORY,  "company codes for serviceorders/workorders.
*    s_autyps FOR aufk-autyp NO-DISPLAY, "order type for service
    s_woty   FOR aufk-auart."Service order types
  PARAMETERS:
    p_wocrda TYPE j_status OBLIGATORY. "TYPE j_status.
  SELECT-OPTIONS:
    s_wolkda FOR jest-stat. "Status WO end dates
*  PARAMETERS:
*  p_woexd  TYPE znumc3sign. "extranumber of days

SELECTION-SCREEN END OF BLOCK service.


"Internal order
SELECTION-SCREEN BEGIN OF BLOCK internal WITH FRAME TITLE TEXT-t04 .
  SELECT-OPTIONS:
    s_cocdi  FOR aufk-bukrs OBLIGATORY, "company codes for internal orders
*    s_autypi FOR aufk-autyp NO-DISPLAY, "order type for internal orders
    s_ioty   FOR aufk-auart. "Internal order types
  PARAMETERS:
    p_iocrda TYPE j_status OBLIGATORY. "Status IO start TYPE j_status.
  SELECT-OPTIONS:
    s_iolkda FOR jest-stat. "Status IO end dates
*  PARAMETERS:      p_ioexd  TYPE znumc3sign. "extranumber of days
SELECTION-SCREEN END OF BLOCK internal.


PARAMETERS: p_change RADIOBUTTON GROUP sel USER-COMMAND cmd . "chnaged items only

SELECTION-SCREEN BEGIN OF BLOCK change WITH FRAME TITLE TEXT-t05.
  SELECT-OPTIONS: s_seldat FOR aufk-erdat MODIF ID chg DEFAULT sy-datum. "Date range
*                  s_seltim FOR cdhdr-utime NO-DISPLAY  . "time of chnages
SELECTION-SCREEN END OF BLOCK change.


PARAMETERS : p_selec RADIOBUTTON GROUP sel  ."get predefined selection

SELECTION-SCREEN BEGIN OF BLOCK sel WITH FRAME TITLE TEXT-t06.
*  PARAMETERS:
*    p_wo AS CHECKBOX. "select service orders?
  SELECT-OPTIONS:
    s_wonr FOR aufk-aufnr MODIF ID doc.  "Service order range

*  PARAMETERS:
*    p_so AS CHECKBOX. "select sales orders ?
  SELECT-OPTIONS:
    s_sonr FOR vbak-vbeln MODIF ID doc. "sales order number range


*  PARAMETERS:
*    p_io AS CHECKBOX. "select internal orders?
  SELECT-OPTIONS:
    s_ionr FOR aufk-aufnr MODIF ID doc."internal order numbers

  SELECT-OPTIONS:
    s_wbsnr FOR prps-pspnr MODIF ID doc.
SELECTION-SCREEN END OF BLOCK sel.

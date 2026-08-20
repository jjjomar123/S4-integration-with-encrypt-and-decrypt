*&---------------------------------------------------------------------*
*& Include          ZR_COST_OBJECT_OUT_TOP
*&---------------------------------------------------------------------*

TABLES: aufk, vbak, vbap, tj02, t001, prps, jest.

DATA: so_category TYPE zif_cost_object_out_types=>ordercategory,
      so_org      TYPE zif_cost_object_out_types=>salesorg_range,
      so_status   TYPE zif_cost_object_out_types=>status_range,
      srv_status  TYPE zif_cost_object_out_types=>status_range,
      io_status   TYPE zif_cost_object_out_types=>status_range,
      wbs_status  TYPE zif_cost_object_out_types=>status_range,
      gv_product  TYPE i_product-product,
      gv_costc    TYPE i_costcenter-costcenter.


DATA: alv_out TYPE zif_cost_object_out_types=>tt_mapper.


DATA: go_alv        TYPE REF TO cl_salv_table ##NEEDED,
      gv_msg        TYPE REF TO cx_salv_msg ##NEEDED,
      go_cols       TYPE REF TO cl_salv_columns_table ##NEEDED,
      go_col        TYPE REF TO cl_salv_column_table ##NEEDED.

class ZCL_COST_OBJECT_OUT definition
  public
  final
  create public .

public section.

  data MS_PARAM type ZIF_COST_OBJECT_OUT_TYPES=>CO_PARAM .

  methods CONSTRUCTOR
    importing
      value(SEL_PARAM) type ZIF_COST_OBJECT_OUT_TYPES=>CO_PARAM .
  methods START_OUTBOUND_PROCESS
    returning
      value(DATA_OUT) type ZIF_COST_OBJECT_OUT_TYPES=>TT_MAPPER .
protected section.
private section.

  data SO_OUT type ZIF_COST_OBJECT_OUT_TYPES=>TT_MAPPER .
  data SRV_OUT type ZIF_COST_OBJECT_OUT_TYPES=>TT_MAPPER .
  data IO_OUT type ZIF_COST_OBJECT_OUT_TYPES=>TT_MAPPER .
  data WBS_OUT type ZIF_COST_OBJECT_OUT_TYPES=>TT_MAPPER .
  data PAYLOAD_DATA type ZIF_COST_OBJECT_OUT_TYPES=>TY_PAYLOAD .
  constants MC_LOGOBJECT type IF_BALI_HEADER_SETTER=>TY_OBJECT value 'ZWORKATO' ##NO_TEXT.
  constants MC_LOGSUBOJBECT type IF_BALI_HEADER_SETTER=>TY_SUBOBJECT value 'COST_OBJECT' ##NO_TEXT.
  constants MC_URI_ID type UXS_ATTRIBUTE_URI_ID value 'COSTOB' ##NO_TEXT.
  constants MC_WKATO type ZI_DE_INTF_ID value 'WKATO' ##NO_TEXT.
  constants MC_NOTNEEDED type STRING value 'Not Needed' ##NO_TEXT.
  data CC_OUT type ZIF_COST_OBJECT_OUT_TYPES=>TT_MAPPER .
  constants MC_EN type SYLANGU value 'EN' ##NO_TEXT.
  data PAYLOAD_DTO type ZIF_COST_OBJECT_OUT_TYPES=>TY_PAYLOAD .

  methods _GET_SALESORDER .
  methods _GET_SERVICEORDER .
  methods _GET_INTERNALORDER .
  methods _GET_PROJECT .
  methods _BUILD_OUT
    returning
      value(OUT_TAB) type ZIF_COST_OBJECT_OUT_TYPES=>TT_MAPPER .
  methods _GET_TVARVC_RANGE
    importing
      value(NAME) type RVARI_VNAM
    returning
      value(TPARAMS) type ZIF_COST_OBJECT_OUT_TYPES=>TPARAMS .
  methods _GET_STATUS
    importing
      value(OBJNUMBER) type ZIF_COST_OBJECT_OUT_TYPES=>TT_OBJNUM
      value(OBJ_STATUS) type ZIF_COST_OBJECT_OUT_TYPES=>STATUS_RANGE
    returning
      value(STATUS_TAB) type ZIF_COST_OBJECT_OUT_TYPES=>STATUS_TAB .
  methods _SET_DATA_OUT
    importing
      value(DATA_IN) type ZIF_COST_OBJECT_OUT_TYPES=>LIST_OUT_TAB
      value(STATUS_TAB) type ZIF_COST_OBJECT_OUT_TYPES=>STATUS_TAB
      value(STATUS_START) type J_STATUS
      value(STATUS_END) type ZIF_COST_OBJECT_OUT_TYPES=>STATUS_RANGE
    returning
      value(DATA_OUT) type ZIF_COST_OBJECT_OUT_TYPES=>TT_MAPPER .
  methods _SET_PAYLOAD_DATA
    importing
      value(DATA_OUT) type ZIF_COST_OBJECT_OUT_TYPES=>TT_MAPPER .
  methods _GET_ALL_VALID_COSTCENTER .
  methods _SEND_DATA
    importing
      value(DATA_OUT) type ZIF_COST_OBJECT_OUT_TYPES=>TT_MAPPER .
ENDCLASS.



CLASS ZCL_COST_OBJECT_OUT IMPLEMENTATION.


  METHOD constructor.
    ms_param = sel_param.
  ENDMETHOD.


  METHOD start_outbound_process.

    _get_salesorder( ).

    _get_serviceorder( ).

    _get_internalorder( ).

    _get_project( ).

    _get_all_valid_costcenter( ).

    data_out = _build_out( ).

    IF ms_param-init EQ abap_true.
      DELETE data_out WHERE deleted IS NOT INITIAL.
    ENDIF.

    _send_data( data_out ).

  ENDMETHOD.


  METHOD _build_out.
    IF so_out[] IS NOT INITIAL.
      APPEND LINES OF so_out TO out_tab.
    ENDIF.

    IF srv_out IS NOT INITIAL.
      APPEND LINES OF srv_out TO out_tab.
    ENDIF.

    IF io_out IS NOT INITIAL.
      APPEND LINES OF io_out TO out_tab.
    ENDIF.

    IF wbs_out IS NOT INITIAL.
      APPEND LINES OF wbs_out TO out_tab.
    ENDIF.


    IF cc_out IS NOT INITIAL.
      APPEND LINES OF cc_out TO out_tab.
    ENDIF.


    SELECT FROM i_profitcenter AS a
      INNER JOIN i_segmenttext AS b
      ON b~language = @mc_en
      AND b~segment = a~segment
      FIELDS profitcenter,
             b~segmentname
      FOR ALL ENTRIES IN @out_tab
      WHERE controllingarea EQ @out_tab-controllingarea
        AND profitcenter EQ @out_tab-division(10)
        AND validityenddate GT @sy-datum
        AND validitystartdate LE @sy-datum
      INTO TABLE @DATA(profitcentertext_tab).
    IF sy-subrc EQ 0.
    ENDIF.

    SELECT FROM i_costcentertext
      FIELDS costcenter,
             costcentername
      FOR ALL ENTRIES IN @out_tab
      WHERE controllingarea EQ @out_tab-controllingarea
        AND costcenter EQ @out_tab-department
        AND language EQ @mc_en
        AND validityenddate GT @sy-datum
        AND validitystartdate LE @sy-datum
      INTO TABLE @DATA(costcentertext_tab).
    IF sy-subrc EQ 0.
    ENDIF.

    LOOP AT out_tab ASSIGNING FIELD-SYMBOL(<o>).
      READ TABLE profitcentertext_tab INTO DATA(p)
      WITH KEY profitcenter = <o>-division.
      IF sy-subrc EQ 0.
        <o>-division = p-segmentname.
        <o>-divisiontext = p-segmentname.
      ENDIF.

      IF <o>-department IS INITIAL.
        <o>-department = mc_notneeded.
        <o>-departmenttext = mc_notneeded.
      ELSE.
        CLEAR: <o>-costobject, <o>-costobjectid, <o>-docdescription.
        IF <o>-departmenttext IS INITIAL.
          READ TABLE costcentertext_tab INTO DATA(c)
          WITH KEY costcenter = <o>-department.
          IF sy-subrc EQ 0.
            <o>-departmenttext = c-costcentername.
          ENDIF.
        ENDIF.
      ENDIF.

    ENDLOOP.

    SORT out_tab BY division company department costobjectid.
    DELETE ADJACENT DUPLICATES FROM out_tab COMPARING ALL FIELDS.

  ENDMETHOD.


  METHOD _get_internalorder.

    IF ms_param-is_fixed EQ abap_true AND ms_param-io_number[] IS INITIAL.
      RETURN.
    ENDIF.

    SELECT FROM aufk AS a
      INNER JOIN i_companycode AS cc
      ON cc~companycode = a~bukrs
      FIELDS a~bukrs    AS companycode,
             cc~companycodename,
             a~ktext    AS docdescription,
             a~prctr    AS ProfitCenter,
             'InternalOrder' AS objecttype,
             a~objnr    AS ObjectNumber,
             a~kostl    AS CostCenter,
             cc~controllingarea,
             a~loekz
      WHERE a~bukrs IN @ms_param-io_companycodes
        AND a~auart IN @ms_param-io_type
        AND a~objnr NE @space
        AND ( ( @ms_param-is_changed EQ @abap_true AND
          ( a~erdat IN @ms_param-selection_date
            OR a~aedat IN @ms_param-selection_date ) )
         OR ( @ms_param-is_fixed EQ @abap_true AND a~aufnr IN @ms_param-io_number ) )
      INTO TABLE @DATA(iodata).
    IF sy-subrc EQ 0.
      IF ms_param-init EQ abap_true.
        DELETE iodata WHERE loekz EQ abap_true.
      ENDIF.
      io_out = _set_data_out( data_in = CORRESPONDING #( iodata )
                              status_tab = _get_status( objnumber  = CORRESPONDING #( iodata )
                                                        obj_status = CORRESPONDING #( ms_param-io_status ) )
                              status_start = ms_param-io_statst
                              status_end = CORRESPONDING #( ms_param-io_statend[] ) ).
    ENDIF.
  ENDMETHOD.


  METHOD _get_project.
    DATA: materialrange TYPE zif_cost_object_out_types=>tparams.

    IF ms_param-is_fixed EQ abap_true AND ms_param-wbs_number[] IS INITIAL.
      RETURN.
    ENDIF.

    SELECT FROM i_materialtext
      FIELDS material, materialname "concat( concat( matnr, '-' ), maktx ) AS material
      FOR ALL ENTRIES IN @ms_param-so_exproduct
      WHERE material EQ @ms_param-so_exproduct-low
        AND language EQ @sy-langu
      INTO TABLE @DATA(excludedmaterials).
            IF sy-subrc EQ 0.
      materialrange = VALUE #( FOR m IN excludedmaterials ( sign = 'I' option = 'EQ' low = m-material && |-| && m-materialname ) ).
    ENDIF.

    SELECT FROM prps AS a
      INNER JOIN i_companycode AS cc
      ON cc~companycode = a~pbukr
      FIELDS a~pbukr    AS companycode,
             cc~companycodename,
             a~post1    AS docdescription,
             a~prctr    AS ProfitCenter,
             'Project'  AS objecttype,
             a~objnr    AS ObjectNumber,
             a~kostl    AS CostCenter,
             cc~controllingarea,
             a~loevm
      WHERE a~pbukr IN @ms_param-wbs_companycodes
        AND a~prart IN @ms_param-wbs_projecttype
        AND a~objnr NE @space
        AND a~post1 NOT IN @materialrange
        AND ( ( @ms_param-is_changed EQ @abap_true AND
          ( a~erdat IN @ms_param-selection_date
            OR a~aedat IN @ms_param-selection_date ) )
         OR ( @ms_param-is_fixed EQ @abap_true AND a~pspnr IN @ms_param-wbs_number ) )
      INTO TABLE @DATA(wbsdata).
    IF sy-subrc EQ 0.
      IF ms_param-init EQ abap_true.
        DELETE wbsdata WHERE loevm EQ abap_true.
      ENDIF.
      wbs_out = _set_data_out( data_in = CORRESPONDING #( wbsdata )
                               status_tab = _get_status( objnumber  = CORRESPONDING #( wbsdata )
                                                         obj_status = CORRESPONDING #( ms_param-wbs_status ) )
                               status_start = ms_param-wbs_statst
                               status_end = CORRESPONDING #( ms_param-wbs_statend[] ) ).
    ENDIF.
  ENDMETHOD.


  METHOD _get_salesorder.

    IF ms_param-is_fixed EQ abap_true AND ms_param-so_number[] IS INITIAL.
      RETURN.
    ENDIF.

    SELECT FROM vbak AS hdr
      INNER JOIN i_salesorganization AS org
      ON org~salesorganization = hdr~vkorg
      INNER JOIN i_companycode AS cc
      ON cc~companycode = org~companycode
      INNER JOIN vbap AS item
      ON item~vbeln = hdr~vbeln
      FIELDS org~companycode ,
             cc~companycodename,
             concat( concat( hdr~ktext, '-' ), item~arktx ) AS docdescription,
             item~prctr AS profitcenter,
             'SalesOrder' AS objecttype,
             item~objnr AS objectnumber,
             item~kostl AS costcenter,
             cc~controllingarea
      WHERE hdr~auart  IN @ms_param-so_type
        AND hdr~vkorg  IN @ms_param-so_salesorg
        AND org~companycode  IN @ms_param-so_companycodes
        AND item~pstyv IN @ms_param-so_itemcategory
        AND item~objnr NE @space
        AND item~matnr IN @ms_param-so_exproduct
        AND ( ( @ms_param-is_changed EQ @abap_true AND
          ( hdr~erdat IN @ms_param-selection_date
            OR item~aedat IN @ms_param-selection_date ) )
         OR ( @ms_param-is_fixed EQ @abap_true AND hdr~vbeln IN @ms_param-so_number ) )
      INTO TABLE @DATA(sodata).
    IF sy-subrc EQ 0.
      so_out = _set_data_out( data_in = CORRESPONDING #( sodata )
                              status_tab = _get_status( objnumber  = CORRESPONDING #( sodata )
                                                        obj_status = CORRESPONDING #( ms_param-so_status ) )
                              status_start = ms_param-so_statst
                              status_end = CORRESPONDING #( ms_param-so_statend[] ) ).
    ENDIF.

  ENDMETHOD.


  METHOD _get_serviceorder.

    IF ms_param-is_fixed EQ abap_true AND ms_param-srv_number[] IS INITIAL.
      RETURN.
    ENDIF.

    SELECT FROM aufk AS a
      INNER JOIN i_companycode AS cc
      ON cc~companycode = a~bukrs
      FIELDS a~bukrs    AS companycode,
             cc~companycodename,
             a~ktext    AS docdescription,
             a~prctr    AS ProfitCenter,
             'ServiceOrder' AS objecttype,
             a~objnr    AS ObjectNumber,
             a~kostl    AS CostCenter,
             cc~controllingarea,
             a~loekz
      WHERE a~bukrs IN @ms_param-srv_companycodes
        AND a~auart IN @ms_param-srv_type
        AND a~objnr NE @space
        AND ( ( @ms_param-is_changed EQ @abap_true AND
          ( a~erdat IN @ms_param-selection_date
            OR a~aedat IN @ms_param-selection_date ) )
         OR ( @ms_param-is_fixed EQ @abap_true AND a~aufnr IN @ms_param-srv_number ) )
      INTO TABLE @DATA(srvdata).
    IF sy-subrc EQ 0.
      IF ms_param-init EQ abap_true.
        DELETE srvdata WHERE loekz EQ abap_true.
      ENDIF.
      srv_out = _set_data_out( data_in = CORRESPONDING #( srvdata )
                               status_tab = _get_status( objnumber  = CORRESPONDING #( srvdata )
                                                         obj_status = CORRESPONDING #( ms_param-srv_status ) )
                               status_start = ms_param-srv_statst
                               status_end = CORRESPONDING #( ms_param-srv_statend[] ) ).
    ENDIF.
  ENDMETHOD.


  METHOD _get_status.
    SELECT FROM jcds AS status
      INNER JOIN @objnumber AS doc
      ON doc~objectnumber = status~objnr
      FIELDS objnr AS objectnumber,
             stat  AS doc_status,
             udate AS change_date,
             utime AS change_time,
             chgnr AS changenumber,
             inact AS inactive
      WHERE status~stat  IN @obj_status
      INTO TABLE @status_tab.
  ENDMETHOD.


  METHOD _get_tvarvc_range.
    SELECT FROM tvarvc
      FIELDS sign,
             opti AS option,
             low,
             high
      WHERE name EQ @name
      INTO TABLE @tparams.
  ENDMETHOD.


  METHOD _set_data_out.
    IF status_tab IS NOT INITIAL.
      SORT status_tab BY ObjectNumber ASCENDING
                         Change_date DESCENDING
                         Change_time DESCENDING
                         changenumber DESCENDING.
      DELETE ADJACENT DUPLICATES FROM status_tab COMPARING objectnumber.

      LOOP AT data_in INTO DATA(dto).
        READ TABLE status_tab INTO DATA(s)
        WITH KEY objectnumber = dto-objectnumber.
        IF sy-subrc EQ 0.
          APPEND VALUE #( division = dto-profitcenter
                          company = dto-companycode
                          entity = dto-companycodename
                          department = dto-costcenter
                          costobject = dto-objecttype
                          costobjectid = dto-objectnumber
                          docdescription = dto-docdescription
                          deleted = COND #( WHEN s-inactive EQ abap_false AND s-doc_status IN status_end THEN abap_true
                                            WHEN s-inactive EQ abap_true AND s-doc_status EQ status_start THEN abap_true
                                            ELSE abap_false )
                          controllingarea = dto-controllingarea ) TO data_out.
        ENDIF.
      ENDLOOP.
    ENDIF.
  ENDMETHOD.


  METHOD _get_all_valid_costcenter.
    SELECT FROM i_costcenter AS cc
      FIELDS cc~costcenter  AS department,
             cc~\_companycode-companycode AS company,
             cc~\_companycode-companycodename AS entity,
             cc~profitcenter AS division,
             cc~isblkdforprimarycostsposting AS deleted,
             cc~controllingarea,
             cc~\_text[ language = @mc_en ]-costcentername AS departmenttext
      WHERE cc~controllingarea EQ cc~\_companycode-controllingarea
        AND cc~companycode IN @ms_param-so_cccostc
        AND cc~costcenter IN @ms_param-so_costcenter
        AND validityenddate GT @sy-datum
      INTO CORRESPONDING FIELDS OF TABLE @cc_out.
    IF sy-subrc EQ 0.
    ENDIF.
  ENDMETHOD.


  METHOD _send_data.

    DATA: _from  TYPE i VALUE 1,
          _to    TYPE i.

    IF ms_param-triggerapi IS NOT INITIAL.
      _set_payload_data( data_out = data_out ).

      DATA(_lines) = lines( payload_data-records ).

      WHILE _from LE _lines.
        _to = _from + ms_param-nlines - 1.

        IF _to GT _lines.
          _to = _lines.
        ENDIF.

        CLEAR: payload_dto-records.
        APPEND LINES OF payload_data-records FROM _from TO _to TO payload_dto-records.

        DATA(e) = NEW zcl_workato_api_service(
                    data_out = REF #( payload_dto )
                    log_object = mc_logobject
                    log_subobject = mc_logsubojbect )->process_request( interface_id = mc_wkato uri_id = mc_uri_id ).

        IF e CA 'EAX'.
          EXIT.
        ENDIF.

        _from = _to + 1.
      ENDWHILE.
    ENDIF.

  ENDMETHOD.


  METHOD _set_payload_data.

    LOOP AT data_out INTO DATA(dto).
      APPEND VALUE #( division = VALUE #( value = dto-division
                                          description = dto-divisiontext )
                      company = VALUE #( value = dto-company
                                         description = dto-entity )
                      entity = VALUE #( value = dto-entity
                                        description = dto-entity )
                      department = VALUE #( value = dto-department
                                            description = dto-departmenttext )
                      costobject = VALUE #( value = COND #( WHEN dto-department EQ mc_notneeded THEN dto-costobject )
                                            description = COND #( WHEN dto-department EQ mc_notneeded THEN dto-costobject ) )
                      costobjectid = VALUE #( value = COND #( WHEN dto-department EQ mc_notneeded THEN dto-costobjectid )
                                              description = COND #( WHEN dto-department EQ mc_notneeded THEN dto-docdescription ) )
                      deleted = COND #( WHEN dto-deleted IS NOT INITIAL THEN 'true' ELSE 'false' )
                    ) TO payload_data-records.
    ENDLOOP.

  ENDMETHOD.
ENDCLASS.

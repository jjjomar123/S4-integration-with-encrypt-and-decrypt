INTERFACE zif_cost_object_out_types
  PUBLIC .

  "common
  TYPES: selectiondate_range TYPE RANGE OF datum,
         companycode_range   TYPE RANGE OF i_companycode-companycode,
         ordercategory       TYPE RANGE OF aufk-autyp,
         ordertype           TYPE RANGE OF aufk-auart,
         tparams             TYPE RANGE OF rvari_val_255,
         product_range       TYPE RANGE OF i_product-product,
         costcenter_range    TYPE RANGE OF i_costcenter-costcenter.


  "Status
  TYPES: status_range TYPE RANGE OF j_status.


  ""Sales order
  TYPES: itemcategory_range   TYPE RANGE OF i_salesdocumentitem-salesdocumentitemcategory,
         salesorg_range       TYPE RANGE OF i_salesdocument-salesorganization,
         salesordertype_range TYPE RANGE OF i_salesdocument-salesdocumenttype,
         sonumber_range       TYPE RANGE OF i_salesdocument-salesdocument.

  ""WBS
  TYPES: projecttype     TYPE RANGE OF ps_prart,
         wbsnumber_range TYPE RANGE OF i_wbselement-wbselement.


  ""Service order
  TYPES: srvnumber_range   TYPE RANGE OF aufk-aufnr.


  ""Internal order
  TYPES: ionumber_range TYPE RANGE OF aufk-aufnr.




  ""Cost object parameter
  TYPES: BEGIN OF co_param,
           triggerapi       TYPE boolean,
           init             TYPE boolean,
           nlines           TYPE rspmc_record_number,

           so_exproduct     TYPE product_range,

           so_cccostc       TYPE companycode_range,
           so_costcenter    TYPE costcenter_range,

           so_companycodes  TYPE companycode_range,
           so_itemcategory  TYPE itemcategory_range,
           so_salesorg      TYPE salesorg_range,
           so_type          TYPE salesordertype_range,
           so_status        TYPE status_range,
           so_statst        TYPE j_status,
           so_statend       TYPE status_range,

           wbs_companycodes TYPE companycode_range,
           wbs_projecttype  TYPE projecttype,
           wbs_status       TYPE status_range,
           wbs_statst       TYPE j_status,
           wbs_statend      TYPE status_range,

           srv_companycodes TYPE companycode_range,
           srv_type         TYPE ordertype,
           srv_status       TYPE status_range,
           srv_statst       TYPE j_status,
           srv_statend      TYPE status_range,

           io_companycodes  TYPE companycode_range,
           io_type          TYPE ordertype,
           io_status        TYPE status_range,
           io_statst        TYPE j_status,
           io_statend       TYPE status_range,

           is_changed       TYPE boolean,
           is_fixed         TYPE boolean,

           selection_date   TYPE selectiondate_range,

           so_number        TYPE sonumber_range,
           srv_number       TYPE srvnumber_range,
           io_number        TYPE ionumber_range,
           wbs_number       TYPE wbsnumber_range,
         END OF co_param.


  TYPES: BEGIN OF list_out,
           profitcenter     TYPE i_profitcenter-profitcenter,
           profitcentertext TYPE i_profitcentertext-profitcentername,
           companycode      TYPE i_companycode-companycode,
           companycodename  TYPE i_companycode-companycodename,
           costcenter       TYPE i_costcenter-costcenter,
           costcentertext   TYPE i_costcentertext-costcentername,
           objecttype       TYPE char100,
           objectnumber     TYPE jcds-objnr,
           docdescription   TYPE dxtext,
           deleted          TYPE boolean,
           controllingarea  TYPE i_companycode-controllingarea,
         END OF list_out,

         list_out_tab TYPE STANDARD TABLE OF list_out WITH EMPTY KEY,

         BEGIN OF dtomapper,
           division        TYPE i_segmenttext-segmentname, "client requested to pass the name instead of the numberic value
           divisiontext    TYPE i_segmenttext-segmentname,
           company         TYPE i_companycode-companycode,
           entity          TYPE i_companycode-companycodename,
           department      TYPE i_costcenter-costcenter,
           departmenttext  TYPE i_costcentertext-costcentername,
           costobject      TYPE char100,
           costobjectid    TYPE jcds-objnr,
           docdescription  TYPE dxtext,
           deleted         TYPE boolean,
           controllingarea TYPE i_companycode-controllingarea,
         END OF dtomapper,


         tt_mapper TYPE STANDARD TABLE OF dtomapper WITH EMPTY KEY,


         BEGIN OF dtovaluedesc,
           value       TYPE string,
           description TYPE string,
         END OF dtovaluedesc,


         BEGIN OF dtomapperwithdescription,
           division     TYPE dtovaluedesc, "I_ProfitCenterText
           company      TYPE dtovaluedesc, "I_Companycode
           entity       TYPE dtovaluedesc, "I_Companycode
           department   TYPE dtovaluedesc, "I_CostCenterText
           costobject   TYPE dtovaluedesc,
           costobjectid TYPE dtovaluedesc, "objnumber and docdescription
           deleted      TYPE boolean,
         END OF dtomapperwithdescription,


         tt_deepmapper TYPE STANDARD TABLE OF dtomapperwithdescription WITH EMPTY KEY,

         BEGIN OF ty_payload,
           records TYPE tt_deepmapper,
         END OF ty_payload,


         BEGIN OF document_status,
           objectnumber TYPE j_objnr,
           doc_status   TYPE j_status,
           change_date  TYPE cddatum,
           change_time  TYPE cduzeit,
           changenumber TYPE j_chgnr,
           inactive     TYPE j_inact,
         END OF document_status,


         status_tab TYPE STANDARD TABLE OF document_status WITH EMPTY KEY,


         BEGIN OF objnum,
           objectnumber TYPE j_objnr,
         END OF objnum,


         tt_objnum TYPE HASHED TABLE OF objnum WITH UNIQUE KEY objectnumber.

ENDINTERFACE.

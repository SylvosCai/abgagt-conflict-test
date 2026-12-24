CLASS zcl_abgagt_ci_cf_edit DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.
CLASS zcl_abgagt_ci_cf_edit IMPLEMENTATION.
  METHOD if_oo_adt_classrun~main.
    CONSTANTS lc_class_name TYPE seoclsname VALUE 'ZCL_ABGAGT_CI_CF_STATE'.
    SELECT SINGLE devclass FROM tadir WHERE pgmid = 'R3TR' AND object = 'CLAS'
      AND obj_name = @lc_class_name INTO @DATA(lv_package).
    IF sy-subrc <> 0 OR lv_package <> '$ABGAGT_CF_TEST'.
      out->write( `CF_EDIT_ERROR: unexpected fixture package` ). RETURN.
    ENDIF.
    AUTHORITY-CHECK OBJECT 'S_DEVELOP' ID 'DEVCLASS' FIELD lv_package
      ID 'OBJTYPE' FIELD 'CLAS' ID 'OBJNAME' FIELD lc_class_name
      ID 'P_GROUP' DUMMY ID 'ACTVT' FIELD '02'.
    IF sy-subrc <> 0. out->write( `CF_EDIT_ERROR: not authorized` ). RETURN. ENDIF.
    DATA(ls_method_key) = VALUE seocpdkey( clsname = lc_class_name cpdname = 'GET_VERSION' ).
    cl_oo_classname_service=>get_method_include(
      EXPORTING mtdkey = ls_method_key RECEIVING result = DATA(lv_method_include)
      EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0. out->write( `CF_EDIT_ERROR: no method include` ). RETURN. ENDIF.
    DATA lt_original TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    READ REPORT lv_method_include INTO lt_original STATE 'A'.
    IF sy-subrc <> 0 OR lines( lt_original ) > 20.
      out->write( `CF_EDIT_ERROR: unexpected method source` ). RETURN.
    ENDIF.
    DATA(lv_marker) = abap_false.
    DATA(lv_changed) = 0.
    DATA lt_replacement TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    LOOP AT lt_original INTO DATA(lv_line).
      IF lv_line CS 'CF_COMMAND_FIXTURE'. lv_marker = abap_true. ENDIF.
      IF matches( val = lv_line pcre = '(?i)\A\s*rv_version\s*=\s*`(BASE|GIT)`\.\s*\z' ).
        lv_line = '    rv_version = `LOCAL`.'. lv_changed += 1.
      ENDIF.
      APPEND lv_line TO lt_replacement.
    ENDLOOP.
    IF lv_marker <> abap_true OR lv_changed <> 1.
      out->write( `CF_EDIT_ERROR: unrecognized fixture method` ). RETURN.
    ENDIF.
    INSERT REPORT lv_method_include FROM lt_replacement STATE 'A'.
    IF sy-subrc <> 0. out->write( `CF_EDIT_ERROR: source write failed` ). RETURN. ENDIF.
    DATA(lv_pool) = cl_oo_classname_service=>get_classpool_name( lc_class_name ).
    IF lv_pool IS INITIAL. out->write( `CF_EDIT_ERROR: missing class pool` ). RETURN. ENDIF.
    DATA lv_message TYPE string.
    DATA lv_error_line TYPE i.
    DATA lv_word TYPE string.
    GENERATE REPORT lv_pool MESSAGE lv_message LINE lv_error_line WORD lv_word.
    IF sy-subrc <> 0.
      INSERT REPORT lv_method_include FROM lt_original STATE 'A'.
      IF sy-subrc <> 0. out->write( `CF_EDIT_ERROR: original source restoration failed` ). RETURN. ENDIF.
      GENERATE REPORT lv_pool.
      IF sy-subrc <> 0. out->write( `CF_EDIT_ERROR: original class generation failed` ). RETURN. ENDIF.
      out->write( |CF_EDIT_ERROR: { lv_message } at { lv_error_line } word { lv_word }; original source restored| ). RETURN.
    ENDIF.
    COMMIT WORK AND WAIT.
    out->write( `CF_EDIT_OK` ).
  ENDMETHOD.
ENDCLASS.

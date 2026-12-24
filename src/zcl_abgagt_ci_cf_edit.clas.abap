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
    DATA lo_factory TYPE REF TO object.
    DATA lo_class_source TYPE REF TO object.
    DATA lt_original TYPE rswsourcet.
    DATA lt_replacement TYPE rswsourcet.
    DATA lv_locked TYPE abap_bool.
    TRY.
        CALL METHOD ('CL_OO_FACTORY')=>('CREATE_INSTANCE')
          RECEIVING result = lo_factory.
        CALL METHOD lo_factory->('CREATE_CLIF_SOURCE')
          EXPORTING clif_name = lc_class_name version = 'A'
          RECEIVING result = lo_class_source.
        CALL METHOD lo_class_source->('LOCK').
        lv_locked = abap_true.
        CALL METHOD lo_class_source->('GET_SOURCE')
          IMPORTING source = lt_original.
        IF lines( lt_original ) > 50 OR
           concat_lines_of( table = lt_original ) NS 'CF_COMMAND_FIXTURE' OR
           to_upper( concat_lines_of( table = lt_original ) ) NS 'GET_VERSION'.
          CALL METHOD lo_class_source->('UNLOCK').
          out->write( `CF_EDIT_ERROR: unexpected class source` ). RETURN.
        ENDIF.
        DATA(lv_changed) = 0.
        LOOP AT lt_original INTO DATA(lv_line).
          IF matches( val = lv_line pcre = '(?i)\A\s*rv_version\s*=\s*`(BASE|GIT)`\.\s*\z' ).
            lv_line = '    rv_version = `LOCAL`.'. lv_changed += 1.
          ENDIF.
          APPEND lv_line TO lt_replacement.
        ENDLOOP.
        IF lv_changed <> 1.
          CALL METHOD lo_class_source->('UNLOCK').
          out->write( `CF_EDIT_ERROR: unrecognized fixture method` ). RETURN.
        ENDIF.
        CALL METHOD lo_class_source->('SET_SOURCE')
          EXPORTING source = lt_replacement.
        CALL METHOD lo_class_source->('SAVE').
        " Standard activation reads persisted source in another work process.
        COMMIT WORK AND WAIT.
        CALL METHOD lo_class_source->('UNLOCK').
        lv_locked = abap_false.
        " Activate only this owned class, not a global queue.
        DATA lt_activation TYPE STANDARD TABLE OF dwinactiv WITH EMPTY KEY.
        lt_activation = VALUE #( ( object = 'CLAS' obj_name = lc_class_name ) ).
        CALL FUNCTION 'RS_WORKING_OBJECTS_ACTIVATE'
          EXPORTING activate_ddic_objects = abap_false
                    with_popup = abap_false ui_decoupled = abap_true
          TABLES objects = lt_activation
          EXCEPTIONS excecution_error = 1 cancelled = 2 insert_into_corr_error = 3 OTHERS = 4.
        IF sy-subrc <> 0.
          out->write( `CF_EDIT_ERROR: class activation failed; owned fixture cleanup required` ). RETURN.
        ENDIF.
        COMMIT WORK AND WAIT.
        " The runner verifies active source in a new request; this LUW can retain old source.
        out->write( `CF_EDIT_API_SAVED` ).
      CATCH cx_root.
        ROLLBACK WORK.
        IF lv_locked = abap_true.
          CALL METHOD lo_class_source->('UNLOCK').
        ENDIF.
        out->write( `CF_EDIT_ERROR: class-source update failed` ). RETURN.
    ENDTRY.
    out->write( `CF_EDIT_OK` ).
  ENDMETHOD.
ENDCLASS.

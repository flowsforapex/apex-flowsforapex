create or replace package body flow_errors
as 

  g_logging_language        flow_configuration.cfig_value%type;

  procedure autonomous_write_to_instance_log
  ( pi_prcs_id        in flow_processes.prcs_id%type
  , pi_sbfl_id        in flow_subflows.sbfl_id%type default null
  , pi_objt_bpmn_id   in flow_subflows.sbfl_current%type default null
  , pi_message        in flow_instance_event_log.lgpr_comment%type
  , pi_error_info     in flow_instance_event_log.lgpr_error_info%type
  )
  is
    pragma autonomous_transaction;
  begin
    -- add to instance_event_log
    flow_logging.log_instance_event
    ( p_process_id        => pi_prcs_id
    , p_objt_bpmn_id      => pi_objt_bpmn_id
    , p_event             => flow_constants_pkg.gc_prcs_event_error
    , p_event_level       => flow_constants_pkg.gc_logging_level_abnormal_events
    , p_comment           => pi_message
    , p_error_info        => pi_error_info
    );
    --  commit the autonomous transaction
    commit;
  end autonomous_write_to_instance_log;

  procedure set_error_status
  ( pi_prcs_id        in flow_processes.prcs_id%type
  , pi_sbfl_id        in flow_subflows.sbfl_id%type
  )
  is 
  begin  
      apex_debug.enter
      ( 'set_error_status'
      , 'pi_prcs_id', pi_prcs_id
      , 'pi_sbfl_id', pi_sbfl_id
      );
      -- set sbfl & prcs error status
      update flow_subflows sbfl
        set sbfl_status              = flow_constants_pkg.gc_sbfl_status_error
          , sbfl.sbfl_last_update    = systimestamp
          , sbfl.sbfl_last_update_by = coalesce ( sys_context('apex$session','app_user') 
                                                , sys_context('userenv','os_user')
                                                , sys_context('userenv','session_user')
                                                )  
      where sbfl.sbfl_id = pi_sbfl_id
      ;
      update flow_processes prcs
        set prcs.prcs_status         = flow_constants_pkg.gc_prcs_status_error
          , prcs.prcs_last_update    = systimestamp
          , prcs.prcs_last_update_by = coalesce  ( sys_context('apex$session','app_user') 
                                                 , sys_context('userenv','os_user')
                                                 , sys_context('userenv','session_user')
                                                 )  
      where prcs.prcs_id = pi_prcs_id
      ;   
  end set_error_status;

  function make_error_message
  ( pi_message_key    in flow_messages.fmsg_message_key%type 
  , pi_lang           in flow_messages.fmsg_lang%type
  , p0                in varchar2 default null
  , p1                in varchar2 default null
  , p2                in varchar2 default null
  , p3                in varchar2 default null
  , p4                in varchar2 default null
  , p5                in varchar2 default null
  , p6                in varchar2 default null
  , p7                in varchar2 default null
  , p8                in varchar2 default null
  , p9                in varchar2 default null
  ) return flow_messages.fmsg_message_content%type
  is
    l_message_content  flow_messages.fmsg_message_content%type;
    l_message          flow_instance_event_log.lgpr_comment%type;
  begin 
    -- get the message template in the correct language, or fall through to default language
    begin
      select fmsg.fmsg_message_content
        into l_message_content
        from flow_messages fmsg
       where fmsg.fmsg_message_key = pi_message_key
         and fmsg.fmsg_lang = pi_lang
      ;
    exception
      when no_data_found then
        begin
          select fmsg.fmsg_message_content
            into l_message_content
            from flow_messages fmsg
           where fmsg.fmsg_message_key = pi_message_key
             and fmsg.fmsg_lang = flow_constants_pkg.gc_config_default_logging_language
          ;
        exception
          when no_data_found then
            l_message_content := 'Missing Message Key '||pi_message_key||' language '
                                 ||flow_constants_pkg.gc_config_default_logging_language;
          when others then
            l_message_content := 'Problem getting error message - check flow_messages loaded';
        end;
      when others then
        l_message_content := 'Problem getting error message - check flow_messages loaded';
    end;
    -- now make the error message in local language for log & apex_error
    l_message :=  apex_string.format
                  ( p_message => l_message_content
                  , p0 => p0
                  , p1 => p1
                  , p2 => p2
                  , p3 => p3
                  , p4 => p4
                  , p5 => p5
                  , p6 => p6
                  , p7 => p7
                  , p8 => p8
                  , p9 => p9
                  );
    return l_message;
  end make_error_message;

  procedure handle_instance_error
  ( pi_prcs_id        in flow_processes.prcs_id%type
  , pi_sbfl_id        in flow_subflows.sbfl_id%type default null
  , pi_message_key    in varchar2
  , p0                in varchar2 default null
  , p1                in varchar2 default null
  , p2                in varchar2 default null
  , p3                in varchar2 default null
  , p4                in varchar2 default null
  , p5                in varchar2 default null
  , p6                in varchar2 default null
  , p7                in varchar2 default null
  , p8                in varchar2 default null
  , p9                in varchar2 default null
  )
  is
    l_message_content  flow_messages.fmsg_message_content%type;
    l_message          flow_instance_event_log.lgpr_comment%type;
    l_error_info       flow_instance_event_log.lgpr_error_info%type;
    l_current          flow_subflows.sbfl_current%type;
  begin 
    apex_debug.enter
    ( 'handle_instance_error'
    , 'pi_sbfl_id', pi_sbfl_id
    , 'pi_message_key', pi_message_key
    , 'p0', p0
    , 'p1', p1
    , 'p2', p2
    , 'p3', p3
    , 'p4', p4
    , 'is_recursive' , case when flow_globals.get_is_recursive_step then 'true' else 'false' end
    );
    -- get the message template in the correct language, or fall through to default language
    -- for log & apex_error
    l_message :=  make_error_message
                  ( pi_message_key   => pi_message_key
                  , pi_lang          => g_logging_language
                  , p0               => p0
                  , p1               => p1
                  , p2               => p2
                  , p3               => p3
                  , p4               => p4
                  , p5               => p5
                  , p6               => p6
                  , p7               => p7
                  , p8               => p8
                  , p9               => p9
                  );
    -- get the error stack and step type
    l_error_info   := dbms_utility.format_error_stack;
    -- get the current step, if known & available
    begin
      if pi_sbfl_id is not null then
        select sbfl.sbfl_current
          into l_current
          from flow_subflows sbfl
        where sbfl.sbfl_id = pi_sbfl_id
        ;
      else
        l_current := null;
      end if;
    exception
      when others then
        l_current := null;
    end; 
    -- add to instance_event_log
    autonomous_write_to_instance_log
    ( pi_prcs_id        => pi_prcs_id
    , pi_sbfl_id        => pi_sbfl_id
    , pi_objt_bpmn_id   => l_current
    , pi_message        => l_message
    , pi_error_info     => l_error_info
    );
    -- decide where to put error message
    if flow_globals.get_is_recursive_step then
      -- errors written to log, status already set to error in autonomous session
      flow_globals.set_step_error (p_has_error => true);
    elsif flow_globals.rest_call then
      raise_application_error(-20001, l_message);
    else
      -- step belongs to current user's current session - use apex_error
      apex_error.add_error
      ( p_message => l_message
      , p_display_location => apex_error.c_on_error_page
      );
    end if;
  end handle_instance_error;

  procedure handle_general_error
  ( pi_message_key    in varchar2
  , p0                in varchar2 default null
  , p1                in varchar2 default null
  , p2                in varchar2 default null
  , p3                in varchar2 default null
  , p4                in varchar2 default null
  , p5                in varchar2 default null
  , p6                in varchar2 default null
  , p7                in varchar2 default null
  , p8                in varchar2 default null
  , p9                in varchar2 default null
  )
  is
    l_message_content  flow_messages.fmsg_message_content%type;
    l_message          flow_instance_event_log.lgpr_comment%type;
  begin 
    apex_debug.enter
    ( 'handle_instance_error'
    , 'pi_message_key', pi_message_key
    );
    -- get the message template in the correct language, or fall through to default language
    -- for log & apex_error
    l_message :=  make_error_message
                  ( pi_message_key   => pi_message_key
                  , pi_lang          => g_logging_language
                  , p0               => p0
                  , p1               => p1
                  , p2               => p2
                  , p3               => p3
                  , p4               => p4
                  , p5               => p5
                  , p6               => p6
                  , p7               => p7
                  , p8               => p8
                  , p9               => p9
                  );

    if flow_globals.rest_call then
      raise_application_error(-20001, l_message);
    else
      apex_error.add_error
        ( p_message => l_message
        , p_display_location => apex_error.c_on_error_page
        );
    end if;
  end handle_general_error;

  -- initialize logging parameters

  begin 
    g_logging_language := flow_engine_util.get_config_value
                       ( p_config_key => flow_constants_pkg.gc_config_logging_language
                       , p_default_value => flow_constants_pkg.gc_config_default_logging_language
                       );

end flow_errors;
/

create or replace package body flow_expressions
as 
  /* 
  -- Flows for APEX - flow_expressions.pkb
  -- 
  -- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
  -- (c) Copyright MT AG, 2021-2022.
  -- (c) Copyright Flowquest Limited and / or affiliates. 2021-2025.
  --
  -- Created    22-Mar-2021  Richard Allen (Flowquest, for MT AG)
  -- Modified   12-Apr-2022  Richard Allen (Oracle)
  -- Modified   11-Feb-2024  Richard Allen (Flowquest)
  --
  */  
  type t_expr_rec is record
  ( expr_id             flow_object_expressions.expr_id%type
  , expr_objt_id        flow_object_expressions.expr_objt_id%type
  , expr_set            flow_object_expressions.expr_set%type
  , expr_order          flow_object_expressions.expr_order%type
  , expr_var_name       flow_object_expressions.expr_var_name%type
  , expr_var_type       flow_object_expressions.expr_var_type%type
  , expr_type           flow_object_expressions.expr_type%type
  , expr_expression     flow_object_expressions.expr_expression%type
  , expr_source_type    flow_object_expressions.expr_source_type%type
  , expr_source         flow_object_expressions.expr_source%type
  , expr_objt_bpmn_id   flow_objects.objt_bpmn_id%type
  );

  type t_expr_set is table of t_expr_rec;

  function get_expression_set
  ( pi_objt_id      flow_objects.objt_id%type
  , pi_set          flow_object_expressions.expr_set%type
  ) return t_expr_set
  as
    l_expressions   t_expr_set;
  begin
    select expr.expr_id
         , expr.expr_objt_id
         , expr.expr_set
         , expr.expr_order
         , expr.expr_var_name
         , expr.expr_var_type
         , expr.expr_type
         , expr.expr_expression
          , expr.expr_source_type
          , expr.expr_source
         , objt.objt_bpmn_id as expr_objt_bpmn_id
    bulk collect into l_expressions
      from flow_object_expressions expr
      join flow_objects objt
        on objt.objt_id = expr.expr_objt_id
     where expr.expr_objt_id = pi_objt_id
       and expr.expr_set = pi_set
     order by expr.expr_order asc
    ;
    return l_expressions;
  end get_expression_set;

  /**********************************************************************
  **
  ** Process various expression types
  **
  ***********************************************************************
  */

  procedure set_static
  ( pi_prcs_id      flow_processes.prcs_id%type
  , pi_sbfl_id      flow_subflows.sbfl_id%type
  , pi_step_key     flow_subflows.sbfl_step_key%type
  , pi_expression   t_expr_rec
  , pi_var_scope    flow_subflows.sbfl_scope%type
  , pi_expr_scope   flow_subflows.sbfl_scope%type  
  )
  as 
    l_expression_text   flow_object_expressions.expr_expression%type;
    l_result_rec        flow_proc_vars_int.t_proc_var_value;
  begin
    apex_debug.enter
    ( 'flow_expressions.set_static'
    , 'expr_var_name', pi_expression.expr_var_name
    , 'pi_expression.expr_var_type', pi_expression.expr_var_type
    , 'pi_expression.expr_expression' , pi_expression.expr_expression
    );

    l_expression_text := pi_expression.expr_expression;
    -- substitute any F4A Process Variables
    flow_proc_vars_int.do_substitution
    ( pi_prcs_id => pi_prcs_id
    , pi_sbfl_id => pi_sbfl_id
    , pi_scope   => pi_expr_scope
    , pi_step_key => pi_step_key
    , pio_string => l_expression_text
    );

    l_result_rec.var_name := pi_expression.expr_var_name;
    l_result_rec.var_type := pi_expression.expr_var_type;
    
    case pi_expression.expr_var_type 
    when flow_constants_pkg.gc_prov_var_type_varchar2 then
        l_result_rec.var_vc2   := l_expression_text;
    when flow_constants_pkg.gc_prov_var_type_number then
        l_result_rec.var_num   := l_expression_text;
    when flow_constants_pkg.gc_prov_var_type_date then
        -- test date is in our required format
        begin
          if l_expression_text != to_char  ( to_date ( l_expression_text
                                                    , flow_constants_pkg.gc_prov_default_date_format )
                                          , flow_constants_pkg.gc_prov_default_date_format ) then 
          raise e_var_exp_date_format_error;
          end if;
        exception
          when others then
            raise e_var_exp_date_format_error;
        end;
        l_result_rec.var_date   := to_date(l_expression_text, flow_constants_pkg.gc_prov_default_date_format);
    when flow_constants_pkg.gc_prov_var_type_tstz then
        -- test timestamp is in our required format
        begin
          if l_expression_text != to_char ( to_timestamp_tz ( l_expression_text
                                          , flow_constants_pkg.gc_prov_default_tstz_format )
                                          , flow_constants_pkg.gc_prov_default_tstz_format ) then 
            raise e_var_exp_date_format_error;
          end if;
        exception
          when others then
            raise e_var_exp_date_format_error;
        end;
        l_result_rec.var_tstz := to_timestamp_tz(l_expression_text, flow_constants_pkg.gc_prov_default_tstz_format);
    when flow_constants_pkg.gc_prov_var_type_json then
        -- test is correct json (lax)
        begin
          if l_expression_text is not json then
            raise e_var_exp_json_format_error;
          end if;
        exception
          when others then
            raise e_var_exp_json_format_error;
        end;
        l_result_rec.var_json := l_expression_text;
    end case;
    -- set proc variable
    flow_proc_vars_int.set_var 
    ( pi_prcs_id        => pi_prcs_id
    , pi_var_value      => l_result_rec
    , pi_sbfl_id        => pi_sbfl_id
    , pi_objt_bpmn_id   => pi_expression.expr_objt_bpmn_id
    , pi_expr_set       => pi_expression.expr_set    
    , pi_scope          => pi_var_scope
    );
  exception
    when e_var_exp_date_format_error then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_sbfl_id        => pi_sbfl_id
      , pi_message_key    => 'var_exp_date_format'
      , p0 => pi_sbfl_id
      , p1 => pi_expression.expr_var_name
      , p2 => pi_expression.expr_set
      );
      -- $F4AMESSAGE 'var_exp_date_format' || 'Error setting Process Variable %1: Incorrect Date Format (Subflow: %0, Set: %3.)'   
    when e_var_exp_json_format_error then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_sbfl_id        => pi_sbfl_id
      , pi_message_key    => 'var_exp_json_format'
      , p0 => pi_sbfl_id
      , p1 => pi_expression.expr_var_name
      , p2 => pi_expression.expr_set
      );
      -- $F4AMESSAGE 'var_exp_json_format' || 'Error setting Process Variable %1: Incorrect JSON Format (Subflow: %0, Set: %3.)'     
    when others then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_sbfl_id        => pi_sbfl_id
      , pi_message_key    => 'var_exp_static_general'
      , p0 => pi_prcs_id
      , p1 => pi_expression.expr_var_name
      , p2 => pi_expression.expr_set
      );
      -- $F4AMESSAGE 'var_exp_static_general' || 'Error setting process variable %1 in process id %0 (set %2).  See error in event log.'
  end set_static;

  procedure set_proc_var
  ( pi_prcs_id      flow_processes.prcs_id%type
  , pi_sbfl_id      flow_subflows.sbfl_id%type
  , pi_expression   t_expr_rec
  , pi_var_scope    flow_subflows.sbfl_scope%type
  , pi_expr_scope   flow_subflows.sbfl_scope%type
  )
  as 
    l_result_rec        flow_proc_vars_int.t_proc_var_value;
  begin
    apex_debug.enter
    ( 'flow_expressions.set_proc_var'
    , 'expr_var_name', pi_expression.expr_var_name
    , 'proc var' , pi_expression.expr_expression
    );

    l_result_rec.var_name := pi_expression.expr_var_name;
    l_result_rec.var_type := pi_expression.expr_var_type;

    case pi_expression.expr_var_type 
    when flow_constants_pkg.gc_prov_var_type_varchar2 then
        l_result_rec.var_vc2 :=   flow_proc_vars_int.get_var_vc2 
                                    ( pi_prcs_id  => pi_prcs_id
                                    , pi_var_name => pi_expression.expr_expression
                                    , pi_scope    => pi_expr_scope
                                    );    
    when flow_constants_pkg.gc_prov_var_type_date then
        l_result_rec.var_date  := flow_proc_vars_int.get_var_date 
                                    ( pi_prcs_id  => pi_prcs_id
                                    , pi_var_name => pi_expression.expr_expression
                                    , pi_scope    => pi_expr_scope
                                    );  
    when flow_constants_pkg.gc_prov_var_type_number then
        l_result_rec.var_num   := flow_proc_vars_int.get_var_num
                                    ( pi_prcs_id  => pi_prcs_id
                                    , pi_var_name => pi_expression.expr_expression
                                    , pi_scope    => pi_expr_scope                             
                                    );   
    when flow_constants_pkg.gc_prov_var_type_clob then
        l_result_rec.var_clob  := flow_proc_vars_int.get_var_clob 
                                    ( pi_prcs_id  => pi_prcs_id
                                    , pi_var_name => pi_expression.expr_expression
                                    , pi_scope    => pi_expr_scope
                                    );
    when flow_constants_pkg.gc_prov_var_type_tstz then
        l_result_rec.var_tstz :=  flow_proc_vars_int.get_var_tstz
                                    ( pi_prcs_id  => pi_prcs_id
                                    , pi_var_name => pi_expression.expr_expression
                                    , pi_scope    => pi_expr_scope
                                    );  
    when flow_constants_pkg.gc_prov_var_type_json then
        l_result_rec.var_json  := flow_proc_vars_int.get_var_json 
                                    ( pi_prcs_id  => pi_prcs_id
                                    , pi_var_name => pi_expression.expr_expression
                                    , pi_scope    => pi_expr_scope
                                    );
    end case; 
    -- set proc variable
    flow_proc_vars_int.set_var 
    ( pi_prcs_id        => pi_prcs_id
    , pi_var_value      => l_result_rec
    , pi_sbfl_id        => pi_sbfl_id
    , pi_objt_bpmn_id   => pi_expression.expr_objt_bpmn_id
    , pi_expr_set       => pi_expression.expr_set    
    , pi_scope          => pi_var_scope
    );
  exception
    when others then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_sbfl_id        => pi_sbfl_id
      , pi_message_key    => 'var_exp_static_general'
      , p0 => pi_prcs_id
      , p1 => pi_expression.expr_var_name
      , p2 => pi_expression.expr_set
      );
      -- $F4AMESSAGE 'var_exp_static_general' || 'Error setting process variable %1 in process id %0 (set %2).  See error in event log.'      
  end set_proc_var;

  procedure set_sql
  ( pi_prcs_id        flow_processes.prcs_id%type
  , pi_expression     t_expr_rec
  , pi_sbfl_id        flow_subflows.sbfl_id%type
  , pi_step_key       flow_subflows.sbfl_step_key%type
  , pi_var_scope      flow_subflows.sbfl_scope%type
  , pi_expr_scope     flow_subflows.sbfl_scope%type
  ) 
  as  
    l_result_rec      flow_proc_vars_int.t_proc_var_value;
  begin
      apex_debug.enter
    ( 'flow_expressions.set_sql'
    , 'expr_var_name', pi_expression.expr_var_name
    , 'sql text' , pi_expression.expr_expression
    );

    l_result_rec := flow_db_exec.exec_flows_sql
                    ( pi_prcs_id      => pi_prcs_id
                    , pi_sbfl_id      => pi_sbfl_id
                    , pi_sql_text     => pi_expression.expr_expression
                    , pi_result_type  => pi_expression.expr_var_type
                    , pi_scope        => pi_expr_scope
                    , pi_step_key     => pi_step_key
                    , pi_expr_type    => pi_expression.expr_type
                    );

    l_result_rec.var_name   := pi_expression.expr_var_name;

    flow_proc_vars_int.set_var 
    ( pi_prcs_id        => pi_prcs_id
    , pi_var_value      => l_result_rec
    , pi_sbfl_id        => pi_sbfl_id
    , pi_objt_bpmn_id   => pi_expression.expr_objt_bpmn_id
    , pi_expr_set       => pi_expression.expr_set
    , pi_scope          => pi_var_scope
    );

  exception
    when others then
      apex_debug.error
      ( p_message => 'Error setting process variable %0 for process id %1. SQLERRM: %2'
      , p0        => pi_expression.expr_var_name
      , p1        => pi_prcs_id
      , p2        => sqlerrm
      );
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_sbfl_id        => pi_sbfl_id
      , pi_message_key    => 'var_exp_sql_other'
      , p0 => pi_prcs_id
      , p1 => pi_expression.expr_var_name
      , p2 => pi_expression.expr_set
      );
      -- $F4AMESSAGE 'var_exp_sql_other' || 'Error setting process variable %1 in process id %0 (set %2).  SQL error shown in event log.'    
  end set_sql;

  procedure set_plsql         
  ( pi_prcs_id      flow_processes.prcs_id%type
  , pi_expression   t_expr_rec
  , pi_sbfl_id      flow_subflows.sbfl_id%type
  , pi_step_key     flow_subflows.sbfl_step_key%type
  , pi_var_scope    flow_subflows.sbfl_scope%type
  , pi_expr_scope   flow_subflows.sbfl_scope%type
  )
  as 
    l_result_rec                flow_proc_vars_int.t_proc_var_value;
  begin
    apex_debug.enter
    ( 'flow_expressions.set_plsql'
    , 'expr_var_name', pi_expression.expr_var_name
    , 'plsql text' , pi_expression.expr_expression
    );

    l_result_rec := flow_db_exec.exec_flows_plsql
                    ( pi_prcs_id      => pi_prcs_id
                    , pi_sbfl_id      => pi_sbfl_id
                    , pi_plsql_text   => pi_expression.expr_expression
                    , pi_result_type  => pi_expression.expr_var_type
                    , pi_scope        => pi_expr_scope
                    , pi_step_key     => pi_step_key
                    , pi_expr_type   => pi_expression.expr_type
                    );
    l_result_rec.var_name   := pi_expression.expr_var_name;

    -- set proc variable
    flow_proc_vars_int.set_var 
    ( pi_prcs_id        => pi_prcs_id
    , pi_var_value      => l_result_rec
    , pi_sbfl_id        => pi_sbfl_id
    , pi_objt_bpmn_id   => pi_expression.expr_objt_bpmn_id
    , pi_expr_set       => pi_expression.expr_set    
    , pi_scope          => pi_var_scope
    );

  exception
    when others then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_sbfl_id        => pi_sbfl_id
      , pi_message_key    => 'var_exp_plsql_error'
      , p0 => pi_sbfl_id
      , p1 => pi_expression.expr_var_name
      , p2 => pi_expression.expr_set
      );
      -- $F4AMESSAGE 'var_exp_plsql_error' || 'Subflow : %0 Error in %2 expression for Variable : %1'
  end set_plsql;  

  procedure set_json_path
  ( pi_prcs_id      flow_processes.prcs_id%type
  , pi_expression   t_expr_rec
  , pi_sbfl_id      flow_subflows.sbfl_id%type
  , pi_step_key     flow_subflows.sbfl_step_key%type
  , pi_var_scope    flow_subflows.sbfl_scope%type
  , pi_expr_scope   flow_subflows.sbfl_scope%type
  )
  as
    l_result_rec        flow_proc_vars_int.t_proc_var_value;
    l_source_json       clob;
    l_source_type       varchar2(50 char);
    l_source_name       varchar2(50 char);
    l_path              varchar2(4000 char);
    l_json_fragment     clob;
    l_scalar_text       varchar2(32767);
    l_json_scalar       clob;
    l_has_value         boolean := false;
  begin
    apex_debug.enter
    ( 'flow_expressions.set_json_path'
    , 'expr_var_name', pi_expression.expr_var_name
    , 'expr_var_type', pi_expression.expr_var_type
    , 'expr_path', pi_expression.expr_expression
    , 'expr_source_type', pi_expression.expr_source_type
    , 'expr_source', pi_expression.expr_source
    );

    l_result_rec.var_name := pi_expression.expr_var_name;
    l_result_rec.var_type := pi_expression.expr_var_type;

    l_source_type := lower(pi_expression.expr_source_type);
    l_source_name := pi_expression.expr_source;
    l_path := pi_expression.expr_expression;

    if l_source_type is null then
      l_source_type := 'processvariable';
    end if;

    case l_source_type
      when 'processvariable' then
        if l_source_name is null then
          apex_debug.warn('JSONPath expression missing source variable name.');
        else
          l_source_json := flow_proc_vars_int.get_var_json
                           ( pi_prcs_id  => pi_prcs_id
                           , pi_var_name => l_source_name
                           , pi_scope    => pi_expr_scope
                           );
          if l_source_json is null then
            l_source_json := flow_proc_vars_int.get_var_clob
                             ( pi_prcs_id  => pi_prcs_id
                             , pi_var_name => l_source_name
                             , pi_scope    => pi_expr_scope
                             );
          end if;
        end if;

      when 'taskoutput' then
        if pi_expression.expr_set not in ( flow_constants_pkg.gc_expr_set_after_task
                                         , flow_constants_pkg.gc_expr_set_on_event ) then
          apex_debug.warn('taskOutput source used outside afterTask/onEvent expression set.');
        else
          select sbfl_task_output_parameters
            into l_source_json
            from flow_subflows
           where sbfl_id = pi_sbfl_id;
        end if;

      when 'taskinput' then
        if pi_expression.expr_set != flow_constants_pkg.gc_expr_set_after_task then
          apex_debug.warn('taskInput source used outside afterTask expression set.');
        else
          select sbfl_task_input_parameters
            into l_source_json
            from flow_subflows
           where sbfl_id = pi_sbfl_id;
        end if;

      else
        apex_debug.warn('Unsupported JSONPath source type: ' || pi_expression.expr_source_type);
    end case;

    if l_source_json is null or l_source_json is not json then
      apex_debug.warn('JSONPath source is null or not JSON for variable %0.', pi_expression.expr_var_name);
    else
      if pi_expression.expr_var_type = flow_constants_pkg.gc_prov_var_type_json then
        begin
          l_json_fragment := json_query(l_source_json, l_path returning clob);
        exception
          when others then
            apex_debug.error(
              p_message => 'JSONPath error for path %0: %1'
            , p0 => l_path
            , p1 => sqlerrm
            );
            raise e_var_exp_jsonpath_error;
        end;

        if l_json_fragment is not null then
          l_has_value := true;
          if pi_expression.expr_var_type = flow_constants_pkg.gc_prov_var_type_json then
            l_result_rec.var_json := l_json_fragment;
          else
            l_result_rec.var_clob := l_json_fragment;
          end if;
        end if;
      end if;

      if not l_has_value then
        case pi_expression.expr_var_type
          when flow_constants_pkg.gc_prov_var_type_varchar2 then
            l_scalar_text := json_value(l_source_json, l_path returning varchar2);
            l_result_rec.var_vc2 := l_scalar_text;
            l_has_value := (l_scalar_text is not null);
          when flow_constants_pkg.gc_prov_var_type_number then
            l_result_rec.var_num := json_value(l_source_json, l_path returning number);
            l_has_value := (l_result_rec.var_num is not null);
          when flow_constants_pkg.gc_prov_var_type_date then
            l_scalar_text := json_value(l_source_json, l_path returning varchar2);
            if l_scalar_text is not null then
              begin
                if l_scalar_text != to_char( to_date( l_scalar_text, flow_constants_pkg.gc_prov_default_date_format )
                                           , flow_constants_pkg.gc_prov_default_date_format ) then
                  raise e_var_exp_date_format_error;
                end if;
              exception
                when others then
                  raise e_var_exp_date_format_error;
              end;
              l_result_rec.var_date := to_date(l_scalar_text, flow_constants_pkg.gc_prov_default_date_format);
              l_has_value := true;
            end if;
          when flow_constants_pkg.gc_prov_var_type_tstz then
            l_scalar_text := json_value(l_source_json, l_path returning varchar2);
            if l_scalar_text is not null then
              begin
                if l_scalar_text != to_char( to_timestamp_tz( l_scalar_text, flow_constants_pkg.gc_prov_default_tstz_format )
                                           , flow_constants_pkg.gc_prov_default_tstz_format ) then
                  raise e_var_exp_date_format_error;
                end if;
              exception
                when others then
                  raise e_var_exp_date_format_error;
              end;
              l_result_rec.var_tstz := to_timestamp_tz(l_scalar_text, flow_constants_pkg.gc_prov_default_tstz_format);
              apex_debug.message ('Parsed timestamp with timezone: %0', l_result_rec.var_tstz);
              l_has_value := true;
            end if;
          when flow_constants_pkg.gc_prov_var_type_clob then
            l_scalar_text := json_value(l_source_json, l_path returning varchar2(32767));
            if l_scalar_text is not null then
              l_result_rec.var_clob := to_clob(l_scalar_text);
              l_has_value := true;
            else
              l_result_rec.var_clob := json_query(l_source_json, l_path returning clob);
              l_has_value := (l_result_rec.var_clob is not null);
            end if;
        end case;
      end if;
    end if;

    if not l_has_value then
      apex_debug.warn('JSONPath expression returned null for variable %0.', pi_expression.expr_var_name);
    end if;

    flow_proc_vars_int.set_var
    ( pi_prcs_id        => pi_prcs_id
    , pi_var_value      => l_result_rec
    , pi_sbfl_id        => pi_sbfl_id
    , pi_objt_bpmn_id   => pi_expression.expr_objt_bpmn_id
    , pi_expr_set       => pi_expression.expr_set
    , pi_scope          => pi_var_scope
    );

  exception
    when e_var_exp_date_format_error then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_sbfl_id        => pi_sbfl_id
      , pi_message_key    => 'var_exp_date_format'
      , p0 => pi_sbfl_id
      , p1 => pi_expression.expr_var_name
      , p2 => pi_expression.expr_set
      );
    when e_var_exp_json_format_error then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_sbfl_id        => pi_sbfl_id
      , pi_message_key    => 'var_exp_json_format'
      , p0 => pi_sbfl_id
      , p1 => pi_expression.expr_var_name
      , p2 => pi_expression.expr_set
      );
      -- $F4AMESSAGE 'var_exp_json_format' || 'Error setting Process Variable %1: Incorrect JSON Format (Subflow: %0, Set: %3.)'
    when e_var_exp_jsonpath_error then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_sbfl_id        => pi_sbfl_id
      , pi_message_key    => 'var_exp_jsonpath_error'
      , p0 => pi_sbfl_id
      , p1 => pi_expression.expr_var_name
      , p2 => pi_expression.expr_expression
      , p3 => pi_expression.expr_set
      );
      -- $F4AMESSAGE 'var_exp_jsonpath_error' || 'Error setting Process Variable %1: Invalid JSONPath expression "%2" (Subflow: %0, Set: %3).'
    when others then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_sbfl_id        => pi_sbfl_id
      , pi_message_key    => 'var_exp_static_general'
      , p0 => pi_prcs_id
      , p1 => pi_expression.expr_var_name
      , p2 => pi_expression.expr_set
      );
  end set_json_path;

  /**********************************************************************
  **
  ** Main Procedure
  **
  ***********************************************************************
  */

  procedure process_expressions
  ( pi_objt_id      flow_objects.objt_id%type
  , pi_set          flow_object_expressions.expr_set%type
  , pi_prcs_id      flow_processes.prcs_id%type
  , pi_sbfl_id      flow_subflows.sbfl_id%type
  , pi_step_key     flow_subflows.sbfl_step_key%type
  , pi_var_scope    flow_subflows.sbfl_scope%type
  , pi_expr_scope   flow_subflows.sbfl_scope%type
  )
  as
    l_expressions   t_expr_set;
  begin
    apex_debug.enter
    ( 'process_expressions'
    , 'pi_objt_id', pi_objt_id
    , 'pi_set' , pi_set
    , 'pi_var_scope' , pi_var_scope
    , 'pi_expr_scope', pi_expr_scope
    );

    l_expressions := get_expression_set
    ( pi_objt_id => pi_objt_id
    , pi_set     => pi_set
    );
    if l_expressions.count > 0 then 
      -- set context
      flow_globals.set_context
      ( pi_prcs_id      => pi_prcs_id
      , pi_sbfl_id      => pi_sbfl_id
      , pi_scope        => pi_expr_scope
      , pi_step_key     => pi_step_key
      , pi_loop_counter => flow_engine_util.get_loop_counter(pi_sbfl_id => pi_sbfl_id)
      );
      apex_debug.trace 
      ( p_message => 'l_expressions.count: %0'
      , p0        => l_expressions.count
      );
      -- step through expressions
      for i in 1..l_expressions.count loop
        -- process expression
        case 
          when l_expressions(i).expr_type = flow_constants_pkg.gc_expr_type_static then
            set_static 
            ( pi_prcs_id      => pi_prcs_id
            , pi_sbfl_id      => pi_sbfl_id
            , pi_expression   => l_expressions(i)
            , pi_var_scope    => pi_var_scope
            , pi_step_key     => pi_step_key
            , pi_expr_scope   => pi_expr_scope 
            );
          when l_expressions(i).expr_type = flow_constants_pkg.gc_expr_type_proc_var then
            set_proc_var
            ( pi_prcs_id      => pi_prcs_id
            , pi_sbfl_id      => pi_sbfl_id
            , pi_expression   => l_expressions(i)
            , pi_var_scope    => pi_var_scope
            , pi_expr_scope   => pi_expr_scope 
            );
          when l_expressions(i).expr_type = flow_constants_pkg.gc_expr_type_sql  
            or l_expressions(i).expr_type = flow_constants_pkg.gc_expr_type_sql_delimited_list
            or l_expressions(i).expr_type = flow_constants_pkg.gc_expr_type_sql_json_array
          then
            set_sql
            ( pi_prcs_id      => pi_prcs_id
            , pi_expression   => l_expressions(i)
            , pi_sbfl_id      => pi_sbfl_id
            , pi_step_key     => pi_step_key
            , pi_var_scope    => pi_var_scope
            , pi_expr_scope   => pi_expr_scope             
            );  
          when l_expressions(i).expr_type in ( flow_constants_pkg.gc_expr_type_plsql_expression
                                             , flow_constants_pkg.gc_expr_type_plsql_raw_expression
                                             , flow_constants_pkg.gc_expr_type_plsql_function_body
                                             , flow_constants_pkg.gc_expr_type_plsql_raw_function_body )
          then
            set_plsql
            ( pi_prcs_id      => pi_prcs_id
            , pi_expression   => l_expressions(i)
            , pi_sbfl_id      => pi_sbfl_id
            , pi_step_key     => pi_step_key
            , pi_var_scope    => pi_var_scope
            , pi_expr_scope   => pi_expr_scope             
            );  
          when l_expressions(i).expr_type = flow_constants_pkg.gc_expr_type_json_path then
            set_json_path
            ( pi_prcs_id      => pi_prcs_id
            , pi_expression   => l_expressions(i)
            , pi_sbfl_id      => pi_sbfl_id
            , pi_step_key     => pi_step_key
            , pi_var_scope    => pi_var_scope
            , pi_expr_scope   => pi_expr_scope
            );
          else
              pragma coverage ('not_feasible');
              null;
        end case;
      end loop;
    end if;
  end process_expressions;

  -- overloaded process_expressions that accepts a objt_bpmn_id rather than an objt_id
  procedure process_expressions
  ( pi_objt_bpmn_id flow_objects.objt_bpmn_id%type
  , pi_set          flow_object_expressions.expr_set%type
  , pi_prcs_id      flow_processes.prcs_id%type
  , pi_sbfl_id      flow_subflows.sbfl_id%type
  , pi_step_key     flow_subflows.sbfl_step_key%type
  , pi_var_scope    flow_subflows.sbfl_scope%type
  , pi_expr_scope   flow_subflows.sbfl_scope%type
  )
  is 
    l_objt_id       flow_objects.objt_id%type;
  begin 
    apex_debug.enter
    ( 'process_expressions'
    , 'pi_objt_bpmn_id', pi_objt_bpmn_id
    , 'pi_set' , pi_set
    , 'pi_var_scope' , pi_var_scope
    , 'pi_expr_scope', pi_expr_scope
    );
    -- look up the objt_id
    select objt.objt_id
      into l_objt_id
      from flow_objects objt
      join flow_subflows sbfl 
        on sbfl.sbfl_dgrm_id = objt.objt_dgrm_id
     where sbfl.sbfl_id = pi_sbfl_id 
       and objt.objt_bpmn_id = pi_objt_bpmn_id
    ;
    process_expressions
    ( pi_objt_id      => l_objt_id
    , pi_set          => pi_set
    , pi_prcs_id      => pi_prcs_id
    , pi_sbfl_id      => pi_sbfl_id
    , pi_step_key     => pi_step_key
    , pi_var_scope    => pi_var_scope
    , pi_expr_scope   => pi_expr_scope 
    );
  exception
    when no_data_found then
      pragma coverage ('not_feasible');
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_sbfl_id        => pi_sbfl_id
      , pi_message_key    => 'var_exp_object_not_found'
      , p0 => pi_objt_bpmn_id
      );
      -- $F4AMESSAGE 'var_exp_object_not_found' || 'Internal error looking up object %0 in process_expressions.  SQL error shown in debug output.'  
  end process_expressions; 
  
end flow_expressions;
/

create or replace package body flow_gateways
as 
/* 
-- Flows for APEX - flow_gateways.pkb
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright MT AG, 2021-2022.
-- (c) Copyright Flowquest Consulting Limited. 2021-2025
--
-- Created    06-May-2021  Richard Allen (Flowquest, for MT AG)
-- Modified   12-Apr-2022  Richard Allen (Oracle)
-- Modified   2022-07-18   Moritz Klein (MT AG)
-- Modified   09-Jan-2024  Richard Allen, Flowquest Consulting
--
*/
  type t_new_sbfls is table of flow_types_pkg.t_subflow_context;

  e_no_route_found          exception;
  e_bad_routing_expression  exception;
  lock_timeout              exception;
  pragma exception_init (lock_timeout, -3006);

  procedure get_nearest_previous_opening_parincl_gateway
  ( pi_sbfl_rec                in  flow_subflows%rowtype
  , po_nearest_gateway_bpmn_id out flow_objects.objt_bpmn_id%type
  , po_nearest_gateway_type    out flow_objects.objt_tag_name%type
  , po_nearest_gateway_name    out flow_objects.objt_name%type
  , po_num_steps               out integer
  )
  is
    l_gateway_bpmn_id   flow_objects.objt_bpmn_id%type;
    l_current_object    flow_objects.objt_bpmn_id%type;
    l_gateway_type      flow_objects.objt_tag_name%type;
    l_gateway_name      flow_objects.objt_name%type;
    l_num_steps         integer;
  begin
    apex_debug.enter
    ( 'get_nearest_previous_opening_parincl_gateway'
    , 'pi_sbfl_rec.sbfl_current' , pi_sbfl_rec.sbfl_current
    );
    begin
       -- get nearest previous opening parallel or inclusve gateway
       with candidate_gateways as    
        ( select distinct prev_obj.objt_bpmn_id 
               , prev_obj.objt_tag_name
               , coalesce( prev_obj.objt_name, prev_obj.objt_bpmn_id) objt_name
               , prev_obj.objt_id
               , prev_obj.objt_dgrm_id
               , level as num_steps
            from flow_objects prev_obj
            join flow_connections conn
              on conn.conn_src_objt_id = prev_obj.objt_id
             and conn.conn_dgrm_id     = prev_obj.objt_dgrm_id
             and conn.conn_tag_name    = flow_constants_pkg.gc_bpmn_sequence_flow
            join flow_objects curr_obj
              on conn.conn_tgt_objt_id = curr_obj.objt_id
             and conn.conn_dgrm_id     = curr_obj.objt_dgrm_id
             and conn.conn_tag_name    = flow_constants_pkg.gc_bpmn_sequence_flow
           where curr_obj.objt_dgrm_id = pi_sbfl_rec.sbfl_dgrm_id
             and prev_obj.objt_tag_name in ('bpmn:inclusiveGateway','bpmn:parallelGateway')
           start with curr_obj.objt_bpmn_id = pi_sbfl_rec.sbfl_current
          connect by  curr_obj.objt_tag_name not in ('bpmn:inclusiveGateway','bpmn:parallelGateway', 'bpmn:startEvent', 'bpmn:boundaryEvent')
                  and curr_obj.objt_id = prior prev_obj.objt_id
          order by level 
        )
     select candidate_gateways.objt_bpmn_id
          , candidate_gateways.objt_tag_name
          , candidate_gateways.objt_name
          , candidate_gateways.num_steps
       into l_gateway_bpmn_id
          , l_gateway_type
          , l_gateway_name
          , l_num_steps
      from candidate_gateways
      where ( select count (back_links.conn_id)
                from flow_connections back_links
               where back_links.conn_tgt_objt_id = candidate_gateways.objt_id
                 and back_links.conn_tag_name    = flow_constants_pkg.gc_bpmn_sequence_flow
                 and back_links.conn_dgrm_id     = candidate_gateways.objt_dgrm_id
            ) = 1
        ;
    exception
      when no_data_found then
        flow_errors.handle_instance_error
        ( pi_prcs_id      => pi_sbfl_rec.sbfl_prcs_id
        , pi_message_key  => 'gateway-no-previous-gw'
        );
        -- $F4AMESSAGE 'gateway-no-previous-gw' || 'No previous opening parallel or inclusive gateway found for subflow %0.'
      when too_many_rows then
        flow_errors.handle_instance_error
        ( pi_prcs_id      => pi_sbfl_rec.sbfl_prcs_id
        , pi_message_key  => 'gateway-multiple-previous-gws'
        );
        -- $F4AMESSAGE 'gateway-multiple-previous-gws' || 'Multiple previous opening parallel or inclusive gateways found for subflow %0.'
    end;
    apex_debug.message ( 'Nearest previous opening parallel or inclusive gateway: %0 %1 %2 %3'
                       , l_gateway_bpmn_id
                       , l_gateway_type
                       , l_gateway_name
                       , l_num_steps
                       );
    po_nearest_gateway_bpmn_id := l_gateway_bpmn_id;
    po_nearest_gateway_type    := l_gateway_type;
    po_nearest_gateway_name    := l_gateway_name;  
    po_num_steps               := l_num_steps;  
  end get_nearest_previous_opening_parincl_gateway;

  function get_matching_opening_gateway
  ( pi_sbfl_rec       in flow_subflows%rowtype
  ) return flow_objects.objt_bpmn_id%type
  is
    l_gateway_rec         flow_objects%rowtype;
    l_tgt_objt_bpmn_id    flow_objects.objt_bpmn_id%type;
  begin
    apex_debug.enter
    ( 'get_matching_opening_gateway'
    , 'pi_sbfl_rec.sbfl_current' , pi_sbfl_rec.sbfl_current
    , 'pi_sbfl_rec.sbfl_dgrm_id' , pi_sbfl_rec.sbfl_dgrm_id
    , 'pi_sbfl_rec.sbfl_status'  , pi_sbfl_rec.sbfl_status
    );
    -- get the matching object from the subflow_log record for the completed closing gateway
    begin
      select distinct sflg.sflg_matching_object
        into l_tgt_objt_bpmn_id
        from flow_subflow_log sflg
       where sflg_prcs_id        = pi_sbfl_rec.sbfl_prcs_id
         and sflg_sbfl_id        = pi_sbfl_rec.sbfl_id
         and sflg_objt_id        = pi_sbfl_rec.sbfl_current
      ;
    exception
      when no_data_found then
        -- migration issue from pre 25.1 - no matching object - just can't rewind here!
        l_tgt_objt_bpmn_id  := null;
      when others then
        flow_errors.handle_instance_error
        ( pi_prcs_id      => pi_sbfl_rec.sbfl_prcs_id
        , pi_message_key  => 'gateway-matching-object-error'
        );
        -- $F4AMESSAGE 'gateway-matching-object-error' || 'Error retrieving matching gateway object for subflow %0, current step %1.'
    end;
    
    apex_debug.message ( p_message => 'Matching opening gateway: %0 '
                       , p0 => l_tgt_objt_bpmn_id
                       );
    return l_tgt_objt_bpmn_id;
  end get_matching_opening_gateway;

  procedure get_nearest_previous_gateway
  ( pi_sbfl_rec                in  flow_subflows%rowtype
  , po_nearest_gateway_bpmn_id out flow_objects.objt_bpmn_id%type
  , po_nearest_gateway_type    out flow_objects.objt_tag_name%type
  , po_nearest_gateway_name    out flow_objects.objt_name%type
  , po_num_steps               out integer
  )
  is
    l_gateway_bpmn_id   flow_objects.objt_bpmn_id%type;
    l_current_object    flow_objects.objt_bpmn_id%type;
    l_gateway_type      flow_objects.objt_tag_name%type;
    l_gateway_name      flow_objects.objt_name%type;
    l_num_steps         integer;
  begin
    -- get nearest previous gateway
    begin
        select prev_obj.objt_bpmn_id 
             , prev_obj.objt_tag_name
             , coalesce( prev_obj.objt_name, prev_obj.objt_bpmn_id)
             , level
          into l_gateway_bpmn_id
             , l_gateway_type
             , l_gateway_name
             , l_num_steps
          from flow_objects prev_obj
          join flow_connections conn
            on conn.conn_src_objt_id = prev_obj.objt_id
           and conn.conn_dgrm_id     = prev_obj.objt_dgrm_id
           and conn.conn_tag_name    = flow_constants_pkg.gc_bpmn_sequence_flow
          join flow_objects curr_obj
            on conn.conn_tgt_objt_id = curr_obj.objt_id
           and conn.conn_dgrm_id     = curr_obj.objt_dgrm_id
           and conn.conn_tag_name    = flow_constants_pkg.gc_bpmn_sequence_flow
         where curr_obj.objt_dgrm_id = pi_sbfl_rec.sbfl_dgrm_id
           and prev_obj.objt_tag_name in ('bpmn:eventBasedGateway','bpmn:inclusiveGateway','bpmn:parallelGateway',  'bpmn:exclusiveGateway')
         start with curr_obj.objt_bpmn_id = pi_sbfl_rec.sbfl_current
        connect by  curr_obj.objt_tag_name not in ('bpmn:eventBasedGateway','bpmn:inclusiveGateway','bpmn:parallelGateway', 'bpmn:startEvent', 'bpmn:exclusiveGateway', 'bpmn:boundaryEvent')
                and curr_obj.objt_id = prior prev_obj.objt_id
        order by level
        fetch first 1 row only
        ;
    exception
      when no_data_found then
        flow_errors.handle_instance_error
        ( pi_prcs_id      => pi_sbfl_rec.sbfl_prcs_id
        , pi_message_key  => 'gateway-no-previous-gw'
        );
        -- $F4AMESSAGE 'gateway-no-previous-gw' || 'No previous gateway found for subflow %0.'
      when too_many_rows then
        flow_errors.handle_instance_error
        ( pi_prcs_id      => pi_sbfl_rec.sbfl_prcs_id
        , pi_message_key  => 'gateway-multiple-previous-gws'
        );
        -- $F4AMESSAGE 'gateway-multiple-previous-gws' || 'Multiple previous gateways found for subflow %0.'
    end;
    po_nearest_gateway_bpmn_id := l_gateway_bpmn_id;
    po_nearest_gateway_type    := l_gateway_type;
    po_nearest_gateway_name    := l_gateway_name;
    po_num_steps               := l_num_steps;  
  end get_nearest_previous_gateway;

  function get_valid_routing_variable_routes
    ( pi_prcs_id            in flow_processes.prcs_id%type
    , pi_sbfl_id            in flow_subflows.sbfl_id%type
    , pi_objt_bpmn_id       in flow_objects.objt_bpmn_id%type
    , pi_objt_tag           in flow_objects.objt_tag_name%type 
    , pi_routing_variable   in flow_process_variables.prov_var_vc2%type  
    ) return apex_t_varchar2
  is 
    l_forward_routes          apex_t_varchar2;  -- routes specified in the routing variable
    l_possible_routes         apex_t_varchar2;  -- all possible forward routes from the splitting gateway
    l_bad_routes              apex_t_varchar2;  -- specified routes which are not valid routes
    l_bad_route_string        varchar2 (2000);
    e_gateway_invalid_route   exception;
  begin
    begin
      l_forward_routes := apex_string.split ( p_str => pi_routing_variable
                                            , p_sep => ':'
                                            );
      if pi_objt_tag = flow_constants_pkg.gc_bpmn_gateway_exclusive then
        if (l_forward_routes.count > 1) then
          l_bad_route_string := pi_routing_variable;
          apex_debug.info ( p_message => '-- exclusive gateway - routing variable contains more than one forward route %0'
                          , p0 => l_bad_route_string
                          );
          raise e_gateway_invalid_route;
        end if;
      end if;
      -- get the possible forward routes
      select conn.conn_bpmn_id
        bulk collect into l_possible_routes
        from flow_connections conn
        join flow_objects objt 
          on objt.objt_id      = conn.conn_src_objt_id
         and objt.objt_dgrm_id = conn.conn_dgrm_id 
        join flow_subflows sbfl
          on sbfl.sbfl_dgrm_id = conn.conn_dgrm_id
       where sbfl.sbfl_id      = pi_sbfl_id
         and objt.objt_bpmn_id = pi_objt_bpmn_id
      ;
      -- check all specified routes are valid
      l_bad_routes := l_forward_routes multiset except l_possible_routes;

      if l_bad_routes.count > 0 then
        -- we have some invalid routes in the routing variable
        l_bad_route_string := apex_string.join(l_bad_routes,',');
        apex_debug.message ( 
          p_message => 'Invalid routes found - count %0, bad routes: %1)'
        , p0 => l_bad_routes.count
        , p1 => l_bad_route_string 
        );
        raise e_gateway_invalid_route;
      end if;
    exception
      when e_gateway_invalid_route then
        flow_errors.handle_instance_error
        ( pi_prcs_id        => pi_prcs_id
        , pi_sbfl_id        => pi_sbfl_id
        , pi_message_key    => 'gateway-invalid-route'
        , p0 => pi_objt_bpmn_id 
        , p1 => pi_objt_bpmn_id||flow_constants_pkg.gc_prov_suffix_route
        , p2 => l_bad_route_string
        );
        -- $F4AMESSAGE 'gateway-invalid-route' || 'Error at gateway %0. Supplied variable %1 contains invalid route: %2'  
    end;
    return l_forward_routes;
  end get_valid_routing_variable_routes;

  function get_valid_routing_expression_routes
    ( pi_prcs_id            in flow_processes.prcs_id%type
    , pi_sbfl_id            in flow_subflows.sbfl_id%type
    , pi_scope              in flow_subflows.sbfl_scope%type
    , pi_objt_bpmn_id       in flow_objects.objt_bpmn_id%type
    , pi_objt_tag           in flow_objects.objt_tag_name%type 
    ) return apex_t_varchar2
  is
    l_forward_routes    apex_t_varchar2 := apex_t_varchar2();
    type t_possible_route  is record 
      ( conn_id         flow_connections.conn_id%type
      , conn_is_default flow_connections.conn_is_default%type
      , conn_sequence   flow_connections.conn_sequence%type
      , conn_bpmn_id    flow_connections.conn_bpmn_id%type
      , conn_expression clob
      , conn_language   flow_types_pkg.t_expr_type
      );
    type t_possible_routes is table of t_possible_route;
    l_possible_routes       t_possible_routes;
    l_take_route            boolean;
    l_expr                  clob;
    l_expr_type             flow_types_pkg.t_expr_type;
    l_bind_list             apex_plugin_util.t_bind_list;
    l_expressions           number;
    l_has_default           boolean;
    l_default_has_condition boolean;
    l_num_expected_exprs    number;
  begin
    -- get all valid forward routes, ordered by 
    select conn.conn_id
         , conn.conn_is_default
         , conn.conn_sequence
         , conn.conn_bpmn_id
         , conn.conn_attributes."conditionExpression"."expression" as conn_expression
         , conn.conn_attributes."conditionExpression"."language"   as conn_language
      bulk collect into l_possible_routes
      from flow_connections conn
      join flow_objects objt
        on conn.conn_dgrm_id      = objt.objt_dgrm_id
       and conn.conn_src_objt_id  = objt.objt_id
      join flow_subflows sbfl
        on sbfl.sbfl_dgrm_id      = objt.objt_dgrm_id
     where objt.objt_bpmn_id      = pi_objt_bpmn_id
       and sbfl.sbfl_id           = pi_sbfl_id
       and conn.conn_tag_name     = flow_constants_pkg.gc_bpmn_sequence_flow
     order by conn.conn_is_default asc, conn.conn_sequence asc
    ;

    apex_debug.info( p_message => '-- Found %0 possible routes.', p0 => l_possible_routes.count );

    -- check whether expressions are being used
    -- if so, raise exception if any non default path is missing an expression - assume a missing gw routing var)

    l_expressions           := 0;
    l_has_default           := false;
    l_default_has_condition  := false;

    for route in 1 ..l_possible_routes.count
    loop
      if l_possible_routes(route).conn_expression is not null then
        l_expressions := l_expressions +1;
      end if;
      if l_possible_routes(route).conn_is_default = 1 then
        l_has_default           := true;
        if l_possible_routes(route).conn_expression is not null then
          l_default_has_condition  := true;
        end if;
      end if;
    end loop;

    l_num_expected_exprs := l_possible_routes.count;
    if l_has_default and not l_default_has_condition then
      l_num_expected_exprs := l_num_expected_exprs - 1;
    end if;

    if l_expressions > 0  then
      if l_num_expected_exprs > l_expressions then
        raise e_no_route_found;
      end if;
    end if;

    -- evaluate each routing condition in sequence.  Treat no expression as unconditional

    if l_possible_routes.count > 0 then
      -- loop over routes
      for route in 1 .. l_possible_routes.count
      loop
        l_bind_list := apex_plugin_util.c_empty_bind_list;
        apex_debug.info( p_message => '-- Evaluating Route #%0, Language: %1, Expression: %2', p0 => route, p1 => l_possible_routes(route).conn_language, p2 => l_possible_routes(route).conn_expression );
        l_take_route := false;
        -- evaluate route expression
        l_expr      :=
          flow_engine_util.json_array_join
          ( 
            p_json_array => l_possible_routes(route).conn_expression
          );
        l_expr_type := l_possible_routes(route).conn_language;

        apex_debug.info (p_message => '--- unpacked gateway expression : %0 type : %1  '
          , p0 => l_expr
          , p1 => l_expr_type);

        if l_expr is null and l_possible_routes(route).conn_is_default = 0 then
          -- treat forward path as being false
          l_take_route := false;

          apex_debug.info (p_message => 'Expression contains no condition and will not be taken.'); 
        else 
          -- evaluate condition

          flow_proc_vars_int.do_substitution  ( pi_prcs_id   => pi_prcs_id 
                                              , pi_sbfl_id   => pi_sbfl_id 
                                              , pi_scope     => pi_scope 
                                              , pio_string   => l_expr 
                                              );      

          apex_debug.info (p_message => '--- after substitution - expression : %0 type : %1  '
            , p0 => l_expr
            , p1 => l_expr_type);

          l_bind_list := flow_proc_vars_int.get_bind_list ( pi_expr    => l_expr
                                                          , pi_prcs_id => pi_prcs_id
                                                          , pi_sbfl_id => pi_sbfl_id
                                                          , pi_scope   => pi_scope
                                                          );

          begin
            case l_expr_type  
            when flow_constants_pkg.gc_expr_type_plsql_expression then
              l_take_route := apex_plugin_util.get_plsql_expr_result_boolean ( p_plsql_expression => l_expr 
                                                                             , p_auto_bind_items  => false
                                                                             , p_bind_list        => l_bind_list
                                                                             );
            when flow_constants_pkg.gc_expr_type_plsql_function_body then
              l_take_route := apex_plugin_util.get_plsql_func_result_boolean ( p_plsql_function => l_expr 
                                                                             , p_auto_bind_items  => false
                                                                             , p_bind_list        => l_bind_list
                                                                             );          
            else       
              l_take_route := false;
            end case;
          exception
            when others then
              raise e_bad_routing_expression;
          end;
        end if;

        apex_debug.info (p_message => 'Routing Expresion evaluation result : %0  '
            , p0 => case l_take_route when true then 'true' else 'false' end );

        -- if valid, add to forward_routes
        if l_take_route or ( l_possible_routes(route).conn_is_default = 1 
                             and l_forward_routes.count = 0 )
        then
          l_forward_routes.extend;
          l_forward_routes(l_forward_routes.last) := l_possible_routes(route).conn_bpmn_id;
          if l_possible_routes(route).conn_is_default = 1 then
            apex_debug.info ( p_message => '--- gateway routing using default routing'); 
          end if;
          -- if exclusive gateway, break out - we have our route
          if pi_objt_tag = flow_constants_pkg.gc_bpmn_gateway_exclusive then
            return l_forward_routes;
          end if;
        end if;
      end loop;
    else
      raise e_no_route_found;
    end if;
    -- check that some routes were found
    if l_forward_routes.count = 0 then
      raise e_no_route_found;
    end if;
    return l_forward_routes;
  end get_valid_routing_expression_routes;

  function get_gateway_route
    ( pi_prcs_id        in flow_processes.prcs_id%type
    , pi_sbfl_id        in flow_subflows.sbfl_id%type
    , pi_objt_bpmn_id   in flow_objects.objt_bpmn_id%type
    , pi_objt_tag       in flow_objects.objt_tag_name%type
    , pi_scope          in flow_subflows.sbfl_scope%type
    ) return apex_t_varchar2
  is
    l_routing_variable      varchar2(2000);  -- 1 route for exclusiveGateway, 1 or more for inclusive (:sep)
    l_forward_routes        apex_t_varchar2 := apex_t_varchar2();
    l_num_routes            number := 0;
    l_default_route         flow_connections.conn_bpmn_id%type;

  begin
    begin
      -- check if route is in process variable
      l_routing_variable := flow_proc_vars_int.get_var_vc2 
                            ( pi_prcs_id  => pi_prcs_id
                            , pi_var_name => pi_objt_bpmn_id||flow_constants_pkg.gc_prov_suffix_route
                            , pi_scope    => pi_scope
                            );
      if l_routing_variable is not null then
        apex_debug.info( p_message => '-- Using Routing Variable (Legacy Mode).' );
        -- route from routing variable
        l_forward_routes := get_valid_routing_variable_routes ( pi_prcs_id          => pi_prcs_id
                                                              , pi_sbfl_id          => pi_sbfl_id
                                                              , pi_objt_bpmn_id     => pi_objt_bpmn_id
                                                              , pi_objt_tag         => pi_objt_tag
                                                              , pi_routing_variable => l_routing_variable
                                                              );   
        apex_debug.info ( p_message => '-- gateway routing using gateway routing variable.  Forward path: %0'
                        , p0 => l_routing_variable
                        );                                                                
      else 
        apex_debug.info( p_message => '-- Using Gateway Route Expressions or Default Routing.' );
        -- look for gateway routing expressions or default routing
        l_forward_routes := get_valid_routing_expression_routes ( pi_prcs_id          => pi_prcs_id
                                                                , pi_sbfl_id          => pi_sbfl_id
                                                                , pi_objt_bpmn_id     => pi_objt_bpmn_id
                                                                , pi_objt_tag         => pi_objt_tag
                                                                , pi_scope            => pi_scope
                                                                ); 
        apex_debug.info ( p_message => '-- gateway routing using gateway routing expressions or default path. Forward path: %0'
                        , p0 => apex_string.join (p_table => l_forward_routes, p_sep => ':')
                        );   
      end if; 
      if l_forward_routes.count = 0 then
        raise e_no_route_found;
      end if;
    exception
      when e_no_route_found then
        flow_errors.handle_instance_error
        ( pi_prcs_id        => pi_prcs_id
        , pi_sbfl_id        => pi_sbfl_id
        , pi_message_key    => 'gateway-no-route'
        , p0 => pi_objt_bpmn_id||flow_constants_pkg.gc_prov_suffix_route
        );
        -- $F4AMESSAGE 'gateway-no-route' || 'No gateway routing instruction provided in variable %0 and model contains no default route.'  
      when e_bad_routing_expression then
        flow_errors.handle_instance_error
        ( pi_prcs_id        => pi_prcs_id
        , pi_sbfl_id        => pi_sbfl_id
        , pi_message_key    => 'gateway-bad-expression'
        , p0 => pi_objt_bpmn_id||flow_constants_pkg.gc_prov_suffix_route
        );
        -- $F4AMESSAGE 'gateway-bad-expression' || 'Bad gateway routing expression.  This can occur if you attempt to bind a variable with embedded colon (:).'  
      when too_many_rows then
        flow_errors.handle_instance_error
        ( pi_prcs_id        => pi_prcs_id
        , pi_sbfl_id        => pi_sbfl_id
        , pi_message_key    => 'gateway-too-many-defaults'
        , p0 => pi_objt_bpmn_id
        );
        -- $F4AMESSAGE 'gateway-too-many-defaults' || 'More than one default route specified in model for Gateway %0.' 
    end;
    return l_forward_routes;
  end get_gateway_route;

  function gateway_merge
    ( p_sbfl_info     in flow_subflows%rowtype
    , p_step_info     in flow_types_pkg.flow_step_info
    ) return varchar2 -- returns forward status 'wait' or 'proceed'
  is 
    l_num_unfinished_subflows   number;
    l_gateway_forward_status    varchar2(10)  := 'wait';
    l_subflow                   flow_subflows.sbfl_id%type;
  begin  
    apex_debug.enter 
    ( 'gateway_merge'
    , 'p_sbfl_info.sbfl_current' , p_sbfl_info.sbfl_current
    , 'p_step_info.target_objt_ref' , p_step_info.target_objt_ref
    , 'p_sbfl_info.sbfl_last_completed', p_sbfl_info.sbfl_last_completed
    );
    -- set current subflow to status waiting,       
    update flow_subflows sbfl
        set sbfl.sbfl_status         = flow_constants_pkg.gc_sbfl_status_waiting_gateway
          , sbfl.sbfl_current        = p_step_info.target_objt_ref
          , sbfl.sbfl_last_update    = systimestamp
          , sbfl.sbfl_last_update_by = coalesce ( sys_context('apex$session','app_user') 
                                                , sys_context('userenv','os_user')
                                                , sys_context('userenv','session_user')
                                                )            
      where sbfl.sbfl_id = p_sbfl_info.sbfl_id
        and sbfl.sbfl_prcs_id = p_sbfl_info.sbfl_prcs_id
    ;
    -- check if we are waiting for other flows or can proceed
    select count(*)
      into l_num_unfinished_subflows
      from flow_subflows sbfl
      where sbfl.sbfl_prcs_id = p_sbfl_info.sbfl_prcs_id
        and sbfl.sbfl_diagram_level = p_sbfl_info.sbfl_diagram_level
        and sbfl.sbfl_starting_object = p_sbfl_info.sbfl_starting_object
        and (  sbfl.sbfl_current != p_step_info.target_objt_ref
            or sbfl.sbfl_status != flow_constants_pkg.gc_sbfl_status_waiting_gateway
            )
    ;
    if l_num_unfinished_subflows = 0 then
      -- all task to be merged have completed.  So we do the merge... 
      -- lock parent subflow first
      if flow_engine_util.lock_subflow(p_sbfl_info.sbfl_sbfl_id) then
        begin
          -- proceed from gateway, locking child subflows
          for completed_subflows in ( select completed_sbfl.sbfl_id
                                        from flow_subflows completed_sbfl 
                                        where completed_sbfl.sbfl_prcs_id = p_sbfl_info.sbfl_prcs_id
                                          and completed_sbfl.sbfl_diagram_level = p_sbfl_info.sbfl_diagram_level
                                          and completed_sbfl.sbfl_starting_object = p_sbfl_info.sbfl_starting_object
                                          and completed_sbfl.sbfl_current = p_step_info.target_objt_ref 
                                          and completed_sbfl.sbfl_status = flow_constants_pkg.gc_sbfl_status_waiting_gateway
                                          for update wait 2
                                    )
          loop
            l_subflow := completed_subflows.sbfl_id;
            flow_engine_util.subflow_complete
            ( p_process_id => p_sbfl_info.sbfl_prcs_id
            , p_subflow_id => completed_subflows.sbfl_id
            );
          end loop;

          --mark parent split subflow ready to restart
          l_subflow := p_sbfl_info.sbfl_sbfl_id;
          update flow_subflows parent_sbfl
              set parent_sbfl.sbfl_status                   = flow_constants_pkg.gc_sbfl_status_proceed_gateway
                , parent_sbfl.sbfl_current                  = p_step_info.target_objt_ref
                , parent_sbfl.sbfl_iteration_type           = null
                , parent_sbfl.sbfl_loop_counter             = null
                , parent_sbfl.sbfl_loop_total_instances     = null
                , parent_sbfl.sbfl_last_completed           = p_sbfl_info.sbfl_current  -- last step of final child sbfl pre-merge
                , parent_sbfl.sbfl_last_update              = systimestamp
                , parent_sbfl.sbfl_last_update_by           = coalesce ( sys_context('apex$session','app_user') 
                                                                       , sys_context('userenv','os_user')
                                                                       , sys_context('userenv','session_user')
                                                                       )  
            where parent_sbfl.sbfl_last_completed           = p_sbfl_info.sbfl_starting_object
              and parent_sbfl.sbfl_status                   = flow_constants_pkg.gc_sbfl_status_split  
              and parent_sbfl.sbfl_id                       = p_sbfl_info.sbfl_sbfl_id
          ;
        exception
          when lock_timeout then
            flow_errors.handle_instance_error
            ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
            , pi_sbfl_id => l_subflow
            , pi_message_key => 'timeout_locking_subflow'
            , p0 => l_subflow
            );
            -- $F4AMESSAGE 'timeout_locking_subflow' || 'Unable to lock subflow %0 as currently locked by another user.  Try again later.'
          when others then
            flow_errors.handle_instance_error
            ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
            , pi_message_key => 'gateway-merge-error'
            , p0 => l_subflow
            );          
            -- $F4AMESSAGE 'gateway-merge-error' || 'Internal error processing merging gateway on subflow %0' 
        end;
        -- test for any errors so far 
        if not flow_globals.get_step_error then 
          -- process any after-merge expression set
          flow_expressions.process_expressions
          ( pi_objt_id     => p_step_info.target_objt_id
          , pi_set         => flow_constants_pkg.gc_expr_set_after_merge
          , pi_prcs_id     => p_sbfl_info.sbfl_prcs_id
          , pi_sbfl_id     => p_sbfl_info.sbfl_sbfl_id
          , pi_step_key    => p_sbfl_info.sbfl_step_key
          , pi_var_scope   => p_sbfl_info.sbfl_scope
          , pi_expr_scope  => p_sbfl_info.sbfl_scope
          );
          -- test again for any errors so far - if so, don't commit
          if not flow_globals.get_step_error then 
            -- commit tx
            commit;
            -- start new tx by locking parent subflow
            if not flow_engine_util.lock_subflow(p_sbfl_info.sbfl_sbfl_id) then
              -- unable to lock parent 'split' subflow.
              flow_errors.handle_instance_error
              ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
              , pi_sbfl_id => p_sbfl_info.sbfl_sbfl_id
              , pi_message_key => 'timeout_locking_subflow'
              , p0 => p_sbfl_info.sbfl_sbfl_id
              );
              -- $F4AMESSAGE 'timeout_locking_subflow' || 'Unable to lock subflow %0 as currently locked by another user.  Try again later.'
            end if;
            l_gateway_forward_status := 'proceed';
          else
            -- has step errors from expressions
            flow_errors.set_error_status
            ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
            , pi_sbfl_id => p_sbfl_info.sbfl_sbfl_id
            );
          end if;  
        else 
          -- has step errors from merge
          flow_errors.set_error_status
          ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
          , pi_sbfl_id => p_sbfl_info.sbfl_sbfl_id
          );
        end if;       
      else 
        -- unable to lock parent 'split' subflow.
        -- exception already handled in lock_subflow so no need to throw an error here.
        -- has step errors from locking
        flow_errors.set_error_status
        ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
        , pi_sbfl_id => p_sbfl_info.sbfl_sbfl_id
        );
      end if;
    end if; 
    return l_gateway_forward_status;
  end gateway_merge;

  procedure gateway_split
    ( p_subflow_id     in flow_subflows.sbfl_id%type 
    , p_sbfl_info      in flow_subflows%rowtype
    , p_step_info      in flow_types_pkg.flow_step_info
    , p_gateway_routes in apex_t_varchar2
    )
  is 
    l_new_subflows      t_new_sbfls := t_new_sbfls();
    l_new_subflow       flow_types_pkg.t_subflow_context;
  begin 
    apex_debug.enter 
    ( 'gateway_split'
    , 'p_sbfl_info.sbfl_current' , p_sbfl_info.sbfl_current
    , 'p_step_info.target_objt_ref' , p_step_info.target_objt_ref
    );
    -- note that p_subflow_id might be different to the subflow in p_sbfl_info.sbfl_id
    -- we have splitting gateway going forward
    -- Current Subflow into status split 
    update flow_subflows sbfl
        set sbfl.sbfl_last_completed = p_sbfl_info.sbfl_current
          , sbfl.sbfl_current        = p_step_info.target_objt_ref
          , sbfl.sbfl_status         = flow_constants_pkg.gc_sbfl_status_split  
          , sbfl.sbfl_last_update    = systimestamp
          , sbfl.sbfl_last_update_by = coalesce ( sys_context('apex$session','app_user') 
                                                , sys_context('userenv','os_user')
                                                , sys_context('userenv','session_user')
                                                )  
      where sbfl.sbfl_id = p_subflow_id
        and sbfl.sbfl_prcs_id = p_sbfl_info.sbfl_prcs_id
    ;
    -- get all forward parallel paths and create subflows for them
    -- these are paths forward of p_step_info.target_objt_ref as we are doing double step
    -- create subflows in one loop then step through them again in second loop
    -- to prevent some subflows getting to following merge gateway before all subflows are created (causes race condition)

    for new_path in ( select conn.conn_bpmn_id route
                           , ultimate_tgt_objt.objt_bpmn_id target
                        from flow_connections conn
                        join flow_objects ultimate_tgt_objt -- first object in each child
                          on ultimate_tgt_objt.objt_id = conn.conn_tgt_objt_id
                         and conn.conn_dgrm_id = ultimate_tgt_objt.objt_dgrm_id
                        join flow_objects objt  -- gateway object
                          on objt.objt_id = conn.conn_src_objt_id
                         and conn.conn_dgrm_id = objt.objt_dgrm_id
                       where conn.conn_dgrm_id = p_step_info.dgrm_id
                         and conn.conn_src_objt_id = p_step_info.target_objt_id
                         and conn.conn_tag_name = flow_constants_pkg.gc_bpmn_sequence_flow
                         and ( objt.objt_tag_name = flow_constants_pkg.gc_bpmn_gateway_parallel
                             OR 
                             ( objt.objt_tag_name = flow_constants_pkg.gc_bpmn_gateway_inclusive
                             and 
                               conn.conn_bpmn_id member of p_gateway_routes
                             ))
                    )
    loop
      -- path is included in list of chosen forward paths.
      apex_debug.info
      ( p_message => 'starting parallel flow for %0'
      , p0        => p_step_info.target_objt_tag
      );

      l_new_subflow :=
        flow_engine_util.subflow_start
        ( p_process_id             => p_sbfl_info.sbfl_prcs_id         
        , p_parent_subflow         => p_subflow_id       
        , p_starting_object        => p_step_info.target_objt_ref         
        , p_current_object         => p_step_info.target_objt_ref          
        , p_route                  => new_path.route         
        , p_last_completed         => p_sbfl_info.sbfl_current 
        , p_status                 => flow_constants_pkg.gc_sbfl_status_created
        , p_parent_sbfl_proc_level => p_sbfl_info.sbfl_process_level
        , p_new_proc_level         => false
        , p_dgrm_id                => p_sbfl_info.sbfl_dgrm_id
        )
      ;
      l_new_subflow.route   := new_path.route;
      l_new_subflows.extend;
      l_new_subflows (l_new_subflows.last) := l_new_subflow;
    end loop;
    -- log gateway as completed
    flow_logging.log_step_completion   
    ( p_process_id => p_sbfl_info.sbfl_prcs_id
    , p_subflow_id => p_subflow_id
    , p_completed_object => p_step_info.target_objt_ref 
    );
    -- update parent status now split and no current object
     update flow_subflows sbfl
        set sbfl.sbfl_current        = null
          , sbfl.sbfl_last_completed = p_step_info.target_objt_ref
          , sbfl.sbfl_last_update    = systimestamp
          , sbfl.sbfl_last_update_by = coalesce ( sys_context('apex$session','app_user') 
                                                , sys_context('userenv','os_user')
                                                , sys_context('userenv','session_user')
                                                )  
      where sbfl.sbfl_id = p_subflow_id
        and sbfl.sbfl_prcs_id = p_sbfl_info.sbfl_prcs_id;

    -- commit the transaction
    commit;
    
    apex_debug.info ( p_message => 'New Subflow Creation Commited');
    
    for new_subflow in 1.. l_new_subflows.count
    loop
      -- reset step_had_error flag
      flow_globals.set_step_error ( p_has_error => false);
      -- check subflow still exists and lock it(in case earlier loop terminated everything in level)
      if flow_engine_util.lock_subflow( p_subflow_id => l_new_subflows(new_subflow).sbfl_id)
      then
        -- step into first step on the new path
        flow_engine.flow_complete_step    
        ( p_process_id        => p_sbfl_info.sbfl_prcs_id
        , p_subflow_id        => l_new_subflows(new_subflow).sbfl_id
        , p_step_key          => l_new_subflows(new_subflow).step_key
        , p_forward_route     => l_new_subflows(new_subflow).route
        , p_log_as_completed  => false
        );
      end if;
    end loop;
    -- reset step_had_error flag
    flow_globals.set_step_error ( p_has_error => false);
  end gateway_split;

  procedure process_para_incl_Gateway
    ( p_sbfl_info     in flow_subflows%rowtype
    , p_step_info     in flow_types_pkg.flow_step_info
    )
  is
    l_gateway_forward_status    varchar2(10);
    l_sbfl_id                   flow_subflows.sbfl_id%type;
    l_sbfl_id_sub               flow_subflows.sbfl_id%type;
    l_sbfl_id_par               flow_subflows.sbfl_id%type; 
    l_num_back_connections      number;   -- number of connections leading into object
    l_num_forward_connections   number;   -- number of connections forward from object
    l_num_unfinished_subflows   number;
    l_forward_routes            apex_t_varchar2 := apex_t_varchar2();
    l_step_key                  flow_subflows.sbfl_step_key%type;
    l_tag_name                  flow_objects.objt_tag_name%type; -- not used
    l_is_actual_gateway         boolean;  -- set if the object is really a gateway (vs. an iteration acting as a gateway)
    l_matching_object           flow_objects.objt_bpmn_id%type;
/*    l_new_subflows              t_new_sbfls := t_new_sbfls();
    l_new_subflow               flow_types_pkg.t_subflow_context; */ -- think these not used
  begin
    apex_debug.enter 
    ( 'process_para_incl_Gateway'
    , 'p_step_info.target_objt_tag'       , p_step_info.target_objt_tag
    , 'p_step_info.target_objt_ref'       , p_step_info.target_objt_ref
    , 'p_step_info.target_objt_iteration' , nvl( p_step_info.target_objt_iteration, 'Null')
    );
    if p_step_info.target_objt_treat_as_tag is null and p_sbfl_info.sbfl_loop_counter is null then 
      -- for actual gateway get number of forward and backward connections
      flow_engine_util.get_number_of_connections
      ( pi_dgrm_id                  => p_step_info.dgrm_id
      , pi_objt_bpmn_id             => p_step_info.target_objt_ref
      , pi_conn_type                => flow_constants_pkg.gc_bpmn_sequence_flow
      , po_num_back_connections     => l_num_back_connections
      , po_num_forward_connections  => l_num_forward_connections
      , po_objt_tag_name            => l_tag_name  -- not used
      );
      l_is_actual_gateway := true;
    elsif p_step_info.target_objt_treat_as_tag = flow_constants_pkg.gc_bpmn_gateway_parallel 
    and p_sbfl_info.sbfl_loop_counter is null then
      l_is_actual_gateway := false;
      l_num_back_connections    := 1;
      l_num_forward_connections := 99;
    elsif p_step_info.target_objt_treat_as_tag = flow_constants_pkg.gc_bpmn_gateway_parallel 
    and p_sbfl_info.sbfl_loop_counter is not null then
      l_is_actual_gateway := false;
      l_num_back_connections    := 99;
      l_num_forward_connections := 1;
    end if;

    l_gateway_forward_status := 'proceed';
    l_sbfl_id  := p_sbfl_info.sbfl_id;

    if l_num_back_connections > 1  then
      apex_debug.info
      ( p_message => '%0 Parallel Merging %1'
      , p0        => p_step_info.target_objt_tag
      , p1        => p_step_info.target_objt_ref
      );  
      if p_sbfl_info.sbfl_iteration_type = flow_constants_pkg.gc_iteration_parallel 
         and p_sbfl_info.sbfl_loop_counter is not null 
      then
        -- we have merging gateway.  do the merge. returns 'wait' if flow is waiting at gateway, 'proceed' if merged
        l_gateway_forward_status := flow_iteration.parallel_merge ( p_sbfl_info  => p_sbfl_info
                                                                    , p_step_info  => p_step_info
                                                                    );
      else      
        -- we have merging gateway.  do the merge. returns 'wait' if flow is waiting at gateway, 'proceed' if merged
        l_gateway_forward_status := gateway_merge ( p_sbfl_info  => p_sbfl_info
                                                  , p_step_info  => p_step_info
                                                  );
        l_matching_object := p_sbfl_info.sbfl_starting_object;
      end if;                                        
      -- switch to parent subflow 
      l_sbfl_id := p_sbfl_info.sbfl_sbfl_id;
    end if;
    
    -- now do forward path, if you have token to 'proceed'
    if l_gateway_forward_status = 'proceed' then 
      if l_num_forward_connections > 1 then
        -- we have splitting gateway going forward
        apex_debug.info 
        ( p_message => '%0 Parallel Splitting %1 - %2 forward paths'
        , p0 => p_step_info.target_objt_tag
        , p1 => p_step_info.target_objt_ref
        , p2 => l_num_forward_connections
        );       
        if l_is_actual_gateway then
          -- process any before-split expression set
          flow_expressions.process_expressions
          ( pi_objt_id     => p_step_info.target_objt_id
          , pi_set         => flow_constants_pkg.gc_expr_set_before_split
          , pi_prcs_id     => p_sbfl_info.sbfl_prcs_id
          , pi_sbfl_id     => l_sbfl_id
          , pi_step_key    => p_sbfl_info.sbfl_step_key
          , pi_var_scope   => p_sbfl_info.sbfl_scope
          , pi_expr_scope  => p_sbfl_info.sbfl_scope
          );
        end if;      
        -- test for any errors so far - if so, skip finding a route
        if not flow_globals.get_step_error then 
          apex_debug.info ( p_message => 'process_para_incl_Gateway: step has no errors after evaluating expressions');

          if l_is_actual_gateway then
            case p_step_info.target_objt_tag
            when flow_constants_pkg.gc_bpmn_gateway_inclusive then 
              -- actual inclusive gateway
              l_forward_routes := get_gateway_route
              ( pi_prcs_id       => p_sbfl_info.sbfl_prcs_id
              , pi_sbfl_id       => l_sbfl_id --l_sbfl_id?
              , pi_objt_bpmn_id   => p_step_info.target_objt_ref
              , pi_objt_tag       => p_step_info.target_objt_tag
              , pi_scope          => p_sbfl_info.sbfl_scope
              );
              apex_debug.info
              ( p_message => 'Forward routes for inclusiveGateway %0 : %1'
              , p0 => p_step_info.target_objt_ref
              , p1 => apex_string.join(l_forward_routes,':')
              );
              flow_logging.log_step_event
              ( p_sbfl_rec      => p_sbfl_info
--              , p_objt_bpmn_id  => p_step_info.target_objt_ref
              , p_event  => flow_constants_pkg.gc_step_event_route_chosen
              , p_event_level => flow_constants_pkg.gc_logging_level_routine
              , p_comment  => 'Chosen Paths : '||apex_string.join(l_forward_routes,':')
              );
            when flow_constants_pkg.gc_bpmn_gateway_parallel then 
              -- actual parallel gateway
              l_forward_routes.extend;
              l_forward_routes(l_forward_routes.first) := 'parallel';  -- just needs to be some not null string
            end case;
          end if; 
          -- test for any errors again - if so, skip doing the split
          if not flow_globals.get_step_error then 
            apex_debug.info ( p_message => 'process_para_incl_Gateway: step has no errors after evaluating routes');
            if l_is_actual_gateway then
              gateway_split
              ( p_subflow_id => l_sbfl_id
              , p_sbfl_info  => p_sbfl_info
              , p_step_info  => p_step_info
              , p_gateway_routes => l_forward_routes
              );
            else
              -- is a parallel iteration split...
              ---- Add Edition IFDEF code here... If Enterprise compile this
              flow_iteration.parallel_split
              ( p_subflow_id => l_sbfl_id
              , p_sbfl_info  => p_sbfl_info
              , p_step_info  => p_step_info
              );   
              ---- Add Edition IFDEF code here... else include this stubb
              -- raise feature_not_in_this_edition error
              --
              --
              -- End of Edition IFDEF code.       
            end if;
          else
            -- has step errors from evaluating route
            flow_errors.set_error_status
            ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
            , pi_sbfl_id => l_sbfl_id
            );
          end if;
        else
          -- has step errors from expressions
          flow_errors.set_error_status
          ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
          , pi_sbfl_id => l_sbfl_id
          );
        end if;
      elsif l_num_forward_connections = 1 then
        -- only single path going forward
        update  flow_subflows sbfl
            set sbfl.sbfl_last_completed = p_sbfl_info.sbfl_current
              , sbfl.sbfl_current = p_step_info.target_objt_ref
              , sbfl.sbfl_status = flow_constants_pkg.gc_sbfl_status_running
              , sbfl.sbfl_last_update = systimestamp 
          where sbfl.sbfl_id = l_sbfl_id
            and sbfl.sbfl_prcs_id = p_sbfl_info.sbfl_prcs_id
        ;
        -- get step key from parent 
        select sbfl.sbfl_step_key
          into l_step_key
          from flow_subflows sbfl
         where sbfl.sbfl_id = l_sbfl_id; 

        -- step into first step on the new path
        flow_engine.flow_complete_step   
        ( p_process_id => p_sbfl_info.sbfl_prcs_id
        , p_subflow_id => l_sbfl_id
        , p_step_key   => l_step_key
        , p_forward_route => null
        , p_matching_object => l_matching_object
        );
      end if;  -- single path
    end if;  -- forward token
  end process_para_incl_Gateway;

  procedure process_exclusiveGateway
    ( p_sbfl_info     in flow_subflows%rowtype
    , p_step_info     in flow_types_pkg.flow_step_info
    )
  is 
    l_num_forward_connections   number;   -- number of connections forward from object
    l_num_back_connections      number;   -- number of connections back from object
    l_forward_routes            apex_t_varchar2 := apex_t_varchar2();
    l_forward_route             flow_connections.conn_bpmn_id%type;
    l_tag_name                  flow_objects.objt_tag_name%type;  -- not used
  begin
    -- handles opening and closing and closing and reopening
    apex_debug.enter 
    ( 'process_exclusiveGateway'
    , 'p_step_info.target_objt_tag' , p_step_info.target_objt_tag
    );
    flow_engine_util.get_number_of_connections
    ( pi_dgrm_id => p_step_info.dgrm_id
    , pi_objt_bpmn_id => p_step_info.target_objt_ref
    , pi_conn_type => flow_constants_pkg.gc_bpmn_sequence_flow
    , po_num_back_connections => l_num_back_connections
    , po_num_forward_connections => l_num_forward_connections
    , po_objt_tag_name => l_tag_name  -- not used
    );

    if l_num_forward_connections > 1 then
      -- opening gateway 
      -- process any before-split expression set before gateway chooses route
      flow_expressions.process_expressions
      ( pi_objt_id     => p_step_info.target_objt_id
      , pi_set         => flow_constants_pkg.gc_expr_set_before_split
      , pi_prcs_id     => p_sbfl_info.sbfl_prcs_id
      , pi_sbfl_id     => p_sbfl_info.sbfl_id
      , pi_step_key    => p_sbfl_info.sbfl_step_key
      , pi_var_scope   => p_sbfl_info.sbfl_scope
      , pi_expr_scope  => p_sbfl_info.sbfl_scope
      );
      -- test for any errors so far - if so, skip finding a route
      if not flow_globals.get_step_error then 
        -- get route choice
        l_forward_routes := get_gateway_route
        ( pi_prcs_id        => p_sbfl_info.sbfl_prcs_id
        , pi_sbfl_id        => p_sbfl_info.sbfl_id
        , pi_objt_bpmn_id   => p_step_info.target_objt_ref
        , pi_objt_tag       => p_step_info.target_objt_tag
        , pi_scope          => p_sbfl_info.sbfl_scope
        );
        if l_forward_routes.count > 0 then
          l_forward_route := l_forward_routes(l_forward_routes.first);
        end if;
      else
        -- has step errors from expressions
        flow_errors.set_error_status
        ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
        , pi_sbfl_id => p_sbfl_info.sbfl_id
        );
      end if;
    else 
      -- closing gateway 
      -- process any after-merge expression set
      flow_expressions.process_expressions
      ( pi_objt_id     => p_step_info.target_objt_id
      , pi_set         => flow_constants_pkg.gc_expr_set_after_merge
      , pi_prcs_id     => p_sbfl_info.sbfl_prcs_id
      , pi_sbfl_id     => p_sbfl_info.sbfl_id
      , pi_step_key    => p_sbfl_info.sbfl_step_key
      , pi_var_scope   => p_sbfl_info.sbfl_scope
      , pi_expr_scope  => p_sbfl_info.sbfl_scope
      );      
      -- keep going
      l_forward_route := null;
    end if;  

    if not flow_globals.get_step_error then 
      -- all good so step forward
      update flow_subflows sbfl
         set sbfl.sbfl_current        = p_step_info.target_objt_ref
           , sbfl.sbfl_last_completed = p_sbfl_info.sbfl_current
           , sbfl.sbfl_status         = flow_constants_pkg.gc_sbfl_status_running
           , sbfl.sbfl_last_update    = systimestamp
           , sbfl.sbfl_last_update_by = coalesce ( sys_context('apex$session','app_user') 
                                                 , sys_context('userenv','os_user')
                                                 , sys_context('userenv','session_user')
                                                 )  
       where sbfl.sbfl_id = p_sbfl_info.sbfl_id
         and sbfl.sbfl_prcs_id = p_sbfl_info.sbfl_prcs_id
      ;  
      flow_engine.flow_complete_step   
      ( p_process_id    => p_sbfl_info.sbfl_prcs_id
      , p_subflow_id    => p_sbfl_info.sbfl_id
      , p_step_key      => p_sbfl_info.sbfl_step_key
      , p_forward_route => l_forward_route
      );
    else        
      -- has step errors from evaluating route
      flow_errors.set_error_status
      ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
      , pi_sbfl_id => p_sbfl_info.sbfl_id
      );
    end if;

  end process_exclusiveGateway; 

  procedure process_eventBasedGateway
    ( p_sbfl_info  in flow_subflows%rowtype
    , p_step_info  in flow_types_pkg.flow_step_info
    )
  is 
    l_new_subflow       flow_types_pkg.t_subflow_context;
    l_new_subflows      t_new_sbfls := t_new_sbfls();
  begin
    -- eventGateway can have multiple inputs and outputs, but there is no waiting, etc.
    -- incoming subflow continues on the first output path.
    -- additional output paths create new subflows
    apex_debug.enter
    (
      p_routine_name => 'process_EventBasedGateway'
    , p_name01       => 'p_step_info.target_objt_ref'
    , p_value01      => p_step_info.target_objt_ref
    );
    -- process any before-split expression set
    flow_expressions.process_expressions
    ( pi_objt_id     => p_step_info.target_objt_id
    , pi_set         => flow_constants_pkg.gc_expr_set_before_split
    , pi_prcs_id     => p_sbfl_info.sbfl_prcs_id
    , pi_sbfl_id     => p_sbfl_info.sbfl_id
    , pi_step_key    => p_sbfl_info.sbfl_step_key
    , pi_var_scope   => p_sbfl_info.sbfl_scope
    , pi_expr_scope  => p_sbfl_info.sbfl_scope
    );

    -- log gateway as completed here so only logged once
    flow_logging.log_step_completion   
    ( p_process_id => p_sbfl_info.sbfl_prcs_id
    , p_subflow_id => p_sbfl_info.sbfl_id
    , p_completed_object => p_step_info.target_objt_ref 
    );
    -- get all forward parallel paths and create subflows for them
    -- these are paths forward of p_step_info.target_objt_ref as we are doing double step
    for new_path in ( select conn.conn_bpmn_id route
                           , objt.objt_bpmn_id target
                        from flow_connections conn
                        join flow_objects objt
                          on objt.objt_id = conn.conn_tgt_objt_id
                         and conn.conn_dgrm_id = objt.objt_dgrm_id
                       where conn.conn_dgrm_id = p_step_info.dgrm_id
                         and conn.conn_tag_name = flow_constants_pkg.gc_bpmn_sequence_flow
                         and conn.conn_src_objt_id = p_step_info.target_objt_id
                    )
    loop
      -- create new subflows for forward event paths starting here
      -- don't start them yet...
      apex_debug.info
      ( p_message => 'starting parallel flow from Event Based Gateway for %0'
      , p0        => p_step_info.target_objt_tag
      );

     l_new_subflow :=  flow_engine_util.subflow_start
        ( 
          p_process_id             => p_sbfl_info.sbfl_prcs_id        
        , p_parent_subflow         => p_sbfl_info.sbfl_id       
        , p_starting_object        => p_step_info.target_objt_ref         
        , p_current_object         => p_step_info.target_objt_ref          
        , p_route                  => new_path.route         
        , p_last_completed         => p_step_info.target_objt_ref 
        , p_status                 => flow_constants_pkg.gc_sbfl_status_created   
        , p_parent_sbfl_proc_level => p_sbfl_info.sbfl_process_level
        , p_new_proc_level         => false    
        , p_dgrm_id                => p_sbfl_info.sbfl_dgrm_id
        , p_follows_ebg            => true
        )
      ;
      l_new_subflow.route   := new_path.route;
      l_new_subflows.extend;
      l_new_subflows (l_new_subflows.last) := l_new_subflow;
    end loop;      
    -- mark parent flow as split
    update flow_subflows sbfl
       set sbfl.sbfl_last_completed = p_sbfl_info.sbfl_current
         , sbfl.sbfl_current        = p_step_info.target_objt_ref
         , sbfl.sbfl_status         = flow_constants_pkg.gc_sbfl_status_split  
         , sbfl.sbfl_last_update    = systimestamp
         , sbfl.sbfl_last_update_by = coalesce ( sys_context('apex$session','app_user') 
                                               , sys_context('userenv','os_user')
                                               , sys_context('userenv','session_user')
                                               )  
     where sbfl.sbfl_id = p_sbfl_info.sbfl_id
       and sbfl.sbfl_prcs_id = p_sbfl_info.sbfl_prcs_id
    ;
    -- commit the transaction
    commit;
    apex_debug.info ( p_message => 'New Subflow Creation Commited');
    
    for new_subflow in 1.. l_new_subflows.count
    loop
      -- reset step_had_error flag
      flow_globals.set_step_error ( p_has_error => false);
      -- check subflow still exists and lock it(in case earlier loop terminated everything in level)
      if flow_engine_util.lock_subflow
        ( p_subflow_id => l_new_subflows(new_subflow).sbfl_id
        )
      then    
        -- step into first step on the new path
        flow_engine.flow_complete_step   
        (
          p_process_id        => p_sbfl_info.sbfl_prcs_id
        , p_subflow_id        => l_new_subflows(new_subflow).sbfl_id
        , p_step_key          => l_new_subflows(new_subflow).step_key
        , p_forward_route     => l_new_subflows(new_subflow).route
        , p_log_as_completed  => false
        );
      end if;
    end loop;
    -- reset step_had_error flag
    flow_globals.set_step_error ( p_has_error => false);
  end process_eventBasedGateway;

end flow_gateways;
/

create or replace package body flow_globals
/* 
-- Flows for APEX - flow_globals.pkb
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright MT AG, 2021-2022.
-- (c) Copyright Flowquest Limited and / or its affiliates. 2026.
--
-- Created    25-Aug-2021  Richard Allen (Flowquest, for MT AG)
-- Modified   12-Apr-2022  Richard Allen (Oracle)
-- Modified   16-Feb-2026  Richard Allen (Flowquest)
--
*/
as

  g_error_on_step  boolean := false;  
  -- g_error_on_step starts false when every step is processed but is set true if an error
  -- occurs in the engine during processing.  It is then used to determine whether to 
  -- commit or rollback the engine transaction at the end of step processing
  g_is_recursive_step boolean := false;
  -- g_recursive_step is set to false for steps that are being performed by the user, and true
  -- for subsequent recursive steps that are performed by the engine (such as gateway steps, scriptTasks, etc.)
  g_is_async_session boolean := false;
  -- g_is_async_session is true for the lifetime of an AQ-driven async callback session.


  procedure set_context
  ( pi_prcs_id          in flow_processes.prcs_id%type
  , pi_sbfl_id          in flow_subflows.sbfl_id%type default null
  , pi_step_key         in flow_subflows.sbfl_step_key%type default null
  , pi_scope            in flow_subflows.sbfl_scope%type default null
  , pi_loop_counter     in flow_subflows.sbfl_loop_counter%type default null
  , pi_input_parameters in flow_subflows.sbfl_task_input_parameters%type default null
  )
  is
  begin 
    process_id        := pi_prcs_id;
    subflow_id        := pi_sbfl_id;
    step_key          := pi_step_key;
    scope             := pi_scope;
    loop_counter      := pi_loop_counter;
    input_parameters  := pi_input_parameters;    
    output_parameters := null; -- Initialize as empty for each task execution  
  end set_context;

  procedure set_context
  ( pi_sbfl_rec   in flow_subflows%rowtype
  )
  is
  begin
    set_context ( pi_prcs_id          => pi_sbfl_rec.sbfl_prcs_id
                , pi_sbfl_id          => pi_sbfl_rec.sbfl_id
                , pi_step_key         => pi_sbfl_rec.sbfl_step_key
                , pi_scope            => pi_sbfl_rec.sbfl_scope
                , pi_loop_counter     => pi_sbfl_rec.sbfl_loop_counter
                , pi_input_parameters => pi_sbfl_rec.sbfl_task_input_parameters
                );
  end set_context;

  procedure set_step_error
  ( p_has_error  in boolean default false)
  is
  begin
    /*apex_debug.enter
    ( 'set_step_error'
    , 'p_has_error', case when p_has_error then 'true' else 'false' end
    );*/
    g_error_on_step := p_has_error;
  end set_step_error;

  function get_step_error return boolean
  is
  begin
    /*apex_debug.enter
    ( 'get_step_error'
    , 'g_error_on_step', case when g_error_on_step then 'true' else 'false' end
    );*/
    return g_error_on_step;
  end get_step_error; 

  procedure set_is_recursive_step
  ( p_is_recursive_step  in boolean default false)
  is
  begin
    g_is_recursive_step := p_is_recursive_step;
  end set_is_recursive_step;

  function get_is_recursive_step return boolean
  is
  begin
    return g_is_recursive_step;
  end get_is_recursive_step; 

  procedure set_is_async_session
  ( p_is_async_session  in boolean default false)
  is
  begin
    g_is_async_session := p_is_async_session;
  end set_is_async_session;

  function get_is_async_session return boolean
  is
  begin
    return g_is_async_session;
  end get_is_async_session;
  
  procedure set_output_parameter
  ( pi_parameter_name in varchar2
  , pi_value          in varchar2
  )
  is
    l_json_obj json_object_t;
  begin
    -- Initialize JSON object if needed
    if output_parameters is null or output_parameters is not json then
      l_json_obj := json_object_t();
    else
      l_json_obj := json_object_t(output_parameters);
    end if;
    
    -- Set the parameter value
    l_json_obj.put(pi_parameter_name, pi_value);
    
    -- Update the global variable
    output_parameters := l_json_obj.to_clob();
  exception
    when others then
      -- If JSON operations fail, create new JSON object with just this parameter
      l_json_obj := json_object_t();
      l_json_obj.put(pi_parameter_name, pi_value);
      output_parameters := l_json_obj.to_clob();
  end set_output_parameter;

  procedure set_output_parameter_object
  ( pi_parameter_name  in varchar2
  , pi_key1            in varchar2 default null
  , pi_value1          in varchar2 default null
  , pi_key2            in varchar2 default null
  , pi_value2          in varchar2 default null
  , pi_key3            in varchar2 default null
  , pi_value3          in varchar2 default null
  , pi_key4            in varchar2 default null
  , pi_value4          in varchar2 default null
  , pi_key5            in varchar2 default null
  , pi_value5          in varchar2 default null
  , pi_key6            in varchar2 default null
  , pi_value6          in varchar2 default null
  )
  is
    l_nested_obj   json_object_t;
  begin
    l_nested_obj := json_object_t();

    if pi_key1 is not null then
      l_nested_obj.put(pi_key1, pi_value1);
    end if;
    if pi_key2 is not null then
      l_nested_obj.put(pi_key2, pi_value2);
    end if;
    if pi_key3 is not null then
      l_nested_obj.put(pi_key3, pi_value3);
    end if;
    if pi_key4 is not null then
      l_nested_obj.put(pi_key4, pi_value4);
    end if;
    if pi_key5 is not null then
      l_nested_obj.put(pi_key5, pi_value5);
    end if;
    if pi_key6 is not null then
      l_nested_obj.put(pi_key6, pi_value6);
    end if;

    set_output_parameter_object
    ( pi_parameter_name  => pi_parameter_name
    , pi_object_json     => l_nested_obj.to_clob()
    );
  end set_output_parameter_object;

  procedure set_output_parameter_object
  ( pi_parameter_name  in varchar2
  , pi_object_json     in clob
  )
  is
    l_json_obj     json_object_t;
    l_nested_obj   json_object_t;
  begin
    -- Initialize main JSON object, falling back to empty object if existing JSON is invalid.
    begin
      if output_parameters is null or output_parameters is not json then
        l_json_obj := json_object_t();
      else
        l_json_obj := json_object_t(output_parameters);
      end if;
    exception
      when others then
        l_json_obj := json_object_t();
    end;
    
    -- Parse payload as object; empty object if null/invalid.
    begin
      if pi_object_json is not null and pi_object_json is json then
        l_nested_obj := json_object_t(pi_object_json);
      else
        l_nested_obj := json_object_t();
      end if;
    exception
      when others then
        l_nested_obj := json_object_t();
    end;
    
    -- Add the nested object to the main object
    l_json_obj.put(pi_parameter_name, l_nested_obj);
    
    -- Update the global variable
    output_parameters := l_json_obj.to_clob();
  end set_output_parameter_object;

  function get_output_parameters
  return flow_subflows.sbfl_task_output_parameters%type
  is
  begin
    return output_parameters;
  end get_output_parameters;

  function input_parameter
  ( pi_parameter_name in varchar2
  ) return varchar2
  is
    l_json_obj json_object_t;
  begin
    if input_parameters is null or input_parameters is not json then
      return null;
    end if;
    
    l_json_obj := json_object_t(input_parameters);
    
    if l_json_obj.has(pi_parameter_name) then
      return l_json_obj.get_string(pi_parameter_name);
    else
      return null;
    end if;
  exception
    when others then
      return null;
  end input_parameter;

  function business_ref
  (pi_scope       flow_subflows.sbfl_scope%type default 0)
  return flow_process_variables.prov_var_vc2%type
  is
  begin
    return flow_proc_vars_int.get_business_ref 
                              ( pi_prcs_id => process_id
                              , pi_scope   => pi_scope
                              );
  end business_ref;

  function business_ref
  (pi_sbfl_id     flow_subflows.sbfl_id%type)
  return flow_process_variables.prov_var_vc2%type
  is
    l_scope     flow_subflows.sbfl_scope%type;
  begin
    l_scope := flow_engine_util.get_scope ( p_process_id => process_id
                                          , p_subflow_id => pi_sbfl_id);             
    return business_ref ( pi_scope   => l_scope );
  end business_ref;

  procedure set_call_origin
  (
    p_origin in varchar2
  )
  as
  begin
    case p_origin
      when 'REST' then
        rest_call := true;
      else
        null;
    end case;
  end set_call_origin;

  procedure unset_call_origin
  as
  begin
    rest_call := false;
  end unset_call_origin;

end flow_globals;
/

create or replace package body flow_instances as
/* 
-- Flows for APEX - flow_instances.pkb
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022-2023.
-- (c) Copyright MT AG, 2021-2022.
-- (c) Copyright Flowquest Limited and/or its affiliates, 2025
--
-- Created  25-May-2021  Richard Allen (Flowquest) for  MT AG  - refactor from flow_engine
-- Modified 30-May-2022  Moritz Klein (MT AG)
-- Modified 28-Jan-2025  Richard Allen (Flowquest)
--
*/

  lock_timeout exception;
  pragma exception_init (lock_timeout, -3006);

  e_unsupported_start_event exception;

  type t_call_def is record
    ( dgrm_name              flow_diagrams.dgrm_name%type
    , dgrm_version           flow_diagrams.dgrm_version%type
    , dgrm_id                flow_diagrams.dgrm_id%type
    , dgrm_version_selection flow_types_pkg.t_bpmn_attribute_vc2
    );

  function call_is_recursive
    ( p_prcs_id   flow_processes.prcs_id%type
    , p_prdg_id   flow_instance_diagrams.prdg_id%type
    , p_dgrm_id   flow_diagrams.dgrm_id%type  
    ) return boolean
  is
    l_num_recursive_nodes number;
  begin
    -- tests id p_dgrm_id exists in the instance diagram tree above p_prdg_id
    select  count(1)
    into    l_num_recursive_nodes
    from    flow_instance_diagrams
    where   prdg_prcs_id = p_prcs_id
    and     prdg_dgrm_id = p_dgrm_id
    and     level        > 1
    start with prdg_id   = p_prdg_id
    connect by prior prdg_prdg_id = prdg_id
    ;
    return l_num_recursive_nodes > 0;
  end call_is_recursive;

  function diagram_is_callable
    ( p_dgrm_id   flow_diagrams.dgrm_id%type
    ) return boolean
  is
    l_is_callable   flow_types_pkg.t_bpmn_attribute_vc2;
  begin
      select nvl( objt.objt_attributes."apex"."isCallable" ,'false')
        into l_is_callable
        from flow_objects objt
       where objt.objt_tag_name = flow_constants_pkg.gc_bpmn_process
         and objt.objt_dgrm_id = p_dgrm_id
      ;
      return l_is_callable = 'true';
  end diagram_is_callable;

  procedure find_nested_calls
    ( p_dgrm_id         flow_diagrams.dgrm_id%type
    , p_prcs_id         flow_processes.prcs_id%type
    , p_parent_prdg_id  flow_instance_diagrams.prdg_id%type
    )
  is 
    l_child_dgrm_id                         flow_diagrams.dgrm_id%type;
    l_call_def                              t_call_def;
    l_current_prdg_id                       flow_instance_diagrams.prdg_id%type;
  begin
    for call_activity in (
      select objt.objt_bpmn_id
           , objt.objt_id
           , objt.objt_attributes."apex"."calledDiagram" as dgrm_name
           , objt.objt_attributes."apex"."calledDiagramVersion" as dgrm_version
           , objt.objt_attributes."apex"."calledDiagramVersionSelection" as dgrm_version_selection
        from flow_objects objt
       where objt.objt_tag_name = flow_constants_pkg.gc_bpmn_call_activity
         and objt.objt_dgrm_id = p_dgrm_id
      )
    loop
      l_child_dgrm_id :=
        flow_diagram.get_current_diagram
        ( pi_dgrm_name            => call_activity.dgrm_name
        , pi_dgrm_calling_method  => call_activity.dgrm_version_selection
        , pi_dgrm_version         => call_activity.dgrm_version
        , pi_prcs_id              => p_prcs_id
        );
      -- check diagram is callable
      if  diagram_is_callable (p_dgrm_id => l_child_dgrm_id) then
        -- diagram is callable 
        -- Check for self-reference
        -- If Diagram is calling itself stop processing and error out.
        if l_child_dgrm_id = p_dgrm_id then
          flow_errors.handle_general_error
          ( pi_message_key => 'start-diagram-calls-itself'
          , p0 => p_dgrm_id
          );
          -- $F4AMESSAGE 'start-diagram-calls-itself' || 'You tried to start a diagram %0 that contains a callActivity calling itself.' 
        else
          -- insert an instance_diagram record
          insert into flow_instance_diagrams
          ( prdg_prcs_id
          , prdg_dgrm_id
          , prdg_calling_dgrm
          , prdg_calling_objt
          , prdg_prdg_id
          )
          values 
          ( p_prcs_id
          , l_child_dgrm_id
          , p_dgrm_id
          , call_activity.objt_bpmn_id
          , p_parent_prdg_id
          )
          returning prdg_id into l_current_prdg_id
          ;
          -- check for indirect recursion
          if call_is_recursive  ( p_prcs_id => p_prcs_id
                                , p_dgrm_id => l_child_dgrm_id
                                , p_prdg_id => l_current_prdg_id) 
          then
            flow_errors.handle_general_error
            ( pi_message_key => 'start-diagram-calls-itself'
            , p0 => p_dgrm_id
            );
            -- $F4AMESSAGE 'start-diagram-calls-itself' || 'You tried to start a diagram %0 that contains a callActivity calling itself.'           
          -- find any nested calls in child
          end if;
          find_nested_calls ( p_dgrm_id         => l_child_dgrm_id
                            , p_prcs_id         => p_prcs_id 
                            , p_parent_prdg_id  => l_current_prdg_id
                            );
        end if;
      else
        -- diagram is not callable - raise error
        apex_debug.info
        ( p_message  => 'Building Diagram Call Tree - Diagram %0 (called by diagram %1 is set as not-callable'
        , p0  => l_child_dgrm_id
        , p1  => p_dgrm_id
        );
        flow_errors.handle_general_error
        ( pi_message_key => 'call-diagram-not-callable'
        , p0 => l_child_dgrm_id
        );
        -- $F4AMESSAGE 'call-diagram-not-callable' || 'You tried to call a diagram %0 that is marked as being not callable.'        
      end if;
    end loop; 
  end find_nested_calls;

  procedure create_call_structure
    ( p_prcs_id  in flow_processes.prcs_id%type
    , p_dgrm_id  in flow_diagrams.dgrm_id%type
    )
  is 
    l_parent_prdg_id  flow_instance_diagrams.prdg_id%type;
  begin
    -- put top level diagram into the call structure
    insert into flow_instance_diagrams
      ( prdg_prcs_id
      , prdg_dgrm_id
      , prdg_diagram_level
      )
    values 
      ( p_prcs_id
      , p_dgrm_id
      , 0
      )
    returning prdg_id into l_parent_prdg_id;
    -- find any nested calls 
    find_nested_calls ( p_dgrm_id         => p_dgrm_id
                      , p_prcs_id         => p_prcs_id
                      , p_parent_prdg_id  => l_parent_prdg_id
                      );
  end create_call_structure;

  procedure get_instance_attributes
    ( p_prcs_id                     in  flow_processes.prcs_id%type
    , p_dgrm_id                     in  flow_diagrams.dgrm_id%type
    , p_starting_object             in  flow_objects.objt_bpmn_id%type default null
    , p_requested_logging_level     in  flow_processes.prcs_logging_level%type default null
    , p_calculated_logging_level    out flow_processes.prcs_logging_level%type
    , p_process_bpmn_id             out flow_objects.objt_bpmn_id%type
    )
  is
    l_bpmn_process_objt flow_objects%rowtype;
    l_logging_level     flow_processes.prcs_logging_level%type;
    j_objt_attributes   sys.json_object_t;
    j_apex_attributes   sys.json_object_t;
    j_custom_extensions sys.json_object_t;
  begin
    -- This is used to calculate the instance logging level, taking into account
    --    - the default logging level from the diagram
    --    - the logging level requested from the process create call
    --    - the default logging level set in flow configuration
    -- We'll also use this to set the instance description / subject in a later project.

    -- find the bpmn:process object for the diagram to get logging info 
    l_bpmn_process_objt := flow_diagram.get_bpmn_process_object
                            ( p_dgrm_id               => p_dgrm_id
                            , p_process_id            => p_prcs_id
                            , p_event_starting_object => p_starting_object
                            );
    apex_debug.message (p_message => 'BPMN Process Object : %0', p0 => l_bpmn_process_objt.objt_id);

    if l_bpmn_process_objt.objt_attributes is null then
      l_logging_level := flow_engine_util.get_config_value 
                          ( p_config_key    => flow_constants_pkg.gc_config_logging_default_level 
                          , p_default_value => 0 );
    else
      -- get the logging level from the bpmn process object
      l_logging_level := json_value (l_bpmn_process_objt.objt_attributes, '$.apex.minLoggingLevel' returning number); 
      if l_logging_level is null then
        l_logging_level := flow_engine_util.get_config_value 
                            ( p_config_key    => flow_constants_pkg.gc_config_logging_default_level 
                            , p_default_value => 0 );
      end if;
    end if;
    l_logging_level := greatest ( nvl(p_requested_logging_level,0)
                                , l_logging_level );
    p_calculated_logging_level := l_logging_level;
    p_process_bpmn_id          := l_bpmn_process_objt.objt_bpmn_id;
  end get_instance_attributes;

  procedure set_instance_name
    ( p_prcs_id            in flow_processes.prcs_id%type
    , p_sbfl_id            in flow_subflows.sbfl_id%type
    , p_instance_name_def  in flow_types_pkg.t_bpmn_attribute_vc2
    )
  is
    l_instance_name  varchar2(200) := p_instance_name_def;
  begin
    -- set the instance name
    if l_instance_name is not null then
      flow_proc_vars_int.do_substitution
      ( pi_prcs_id => p_prcs_id
      , pi_sbfl_id => p_sbfl_id
      , pi_scope   => 0
      , pio_string => l_instance_name
      );
      update flow_processes prcs
         set prcs.prcs_name = l_instance_name
       where prcs.prcs_id   = p_prcs_id
       ;
    end if;
  end set_instance_name;


  function create_process
    ( p_dgrm_id         in flow_diagrams.dgrm_id%type
    , p_prcs_name       in flow_processes.prcs_name%type default null
    , p_logging_level   in flow_processes.prcs_logging_level%type default null
    , p_starting_object in flow_objects.objt_bpmn_id%type default null
    , p_auto_commit     in boolean default true
    ) return flow_processes.prcs_id%type
  is
    l_new_prcs_id            flow_processes.prcs_id%type;
    l_calc_logging_level     flow_processes.prcs_logging_level%type;
    l_instance_name          flow_processes.prcs_name%type;
    l_process_objt_bpmn_id   flow_objects.objt_bpmn_id%type;
  begin
    apex_debug.enter
    ('create_process'
    , 'dgrm_id', p_dgrm_id
    , 'p_prcs_name', p_prcs_name 
    , 'p_logging_level', p_logging_level
    , 'p_starting_object', p_starting_object
    );

    if p_prcs_name is not null then
      l_instance_name := p_prcs_name;
    else
      select substr (dgrm.dgrm_name,1,50) || ' - ' || to_char(systimestamp,'DD-MON-YYYY HH24:MI:SS')
        into l_instance_name
        from flow_diagrams dgrm
       where dgrm.dgrm_id = p_dgrm_id;
    end if;

    insert into flow_processes prcs
          ( prcs.prcs_name
          , prcs.prcs_dgrm_id
          , prcs.prcs_status
          , prcs.prcs_init_ts
          , prcs.prcs_last_update
          , prcs.prcs_init_by
          )
    values
          ( l_instance_name
          , p_dgrm_id
          , flow_constants_pkg.gc_prcs_status_created
          , systimestamp
          , systimestamp
          , coalesce  ( sys_context('apex$session','app_user') 
                      , sys_context('userenv','os_user')
                      , sys_context('userenv','session_user')
                      )  
          )
      returning prcs.prcs_id into l_new_prcs_id
    ;
    -- build the call structure for the process instance and any diagram calls 
    create_call_structure ( p_prcs_id => l_new_prcs_id, p_dgrm_id => p_dgrm_id);

    -- get the instance attributes
    get_instance_attributes ( p_prcs_id                   => l_new_prcs_id
                            , p_dgrm_id                   => p_dgrm_id
                            , p_starting_object           => p_starting_object
                            , p_requested_logging_level   => p_logging_level
                            , p_calculated_logging_level  => l_calc_logging_level
                            , p_process_bpmn_id           => l_process_objt_bpmn_id
                            );

    -- update the process with the logging level
    update flow_processes prcs
       set prcs.prcs_logging_level    = l_calc_logging_level
         , prcs.prcs_process_bpmn_id  = l_process_objt_bpmn_id
     where prcs.prcs_id = l_new_prcs_id
       ;

    -- log the process creation
    flow_logging.log_instance_event
    ( p_process_id  => l_new_prcs_id
    , p_event       => flow_constants_pkg.gc_prcs_event_created
    , p_event_level => flow_constants_pkg.gc_logging_level_major_events
    , p_comment     => 'Instance name set to ' || l_instance_name
    );
    
    if p_auto_commit then
      commit;
    end if;

    apex_debug.info
    ( p_message => 'Flow Instance created.  DGRM_ID : %0, PRCS_ID : %1, Logging Level: %2'
    , p0 => p_dgrm_id
    , p1 => l_new_prcs_id 
    , p2 => l_calc_logging_level 
    );

    return l_new_prcs_id;
  end create_process;

  procedure start_process
  ( p_process_id              in flow_processes.prcs_id%type
  , p_event_starting_object   in flow_objects.objt_bpmn_id%type default null -- only for messageStart, etc.
  , p_is_recursive_step       in boolean default false
  )
  is
    l_dgrm_id               flow_diagrams.dgrm_id%type;
    l_process_status        flow_processes.prcs_status%type;
    l_main_subflow          flow_types_pkg.t_subflow_context;
    l_new_subflow_status    flow_subflows.sbfl_status%type;
    l_priority_json         flow_types_pkg.t_bpmn_attribute_vc2;
    l_priority              flow_processes.prcs_priority%type;
    l_due_on_json           flow_types_pkg.t_bpmn_attribute_vc2;
    l_due_on                flow_processes.prcs_due_on%type;
    l_starting_object       flow_objects%rowtype;
    l_instance_name_def     flow_types_pkg.t_bpmn_attribute_vc2;
  begin
    apex_debug.enter
    ('start_process'
    , 'Process_ID', p_process_id 
    , 'Event Starting Object' , p_event_starting_object
    );
    -- check process exists, is not running, and lock it
    begin

      flow_globals.set_is_recursive_step (p_is_recursive_step => p_is_recursive_step);
      -- initialise step_had_error flag
      flow_globals.set_step_error ( p_has_error => false);

      select prcs.prcs_status
           , prcs.prcs_dgrm_id
        into l_process_status
           , l_dgrm_id
        from flow_processes prcs 
       where prcs.prcs_id = p_process_id
      for update wait 2
      ;
      if l_process_status != 'created' then
        flow_errors.handle_general_error
        ( pi_message_key => 'start-already-running'
        , p0 => p_process_id
        );
        -- $F4AMESSAGE 'start-already-running' || 'You tried to start a process (id %0) that is already running.'
      end if;
      
    exception
      when no_data_found then
        flow_errors.handle_general_error
        ( pi_message_key => 'start-not-created'
        , p0 => p_process_id
        );
        -- $F4AMESSAGE 'start-not-created' || 'You tried to start a process (id %0) that does not exist.' 
      when too_many_rows then
        flow_errors.handle_general_error
        ( pi_message_key => 'start-multiple-already-running'
        , p0 => p_process_id
        );
        -- $F4AMESSAGE 'start-multiple-already-running' || 'You tried to start a process (id %0) with multiple copies already running.' 
    end;

    if not flow_globals.get_step_error then
      -- get the starting object
      l_starting_object := flow_diagram.get_start_event ( p_dgrm_id               => l_dgrm_id
                                                        , p_process_id            => p_process_id
                                                        , p_event_starting_object => p_event_starting_object);

    begin
      -- get instance scheduling information for the process being started
      select objt.objt_attributes."apex"."priority"
           , objt.objt_attributes."apex"."dueOn"
           , objt.objt_attributes."apex"."instanceName"  
        into l_priority_json
           , l_due_on_json
           , l_instance_name_def 
        from flow_objects objt
       where objt.objt_dgrm_id  = l_dgrm_id
         and objt.objt_tag_name = flow_constants_pkg.gc_bpmn_process
         and objt.objt_id       = l_starting_object.objt_objt_id
      ;
      if l_priority_json is not null then
        l_priority := flow_settings.get_priority ( pi_prcs_id => p_process_id, pi_expr => l_priority_json);
      end if;
      if l_due_on_json is not null then 
        l_due_on   := flow_settings.get_due_on (pi_prcs_id => p_process_id, pi_expr => l_due_on_json);
      end if;
      apex_debug.info (p_message => 'Process Priority : %0  Due On : %1', p0 => l_priority, p1 => l_due_on );
    end;

      if not flow_globals.get_step_error then
        -- mark process as running
        update flow_processes prcs
           set prcs.prcs_status         = flow_constants_pkg.gc_prcs_status_running
             , prcs.prcs_start_ts       = systimestamp
             , prcs.prcs_last_update    = systimestamp
             , prcs.prcs_last_update_by =  coalesce  ( sys_context('apex$session','app_user') 
                                                     , sys_context('userenv','os_user')
                                                     , sys_context('userenv','session_user')
                                                     )  
             , prcs.prcs_priority       = l_priority
             , prcs.prcs_due_on         = l_due_on
         where prcs.prcs_dgrm_id   = l_dgrm_id
           and prcs.prcs_id        = p_process_id
             ;    
        -- log the start
        flow_logging.log_instance_event
        ( p_process_id  => p_process_id
        , p_event       => flow_constants_pkg.gc_prcs_event_started
        , p_event_level => flow_constants_pkg.gc_logging_level_major_events
        );
        -- create the status for new subflow based on start subtype
        case
          when l_starting_object.objt_sub_tag_name = flow_constants_pkg.gc_bpmn_timer_event_definition then
            l_new_subflow_status := flow_constants_pkg.gc_sbfl_status_waiting_timer;
          when (   l_starting_object.objt_sub_tag_name is null 
               or  l_starting_object.objt_sub_tag_name = flow_constants_pkg.gc_bpmn_message_event_definition ) then
            l_new_subflow_status := flow_constants_pkg.gc_sbfl_status_running;
          else
            raise e_unsupported_start_event;
        end case;

        if not flow_globals.get_step_error then
          -- create the main subflow

          l_main_subflow := flow_engine_util.subflow_start 
            ( p_process_id => p_process_id
            , p_parent_subflow => null
            , p_starting_object => l_starting_object.objt_bpmn_id
            , p_current_object  => l_starting_object.objt_bpmn_id
            , p_route => 'main'
            , p_last_completed => null
            , p_status => l_new_subflow_status 
            , p_parent_sbfl_proc_level => 0 
            , p_new_proc_level => false
            , p_dgrm_id => l_dgrm_id
            );

          apex_debug.info
          ( p_message => 'Initial Subflow created %0 with Step Key %1'
          , p0 => l_main_subflow.sbfl_id
          , p1 => l_main_subflow.step_key
          );
          if l_starting_object.objt_sub_tag_name = flow_constants_pkg.gc_bpmn_timer_event_definition then 
            -- process any before-event variable expressions on the starting object
            flow_expressions.process_expressions
            ( pi_objt_bpmn_id   => l_starting_object.objt_bpmn_id
            , pi_set            => flow_constants_pkg.gc_expr_set_before_event
            , pi_prcs_id        => p_process_id
            , pi_sbfl_id        => l_main_subflow.sbfl_id
            , pi_step_key       => l_main_subflow.step_key
            , pi_var_scope      => l_main_subflow.scope
            , pi_expr_scope     => l_main_subflow.scope
            );
            -- test for any step errors
            if not flow_globals.get_step_error then 

              -- set the instance name if defined
              if l_instance_name_def is not null then
                set_instance_name
                ( p_prcs_id => p_process_id
                , p_sbfl_id => l_main_subflow.sbfl_id
                , p_instance_name_def => l_instance_name_def
                );
              end if;

              if not flow_globals.get_step_error then
    
                -- start the timer
                flow_timers_pkg.start_timer
                (
                  pi_prcs_id    => p_process_id
                , pi_sbfl_id    => l_main_subflow.sbfl_id
                , pi_step_key   => l_main_subflow.step_key
                , pi_callback   => flow_constants_pkg.gc_bpmn_start_event
                ); 
              else
                -- set error status on instance and subflow
                flow_errors.set_error_status
                ( pi_prcs_id => p_process_id
                , pi_sbfl_id => l_main_subflow.sbfl_id
                );

              end if;
            end if;       

          elsif (  l_starting_object.objt_sub_tag_name is null 
                or l_starting_object.objt_sub_tag_name = flow_constants_pkg.gc_bpmn_message_event_definition ) then
            -- plain (none) startEvent or messageStartEvent
            -- process any variable expressions on the starting object
            flow_expressions.process_expressions
            ( pi_objt_bpmn_id  => l_starting_object.objt_bpmn_id
            , pi_set           => flow_constants_pkg.gc_expr_set_on_event
            , pi_prcs_id       => p_process_id
            , pi_sbfl_id       => l_main_subflow.sbfl_id
            , pi_step_key      => l_main_subflow.step_key
            , pi_var_scope     => l_main_subflow.scope
            , pi_expr_scope    => l_main_subflow.scope      
            );

            if not flow_globals.get_step_error then 

              -- set the instance name if defined
              if l_instance_name_def is not null then
                set_instance_name
                ( p_prcs_id => p_process_id
                , p_sbfl_id => l_main_subflow.sbfl_id
                , p_instance_name_def => l_instance_name_def
                );
              end if;

              if not flow_globals.get_step_error then 
                -- step into first step
                flow_engine.flow_complete_step  
                ( p_process_id => p_process_id
                , p_subflow_id => l_main_subflow.sbfl_id
                , p_step_key   => l_main_subflow.step_key
                , p_forward_route => null
                , p_recursive_call => false
                );
              else 
                -- set error status on instance and subflow
                flow_errors.set_error_status
                ( pi_prcs_id => p_process_id
                , pi_sbfl_id => l_main_subflow.sbfl_id
                );
              end if;
            end if; -- not step error processing expressions
          else 
            raise e_unsupported_start_event;
          end if;
        else
          -- set error status on instance and subflow
          flow_errors.set_error_status
          ( pi_prcs_id => p_process_id
          , pi_sbfl_id => l_main_subflow.sbfl_id
          );
        end if; -- not step error creating main subflow
      end if; -- not step error finding start object and setting priority and due on
    end if; -- not step error finding a created process

  exception
    when e_unsupported_start_event then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => p_process_id
      , pi_sbfl_id        => l_main_subflow.sbfl_id
      , pi_message_key    => 'start-type-unsupported'
      , p0                => l_starting_object.objt_sub_tag_name       
      );
      -- $F4AMESSAGE 'start-type-unsupported' || 'Unsupported start event type (%0). Only None (standard) Start Event, Message and Timer Start Event are currently supported.'
  end start_process;

  procedure reset_process
    ( p_process_id  in flow_processes.prcs_id%type
    , p_comment     in flow_instance_event_log.lgpr_comment%type default null
    )
  is
    l_return_code   number;
  begin
    apex_debug.enter
    ( 'reset_process'
    , 'process_id', p_process_id
    );
    -- lock all objects
    begin
      flow_engine_util.lock_all_for_process (p_process_id => p_process_id);
    exception 
      when lock_timeout then
        flow_errors.handle_instance_error
        ( pi_prcs_id        => p_process_id
        , pi_message_key    => 'process-lock-timeout'
        , p0 => p_process_id          
        );
        -- $F4AMESSAGE 'process-lock-timeout' || 'Process objects for %0 currently locked by another user.  Try again later.'
    end;

    -- kill any timers still running in the process
    flow_timers_pkg.terminate_process_timers
    ( pi_prcs_id => p_process_id
    , po_return_code => l_return_code
    );  
    -- cancel any message subscriptions
    flow_message_util.cancel_instance_subscriptions
    ( p_process_id => p_process_id
    );
    -- cancel any apex human tasks
    flow_usertask_pkg.cancel_all_apex_tasks ( p_process_id => p_process_id );
    -- clear out run-time object_log
    delete
      from flow_subflow_log sflg 
     where sflg_prcs_id = p_process_id
    ;
    -- clean up iteration arrays
    delete
      from flow_iterated_objects
     where iobj_prcs_id = p_process_id
     ;
    -- clean up any adhoc subprocesses
    delete
      from flow_adhoc_subprocs 
     where ahsp_prcs_id = p_process_id
    ;
    -- delete the subflows
    delete
      from flow_subflows sbfl
     where sbfl.sbfl_prcs_id = p_process_id
    ;
    -- delete all process variables except the builtins (new behaviour in 21.1)
    flow_proc_vars_int.delete_all_for_process 
    ( pi_prcs_id => p_process_id
    , pi_retain_builtins => true
    );
    -- reset the instance diagrams / call structure
    update flow_instance_diagrams prdg
    set prdg.prdg_diagram_level = null
    where prdg.prdg_prcs_id = p_process_id
      and prdg.prdg_diagram_level != 0
    ;
    -- reset the process status to 'created'
    update flow_processes prcs
       set prcs.prcs_status         = flow_constants_pkg.gc_prcs_status_created
         , prcs_start_ts            = null
         , prcs_complete_ts         = null
         , prcs_archived_ts         = null
         , prcs.prcs_last_update    = systimestamp
         , prcs.prcs_last_update_by = coalesce  ( sys_context('apex$session','app_user') 
                                                , sys_context('userenv','os_user')
                                                , sys_context('userenv','session_user')
                                                )  
     where prcs.prcs_id = p_process_id
    ;
    -- log the reset
    flow_logging.log_instance_event
    ( p_process_id => p_process_id
    , p_event      => flow_constants_pkg.gc_prcs_event_reset
    , p_event_level => flow_constants_pkg.gc_logging_level_abnormal_events
    , p_comment    => p_comment
    );
    commit;
  end reset_process;


  procedure suspend_process
    (
      p_process_id  in flow_processes.prcs_id%type
    , p_comment     in flow_instance_event_log.lgpr_comment%type default null
    )
  is
    e_feature_requires_ee              exception;
    e_prcs_not_suspendable             exception;
    l_status                           flow_processes.prcs_status%type;
  begin
    $IF flow_apex_env.ee $THEN
      -- check current process state in running or errored
      select prcs_status
        into l_status
        from flow_processes
       where prcs_id = p_process_id;

      if l_status not in ( flow_constants_pkg.gc_prcs_status_running 
                         , flow_constants_pkg.gc_prcs_status_error) then 
        raise e_prcs_not_suspendable;
      end if;

      -- lock process, subflows, subflog log, subscriptions, prdg
      flow_engine_util.lock_all_for_process (p_process_id => p_process_id);
      flow_instances_util_ee.suspend_process (p_process_id => p_process_id);

    $ELSE
      raise e_feature_requires_ee;
    $END
    -- if process status in (running, error)
  exception
    when e_feature_requires_ee then
      -- feature not supported without Enterprise Edition licence
      flow_errors.handle_instance_error
      ( pi_prcs_id      => p_process_id
      , pi_message_key  => 'feature-requires-ee'
      );
      -- F4A$MESSAGE 'feature-requires-ee' || 'Processing this feature requires licensing Flows for APEX Enterprise Edition.'
      raise;
    when e_prcs_not_suspendable then
      -- only running or errored process can be suspended
      flow_errors.handle_instance_error
      ( pi_prcs_id      => p_process_id
      , pi_message_key  => 'suspend-invalid-status'
      );
      -- F4A$MESSAGE 'suspend-invalid-status' || 'Only process instances currently in running or error status can be suspended.'
      raise;
  end suspend_process;

  procedure resume_process
    (
      p_process_id  in flow_processes.prcs_id%type
    , p_comment     in flow_instance_event_log.lgpr_comment%type default null
    )
  is
    e_feature_requires_ee              exception;
    e_prcs_not_suspended               exception;
    l_status                           flow_processes.prcs_status%type;
  begin
    $IF flow_apex_env.ee $THEN
      -- check current process state is suspended
      select prcs_status
        into l_status
        from flow_processes
       where prcs_id = p_process_id;

      if l_status != flow_constants_pkg.gc_prcs_status_suspended then 
        raise e_prcs_not_suspended;
      end if;

      -- lock process, subflows, subflog log, subscriptions, prdg
      flow_engine_util.lock_all_for_process (p_process_id => p_process_id);
      flow_instances_util_ee.resume_process (p_process_id => p_process_id);

    $ELSE
      raise e_feature_requires_ee;
    $END
    -- if process status in (running, error)
  exception
    when e_feature_requires_ee then
      -- feature not supported without Enterprise Edition licence
      flow_errors.handle_instance_error
      ( pi_prcs_id      => p_process_id
      , pi_message_key  => 'feature-requires-ee'
      );
      -- F4A$MESSAGE 'feature-requires-ee' || 'Processing this feature requires licensing Flows for APEX Enterprise Edition.'
      raise;
    when e_prcs_not_suspended then
      -- only suspended process can be resumed
      flow_errors.handle_instance_error
      ( pi_prcs_id      => p_process_id
      , pi_message_key  => 'resume-invalid-status'
      );
      -- F4A$MESSAGE 'resume-invalid-status' || 'Only process instances currently in suspended status can be resumed.'
      raise;
  end resume_process;

  procedure reset_process_to_running
  (
    p_subflow_rec  in flow_subflows%rowtype 
  , p_comment      in flow_instance_event_log.lgpr_comment%type default null
  ) 
  is
    l_num_error_subflows  number;
  begin
    -- tries to reset the process instance to running after subflow errors are cleared
    -- used on - subflow restart step, force next step, and resume process
    -- assumes the flow_processes record is already locked
    apex_debug.enter
    ( 'reset_process_to_running'
    , 'process_id', p_subflow_rec.sbfl_prcs_id
    , 'subflow_id', p_subflow_rec.sbfl_id
    );
    -- see if instance can be reset to running
    select count(sbfl_id)
      into l_num_error_subflows
      from flow_subflows sbfl 
     where sbfl.sbfl_prcs_id = p_subflow_rec.sbfl_prcs_id
       and sbfl.sbfl_status = flow_constants_pkg.gc_sbfl_status_error 
    ;
    if l_num_error_subflows = 0 then
      update flow_processes prcs
         set prcs.prcs_status = flow_constants_pkg.gc_prcs_status_running
           , prcs.prcs_was_altered = 'Y'
           , prcs.prcs_last_update = systimestamp
           , prcs.prcs_last_update_by = coalesce  ( sys_context('apex$session','app_user') 
                                                  , sys_context('userenv','os_user')
                                                  , sys_context('userenv','session_user')
                                                  )  
       where prcs.prcs_id = p_subflow_rec.sbfl_prcs_id
      ;
      flow_logging.log_instance_event
      ( p_process_id    => p_subflow_rec.sbfl_prcs_id
      , p_objt_bpmn_id  => p_subflow_rec.sbfl_current
      , p_event         => flow_constants_pkg.gc_prcs_status_running
      , p_event_level   => flow_constants_pkg.gc_logging_level_abnormal_events
      );
    else
      -- mark instance as altered anyhow
      flow_instances.set_was_altered (p_process_id => p_subflow_rec.sbfl_prcs_id);
    end if;
  end reset_process_to_running;

  procedure terminate_process
    (
      p_process_id  in flow_processes.prcs_id%type
    , p_comment     in flow_instance_event_log.lgpr_comment%type default null
    )
  is
    l_return_code   number;
    cursor c_lock_all is 
      select prcs.prcs_id, sbfl.sbfl_id, sflg.sflg_last_updated
        from flow_subflows sbfl
        join flow_processes prcs
          on prcs.prcs_id = sbfl.sbfl_prcs_id 
        join flow_subflow_log sflg 
          on prcs.prcs_id = sflg.sflg_prcs_id
       where prcs.prcs_id = p_process_id
       order by sbfl.sbfl_process_level, sbfl.sbfl_id
         for update of prcs.prcs_id, sbfl.sbfl_id, sflg.sflg_last_updated wait 2;
  begin
    apex_debug.enter
    ( 'terminate_process'
    , 'process_id', p_process_id
    );
    begin 
      -- lock all timers, logs, subflows and the process.  
      open c_lock_all;
      flow_message_util.lock_instance_subscriptions ( p_process_id => p_process_id );
      flow_timers_pkg.lock_process_timers ( pi_prcs_id => p_process_id ); 
      close c_lock_all; 
    exception 
      when lock_timeout then
        flow_errors.handle_instance_error
        ( pi_prcs_id        => p_process_id
        , pi_message_key    => 'process-lock-timeout'
        , p0 => p_process_id          
        );
        -- $F4AMESSAGE 'process-lock-timeout' || 'Process objects for %0 currently locked by another user.  Try again later.'
    end;

    -- kill any message subscriptions or timers sill running in the process
    flow_message_util.cancel_instance_subscriptions ( p_process_id => p_process_id );
    flow_timers_pkg.delete_process_timers
    (
        pi_prcs_id => p_process_id
      , po_return_code => l_return_code
    );  
    -- cancel any apex human tasks
    flow_usertask_pkg.cancel_all_apex_tasks ( p_process_id => p_process_id );
    -- stop processing 
    flow_engine_util.terminate_level
    ( p_process_id => p_process_id
    , p_process_level => 0
    );
    apex_debug.info
    ( p_message => 'Flow Instance %0 terminated'
    , p0        => p_process_id
    );
    -- mark process as terminated
    update flow_processes prcs
       set prcs.prcs_status = flow_constants_pkg.gc_prcs_status_terminated
         , prcs.prcs_last_update = systimestamp
         , prcs.prcs_complete_ts = systimestamp
         , prcs.prcs_last_update_by = coalesce  ( sys_context('apex$session','app_user') 
                                                , sys_context('userenv','os_user')
                                                , sys_context('userenv','session_user')
                                                )  
     where prcs.prcs_id = p_process_id
    ; 
    -- log termination
    flow_logging.log_instance_event
    ( p_process_id => p_process_id
    , p_event      => flow_constants_pkg.gc_prcs_event_terminated
    , p_event_level => flow_constants_pkg.gc_logging_level_abnormal_events
    , p_comment    => p_comment
    );
    -- finalize
    commit;
  end terminate_process;

  procedure delete_process
    (
      p_process_id  in flow_processes.prcs_id%type
    , p_comment     in flow_instance_event_log.lgpr_comment%type default null
    )
  is
    l_return_code             number;
    l_is_not_archived         boolean := false;
    l_cur_prcs_id             flow_processes.prcs_id%type;
    l_cur_sbfl_id             flow_subflows.sbfl_id%type;
    l_cur_sflg_updated        flow_subflow_log.sflg_last_updated%type;
    l_cur_prdg_id             flow_instance_diagrams.prdg_id%type;
    l_cur_prcs_archived_ts    flow_processes.prcs_archived_ts%type;
    cursor c_lock_all is 
      select prcs.prcs_id, sbfl.sbfl_id, sflg.sflg_last_updated, prdg.prdg_id, prcs.prcs_archived_ts
        from flow_subflows sbfl
        join flow_processes prcs
          on prcs.prcs_id = sbfl.sbfl_prcs_id 
        join flow_subflow_log sflg 
          on prcs.prcs_id = sflg.sflg_prcs_id
        join flow_instance_diagrams prdg
          on prcs.prcs_id = prdg.prdg_prcs_id
       where prcs.prcs_id = p_process_id
       order by sbfl.sbfl_process_level, sbfl.sbfl_id
         for update of prcs.prcs_id, sbfl.sbfl_id, sflg.sflg_last_updated, prdg.prdg_id wait 2;
  begin
    apex_debug.enter
    ( 'delete_process'
    , 'process_id', p_process_id
    );
    begin 
      -- lock all timers, logs, subflows, instance diagrams and the process
      open c_lock_all;
      fetch c_lock_all into l_cur_prcs_id
                          , l_cur_sbfl_id
                          , l_cur_sflg_updated
                          , l_cur_prdg_id
                          , l_cur_prcs_archived_ts;
      flow_message_util.lock_instance_subscriptions (p_process_id => p_process_id);
      flow_timers_pkg.lock_process_timers
      ( pi_prcs_id => p_process_id
      ); 
      if l_cur_prcs_archived_ts is null then
        l_is_not_archived := true;
      end if;
      close c_lock_all; 

    exception 
      when lock_timeout then
        flow_errors.handle_instance_error
        ( pi_prcs_id        => p_process_id
        , pi_message_key    => 'process-lock-timeout'
        , p0 => p_process_id          
        );
        -- $F4AMESSAGE 'process-lock-timeout' || 'Process objects for %0 currently locked by another user.  Try again later.'
    end;
    -- log the deletion before process data deleted
    flow_logging.log_instance_event
    ( p_process_id => p_process_id
    , p_event      => flow_constants_pkg.gc_prcs_event_deleted
    , p_event_level => flow_constants_pkg.gc_logging_level_major_events
    , p_comment    => p_comment
    );
    -- kill any message subscriptions or  timers still running in the instance
    flow_message_util.cancel_instance_subscriptions (p_process_id => p_process_id);
    flow_timers_pkg.delete_process_timers(
        pi_prcs_id => p_process_id
      , po_return_code => l_return_code
    );  
    -- cancel any apex human tasks
    flow_usertask_pkg.cancel_all_apex_tasks ( p_process_id => p_process_id );
    -- if instance archiving is enabled and instance is not yet archived, run instance archive now before
    -- process data is deleted from run time tables to ensure archive is full audit trail
    if l_is_not_archived then
      if flow_engine_util.get_config_value ( p_config_key => flow_constants_pkg.gc_config_logging_archive_enabled 
                                           , p_default_value => flow_constants_pkg.gc_config_default_logging_archive_enabled
                                           ) = 'true' 
      then
        flow_log_admin.archive_completed_instances (p_process_id => p_process_id);
      end if;
    end if;
    -- clear out run-time object_log
    delete
      from flow_subflow_log sflg 
     where sflg_prcs_id = p_process_id
    ;
    -- clear out any iterations
    delete
      from flow_iterated_objects
     where iobj_prcs_id = p_process_id
     ;
    -- clean up any adhoc subprocesses
    delete
      from flow_adhoc_subprocs 
     where ahsp_prcs_id = p_process_id
    ;
    delete
      from flow_subflows sbfl
     where sbfl.sbfl_prcs_id = p_process_id
    ;
    flow_proc_vars_int.delete_all_for_process 
    ( pi_prcs_id => p_process_id
    , pi_retain_builtins => false
    );
    delete 
      from flow_instance_diagrams prdg
     where prdg_prcs_id = p_process_id
    ;
    delete
      from flow_processes prcs
     where prcs.prcs_id = p_process_id
    ;

    commit;
  end delete_process;

  procedure set_priority
    (
      p_process_id  in flow_processes.prcs_id%type
    , p_priority    in flow_processes.prcs_priority%type
    )
  is
  begin
      update flow_processes prcs
      set prcs.prcs_priority = p_priority
        , prcs.prcs_last_update = systimestamp
        , prcs.prcs_last_update_by = coalesce ( sys_context('apex$session','app_user') 
                                              , sys_context('userenv','os_user')
                                              , sys_context('userenv','session_user')
                                              )  
      where prcs.prcs_id = p_process_id;
      -- log the priority change
      flow_logging.log_instance_event
      ( p_process_id  => p_process_id
      , p_event       => flow_constants_pkg.gc_prcs_event_priority_set
      , p_event_level => flow_constants_pkg.gc_logging_level_major_events
      , p_comment     => 'Process priority set to '||p_priority
      );      
  end set_priority;

  function priority
    ( p_process_id  in flow_processes.prcs_id%type
    ) return flow_processes.prcs_priority%type
  is
      l_priority    flow_processes.prcs_priority%type;
  begin
      select prcs_priority
        into l_priority
        from flow_processes
       where prcs_id = p_process_id;
      return l_priority;
  end priority;

  procedure set_due_on
    (
      p_process_id  in flow_processes.prcs_id%type
    , p_due_on      in flow_processes.prcs_due_on%type
    )
  is
  begin
      update flow_processes prcs
      set prcs.prcs_due_on = p_due_on
        , prcs.prcs_last_update = systimestamp
        , prcs.prcs_last_update_by = coalesce ( sys_context('apex$session','app_user') 
                                              , sys_context('userenv','os_user')
                                              , sys_context('userenv','session_user')
                                              )  
      where prcs.prcs_id = p_process_id;
      -- log the priority change
      flow_logging.log_instance_event
      ( p_process_id  => p_process_id
      , p_event       => flow_constants_pkg.gc_prcs_event_due_on_set
      , p_event_level => flow_constants_pkg.gc_logging_level_major_events
      , p_comment     => 'Instance Due On set to '||to_char(p_due_on, flow_constants_pkg.gc_prov_default_tstz_format)
      );  
  end set_due_on;

  function due_on
    ( p_process_id  in flow_processes.prcs_id%type
    ) return flow_processes.prcs_due_on%type
  is
      l_due_on    flow_processes.prcs_due_on%type;
  begin
      select prcs_due_on
        into l_due_on
        from flow_processes
       where prcs_id = p_process_id;
      return l_due_on;
  end due_on;

  function status
    ( p_process_id  in flow_processes.prcs_id%type
    ) return flow_processes.prcs_status%type
  is
      l_status    flow_processes.prcs_status%type;
  begin
      select prcs_status
        into l_status
        from flow_processes
       where prcs_id = p_process_id;
      return l_status;
  end status;

  procedure set_was_altered
    (
      p_process_id  in flow_processes.prcs_id%type
    )
  is
  begin 
      update flow_processes prcs
      set prcs.prcs_was_altered = 'Y'
        , prcs.prcs_last_update = systimestamp
        , prcs.prcs_last_update_by = coalesce ( sys_context('apex$session','app_user') 
                                              , sys_context('userenv','os_user')
                                              , sys_context('userenv','session_user')
                                              )  
      where prcs.prcs_id = p_process_id;
  end set_was_altered;

  procedure set_logging_level
    (
      p_process_id      in flow_processes.prcs_id%type
    , p_logging_level  in flow_processes.prcs_logging_level%type
    )
  is
  begin
      -- check logging level is valid
      if p_logging_level not in ( flow_constants_pkg.gc_logging_level_none
                               , flow_constants_pkg.gc_logging_level_abnormal_events
                               , flow_constants_pkg.gc_logging_level_major_events
                               , flow_constants_pkg.gc_logging_level_routine
                               , flow_constants_pkg.gc_logging_level_full)
      then
        flow_errors.handle_instance_error
        ( pi_prcs_id        => p_process_id
        , pi_message_key    => 'invalid-logging-level'
        , p0                => p_logging_level       
        );
        -- $F4AMESSAGE 'invalid-logging-level' || 'Invalid logging level (%0) specified. Valid levels are none, abnormal_events, major_events, routine, full.'
      end if; 
      
      update flow_processes prcs
      set prcs.prcs_logging_level = p_logging_level
        , prcs.prcs_last_update = systimestamp
        , prcs.prcs_last_update_by = coalesce ( sys_context('apex$session','app_user') 
                                              , sys_context('userenv','os_user')
                                              , sys_context('userenv','session_user')
                                              )  
      where prcs.prcs_id = p_process_id;
      -- log the logging level change
      flow_logging.log_instance_event
      ( p_process_id  => p_process_id
      , p_event       => flow_constants_pkg.gc_prcs_event_logging_level_set
      , p_event_level => flow_constants_pkg.gc_logging_level_major_events
      , p_comment     => 'Process logging level set to '||p_logging_level
      );      
  end set_logging_level;  

end flow_instances;
/

create or replace package body flow_log_admin as
  /* 
  -- Flows for APEX - flow_log_admin.pkb
  -- 
  -- (c) Copyright Oracle Corporation and / or its affiliates, 2023.
  -- (c) Copyright Flowquest Consulting Limited. 2024-25
  --
  -- Created    18-Feb-2023  Richard Allen (Oracle)
  -- Modified   11-Feb-2024  Richard Allen (Flowquest Consulting)
  --
  -- Package flow_log_admin manages the Flows for APEX log tables, including
  --    - creation of instance archive summary
  --    - archiving of instance logs
  --    - purging of instance log tables 
  */  

  type t_archive_location is record
  ( destination_type               flow_types_pkg.t_vc200
  , db_table_name                  flow_types_pkg.t_vc200
  , db_id_column                   flow_types_pkg.t_vc200
  , db_timestamp_column            flow_types_pkg.t_vc200
  , db_blob_column                 flow_types_pkg.t_vc200
  , oci_base_url                   flow_types_pkg.t_vc200
  , oci_bucket_name                flow_types_pkg.t_vc200
  , oci_document_prefix            flow_types_pkg.t_vc200
  , oci_request_url                flow_types_pkg.t_vc200  -- url to use for request
  , oci_credential_static_id       flow_types_pkg.t_vc200  -- APEX Static ID of Credential
  );

  function get_instance_json_summary
  ( p_process_id     in flow_processes.prcs_id%type
  ) return clob
  is
    l_archive_json    clob;
  begin
    with p as
       (  select prcs_id
               , prcs_dgrm_id
               , prcs_name
               , prcs_priority
               , prcs_status
               , prcs_init_ts
               , prcs_init_by
               , prcs_start_ts
               , prcs_complete_ts
               , prcs_was_altered
               , prcs_due_on
          from   flow_processes prcs
          where  prcs_id = p_process_id               
      ),
     s as
        ( select distinct sc.lgvr_scope scope, sc.lgvr_prcs_id
          from   flow_variable_event_log sc
        )
    select json_object (
       'processID'        value p.prcs_id,
       'mainDiagram'      value p.prcs_dgrm_id,
       'processName'      value p.prcs_name,
       'businessID'       value prov.prov_var_vc2,
       'priority'         value p.prcs_priority,
       'prcs_status'      value p.prcs_status,
       'prcs_was_altered' value p.prcs_was_altered,
       'prcs_init_ts'     value p.prcs_init_ts,
       'prcs_init_by'     value p.prcs_init_by,
       'prcs_due_on'      value p.prcs_due_on,
       'prcs_start_ts'    value p.prcs_start_ts,
       'prcs_complete_ts' value p.prcs_complete_ts,
       'json_created'     value systimestamp,
       'diagramsUsed'     value
            (select json_arrayagg 
                       ( json_object 
                           (
                           'diagramLevel'               value prdg_diagram_level,
                           'diagramId'                  value prdg_dgrm_id,
                           'diagramName'                value dgrm_name,
                           'diagramVersion'             value dgrm_version,
                           'diagramStatus'              value dgrm_status,
                           'callingDiagram'             value prdg_calling_dgrm,
                           'callingObject'              value prdg_calling_objt
                           ) order by prdg_diagram_level asc 
                       returning clob)
               from flow_instance_diagrams prdg
               join flow_diagrams dgrm
                 on dgrm.dgrm_id = prdg.prdg_dgrm_id
              where prdg.prdg_prcs_id = p.prcs_id   
           ),
       'events' : 
           (select json_arrayagg 
                       ( json_object 
                           (
                           'event'                      value lgpr_prcs_event,
                           'severity'                   value lgpr_severity,
                           'object'                     value lgpr_objt_id,
                           'stepKey'                    value lgpr_step_key,
                           'subflowID'                  value lgpr_sbfl_id,
                           'processLevel'               value lgpr_process_level,
                           'diagram'                    value lgpr_dgrm_id,
                           'timestamp'                  value lgpr_timestamp,
                           'user'                       value lgpr_user,
                           'error-info'                 value lgpr_error_info,
                           'apexTaskId'                 value lgpr_apex_task_id,
                           'comment'                    value lgpr_comment absent on null
                           ) order by lgpr_timestamp 
                        returning clob )
              from flow_instance_event_log lgpr
             where lgpr.lgpr_prcs_id = p.prcs_id
           ),       
       'steps' :
           (select json_arrayagg
                       (json_object 
                           (
                           'object'                     value lgsf_objt_id,
                           'subflowID'                  value lgsf_sbfl_id,
                           'stepKey'                    value lgsf_step_key,
                           'processLevel'               value lgsf_sbfl_process_level,
                           'priority'                   value lgsf_priority,
                           'lastCompleted'              value lgsf_last_completed,
                           'wasCurrent'                 value lgsf_was_current,
                           'wasStarted'                 value lgsf_started,
                           'wasCompleted'               value lgsf_completed,
                           'statusWhenComplete'         Value lgsf_status_when_complete,
                           'subflowDiagram'             value lgsf_sbfl_dgrm_id,
                           'reservation'                value lgsf_reservation,
                           'priority'                   value lgsf_priority,
                           'dueOn'                      value lgsf_due_on,
                           'user'                       value lgsf_user,
                           'comment'                    value lgsf_comment absent on null
                           ) order by lgsf_was_current
                       returning clob )
             from flow_step_event_log lgsf
            where lgsf.lgsf_prcs_id = p.prcs_id
            ),
       'processVariablesSet' :
               (  select json_arrayagg (
                       json_object (
                           'scope'         value s.scope,
                           'variables'     value
                               ( select json_arrayagg 
                                           (
                                           json_object 
                                               (
                                               'var_name'        value lgvr.lgvr_var_name,
                                               'subflowID'       value lgvr.lgvr_sbfl_id,
                                               'objectId'        value lgvr.lgvr_objt_id,
                                               'expr_set'        value lgvr.lgvr_expr_set,
                                               'type'            value lgvr.lgvr_var_type,
                                               'timestamp'       value lgvr.lgvr_timestamp,
                                               'user'            value lgvr.lgvr_user,
                                               'newValue'        value case lgvr.lgvr_var_type
                                                          when 'VARCHAR2'                   then lgvr.lgvr_var_vc2
                                                          when 'NUMBER'                     then to_char(lgvr.lgvr_var_num)
                                                          when 'DATE'                       then to_char(lgvr.lgvr_var_date,'YYYY-MM-DD"T"HH24:MI:SS"Z"')
                                                          when 'TIMESTAMP WITH TIME ZONE'   then to_char(lgvr.lgvr_var_tstz,'YYYY-MM-DD"T"HH24:MI:SSTZR')
                                                          when 'CLOB'                       then 'CLOB Value'
                                                          when 'JSON'                       then cast(dbms_lob.substr(lgvr_var_json, 4000) as  varchar2(4000))
                                                          end 
                                               )
                                           order by lgvr.lgvr_timestamp 
                                           returning clob )
                                   from flow_variable_event_log lgvr
                                  where lgvr.lgvr_prcs_id = p.prcs_id
                                    and lgvr.lgvr_scope   = s.scope
                               ) returning clob
                           )
                       returning clob )
                   from s
                  where s.lgvr_prcs_id = p.prcs_id
               )
           returning clob )
     into l_archive_json
     from p 
     left join flow_process_variables prov
       on prov.prov_prcs_id    = p.prcs_id
      and prov.prov_var_name   = 'BUSINESS_REF'
      and prov.prov_scope      = 0
    ;
    return l_archive_json;
  end get_instance_json_summary;

  procedure purge_instance_logs
  ( p_retention_period_days  in number default null
  )
  is
    l_log_retain_days    flow_configuration.cfig_value%type;
    l_purge_interval     interval day(4) to second(0);
  begin
    apex_debug.enter ('purge_instance_logs'
    , 'p_retention_period_days', p_retention_period_days);

    -- if retention period not specified, get configuration parameter or default
    if p_retention_period_days is null then
      l_log_retain_days     := flow_engine_util.get_config_value 
                               ( p_config_key  => flow_constants_pkg.gc_config_logging_retain_logs
                               , p_default_value  => flow_constants_pkg.gc_config_default_log_retain_logs
                               );   
      l_purge_interval   := to_dsinterval ('P'||trim( both from l_log_retain_days)||'D');
    else
      l_purge_interval   := to_dsinterval ('P'||trim( both from p_retention_period_days)||'D');   
    end if;
    -- delete
    delete from flow_variable_event_log
    where lgvr_prcs_id in (select lgpr_prcs_id
                           from   flow_instance_event_log
                           where  lgpr_prcs_event = flow_constants_pkg.gc_prcs_event_completed
                           and    lgpr_timestamp < systimestamp - l_purge_interval);


    delete from flow_step_event_log
    where lgsf_prcs_id in (select lgpr_prcs_id
                           from   flow_instance_event_log
                           where  lgpr_prcs_event = flow_constants_pkg.gc_prcs_event_completed
                           and    lgpr_timestamp < systimestamp - l_purge_interval);

    delete from flow_instance_event_log
    where lgpr_prcs_id in (select lgpr_prcs_id
                           from   flow_instance_event_log
                           where  lgpr_prcs_event = flow_constants_pkg.gc_prcs_event_completed
                           and    lgpr_timestamp < systimestamp - l_purge_interval);

    flow_log_admin.purge_message_logs(p_retention_period_days => p_retention_period_days);

    flow_log_admin.purge_rest_logs(p_retention_period_days => p_retention_period_days);

  end purge_instance_logs;

  procedure purge_message_logs
  ( p_retention_period_days    in number default null
  )
  is
    l_log_retain_days    flow_configuration.cfig_value%type;
    l_purge_interval     interval day(4) to second(0);
  begin
    apex_debug.enter ('purge_message_logs'
    , 'p_retention_period_days', p_retention_period_days);

    -- if retention period not specified, get configuration parameter or default
    if p_retention_period_days is null then
      l_log_retain_days     := flow_engine_util.get_config_value 
                               ( p_config_key  => flow_constants_pkg.gc_config_logging_retain_msg_flow 
                               , p_default_value  => flow_constants_pkg.gc_config_default_log_retain_msg_flow_logs
                               );   
      l_purge_interval   := to_dsinterval ('P'||trim( both from l_log_retain_days)||'D');
    else
      l_purge_interval   := to_dsinterval ('P'||trim( both from p_retention_period_days)||'D');   
    end if;

    delete from flow_message_received_log
    where lgrx_received_on < systimestamp - l_purge_interval;

  end purge_message_logs;

  procedure purge_rest_logs
  ( p_retention_period_days    in number default null
  )
  is
    l_log_retain_days    flow_configuration.cfig_value%type;
    l_purge_interval     interval day(4) to second(0);
  begin
    apex_debug.enter ('purge_rest_logs'
    , 'p_retention_period_days', p_retention_period_days);

    -- if retention period not specified, get configuration parameter or default
    if p_retention_period_days is null then
      l_log_retain_days     := flow_engine_util.get_config_value 
                               ( p_config_key  => flow_rest_logging.c_log_rest_incoming_retain_days
                               , p_default_value  => flow_rest_logging.c_log_rest_incoming_retain_days_default
                               );   
      l_purge_interval   := to_dsinterval ('P'||trim( both from l_log_retain_days)||'D');
    else
      l_purge_interval   := to_dsinterval ('P'||trim( both from p_retention_period_days)||'D');   
    end if;

    delete from flow_rest_event_log
    where lgrt_timestamp < systimestamp - l_purge_interval;

  end purge_rest_logs;

  function get_archive_location
  ( p_archive_type   in varchar2
  )
  return t_archive_location
  is
    l_archive_location              t_archive_location;
    l_destination_json              flow_configuration.cfig_value%type;
  begin
    apex_debug.enter ( 'get_archive_location');

    l_destination_json      := flow_engine_util.get_config_value 
                             ( p_config_key  => p_archive_type
                             , p_default_value  => null);

         
    if l_destination_json is null then
      raise e_archive_destination_null;
    end if;   
    apex_debug.message 
    ( p_message => 'Retrieved configuration parameter %0 contents %1'
    , p0 => p_archive_type
    , p1 => l_destination_json
    );             
    -- dbms_output.put_line('archive destination'||l_destination_json);
    apex_json.parse (p_source => l_destination_json);

    l_archive_location.destination_type            := apex_json.get_varchar2 (p_path => 'destinationType');

    apex_debug.message (p_message => '--- Destination Type : %0', p0=> l_archive_location.destination_type);  
    -- dbms_output.put_line('--- Destination Type : '||l_archive_location.destination_type);

    case l_archive_location.destination_type 
    when flow_constants_pkg.gc_config_archive_destination_table then
      l_archive_location.db_table_name             := apex_json.get_varchar2 (p_path => 'tableDetails.tableName');
      l_archive_location.db_id_column              := apex_json.get_varchar2 (p_path => 'tableDetails.idColumn');
      l_archive_location.db_timestamp_column       := apex_json.get_varchar2 (p_path => 'tableDetails.timestampColumn');
      l_archive_location.db_blob_column            := apex_json.get_varchar2 (p_path => 'tableDetails.blobColumn');

    when flow_constants_pkg.gc_config_archive_destination_oci_api then
      l_archive_location.oci_base_url              := apex_json.get_varchar2 (p_path => 'ociApiDetails.baseUrl');
      apex_debug.message (p_message => '--- Base URL : %0', p0=> l_archive_location.oci_base_url);  
      l_archive_location.oci_bucket_name           := apex_json.get_varchar2 (p_path => 'ociApiDetails.bucketName');
      apex_debug.message (p_message => '--- Bucket Name : %0', p0=> l_archive_location.oci_bucket_name);
      l_archive_location.oci_document_prefix       := apex_json.get_varchar2 (p_path => 'ociApiDetails.documentPrefix');
      l_archive_location.oci_credential_static_id  := apex_json.get_varchar2 (p_path => 'ociApiDetails.credentialApexStaticId');

      l_archive_location.oci_request_url :=  l_archive_location.oci_base_url
                                         || 'b/' 
                                         || l_archive_location.oci_bucket_name 
                                         || '/o/';
      apex_debug.message (p_message => '--- Request URL : %0', p0=> l_archive_location.oci_request_url);
    when flow_constants_pkg.gc_config_archive_destination_oci_preauth then
      l_archive_location.oci_request_url           := apex_json.get_varchar2 (p_path => 'ociPreAuthDetails.preAuthUrl');
      apex_debug.message (p_message => '--- Request URL : %0', p0=> l_archive_location.oci_request_url);
      l_archive_location.oci_document_prefix       := apex_json.get_varchar2 (p_path => 'ociPreAuthDetails.documentPrefix');
      l_archive_location.oci_credential_static_id  := apex_json.get_varchar2 (p_path => 'ociPreAuthDetails.credentialApexStaticId');
    end case;
    return l_archive_location;
    exception
    when e_archive_destination_null then
        raise;
      when others then 
        apex_debug.info 
        ( p_message => ' --- Error in %0 configuration parameter definition. Value :'
        , p0  => flow_constants_pkg.gc_config_logging_archive_location
        , p1  => l_destination_json
        );
        raise e_archive_bad_destination_json;
  end get_archive_location;

  procedure archive_to_database
  ( p_object_id         in number
  , p_archive           in blob
  , p_archive_location  in t_archive_location
  )
  is
    l_insert_sql           varchar2(4000);
    l_update_sql           varchar2(4000);
    e_db_archive_fail      exception;

  begin
    apex_debug.enter ( 'archive_to_database',
    'instance', p_object_id
    );   

    l_insert_sql := 'insert into '
                    ||p_archive_location.db_table_name
                    ||' ( ' ||p_archive_location.db_id_column 
                    ||' , ' ||p_archive_location.db_timestamp_column 
                    ||' , ' ||p_archive_location.db_blob_column
                    ||' ) values ( :1, systimestamp,  :2 )'
                    ;
    execute immediate l_insert_sql using p_object_id, p_archive;
    apex_debug.message 
    ( p_message => '-- Object %0 inserted into archive to %1.%2'
    , p0 => p_object_id
    , p1 => p_archive_location.db_table_name
    , p2 => p_archive_location.db_blob_column
    ); 
  exception
  /*  when dup_val_on_index then  -- added timestap column so this will not be called now...
      -- handle re-archive if the archive already exists.   This usually occurs if the process 
      -- was reset after archiving.
      l_update_sql := 'update '
                      ||p_archive_location.db_table_name
                      ||' set '
                      ||p_archive_location.db_blob_column
                      ||' = :1 where '
                      ||p_archive_location.db_id_column
                      ||' = :2 '
                      ;
      execute immediate l_update_sql using p_archive, p_object_id;
      apex_debug.message 
      ( p_message => '-- Object %0 archive updated in %1.%2'
      , p0 => p_object_id
      , p1 => p_archive_location.db_table_name
      , p2 => p_archive_location.db_blob_column
      ); */
    when others then
      apex_debug.message 
      ( p_message => 'Archiving object %0 into database column %1.%2 failed. Failed SQL: %3.'
      , p0 => p_object_id
      , p1 => p_archive_location.db_table_name
      , p2 => p_archive_location.db_blob_column
      , p3 => l_insert_sql
      ); 
      raise e_db_archive_fail;
  end archive_to_database;

  procedure archive_to_oci
  ( p_archive           in blob
  , p_archive_location  in t_archive_location
  , p_object_name       in varchar2
  , p_content_type      in varchar2
  )
  is
    l_url                       varchar2(4000);
    l_response                  clob;
    e_upload_failed_exception   exception;
  begin
    l_url := p_archive_location.oci_request_url
              ||p_archive_location.oci_document_prefix
              ||p_object_name;
    apex_debug.message 
    ( p_message => 'Preparing Archive URL - URL : %0 Credential Static ID: %1'
    , p0 => l_url
    , p1 => p_archive_location.oci_credential_static_id
    );
    apex_web_service.g_request_headers(1).name :=  'Content-Type';
    apex_web_service.g_request_headers(1).value :=  p_content_type;
    l_response :=  apex_web_service.make_rest_request
                   ( p_url          => l_url
                   , p_http_method  => 'PUT'
                   , p_body_blob    => p_archive
                   , p_credential_static_id => p_archive_location.oci_credential_static_id
                   );
    if apex_web_service.g_status_code != 200 then
      raise e_upload_failed_exception;
    end if;
  end archive_to_oci;

  function archive_bpmn_diagram
  ( p_dgrm_id            flow_diagrams.dgrm_id%type
  , p_dgrm_content       flow_diagrams.dgrm_content%type
  ) return flow_flow_event_log.lgfl_dgrm_archive_location%type
  is
    l_archive_blob        blob;
    l_archive_location    t_archive_location;
    l_timestamp           timestamp with time zone;
    l_stored_location     flow_flow_event_log.lgfl_dgrm_archive_location%type;
    l_object_name         flow_flow_event_log.lgfl_dgrm_archive_location%type;
  begin
    -- fix timestamp
    l_timestamp := systimestamp at time zone 'UTC';
    -- create bpmn blob
    l_archive_blob := flow_engine_util.clob_to_blob( pi_clob  => p_dgrm_content );
    -- get archive location
    l_archive_location := get_archive_location (p_archive_type => flow_constants_pkg.gc_config_logging_bpmn_location);
    -- store in preferred location
    case l_archive_location.destination_type
    when flow_constants_pkg.gc_config_archive_destination_table then
      archive_to_database ( p_object_id        => p_dgrm_id
                          , p_archive          => l_archive_blob
                          , p_archive_location => l_archive_location
                          );
      return l_archive_location.db_table_name;
    when flow_constants_pkg.gc_config_archive_destination_oci_api then
      l_object_name := trim(to_char(p_dgrm_id,'099999'))||'-'||to_char(l_timestamp,'YYYYMMDD-HH24MISS')||'.bpmn';
      archive_to_oci      ( p_archive          => l_archive_blob
                          , p_archive_location => l_archive_location
                          , p_object_name      => l_object_name
                          , p_content_type     => flow_constants_pkg.gc_mime_type_bpmn
                          );   
      return l_object_name;
    when flow_constants_pkg.gc_config_archive_destination_oci_preauth then
      l_object_name := trim(to_char(p_dgrm_id,'099999'))||'-'||to_char(l_timestamp,'YYYYMMDD-HH24MISS')||'.bpmn';
      archive_to_oci      ( p_archive          => l_archive_blob
                          , p_archive_location => l_archive_location
                          , p_object_name      => l_object_name
                          , p_content_type     => flow_constants_pkg.gc_mime_type_bpmn
                          );  
      return l_object_name;
    end case;
  end archive_bpmn_diagram;

  procedure archive_instance
  ( p_process_id         flow_processes.prcs_id%type
  , p_archive_location   t_archive_location
  )
  is
    l_archive_blob   blob;
  begin
    -- create instance summary json
    l_archive_blob := flow_engine_util.clob_to_blob( pi_clob  => get_instance_json_summary (p_process_id => p_process_id) );
    -- store in preferred location
    case p_archive_location.destination_type
    when flow_constants_pkg.gc_config_archive_destination_table then
      archive_to_database ( p_object_id        => p_process_id
                          , p_archive          => l_archive_blob
                          , p_archive_location => p_archive_location
                          );
    when flow_constants_pkg.gc_config_archive_destination_oci_api then
      archive_to_oci      ( p_archive          => l_archive_blob
                          , p_archive_location => p_archive_location
                          , p_object_name      => trim(to_char(p_process_id,'09999999'))||'.json'
                          , p_content_type     => flow_constants_pkg.gc_mime_type_json
                          );  
    when flow_constants_pkg.gc_config_archive_destination_oci_preauth then
      archive_to_oci      ( p_archive          => l_archive_blob
                          , p_archive_location => p_archive_location
                          , p_object_name      => trim(to_char(p_process_id,'09999999'))||'.json'
                          , p_content_type     => flow_constants_pkg.gc_mime_type_json
                          );  
    end case;
    -- update instance with archive timestamp
    update flow_processes
    set prcs_archived_ts = systimestamp
      , prcs_last_update = systimestamp
    where prcs_id = p_process_id;
  end archive_instance;

  procedure archive_completed_instances
  ( p_completed_before         in date default trunc(sysdate)
  , p_process_id               in flow_processes.prcs_id%type default null  
  )
  is
    type t_instance           is record (
      prcs_id                 flow_processes.prcs_id%type);
    type t_instances          is table of t_instance;

    l_response                clob;
    l_archive_location        t_archive_location;
    l_instances               t_instances;

    e_upload_failed_exception exception;
  begin
    apex_debug.enter ('archive_completed_instances'
    ,'p_completed_before',p_completed_before
    , 'p_process_id', p_process_id
    );
    -- get list of process instances to archive, if a single p_process_id was not passed in.
    -- get all completed ('completed' or 'terminated') non-archived instances
    -- dbms_output.put_line('Archiving starting');
    if p_process_id is null then
      select prcs.prcs_id
        bulk collect into l_instances
        from flow_processes prcs
       where prcs.prcs_status in ( flow_constants_pkg.gc_prcs_status_completed
                                 , flow_constants_pkg.gc_prcs_status_terminated )
         and trunc(prcs.prcs_complete_ts) < p_completed_before
         and prcs.prcs_archived_ts is null
      ;
    else
      select p_process_id
        bulk collect into l_instances
        from dual;
    end if;

    apex_debug.message (p_message => 'Instances to be Archived : %0'
    , p0 => l_instances.count);

    if l_instances.count > 0 then
      -- dbms_output.put_line('getting location');
      -- get archive location
      l_archive_location := get_archive_location (p_archive_type => flow_constants_pkg.gc_config_logging_archive_location);
      --dbms_output.put_line('got location');
      -- loop over instances
      for instance in 1 .. l_instances.count
      loop
        -- lock flow_processes?
        -- dbms_output.put_line('Archiving process '||l_instances(instance).prcs_id);
        archive_instance ( p_process_id => l_instances(instance).prcs_id
                         , p_archive_location => l_archive_location
                         );
        
        -- commit?
      end loop;      
    end if;
  exception  
    when e_archive_destination_null then
      flow_errors.handle_general_error
      ( pi_message_key  => 'archive-destination-null'
      , p0 => flow_constants_pkg.gc_config_logging_archive_location
      );
      -- $F4AMESSAGE 'archive-destination-null' || 'No archive or logging destination has been configured - See Configurations > Logging or Archiving'
      raise;
    when e_archive_bad_destination_json then
      flow_errors.handle_general_error
      ( pi_message_key  => 'archive-destination-bad-json'
      , p0 => flow_constants_pkg.gc_config_logging_archive_location
      );
      -- $F4AMESSAGE 'archive-destination-bad-json' || 'Error in archive destination configuration parameter.  Parameter: %0'
      raise;
    when e_upload_failed_exception then
      flow_errors.handle_general_error( pi_message_key  => 'log-archive-error'
                                      , p0 => apex_web_service.g_status_code);
      -- $F4AMESSAGE 'log-archive-error' || 'Error occurred while archiving log for process %0.'
      raise;
    
    when others then
      flow_errors.handle_general_error( pi_message_key  => 'log-archive-error'
                                      , p0 => apex_web_service.g_status_code);
      -- $F4AMESSAGE 'log-archive-error' || 'Error occurred while archiving log for process %0.'
      raise;
  end archive_completed_instances;

end flow_log_admin;
/

create or replace package body flow_logging as
/* 
-- Flows for APEX - flow_logging.pkb
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022-2023.
-- (c) Copyright MT AG, 2021-2022.
-- (c) Copyright Flowquest Limited and / or its affiliates, 2025.
--
-- Created 29-Jul-2021  Richard Allen (Flowquest) for  MT AG
-- Updated 10-Feb-2023  Richard Allen (Oracle)  
-- Updated 25-Feb-2025  Richard Allen (Flowquest Limited)
--
*/
  g_logging_level           flow_configuration.cfig_value%type; 
  g_logging_hide_userid     flow_configuration.cfig_value%type;

  function event_logging_level 
  ( p_prcs_id in flow_processes.prcs_id%type
  ) return flow_configuration.cfig_value%type
  is
    l_logging_level  flow_processes.prcs_logging_level%type;
  begin 
    -- gets logging level for run-time events - so instance, step, and variable logging events
    select prcs_logging_level
      into l_logging_level
      from flow_processes
     where prcs_id = p_prcs_id
    ;
    return l_logging_level;
  exception
    when no_data_found then
      return 0;
    when others then
      flow_errors.handle_general_error
      ( pi_message_key => 'logging-event-level'
      );
      -- $F4AMESSAGE 'logging-event-level' || 'Flows - Internal error while getting the logging level'
      raise;
  end event_logging_level;

  function diagram_logging_level  
  return flow_configuration.cfig_value%type
  is
  begin
    -- gets logging level for diagram events
    return flow_engine_util.get_config_value
                       ( p_config_key => flow_constants_pkg.gc_config_logging_bpmn_enabled
                       , p_default_value => flow_constants_pkg.gc_config_default_logging_bpmn_enabled
                       );
  end;

  procedure log_diagram_event
  ( p_dgrm_id           in flow_diagrams.dgrm_id%type
  , p_dgrm_name         in flow_diagrams.dgrm_name%type default null
  , p_dgrm_version      in flow_diagrams.dgrm_version%type default null
  , p_dgrm_status       in flow_diagrams.dgrm_status%type default null
  , p_dgrm_category     in flow_diagrams.dgrm_category%type default null
  , p_dgrm_content      in flow_diagrams.dgrm_content%type default null
  , p_comment           in flow_flow_event_log.lgfl_comment%type default null
  )
  is
    l_log_dgrm_content  boolean;
    l_diagram_location  flow_flow_event_log.lgfl_dgrm_archive_location%type;
    l_dgrm_name         flow_diagrams.dgrm_name%type;
    l_dgrm_version      flow_diagrams.dgrm_version%type;
    l_dgrm_status       flow_diagrams.dgrm_status%type;
    l_dgrm_category     flow_diagrams.dgrm_category%type;
  begin
    apex_debug.enter('Log diagram event');
    if diagram_logging_level = 'true'
    then
      if p_dgrm_content is not null and coalesce(p_dgrm_status, 'X') != flow_constants_pkg.gc_dgrm_status_draft then
        l_log_dgrm_content := true;
        -- copy the new bpmn content to the bpmn archive (table or OCI object storage)
        l_diagram_location := flow_log_admin.archive_bpmn_diagram ( p_dgrm_id       => p_dgrm_id
                                                                  , p_dgrm_content  => p_dgrm_content
                                                                  );
      end if;

      begin
        select 
            coalesce(p_dgrm_name, dgrm_name)
          , coalesce(p_dgrm_version, dgrm_version)
          , coalesce(p_dgrm_status, dgrm_status)
          , coalesce(p_dgrm_category, dgrm_category)
          into l_dgrm_name, l_dgrm_version, l_dgrm_status, l_dgrm_category
          from flow_diagrams
        where dgrm_id = p_dgrm_id;
      exception 
        when no_data_found then
          l_dgrm_name     := p_dgrm_name;
          l_dgrm_version  := p_dgrm_version;
          l_dgrm_status   := p_dgrm_status;
          l_dgrm_category := p_dgrm_category;
      end;

      insert into flow_flow_event_log
      ( lgfl_dgrm_id
      , lgfl_dgrm_name
      , lgfl_dgrm_version
      , lgfl_dgrm_status
      , lgfl_dgrm_category
      , lgfl_dgrm_archive_location
      , lgfl_user
      , lgfl_comment
      , lgfl_timestamp
      )
      values
      ( p_dgrm_id
      , l_dgrm_name
      , l_dgrm_version
      , l_dgrm_status
      , l_dgrm_category
      , l_diagram_location
      , coalesce  ( sys_context('apex$session','app_user') 
                  , sys_context('userenv','os_user')
                  , sys_context('userenv','session_user')
                  ) 
      , p_comment
      , systimestamp at time zone 'UTC'
      );
    end if;
  exception
    when flow_log_admin.e_archive_destination_null then
      flow_errors.handle_general_error
      ( pi_message_key => 'archive-destination-null'
      );
      --$F4AMESSAGE 'archive-destination-null' || 'No archive or logging destination has been configured - See Configurations > Logging or Archiving' 
      raise;
    when flow_log_admin.e_archive_bad_destination_json then
      flow_errors.handle_general_error
      ( pi_message_key => 'archive-destination-bad-json'
      , p0 => 'archive destination bad JSON'
      );
      -- $F4AMESSAGE 'archive-destination-bad-json' || 'Error in archive destination configuration parameter.  Parameter: %0'
      raise;
    when others then
      flow_errors.handle_general_error
      ( pi_message_key => 'logging-diagram-event'
      );
      -- $F4AMESSAGE 'logging-diagram-event' || 'Flows - Internal error while logging a Diagram Event'
      raise;
  end log_diagram_event;

  procedure log_instance_event
  ( p_process_id        in flow_subflow_log.sflg_prcs_id%type
  , p_objt_bpmn_id      in flow_objects.objt_bpmn_id%type default null
  , p_event             in flow_instance_event_log.lgpr_prcs_event%type 
  , p_event_level       in flow_processes.prcs_logging_level%type
  , p_comment           in flow_instance_event_log.lgpr_comment%type default null
  , p_error_info        in flow_instance_event_log.lgpr_error_info%type default null
  )
  is 
  begin 
    if event_logging_level(p_process_id) >= p_event_level
    then
      insert into flow_instance_event_log
      ( lgpr_prcs_id 
      , lgpr_objt_id
      , lgpr_dgrm_id 
      , lgpr_prcs_name 
      , lgpr_business_id
      , lgpr_prcs_event
      , lgpr_severity
      , lgpr_timestamp
      , lgpr_duration 
      , lgpr_user 
      , lgpr_comment
      , lgpr_error_info
      )
      select prcs.prcs_id
          , p_objt_bpmn_id
          , prcs.prcs_dgrm_id
          , prcs.prcs_name
          , flow_proc_vars_int.get_business_ref (p_process_id)  --- 
          , p_event
          , p_event_level
          , systimestamp 
          , case p_event
            when flow_constants_pkg.gc_prcs_event_completed then
              prcs.prcs_complete_ts - prcs.prcs_start_ts
            when flow_constants_pkg.gc_prcs_event_terminated then
              prcs.prcs_complete_ts - prcs.prcs_start_ts
            else
              null
            end
          , case g_logging_hide_userid 
            when 'true' then 
              null
            else 
              coalesce  ( sys_context('apex$session','app_user') 
                        , sys_context('userenv','os_user')
                        , sys_context('userenv','session_user')
                        )  
            end 
          , p_comment
          , p_error_info
        from flow_processes prcs 
      where prcs.prcs_id = p_process_id
      ;
    end if;
  exception
    when others then
      flow_errors.handle_general_error
      ( pi_message_key => 'logging-instance-event'
      );
      -- $F4AMESSAGE 'logging-instance-event' || 'Flows - Internal error while logging an Instance Event'
      raise;
  end log_instance_event;

  procedure log_step_completion
  ( p_process_id        in flow_subflow_log.sflg_prcs_id%type
  , p_subflow_id        in flow_subflow_log.sflg_sbfl_id%type
  , p_completed_object  in flow_subflow_log.sflg_objt_id%type
  , p_iteration_status  in flow_types_pkg.t_iteration_status default null
  , p_matching_object   in flow_objects.objt_bpmn_id%type default null
  , p_notes             in flow_subflow_log.sflg_notes%type default null
  , p_log_to_subflow_log in boolean default true
  )
  is 
    l_notes    varchar2(20);
  begin
    if p_iteration_status.is_complete then 
      l_notes := 'COMPLETE'; 
    else 
      l_notes := null;
    end if;
    -- current instance status / progress logging
    if p_log_to_subflow_log then
      insert into flow_subflow_log sflg
      ( sflg_prcs_id
      , sflg_objt_id
      , sflg_sbfl_id
      , sflg_step_key
      , sflg_last_updated
      , sflg_dgrm_id
      , sflg_diagram_level
      , sflg_matching_object
      , sflg_notes
      , sflg_iter_id
      )
      select p_process_id
           , p_completed_object
           , p_subflow_id
           , sbfl.sbfl_step_key
           , sysdate
           , sbfl.sbfl_dgrm_id
           , sbfl.sbfl_diagram_level
           , p_matching_object
           , p_notes
           , sbfl.sbfl_iter_id
        from flow_subflows sbfl
       where sbfl.sbfl_id = p_subflow_id
        ;
    end if;

    -- system event logging
    if event_logging_level(p_process_id) >= flow_constants_pkg.gc_logging_level_abnormal_events
    then
      insert into flow_step_event_log
      ( lgsf_prcs_id 
      , lgsf_objt_id 
      , lgsf_sbfl_id 
      , lgsf_step_key
      , lgsf_sbfl_process_level
      , lgsf_last_completed
      , lgsf_status_when_complete
      , lgsf_sbfl_dgrm_id
      , lgsf_was_current 
      , lgsf_started 
      , lgsf_completed
      , lgsf_reservation
      , lgsf_due_on
      , lgsf_priority
      , lgsf_user
      , lgsf_apex_task_id
      , lgsf_comment
      )
      select sbfl.sbfl_prcs_id
           , p_completed_object
           , sbfl.sbfl_id
           , sbfl.sbfl_step_key
           , sbfl.sbfl_process_level
           , sbfl.sbfl_last_completed
           , sbfl.sbfl_status
           , sbfl.sbfl_dgrm_id
           , sbfl.sbfl_became_current
           , sbfl.sbfl_work_started
           , systimestamp
           , sbfl.sbfl_reservation
           , sbfl.sbfl_due_on
           , sbfl.sbfl_priority
          , case g_logging_hide_userid 
            when 'true' then 
              null
            else 
              coalesce  ( sys_context('apex$session','app_user') 
                        , sys_context('userenv','os_user')
                        , sys_context('userenv','session_user')
                        )  
            end 
           , sbfl.sbfl_apex_task_id
           , p_notes        
        from flow_subflows sbfl 
       where sbfl.sbfl_id = p_subflow_id
      ;
    end if;
  exception
    when others then
      flow_errors.handle_general_error
      ( pi_message_key => 'logging-step-event'
      );
      -- $F4AMESSAGE 'logging-step-event' || 'Flows - Internal error while logging a Step Event'
      raise;
  end log_step_completion;

  procedure log_step_event
  ( p_sbfl_rec         in flow_subflows%rowtype
  , p_event            in flow_instance_event_log.lgpr_prcs_event%type
  , p_event_level      in flow_processes.prcs_logging_level%type
  , p_comment          in flow_instance_event_log.lgpr_comment%type default null
  , p_error_info       in flow_instance_event_log.lgpr_error_info%type default null
  , p_new_reservation  in flow_subflows.sbfl_reservation%type default null
  , p_new_due_on       in flow_subflows.sbfl_due_on%type default null
  , p_new_priority     in flow_subflows.sbfl_priority%type default null
  )
  is
    l_instance_log_rec  flow_instance_event_log%rowtype;
  begin
    if event_logging_level(p_sbfl_rec.sbfl_prcs_id) >= p_event_level
    then


      l_instance_log_rec.lgpr_prcs_id         := p_sbfl_rec.sbfl_prcs_id;
      l_instance_log_rec.lgpr_step_key        := p_sbfl_rec.sbfl_step_key;
      l_instance_log_rec.lgpr_sbfl_id         := p_sbfl_rec.sbfl_id;
      l_instance_log_rec.lgpr_process_level   := p_sbfl_rec.sbfl_process_level;
      l_instance_log_rec.lgpr_dgrm_id         := p_sbfl_rec.sbfl_dgrm_id;
      l_instance_log_rec.lgpr_objt_id         := p_sbfl_rec.sbfl_current;
      l_instance_log_rec.lgpr_prcs_event      := p_event;   
      l_instance_log_rec.lgpr_severity        := p_event_level;
      l_instance_log_rec.lgpr_timestamp       := systimestamp;
      l_instance_log_rec.lgpr_user            := case g_logging_hide_userid 
                                             when 'true' then 
                                               null
                                             else 
                                               coalesce  ( sys_context('apex$session','app_user') 
                                                         , sys_context('userenv','os_user')
                                                         , sys_context('userenv','session_user')
                                                         )  
                                             end;
      l_instance_log_rec.lgpr_apex_task_id    := p_sbfl_rec.sbfl_apex_task_id;
      l_instance_log_rec.lgpr_comment         := case p_event
                                             when flow_constants_pkg.gc_step_event_reserved then
                                               'reserved for '||p_new_reservation
                                             when flow_constants_pkg.gc_step_event_rescheduled then 
                                               'step rescheduled to '||to_char ( p_new_due_on
                                                                               , flow_constants_pkg.gc_prov_default_tstz_format)
                                             when flow_constants_pkg.gc_step_event_reprioritized then
                                               'priority set to '||p_new_priority
                                             else
                                               p_comment
                                             end;

      insert into flow_instance_event_log
      values l_instance_log_rec;
    end if;
    exception
      when others then
        flow_errors.handle_general_error
        ( pi_message_key => 'logging-step-event'
        );
        -- $F4AMESSAGE 'logging-step-event' || 'Flows - Internal error while logging a Step Event'
        raise;
  end log_step_event;

  -- overload for log_step_event for se when p_sbfl_rec is not available
  procedure log_step_event
  ( p_process_id       in flow_processes.prcs_id%type
  , p_subflow_id       in flow_subflows.sbfl_id%type
  , p_event            in flow_instance_event_log.lgpr_prcs_event%type
  , p_event_level      in flow_processes.prcs_logging_level%type
  , p_comment          in flow_instance_event_log.lgpr_comment%type default null
  , p_error_info       in flow_instance_event_log.lgpr_error_info%type default null
  , p_new_reservation  in flow_subflows.sbfl_reservation%type default null
  , p_new_due_on       in flow_subflows.sbfl_due_on%type default null
  , p_new_priority     in flow_subflows.sbfl_priority%type default null
  )
  is
    l_sbfl_rec  flow_subflows%rowtype;
    l_comment  flow_instance_event_log.lgpr_comment%type := p_comment;
  begin
--    begin
      select * 
        into l_sbfl_rec
        from flow_subflows
       where sbfl_id      = p_subflow_id
         and sbfl_prcs_id = p_process_id
      ;    
      
    log_step_event
    ( p_sbfl_rec         => l_sbfl_rec
    , p_event            => p_event
    , p_event_level      => p_event_level
    , p_comment          => l_comment
    , p_error_info       => p_error_info
    , p_new_reservation  => p_new_reservation
    , p_new_due_on       => p_new_due_on
    , p_new_priority     => p_new_priority
    );

  exception
    when others then
      if p_event = flow_constants_pkg.gc_step_event_error then
        -- this is an error event that should have already been logged as an instance event.
        -- so we can ignore the secondary error trying to log it as a step event
        null;
      else
        flow_errors.handle_general_error
        ( pi_message_key => 'logging-step-event'
        );
        -- $F4AMESSAGE 'logging-step-event' || 'Flows - Internal error while logging a Step Event'
        raise;
      end if;
  end log_step_event;

  procedure log_variable_event -- logs process variable set events
  ( p_process_id        in flow_subflow_log.sflg_prcs_id%type
  , p_scope             in flow_process_variables.prov_scope%type
  , p_var_name          in flow_process_variables.prov_var_name%type
  , p_objt_bpmn_id      in flow_objects.objt_bpmn_id%type default null
  , p_subflow_id        in flow_subflow_log.sflg_sbfl_id%type default null
  , p_expr_set          in flow_object_expressions.expr_set%type default null
  , p_var_type          in flow_process_variables.prov_var_type%type
  , p_var_vc2           in flow_process_variables.prov_var_vc2%type default null
  , p_var_num           in flow_process_variables.prov_var_num%type default null
  , p_var_date          in flow_process_variables.prov_var_date%type default null
  , p_var_clob          in flow_process_variables.prov_var_clob%type default null
  , p_var_tstz          in flow_process_variables.prov_var_tstz%type default null
  , p_var_json          in flow_process_variables.prov_var_json%type default null
  )
  as 
    l_logging_user  flow_variable_event_log.lgvr_user%type;
  begin 
    if event_logging_level(p_process_id) >= flow_constants_pkg.gc_logging_level_full then
      
      l_logging_user := case g_logging_hide_userid 
        when 'true' then 
          null
        else 
          coalesce  ( sys_context('apex$session','app_user') 
                    , sys_context('userenv','os_user')
                    , sys_context('userenv','session_user')
                    )  
        end;

      insert into flow_variable_event_log
      ( lgvr_prcs_id  
      , lgvr_scope
      , lgvr_var_name	  
      , lgvr_objt_id	  
      , lgvr_sbfl_id	  
      , lgvr_expr_set	  
      , lgvr_timestamp 
      , lgvr_user 
      , lgvr_var_type	  
      , lgvr_var_vc2 	  
      , lgvr_var_num  
      , lgvr_var_date   
      , lgvr_var_clob   
      , lgvr_var_tstz  
      , lgvr_var_json
      )
      values
      ( p_process_id
      , p_scope
      , p_var_name          
      , p_objt_bpmn_id    
      , p_subflow_id 
      , p_expr_set 
      , systimestamp
      , l_logging_user 
      , p_var_type 
      , p_var_vc2 
      , p_var_num  
      , p_var_date 
      , p_var_clob  
      , p_var_tstz 
      , p_var_json
      );
    end if;
  exception
    when others then
      flow_errors.handle_general_error
      ( pi_message_key => 'logging-variable-event'
      );
      -- $F4AMESSAGE 'logging-variable-event' || 'Flows - Internal error while logging a Variable Event'
      raise;
  end log_variable_event;

  -- initialize logging parameters

  begin 
    g_logging_level := flow_engine_util.get_config_value
                       ( p_config_key => flow_constants_pkg.gc_config_logging_level
                       , p_default_value => flow_constants_pkg.gc_config_default_logging_level
                       );
    g_logging_hide_userid := lower (flow_engine_util.get_config_value
                                      ( p_config_key => flow_constants_pkg.gc_config_logging_hide_userid 
                                      , p_default_value => flow_constants_pkg.gc_config_default_logging_hide_userid 
                                      )
                                   );
  
    apex_debug.message ( p_message  => 'Logging level: %0'
                       , p0         => g_logging_level
                       , p_level    => 4 
                       );
end flow_logging;
/

create or replace package body flow_message_flow as
/* 
-- Flows for APEX - flow_message_flow.pkb
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2023.
-- (c) Copyright Flowquest Limited, 2023-25
--
-- Created  04-Mar-2023  Richard Allen (Oracle Corporation)
-- Edited      May-2024  Richard Allen, (Flowquest)
--
*/
  e_lock_timeout exception;
  pragma exception_init (e_lock_timeout, -3006);


  function subscribe
  ( p_subscription_details     in t_subscription_details
  ) return flow_message_subscriptions.msub_id%type
  is
    l_msub_id      flow_message_subscriptions.msub_id%type;
  begin
    apex_debug.message ( p_message => 'Trying to create subscription for Message %0 Key %1 Value %2 Payload %3'
    , p0 => p_subscription_details.message_name
    , p1 => p_subscription_details.key_name
    , p2 => p_subscription_details.key_value
    , p3 => p_subscription_details.payload_var
    );

    insert into flow_message_subscriptions
    ( msub_message_name
    , msub_key_name
    , msub_key_value
    , msub_prcs_id
    , msub_sbfl_id
    , msub_step_key
    , msub_dgrm_id
    , msub_callback
    , msub_callback_par
    , msub_created
    , msub_payload_var
    )
    values 
    ( p_subscription_details.message_name
    , p_subscription_details.key_name
    , p_subscription_details.key_value
    , p_subscription_details.prcs_id
    , p_subscription_details.sbfl_id
    , p_subscription_details.step_key
    , p_subscription_details.dgrm_id
    , p_subscription_details.callback
    , p_subscription_details.callback_par
    , systimestamp
    , p_subscription_details.payload_var
    ) returning msub_id into l_msub_id;

    apex_debug.message ( p_message => '..Message subscription %0 created for Message %1 Key %2 Value %3 Payload %4'
    , p0 => l_msub_id
    , p1 => p_subscription_details.message_name
    , p2 => p_subscription_details.key_name
    , p3 => p_subscription_details.key_value
    , p4 => p_subscription_details.payload_var
    );
    return l_msub_id;
  end subscribe;

  procedure receive_message
    ( p_message_name  flow_message_subscriptions.msub_message_name%type
    , p_key_name      flow_message_subscriptions.msub_key_name%type
    , p_key_value     flow_message_subscriptions.msub_key_value%type
    , p_payload       clob default null
    )
  is
    l_received_message    t_flow_simple_message;
    l_corr_msg            flow_t_correlated_message;
    l_session_id          number;
  begin
      l_received_message := t_flow_simple_message();

      l_received_message.message_name     := p_message_name;
      l_received_message.key_name         := p_key_name;   
      l_received_message.key_value        := p_key_value;
      l_received_message.payload_is_json  := false;
      l_received_message.payload          := p_payload;

      -- Correlate and Log Message
      l_corr_msg := flow_message_util.correlate_received_message (p_msg => l_received_message);      

      -- message is correlated.  create an APEX session if coming from outside
      if v('APP_SESSION') is null then
        l_session_id := flow_apex_session.create_api_session (p_subflow_id => l_corr_msg.sbfl_id);
      end if; 

      $IF flow_apex_env.ee $THEN
        -- Enterprise Edition - queue into correlated message AQ
        flow_message_util_ee.enqueue_correlated_message  ( p_corr_msg => l_corr_msg);  
        -- remove  the subscription as part of the enqueue transaction, unless a start event
        if l_corr_msg.callback != flow_constants_pkg.gc_bpmn_start_event then
                delete from flow_message_subscriptions
                where       msub_id = l_corr_msg.msub_id;
        end if;
      $ELSE
        -- Community Edition - synchronous message handling
        flow_message_util.handle_correlated_message  ( p_corr_msg => l_corr_msg);   
      $END                                             

      -- tear down APEX Session if this was an external call.
      if l_session_id is not null then
        flow_apex_session.delete_session (p_session_id => l_session_id );
      end if;      
  exception
    when others then
      if l_session_id is not null then
        flow_apex_session.delete_session (p_session_id => l_session_id );
      end if;
      raise;
  end receive_message;

  procedure send_message
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  )
  is
    l_message               flow_message_flow.t_flow_simple_message;
    e_msgflow_bad_endpoint  exception;
  begin
    apex_debug.enter 
    ( '> send_message'
    , 'p_msg_object_bpmn_id', p_step_info.target_objt_ref
    );
    l_message := flow_message_util.prepare_message( p_msg_object_bpmn_id  => p_step_info.target_objt_ref
                                              , p_dgrm_id             => p_sbfl_info.sbfl_dgrm_id
                                              , p_sbfl_info           => p_sbfl_info 
                                              );

    apex_debug.trace
    (
      p_message => '..Received message details -- name %0 ;key %1 ;value %2 ;payload %3'
    , p0 => l_message.message_name
    , p1 => l_message.key_name
    , p2 => l_message.key_value
    , p3 => l_message.payload
    );

    case l_message.endpoint 
    when 'local' then
      begin
        flow_message_flow.receive_message
        ( p_message_name    => l_message.message_name
        , p_key_name        => l_message.key_name
        , p_key_value       => l_message.key_value
        , p_payload         => l_message.payload
        );
      exception
        when e_msgflow_msg_not_correlated then
          -- message sent did not match an existing subscription
          flow_errors.handle_instance_error
          ( pi_prcs_id      => p_sbfl_info.sbfl_prcs_id
          , pi_sbfl_id      => p_sbfl_info.sbfl_id
          , pi_message_key  => 'msgflow-not-correlated' 
          );
          -- F4A$MESSAGE 'msgflow-not-correlated' || 'Received message does not match an expected message.'
        when e_msgflow_correlated_msg_locked then
          -- message sent correated but is locked by another message
          flow_errors.handle_instance_error
          ( pi_prcs_id      => p_sbfl_info.sbfl_prcs_id
          , pi_sbfl_id      => p_sbfl_info.sbfl_id
          , pi_message_key  => 'msgflow-lock-timeout-msub' 
          );
          -- F4A$MESSAGE 'msgflow-lock-timeout-msub' || 'Message Subscription locked by another user.   Try again.'
        when e_msgflow_mag_already_consumed then
          -- message correlated but receiving object is no longer the current object in its subflow
          flow_errors.handle_instance_error
          ( pi_prcs_id      => p_sbfl_info.sbfl_prcs_id
          , pi_sbfl_id      => p_sbfl_info.sbfl_id
          , pi_message_key  => 'msgflow-no-longer-current-step'
          );
          -- F4A$MESSAGE 'msgflow-no-longer-current-step' || 'Message correlated but receiving object is no longer the current object in its subflow.'
        when e_msgflow_feature_requires_ee then
          -- feature not supported without Enterprise Edition licence
          flow_errors.handle_instance_error
          ( pi_prcs_id      => p_sbfl_info.sbfl_prcs_id
          , pi_sbfl_id      => p_sbfl_info.sbfl_id
          , pi_message_key  => 'feature-requires-ee'
          );
          -- F4A$MESSAGE 'feature-requires-ee' || 'Processing this feature requires licensing Flows for APEX Enterprise Edition.'
      end;
    else
      begin
        raise e_msgflow_bad_endpoint;
      exception
        when e_msgflow_bad_endpoint then
          flow_errors.handle_instance_error
          ( pi_prcs_id      => p_sbfl_info.sbfl_prcs_id
          , pi_sbfl_id      => p_sbfl_info.sbfl_id
          , pi_message_key  => 'msgflow-endpoint-not-supported' 
          , p0 => l_message.endpoint
          );
          -- F4A$MESSAGE 'msgflow-endpoint-not-supported' || 'Message endpoint specified ( %0) not supported.'
      end;
    end case;

  end;

end flow_message_flow;
/

create or replace package body flow_message_util as
/* 
-- Flows for APEX - flow_message_util.pkb
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2023.
-- (c) Copyright Flowquest Limited and / or its afiliates, 2025
--
-- Created  04-Mar-2023  Richard Allen (Oracle Corporation)
-- Edited   18-Jan-2025  Richard Allen (flowquest)
--
-- Contains utility and common routines for messageFlow used by
-- bpmn:sendTask, bpmn:receiveTask, message catch and throw events, message start events, etc.
--
*/
  e_lock_timeout exception;
  pragma exception_init (e_lock_timeout, -3006);

  procedure autonomous_write_to_messageflow_log
    ( p_message_name     in flow_message_received_log.lgrx_message_name%type 
    , p_key_name         in flow_message_received_log.lgrx_key_name%type   
    , p_key_value        in flow_message_received_log.lgrx_key_value%type 
    , p_payload          in flow_message_received_log.lgrx_payload%type 
    , p_was_correlated   in flow_message_received_log.lgrx_was_correlated%type    
    , p_prcs_id          in flow_message_received_log.lgrx_prcs_id%type 
    , p_sbfl_id          in flow_message_received_log.lgrx_sbfl_id%type    
    )
  is
    pragma autonomous_transaction;
  begin
      apex_debug.enter ('> autonomous_write_to_messageflow_log');
      insert into flow_message_received_log
      ( lgrx_message_name
      , lgrx_key_name
      , lgrx_key_value
      , lgrx_payload
      , lgrx_was_correlated
      , lgrx_prcs_id
      , lgrx_sbfl_id
      , lgrx_received_on
      )
      values
      ( p_message_name
      , p_key_name
      , p_key_value
      , p_payload
      , p_was_correlated
      , p_prcs_id
      , p_sbfl_id
      , systimestamp
      );
      -- commit as an autonomous transaction
      commit;
  end autonomous_write_to_messageflow_log;

  function get_msg_subscription_details
  ( p_msg_object_bpmn_id        flow_objects.objt_bpmn_id%type
  , p_dgrm_id                   flow_diagrams.dgrm_id%type
  , p_sbfl_info                 flow_subflows%rowtype
  ) return flow_message_flow.t_subscription_details
  is 
    l_message_name_json flow_types_pkg.t_bpmn_attribute_vc2;
    l_message_name      flow_message_subscriptions.msub_message_name%type;
    l_key_json          flow_types_pkg.t_bpmn_attribute_vc2;
    l_key               flow_message_subscriptions.msub_key_name%type;
    l_value_json        flow_types_pkg.t_bpmn_attribute_vc2;
    l_value             flow_message_subscriptions.msub_key_value%type;
    l_msub_id           flow_message_subscriptions.msub_id%type;
    l_msg_sub           flow_message_flow.t_subscription_details;
    l_payload_variable  flow_process_variables.prov_var_name%type;

  begin
    apex_debug.enter 
    ( '> get_msg_subscription_details'
    , 'p_msg_object_bpmn_id', p_msg_object_bpmn_id
    );

    l_msg_sub   := flow_message_flow.t_subscription_details();

    -- get message and correlation settings and evaluate them
      -- get the userTask subtype  
    select objt.objt_attributes."apex"."messageName"
         , objt.objt_attributes."apex"."correlationKey"
         , objt.objt_attributes."apex"."correlationValue"
         , objt.objt_attributes."apex"."payloadVariable"
      into l_message_name_json
         , l_key_json
         , l_value_json
         , l_msg_sub.payload_var
      from flow_objects objt
     where objt.objt_bpmn_id = p_msg_object_bpmn_id
       and objt.objt_dgrm_id = p_dgrm_id 
       ;

    apex_debug.message 
    ( p_message => '.. message settings: messageName %0, key %1, value %2, payload var %3'
    , p0 => l_message_name_json
    , p1 => l_key_json
    , p2 => l_value_json
    , p3 => l_msg_sub.payload_var
    );

      if l_message_name_json is not null then
        l_msg_sub.message_name := flow_settings.get_vc2_expression 
                                ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
                                , pi_sbfl_id => p_sbfl_info.sbfl_id
                                , pi_expr    => l_message_name_json
                                , pi_scope   => p_sbfl_info.sbfl_scope
                                );
      end if;
      if l_key_json is not null then 
        l_msg_sub.key_name     := flow_settings.get_vc2_expression 
                                ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
                                , pi_sbfl_id => p_sbfl_info.sbfl_id
                                , pi_expr    => l_key_json
                                , pi_scope   => p_sbfl_info.sbfl_scope
                                );
      end if;
      if l_value_json is not null then 
        l_msg_sub.key_value    := flow_settings.get_vc2_expression
                                ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
                                , pi_sbfl_id => p_sbfl_info.sbfl_id
                                , pi_expr    => l_value_json
                                , pi_scope   => p_sbfl_info.sbfl_scope
                                );
      end if;

    apex_debug.message 
    ( p_message => '.. ReceiveTask settings: messageName "%0", key "%1", value "%2", payload var "%3".'
    , p0 => l_msg_sub.message_name
    , p1 => l_msg_sub.key_name
    , p2 => l_msg_sub.key_value
    , p3 => l_msg_sub.payload_var
    );

    l_msg_sub.prcs_id        := p_sbfl_info.sbfl_prcs_id;
    l_msg_sub.sbfl_id        := p_sbfl_info.sbfl_id;
    l_msg_sub.step_key       := p_sbfl_info.sbfl_step_key;
  
    return l_msg_sub;
  end get_msg_subscription_details;
  
  function prepare_message
  ( p_msg_object_bpmn_id        flow_objects.objt_bpmn_id%type
  , p_dgrm_id                   flow_diagrams.dgrm_id%type
  , p_sbfl_info                 flow_subflows%rowtype
  ) return flow_message_flow.t_flow_simple_message
  is
    l_endpoint_json     flow_types_pkg.t_bpmn_attribute_vc2;
    l_endpoint          flow_types_pkg.t_vc200;
    l_message_name_json flow_types_pkg.t_bpmn_attribute_vc2;
    l_message_name      flow_message_subscriptions.msub_message_name%type;
    l_key_json          flow_types_pkg.t_bpmn_attribute_vc2;
    l_key               flow_message_subscriptions.msub_key_name%type;
    l_value_json        flow_types_pkg.t_bpmn_attribute_vc2;
    l_value             flow_message_subscriptions.msub_key_value%type;
    l_payload_json      clob;
    l_payload           clob;
    l_message           flow_message_flow.t_flow_simple_message;

  begin
    apex_debug.enter 
    ( '> prepare_message'
    , 'p_msg_object_bpmn_id', p_msg_object_bpmn_id
    );

    l_message   := flow_message_flow.t_flow_simple_message();

    -- get message and correlation settings and evaluate them
      -- get the userTask subtype  
    select objt.objt_attributes."apex"."endpoint"
         , objt.objt_attributes."apex"."messageName"
         , objt.objt_attributes."apex"."correlationKey"
         , objt.objt_attributes."apex"."correlationValue"
         , objt.objt_attributes."apex"."payload"
      into l_endpoint_json
         , l_message_name_json
         , l_key_json
         , l_value_json
         , l_payload_json
      from flow_objects objt
     where objt.objt_bpmn_id = p_msg_object_bpmn_id
       and objt.objt_dgrm_id = p_dgrm_id 
       ;

    apex_debug.message 
    ( p_message => '.. message settings: messageName %0, key %1, value %2, payload %3, endpoint %4'
    , p0 => l_message_name_json
    , p1 => l_key_json
    , p2 => l_value_json
    , p3 => l_payload_json
    , p4 => l_endpoint_json
    );

      if l_message_name_json is not null then
        l_message.message_name := flow_settings.get_vc2_expression 
                                ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
                                , pi_sbfl_id => p_sbfl_info.sbfl_id
                                , pi_expr    => l_message_name_json
                                , pi_scope   => p_sbfl_info.sbfl_scope
                                );
      end if;
      if l_key_json is not null then 
        l_message.key_name     := flow_settings.get_vc2_expression 
                                ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
                                , pi_sbfl_id => p_sbfl_info.sbfl_id
                                , pi_expr    => l_key_json
                                , pi_scope   => p_sbfl_info.sbfl_scope
                                );
      end if;
      if l_value_json is not null then 
        l_message.key_value    := flow_settings.get_vc2_expression
                                ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
                                , pi_sbfl_id => p_sbfl_info.sbfl_id
                                , pi_expr    => l_value_json
                                , pi_scope   => p_sbfl_info.sbfl_scope
                                );
      end if;
      if l_payload_json is not null then 
        l_message.payload    := flow_settings.get_clob_expression
                                ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
                                , pi_sbfl_id => p_sbfl_info.sbfl_id
                                , pi_expr    => l_payload_json
                                , pi_scope   => p_sbfl_info.sbfl_scope
                                );
      end if;
      if l_endpoint_json is not null then 
        l_message.endpoint    := flow_settings.get_vc2_expression
                                ( pi_prcs_id => p_sbfl_info.sbfl_prcs_id
                                , pi_sbfl_id => p_sbfl_info.sbfl_id
                                , pi_expr    => l_endpoint_json
                                , pi_scope   => p_sbfl_info.sbfl_scope
                                );
      end if;      

    apex_debug.message 
    ( p_message => '.. ReceiveTask settings: messageName "%0", key "%1", value "%2", payload "%3", endpoint "%4%".'
    , p0 => l_message.message_name
    , p1 => l_message.key_name
    , p2 => l_message.key_value
    , p3 => l_message.payload
    , p4 => l_message.endpoint
    );
  
    return l_message;
  end prepare_message;


  procedure save_payload
  ( p_process_id             in  flow_processes.prcs_id%type
  , p_subflow_id             in  flow_subflows.sbfl_id%type default null
  , p_payload_var            in  flow_process_variables.prov_var_name%type
  , p_payload                in  clob
  , p_scope                  in  flow_subflows.sbfl_scope%type default 0
  , p_objt_bpmn_id           in  flow_objects.objt_bpmn_id%type
  )
  is
  begin
    apex_debug.enter 
    ( '> save_payload'
    , 'p_payload_var', p_payload_var
    , 'p_payload', p_payload
    );

    if ( p_payload is not null 
       and p_payload_var is not null ) then 

      flow_proc_vars_int.set_var
      ( pi_prcs_id      => p_process_id
      , pi_sbfl_id      => p_subflow_id
      , pi_var_name     => p_payload_var
      , pi_clob_value   => p_payload
      , pi_objt_bpmn_id => p_objt_bpmn_id
      , pi_scope        => p_scope
      );
      apex_debug.message 
      ( p_message => '.. incoming mesage payload stored in proc var %0'
      , p0 => p_payload_var
      );    
    end if;
  end save_payload;

  procedure log_received_message
  ( p_received_message     in  flow_message_flow.t_flow_simple_message
  , p_subscription         in  flow_message_subscriptions%rowtype
  , p_was_correlated       in  boolean
  ) 
  is
    l_log_msg     flow_configuration.cfig_value%type;
  begin
      apex_debug.enter ('> log_received_message');

      l_log_msg := flow_engine_util.get_config_value ( p_config_key     => flow_constants_pkg.gc_config_logging_message_flow_recd
                                                     , p_default_value  => flow_constants_pkg.gc_config_default_logging_recd_msg 
                                                     );

      if l_log_msg = flow_constants_pkg.gc_vcbool_true then
        flow_message_util.autonomous_write_to_messageflow_log
        ( p_message_name        => p_received_message.message_name 
        , p_key_name            => p_received_message.key_name
        , p_key_value           => p_received_message.key_value
        , p_payload             => p_received_message.payload
        , p_was_correlated      => case p_was_correlated
                                   when true then flow_constants_pkg.gc_true
                                   else flow_constants_pkg.gc_false
                                   end
        , p_prcs_id             => p_subscription.msub_prcs_id
        , p_sbfl_id             => p_subscription.msub_sbfl_id   
        );
      end if;
  end log_received_message;

  function correlate_catch_event
    ( p_msg           flow_message_flow.t_flow_simple_message
    ) return flow_message_subscriptions%rowtype
  is
    l_msub              flow_message_subscriptions%rowtype;
  begin
    begin
      -- attempt the correlation based on 100% match of message name, key and value
      select msub.*
        into l_msub
        from flow_message_subscriptions msub
       where msub.msub_message_name    = p_msg.message_name
         and msub.msub_key_name        = p_msg.key_name
         and msub.msub_key_value       = p_msg.key_value
         for update of msub_id wait 2
      ;
    exception
        when no_data_found then
          raise flow_message_flow.e_msgflow_msg_not_correlated;
          -- logging of incorrect message handled in procedure exceptions below...
        when e_lock_timeout then
          raise flow_message_flow.e_msgflow_correlated_msg_locked;          
    end;
    return l_msub;
  end correlate_catch_event;

  function correlate_received_message  
  ( p_msg     in  flow_message_flow.t_flow_simple_message
  ) return flow_t_correlated_message
  is
    l_sub                 flow_message_subscriptions%rowtype;
    l_corr_msg            flow_t_correlated_message;
    l_was_correlated      boolean  := false;
  begin
    if (p_msg.key_name is null and p_msg.key_value is null) then
      $IF flow_apex_env.ee $THEN
        l_sub := flow_message_util_ee.correlate_start_event ( p_msg => p_msg);
        l_was_correlated  := true;
        
        apex_debug.message ( p_message => '..start event correlated');                                                  
      $ELSE
        apex_debug.message ( p_message => '..trying to correlate a message startEvent, which requires Enterprise Edition');  
        raise flow_message_flow.e_msgflow_feature_requires_ee;
      $END
    else
      -- intermediate message catch / receive
      l_sub := flow_message_util.correlate_catch_event ( p_msg => p_msg);
      apex_debug.message ( p_message => '..intermediate catch or receive message event correlated');                                                  
      -- message is correlated.  
      l_was_correlated  := true;                                             
    end if;
    log_received_message  ( p_received_message   => p_msg  
                          , p_subscription       => l_sub
                          , p_was_correlated     => l_was_correlated
                          ); 
    -- build correlated message record
    l_corr_msg  := flow_t_correlated_message ( null,null,null,null,null
                                             , null,null,null,null,null
                                             , null,null,null,null,null
                                             );

    l_corr_msg.message_name   := p_msg.message_name;
    l_corr_msg.key_name       := p_msg.key_name;
    l_corr_msg.key_value      := p_msg.key_value;
    l_corr_msg.clob_payload   := p_msg.payload; 
    l_corr_msg.json_payload   := null;
    l_corr_msg.msub_id        := l_sub.msub_id;
    l_corr_msg.prcs_id        := l_sub.msub_prcs_id;
    l_corr_msg.sbfl_id        := l_sub.msub_sbfl_id;
    l_corr_msg.step_key       := l_sub.msub_step_key;
    l_corr_msg.dgrm_id        := l_sub.msub_dgrm_id;
    l_corr_msg.callback       := l_sub.msub_callback;
    l_corr_msg.callback_par   := l_sub.msub_callback_par;
    l_corr_msg.payload_var    := l_sub.msub_payload_var;
    l_corr_msg.received_tstz  := systimestamp;
    l_corr_msg.extension      := null;
    return l_corr_msg;
  exception
    when flow_message_flow.e_msgflow_msg_not_correlated then
      apex_debug.message  ('..received message did NOT correlate with waiting existing subscription');
      log_received_message  ( p_received_message   => p_msg 
                            , p_subscription       => l_sub
                            , p_was_correlated     => l_was_correlated
                            ); 
      raise flow_message_flow.e_msgflow_msg_not_correlated;
  end correlate_received_message;

  procedure handle_correlated_message
  ( p_corr_msg    in flow_t_correlated_message
  )
  is
    l_sbfl_info     flow_subflows%rowtype;
  begin
    apex_debug.enter ('> handle_correlated_message');
    if p_corr_msg.sbfl_id is not null then
      -- get subflow information and lock subflow
      l_sbfl_info := flow_engine_util.get_subflow_info ( p_process_id   => p_corr_msg.prcs_id
                                                       , p_subflow_id   => p_corr_msg.sbfl_id
                                                       , p_lock_subflow => true
                                                       );
      apex_debug.message ('..subflow %0 locked', p0 => l_sbfl_info.sbfl_id);
    end if;
    case 
    when p_corr_msg.callback = flow_constants_pkg.gc_bpmn_receivetask then
      apex_debug.message 
      ( p_message => '..receivetask callback. prcs_id %0 sbfl_id %1 l_current %2 scope %3 msub_id %4'
      , p0 => p_corr_msg.prcs_id
      , p1 => p_corr_msg.sbfl_id
      , p2 => l_sbfl_info.sbfl_current
      , p3 => l_sbfl_info.sbfl_scope
      , p4 => p_corr_msg.msub_id
      );
      -- Call Back is for a bpmn:receiveTask message
      flow_message_util.save_payload
      ( p_process_id      => p_corr_msg.prcs_id
      , p_subflow_id      => p_corr_msg.sbfl_id
      , p_payload_var     => p_corr_msg.payload_var
      , p_payload         => p_corr_msg.clob_payload
      , p_objt_bpmn_id    => l_sbfl_info.sbfl_current
      , p_scope           => l_sbfl_info.sbfl_scope
      );

      -- do the delete before the callback because the callback will do a next-step, which commits at step end
      delete from flow_message_subscriptions
       where msub_id = p_corr_msg.msub_id;

      flow_tasks.receiveTask_callback 
      ( p_process_id    => p_corr_msg.prcs_id
      , p_subflow_id    => p_corr_msg.sbfl_id
      , p_step_key      => p_corr_msg.step_key
      , p_msub_id       => p_corr_msg.msub_id
      );
    when p_corr_msg.callback = flow_constants_pkg.gc_bpmn_intermediate_catch_event then
      apex_debug.message 
      ( p_message => '..ICE callback. prcs_id %0 sbfl_id %1 l_current %2 scope %3 msub_id %4 callback param: %5'
      , p0 => p_corr_msg.prcs_id
      , p1 => p_corr_msg.sbfl_id
      , p2 => l_sbfl_info.sbfl_current
      , p3 => l_sbfl_info.sbfl_scope
      , p4 => p_corr_msg.msub_id
      , p5 => p_corr_msg.callback_par
      );
      flow_message_util.intermed_save_payload_and_callback
      ( p_corr_msg => p_corr_msg
      , p_current  => l_sbfl_info.sbfl_current
      , p_scope    => l_sbfl_info.sbfl_scope
      );
    when  p_corr_msg.callback = flow_constants_pkg.gc_bpmn_boundary_event then
      $IF flow_apex_env.ee $THEN
        flow_message_util_ee.b_event_save_payload_and_callback
        ( p_corr_msg => p_corr_msg
        , p_current  => l_sbfl_info.sbfl_current
        , p_scope    => l_sbfl_info.sbfl_scope
        );
      $ELSE
        raise flow_message_flow.e_msgflow_feature_requires_ee;
      $END
    when p_corr_msg.callback = flow_constants_pkg.gc_bpmn_start_event then
      $IF flow_apex_env.ee $THEN
        flow_message_util_ee.start_event_save_payload_and_callback
        ( p_corr_msg     => p_corr_msg
        );
      $ELSE
        raise flow_message_flow.e_msgflow_feature_requires_ee;
      $END

    end case;
  end handle_correlated_message;

  procedure intermed_save_payload_and_callback
   ( p_corr_msg       in flow_t_correlated_message
   , p_current        in flow_objects.objt_bpmn_id%type 
   , p_scope          in flow_subflows.sbfl_scope%type
   ) 
  is
  begin
      -- Call Back is for a bpmn:intermediateCatchEvent - message subtype (Message Catch Event)
      save_payload
      ( p_process_id      => p_corr_msg.prcs_id
      , p_subflow_id      => p_corr_msg.sbfl_id
      , p_payload_var     => p_corr_msg.payload_var
      , p_payload         => p_corr_msg.clob_payload
      , p_objt_bpmn_id    => p_current
      , p_scope           => p_scope
      );

      -- do the delete before the callback because the callback will do a next-step, which commits at step end
      delete from flow_message_subscriptions
       where msub_id = p_corr_msg.msub_id;

      flow_engine.timer_callback 
      ( p_process_id    => p_corr_msg.prcs_id
      , p_subflow_id    => p_corr_msg.sbfl_id
      , p_step_key      => p_corr_msg.step_key
      , p_callback      => p_corr_msg.callback
      , p_callback_par  => p_corr_msg.callback_par
      , p_event_type    => flow_constants_pkg.gc_bpmn_message_event_definition
      );

  end intermed_save_payload_and_callback;

  procedure lock_subscription
  ( p_process_id                    flow_processes.prcs_id%type
  , p_subflow_id                    flow_subflows.sbfl_id%type
  )
  is
    cursor c_lock_sub is
      select msub_id
        from flow_message_subscriptions
       where msub_prcs_id = p_process_id
         and msub_sbfl_id = p_subflow_id
         for update of msub_id;
  begin
    apex_debug.enter
    ( '> lock_subscription'
    , 'process_id', p_process_id
    , 'subflow_id', p_subflow_id
    );
    open c_lock_sub;
    close c_lock_sub;
  end lock_subscription;
  
  procedure cancel_subscription
  ( p_process_id                    flow_processes.prcs_id%type
  , p_subflow_id                    flow_subflows.sbfl_id%type
  )
  is
  begin
    delete from flow_message_subscriptions
          where msub_prcs_id = p_process_id
            and msub_sbfl_id = p_subflow_id;
  end cancel_subscription;
  
  procedure cancel_subscription
  ( p_msub_id                       flow_message_subscriptions.msub_id%type
  )
  is
  begin
    delete from flow_message_subscriptions
          where msub_id = p_msub_id;
  end cancel_subscription;

  procedure lock_instance_subscriptions
  ( p_process_id                    flow_processes.prcs_id%type
  )
  is
    cursor c_lock_subs is
      select msub_id
        from flow_message_subscriptions
       where msub_prcs_id = p_process_id
         for update of msub_id;
  begin
    apex_debug.enter
    ( '> lock_instance_subscription'
    , 'process_id', p_process_id
    );
    open c_lock_subs;
    close c_lock_subs;

  end lock_instance_subscriptions;

  procedure cancel_instance_subscriptions
  ( p_process_id                    flow_processes.prcs_id%type
  )
  is
  begin
    delete from flow_message_subscriptions
          where msub_prcs_id = p_process_id;
  end cancel_instance_subscriptions;

end flow_message_util;
/

create or replace package body flow_migrate_xml_pkg
as

  function is_exporter_version_current(
    p_domdoc dbms_xmldom.DOMDocument
  ) return boolean
  as
    l_exporter varchar2(50);
    l_exporter_version varchar2(10);
    l_domnodelist dbms_xmldom.DOMNodeList;
    l_domnode dbms_xmldom.DOMNode;
    l_domelement dbms_xmldom.DOMElement;
    l_exporter_below_22 boolean;
  begin
    l_domnodelist := dbms_xmldom.getelementsbytagname(
      doc => p_domdoc
    , tagname => 'definitions'
    );
    for i in 0 .. dbms_xmldom.getlength(l_domnodelist) - 1
      loop
        l_domnode := dbms_xmldom.item(l_domnodelist, i);
        l_domelement := dbms_xmldom.makeelement(l_domnode);
        l_exporter := dbms_xmldom.getattribute(
                        elem => l_domelement
                      , name => 'exporter'
                      );
        l_exporter_version := dbms_xmldom.getattribute(
                              elem => l_domelement
                            , name => 'exporterVersion'
                            );
        l_exporter_below_22 := ( to_number(substr(l_exporter_version, 1, instr(l_exporter_version, '.') - 1)) < 22 );
      end loop;    
    return (l_exporter = 'Flows for APEX' and ( not l_exporter_below_22 or l_exporter_version = flow_constants_pkg.gc_version ));
  end is_exporter_version_current;
  
  procedure set_exporter(
    p_domdoc in out dbms_xmldom.DOMDocument
  , p_exporter varchar2
  , p_exporter_version varchar2
  )
  as
    l_domnodelist dbms_xmldom.DOMNodeList;
    l_domnode dbms_xmldom.DOMNode;
    l_domelement dbms_xmldom.DOMElement;
  begin
    l_domnodelist := dbms_xmldom.getelementsbytagname(
      doc => p_domdoc
    , tagname => 'definitions'
    );
    for i in 0 .. dbms_xmldom.getlength(l_domnodelist) - 1
      loop
        l_domnode := dbms_xmldom.item(l_domnodelist, i);
        l_domelement := dbms_xmldom.makeelement(l_domnode);
        dbms_xmldom.setattribute(
          elem => l_domelement
        , name => 'exporter'
        , newValue => p_exporter
        );
        dbms_xmldom.setattribute(
          elem => l_domelement
        , name => 'exporterVersion'
        , newValue => p_exporter_version
        );
      end loop;    
  end set_exporter;

  procedure append_page_item(
    p_domdoc in out dbms_xmldom.DOMDocument
  , p_page_items in out dbms_xmldom.DOMNode
  , p_item_name varchar2
  , p_item_value varchar2
  )
  as
    l_item_node dbms_xmldom.DOMNode;
    l_item_name_node dbms_xmldom.DOMNode;
    l_item_value_node dbms_xmldom.DOMNode;
    l_item_text_node dbms_xmldom.DOMNode;
  begin
    -- create page item node
    l_item_node := dbms_xmldom.makenode( 
      elem => dbms_xmldom.createelement( 
                doc => p_domdoc
              , tagName => 'apex:pageItem'
              , ns => flow_constants_pkg.gc_nsapex
              )
    );
    -- append
    l_item_node := dbms_xmldom.appendchild(
      n => p_page_items
    , newchild => l_item_node
    );
    -- create item name node 
    l_item_name_node := dbms_xmldom.makenode( 
      elem => dbms_xmldom.createelement( 
                doc => p_domdoc
              , tagName => 'apex:itemName'
              , ns => flow_constants_pkg.gc_nsapex
              ) 
    );
    -- create text node
    l_item_text_node := dbms_xmldom.makenode( 
      t => dbms_xmldom.createtextnode(
            doc => p_domdoc
          , data => p_item_name
          )
    );
    -- append text
    l_item_text_node := dbms_xmldom.appendchild(
      n => l_item_name_node
    , newchild => l_item_text_node
    );
    -- append
    l_item_name_node := dbms_xmldom.appendchild(
      n => l_item_node
    , newchild => l_item_name_node
    );
    -- create item value node 
    l_item_value_node := dbms_xmldom.makenode( 
      elem => dbms_xmldom.createelement( 
                doc => p_domdoc
              , tagName => 'apex:itemValue'
              , ns => flow_constants_pkg.gc_nsapex
              )
    );
     -- create text node
    l_item_text_node := dbms_xmldom.makenode( 
      t => dbms_xmldom.createtextnode(
            doc => p_domdoc
          , data => p_item_value
          )
    );
    -- append text
    l_item_text_node := dbms_xmldom.appendchild(
      n => l_item_value_node
    , newchild => l_item_text_node
    );
    -- append
    l_item_value_node := dbms_xmldom.appendchild(
      n => l_item_node
    , newchild => l_item_value_node
    );
  end append_page_item;    

  procedure update_apex_namespace(
    p_domdoc in out dbms_xmldom.DOMDocument
  )
  as
    l_domnodelist dbms_xmldom.DOMNodeList;
    l_domnode dbms_xmldom.DOMNode;
    l_domelement dbms_xmldom.DOMElement;
  begin
    l_domnodelist := dbms_xmldom.getelementsbytagname(
      doc => p_domdoc
    , tagname => 'definitions'
    );
    for i in 0 .. dbms_xmldom.getlength(l_domnodelist) - 1
      loop
        l_domnode := dbms_xmldom.item(l_domnodelist, i);
        l_domelement := dbms_xmldom.makeelement(l_domnode);
        dbms_xmldom.setattribute(
          elem => l_domelement
        , name => 'xmlns:apex'
        , newValue => flow_constants_pkg.gc_nsapex
        );
      end loop; 
  end update_apex_namespace;

  procedure migrate_xml(
    p_dgrm_content in out clob
  , p_has_changed out boolean  
  )
  as
    l_data XMLTYPE;
    l_domdoc dbms_xmldom.DOMDocument;
    l_domnodelist dbms_xmldom.DOMNodeList;
    -- task
    l_domnode dbms_xmldom.DOMNode;
    l_domelement dbms_xmldom.DOMElement;
    -- extension element
    l_extension_node dbms_xmldom.DOMNode;
    -- task type
    l_task_type_node dbms_xmldom.DOMNode;
    -- children (old)
    l_children dbms_xmldom.DOMNodeList;
    l_children_count number;
    l_child_node dbms_xmldom.DOMNode;
    -- child value
    l_child_text_node dbms_xmldom.DOMNode;
    -- children (new)
    l_ext_child_node dbms_xmldom.DOMNode;
    l_ext_child_tag_name varchar2(50);

    -- user task
    l_items varchar2(4000);
    l_items_arr apex_t_varchar2;
    l_values varchar2(4000);
    l_values_arr apex_t_varchar2;
    l_valid_items number;

    l_return clob;

    function get_or_create_ext_elements
    (
      p_domdoc  dbms_xmldom.DOMDocument
    , p_domnode dbms_xmldom.DOMNode
    , p_elem    dbms_xmldom.DOMElement
    )
      return dbms_xmldom.DOMNode
    as
      l_new_ext_node     dbms_xmldom.DOMNode;
      l_cur_ext_elements dbms_xmldom.DOMNodeList;
    begin
        
      l_cur_ext_elements :=
        dbms_xmldom.getchildrenbytagname
        (
          elem => p_elem
        , name => 'extensionElements'
        );

      if dbms_xmldom.getlength(l_cur_ext_elements) > 0 then
        l_new_ext_node := dbms_xmldom.item(l_cur_ext_elements, 0);
      else
        -- create extension element node 
        l_new_ext_node :=
          dbms_xmldom.makenode( elem => 
            dbms_xmldom.createelement
            ( 
              doc     => p_domdoc
            , tagName => 'extensionElements'
            )
          );
        -- append
        l_new_ext_node :=
          dbms_xmldom.appendchild
          (
            n        => p_domnode
          , newchild => l_new_ext_node
          );
      end if;
      return l_new_ext_node;
    end get_or_create_ext_elements
    ;
  begin
    -- get xml document
    l_data := XMLTYPE(p_dgrm_content);
    l_domdoc := dbms_xmldom.newDOMDocument(l_data);

    -- retrieve exporter version
    if not is_exporter_version_current(l_domdoc) then

      -- get tags
      l_domnodelist := dbms_xmldom.getelementsbytagname(
        doc => l_domdoc
      , tagname => '*'
      );
  
      -- loop over all tags
      for i in 0 .. dbms_xmldom.getlength(l_domnodelist) - 1
      loop
        l_domnode := dbms_xmldom.item(l_domnodelist, i);
        case
          -- user tasks
          when dbms_xmldom.getnodename(l_domnode) = 'bpmn:userTask' then
            l_domelement := dbms_xmldom.makeelement(l_domnode);
            -- set task type attribute
            dbms_xmldom.setattribute(
              elem => l_domelement
            , name => 'apex:type'
            , newValue => 'apexPage'
            , ns => flow_constants_pkg.gc_nsapex
            );

            l_extension_node :=
              get_or_create_ext_elements
              ( 
                p_domdoc  => l_domdoc
              , p_domnode => l_domnode
              , p_elem    => l_domelement
              );

            -- create apex page node 
            l_task_type_node := dbms_xmldom.makenode( 
              elem => dbms_xmldom.createelement( 
                doc => l_domdoc
              , tagName => 'apex:apexPage'
              , ns => flow_constants_pkg.gc_nsapex
              ) 
            );
            -- append
            l_task_type_node := dbms_xmldom.appendchild(
              n => l_extension_node
            , newchild => l_task_type_node
            );  
            -- get child nodes
            l_children := dbms_xmldom.getchildnodes(l_domnode);
            l_children_count := dbms_xmldom.getlength(l_children);
            -- loop over child nodes
            for j in 0 .. l_children_count - 1
            loop
              l_child_node := dbms_xmldom.item(l_children, j);
              case dbms_xmldom.getnodename(l_child_node)
                when 'apex:apex-application' then
                  l_ext_child_tag_name := 'apex:applicationId';
                when 'apex:apex-page' then
                  l_ext_child_tag_name := 'apex:pageId';
                when 'apex:apex-request' then
                  l_ext_child_tag_name := 'apex:request';
                when 'apex:apex-cache' then
                  l_ext_child_tag_name := 'apex:cache';
                when 'apex:apex-item' then
                  l_ext_child_tag_name := '';
                  -- get text
                  l_items := dbms_xmldom.getnodevalue(dbms_xmldom.getfirstchild(l_child_node));
                  -- remove old child
                  l_child_node := dbms_xmldom.removechild(
                    n => l_domnode
                  , oldchild => l_child_node
                  ); 
                when 'apex:apex-value' then
                  l_ext_child_tag_name := '';
                  -- get text
                  l_values := dbms_xmldom.getnodevalue(dbms_xmldom.getfirstchild(l_child_node));
                  -- remove old child
                  l_child_node := dbms_xmldom.removechild(
                    n => l_domnode
                  , oldchild => l_child_node
                  ); 
                else
                  l_ext_child_tag_name := '';
              end case;
              if length(l_ext_child_tag_name) > 0 then
                  -- create new child element node 
                  l_ext_child_node := dbms_xmldom.makenode( 
                    elem => dbms_xmldom.createelement( 
                              doc => l_domdoc
                            , tagName => l_ext_child_tag_name
                            , ns => flow_constants_pkg.gc_nsapex
                            ) 
                  );
                  -- get text node
                  l_child_text_node := dbms_xmldom.getfirstchild(l_child_node);
                  if not dbms_xmldom.isnull(l_child_text_node) then
                      -- add text node
                      l_child_text_node := dbms_xmldom.appendchild(
                        n => l_ext_child_node
                      , newchild => l_child_text_node
                      );
                      -- append
                      l_ext_child_node := dbms_xmldom.appendchild(
                        n => l_task_type_node
                      , newchild => l_ext_child_node
                      );
                  end if;      
                  -- remove old child
                  l_child_node := dbms_xmldom.removechild(
                    n => l_domnode
                  , oldchild => l_child_node
                  );  
              end if;
            end loop;
            -- add page items
            if (length(l_items) > 0 or length(l_values) > 0) then
              -- create new page items node 
              l_ext_child_node := dbms_xmldom.makenode( 
                elem => dbms_xmldom.createelement( 
                          doc => l_domdoc
                        , tagName => 'apex:pageItems'
                        , ns => flow_constants_pkg.gc_nsapex
                        )
              );
              -- append
              l_ext_child_node := dbms_xmldom.appendchild(
                n => l_task_type_node
              , newchild => l_ext_child_node
              );
              l_items_arr := apex_string.split(p_str => l_items, p_sep => ',');
              l_values_arr := apex_string.split(p_str => l_values, p_sep => ',');
              l_valid_items := least(l_items_arr.count, l_values_arr.count);
              for i in 1 .. l_valid_items
              loop
                append_page_item(
                  p_domdoc => l_domdoc
                , p_page_items => l_ext_child_node
                , p_item_name => l_items_arr(i)
                , p_item_value => l_values_arr(i)
                );
              end loop;
              -- item names without values
              if l_items_arr.count > l_valid_items then
                for i in l_valid_items+1 .. l_items_arr.count
                loop
                  append_page_item(
                    p_domdoc => l_domdoc
                  , p_page_items => l_ext_child_node
                  , p_item_name => l_items_arr(i)
                  , p_item_value => ''
                  );
                end loop;
              end if;    
              -- item values without names
              if l_values_arr.count > l_valid_items then
                for i in l_valid_items+1 .. l_values_arr.count
                loop
                  append_page_item(
                    p_domdoc => l_domdoc
                  , p_page_items => l_ext_child_node
                  , p_item_name => ''
                  , p_item_value => l_values_arr(i)
                  );
                end loop;
              end if;    
              -- reset variables
              l_items := null;
              l_values := null;
            end if;
            -- script + service tasks
          when dbms_xmldom.getnodename(l_domnode) = 'bpmn:scriptTask' or dbms_xmldom.getnodename(l_domnode) = 'bpmn:serviceTask' then  
              l_domelement := dbms_xmldom.makeelement(l_domnode);
              -- set task type attribute
              dbms_xmldom.setattribute(
                elem => l_domelement
              , name => 'apex:type'
              , newValue => 'executePlsql'
              , ns => flow_constants_pkg.gc_nsapex
              );

            l_extension_node :=
              get_or_create_ext_elements
              ( 
                p_domdoc  => l_domdoc
              , p_domnode => l_domnode
              , p_elem    => l_domelement
              );

              -- create execute Plsql node 
              l_task_type_node := dbms_xmldom.makenode( 
                elem => dbms_xmldom.createelement( 
                          doc => l_domdoc
                        , tagName => 'apex:executePlsql'
                        , ns => flow_constants_pkg.gc_nsapex
                        )
              );
              -- append
              l_task_type_node := dbms_xmldom.appendchild(
                n => l_extension_node
              , newchild => l_task_type_node
              );  
              -- get child nodes
              l_children := dbms_xmldom.getchildnodes(l_domnode);
              l_children_count := dbms_xmldom.getlength(l_children);
              -- loop over child nodes
              for j in 0 .. l_children_count - 1
              loop
                l_child_node := dbms_xmldom.item(l_children, j);
                case dbms_xmldom.getnodename(l_child_node)
                  when 'apex:engine' then
                    l_ext_child_tag_name := 'apex:engine';
                  when 'apex:autoBinds' then
                    l_ext_child_tag_name := 'apex:autoBinds';
                  when 'apex:plsqlCode' then
                    l_ext_child_tag_name := 'apex:plsqlCode';
                  else
                    l_ext_child_tag_name := '';
                end case;
                if length(l_ext_child_tag_name) > 0 then
                  -- create new child node 
                  l_ext_child_node := dbms_xmldom.makenode( 
                    elem => dbms_xmldom.createelement( 
                              doc => l_domdoc
                            , tagName => l_ext_child_tag_name
                            , ns => flow_constants_pkg.gc_nsapex
                            )
                  );
                  -- get text node
                  l_child_text_node := dbms_xmldom.getfirstchild(l_child_node);
                  if not dbms_xmldom.isnull(l_child_text_node) then
                      -- add text node
                      l_child_text_node := dbms_xmldom.appendchild(
                        n => l_ext_child_node
                      , newchild => l_child_text_node
                      );
                      -- append
                      l_ext_child_node := dbms_xmldom.appendchild(
                        n => l_task_type_node
                      , newchild => l_ext_child_node
                      );
                  end if;      
                  -- remove old child
                  l_child_node := dbms_xmldom.removechild(
                    n => l_domnode
                  , oldchild => l_child_node
                  );  
                end if;
              end loop;
          else null;
        end case;    
      end loop;
  
      -- set new exporter
      set_exporter(
        p_domdoc => l_domdoc
      , p_exporter => 'Flows for APEX'
      , p_exporter_version => flow_constants_pkg.gc_version
      );

      -- update apex namespace
      update_apex_namespace(l_domdoc);
  
      dbms_lob.createtemporary(l_return, false); 
      dbms_xmldom.writetoclob(
        doc => l_domdoc 
      , cl => l_return
      );
      p_dgrm_content := l_return;
      p_has_changed := true;
    else
      p_has_changed := false;
    end if;
  end migrate_xml;

end flow_migrate_xml_pkg;
/

create or replace package body flow_parameters
as
/* 
-- Flows for APEX - flow_parameters.pkb
-- 
-- (c) Copyright Flowquest Limited and / or its affiliates. 2026.
--
-- Created    07-Feb-2026  Richard Allen (Flowquest Limited)
--
-- Package for processing BPMN task input/output parameters
*/

  function process_input_parameters
  (
    pi_parameter_definitions  in clob
  , pi_user_input_data        in clob  
  , pi_process_id             in flow_processes.prcs_id%type
  , pi_subflow_id             in flow_subflows.sbfl_id%type default null
  , pi_scope                  in flow_subflows.sbfl_scope%type default 0
  , pi_allow_user_input       in boolean default true
  ) return clob
  is
    e_user_input_not_allowed exception;
    l_param_defs       json_array_t;
    l_user_input       json_object_t;
    l_result_params    json_object_t;
    l_param            json_object_t;
    l_source           json_object_t;
    l_param_name       varchar2(128);
    l_expression_type  varchar2(50);
    l_expression       varchar2(4000);
    l_param_value      clob;
    l_proc_var         flow_proc_vars_int.t_proc_var_value;
  begin
    apex_debug.enter('process_input_parameters', 'pi_process_id', pi_process_id, 'pi_scope', pi_scope);
    
    -- Initialize result object
    l_result_params := json_object_t();
    
    -- Parse user input if provided
    if pi_user_input_data is not null and pi_user_input_data is json then
      l_user_input := json_object_t(pi_user_input_data);
    else
      l_user_input := json_object_t();
    end if;
    
    -- Parse parameter definitions
    if pi_parameter_definitions is null or pi_parameter_definitions is not json then
      return l_result_params.to_clob();
    end if;
    
    l_param_defs := json_array_t(pi_parameter_definitions);
    
    -- Process each parameter definition
    for i in 0 .. l_param_defs.get_size - 1 loop
      l_param := json_object_t(l_param_defs.get(i));
      l_param_name := l_param.get_string('name');
      
      if l_param.has('source') then
        l_source := json_object_t(l_param.get('source'));
        l_expression_type := l_source.get_string('expressionType');
        
        case l_expression_type
          when 'userInput' then
            if not pi_allow_user_input then
              flow_errors.handle_instance_error
              ( pi_prcs_id     => pi_process_id
              , pi_sbfl_id     => pi_subflow_id
              , pi_message_key => 'task-param-no-user-input'
              , p0             => l_param_name
              , p1             => pi_process_id
              , p2             => pi_subflow_id
              );
              -- $F4AMESSAGE 'task-param-no-user-input' || 'Input parameter %0 in process %1 subflow %2 uses userInput source, which is only allowed for AHSP activities.'
              raise e_user_input_not_allowed;
            end if;

            -- Get value from user input JSON
            if l_user_input.has(l_param_name) then
              l_param_value := l_user_input.get_string(l_param_name);
              l_result_params.put(l_param_name, l_param_value);
            end if;
            
          when 'processVariable' then
            -- Get value from process variable - handle all data types
            l_expression := l_source.get_string('expression');
            l_proc_var := flow_proc_vars_int.get_var_value
                         ( pi_prcs_id   => pi_process_id
                         , pi_var_name  => l_expression
                         , pi_scope     => pi_scope
                         );
            
            -- Convert to appropriate JSON value based on variable type
            case l_proc_var.var_type
              when flow_constants_pkg.gc_prov_var_type_varchar2 then
                if l_proc_var.var_vc2 is not null then
                  l_result_params.put(l_param_name, l_proc_var.var_vc2);
                end if;
              when flow_constants_pkg.gc_prov_var_type_number then
                if l_proc_var.var_num is not null then
                  l_result_params.put(l_param_name, l_proc_var.var_num);
                end if;
              when flow_constants_pkg.gc_prov_var_type_date then
                if l_proc_var.var_date is not null then
                  l_result_params.put(l_param_name, to_char(l_proc_var.var_date, 'YYYY-MM-DD"T"HH24:MI:SS'));
                end if;
              when flow_constants_pkg.gc_prov_var_type_clob then
                if l_proc_var.var_clob is not null then
                  -- For CLOB, try to parse as JSON if possible, otherwise treat as string
--                  if l_proc_var.var_clob is json then
--                    l_result_params.put_parse(l_param_name, l_proc_var.var_clob);
--                  else
                    l_result_params.put(l_param_name, l_proc_var.var_clob);
--
                end if;
              when flow_constants_pkg.gc_prov_var_type_tstz then
                if l_proc_var.var_tstz is not null then
                  l_result_params.put(l_param_name, to_char(l_proc_var.var_tstz, 'YYYY-MM-DD"T"HH24:MI:SS.FFTZH:TZM'));
                end if;
              else
                -- Default to varchar2 for unknown types
                if l_proc_var.var_vc2 is not null then
                  l_result_params.put(l_param_name, l_proc_var.var_vc2);
                end if;
            end case;
            
          when 'static' then
            -- Use static value from expression
            l_expression := l_source.get_string('expression');
            l_result_params.put(l_param_name, l_expression);
            
          else
            -- Future: expression, sqlQuery, systemValue, etc.
            apex_debug.warn('Unsupported expressionType: ' || l_expression_type);
        end case;
      end if;
    end loop;
    
    return l_result_params.to_clob();
    
  exception
    when e_user_input_not_allowed then
      raise;
    when others then
      apex_debug.error('Error in process_input_parameters: ' || sqlerrm);
      return json_object_t().to_clob();
  end process_input_parameters;

  function get_user_input_schema
  (
    pi_parameter_definitions  in clob
  ) return clob
  is
  begin
    -- Delegate to the parameters_to_json_schema function with user_data_only = true
    return parameters_to_json_schema(pi_parameter_definitions, true);
  end get_user_input_schema;

  function validate_parameters
  (
    pi_parameter_definitions  in clob
  , pi_parameter_values       in clob
  ) return boolean
  is
    l_param_defs     json_array_t;
    l_param_values   json_object_t;
    l_param          json_object_t;
    l_param_name     varchar2(128);
    l_is_required    boolean;
  begin
    -- Parse inputs
    if pi_parameter_definitions is null or pi_parameter_definitions is not json then
      return true; -- No definitions to validate against
    end if;
    
    if pi_parameter_values is null or pi_parameter_values is not json then
      return false; -- Invalid parameter values
    end if;
    
    l_param_defs := json_array_t(pi_parameter_definitions);
    l_param_values := json_object_t(pi_parameter_values);
    
    -- Check each required parameter
    for i in 0 .. l_param_defs.get_size - 1 loop
      l_param := json_object_t(l_param_defs.get(i));
      l_param_name := l_param.get_string('name');
      l_is_required := l_param.get_boolean('required');
      
      if l_is_required and not l_param_values.has(l_param_name) then
        apex_debug.error('Required parameter missing: ' || l_param_name);
        return false;
      end if;
    end loop;
    
    return true;
    
  exception
    when others then
      apex_debug.error('Error in validate_parameters: ' || sqlerrm);
      return false;
  end validate_parameters;

  function get_input_parameter_definitions
  (
    pi_objt_id  in flow_objects.objt_id%type
  ) return clob
  is
    l_objt_attributes clob;
    l_attributes_json json_object_t;
    l_apex_json       json_object_t;
  begin
    -- Get object attributes
    select objt.objt_attributes
      into l_objt_attributes  
      from flow_objects objt
     where objt.objt_id = pi_objt_id;
    
    if l_objt_attributes is null or l_objt_attributes is not json then
      return json_array_t().to_clob();
    end if;
    
    l_attributes_json := json_object_t(l_objt_attributes);

    if l_attributes_json.has('apex') then
      l_apex_json := json_object_t(l_attributes_json.get('apex'));
      if l_apex_json.has('inputParameters') then
        return l_apex_json.get_array('inputParameters').to_clob();
      end if;
    end if;

    return json_array_t().to_clob();
    
  exception
    when others then
      apex_debug.error('Error in get_input_parameter_definitions: ' || sqlerrm);
      return json_array_t().to_clob();
  end get_input_parameter_definitions;

  function get_output_parameter_definitions
  (
    pi_objt_id  in flow_objects.objt_id%type
  ) return clob  
  is
    l_objt_attributes clob;
    l_attributes_json json_object_t;
    l_apex_json       json_object_t;
  begin
    -- Get object attributes
    select objt.objt_attributes
      into l_objt_attributes
      from flow_objects objt  
     where objt.objt_id = pi_objt_id;
    
    if l_objt_attributes is null or l_objt_attributes is not json then
      return json_array_t().to_clob();
    end if;
    
    l_attributes_json := json_object_t(l_objt_attributes);

    if l_attributes_json.has('apex') then
      l_apex_json := json_object_t(l_attributes_json.get('apex'));
      if l_apex_json.has('outputParameters') then
        return l_apex_json.get_array('outputParameters').to_clob();
      end if;
    end if;

    return json_array_t().to_clob();
    
  exception
    when others then
      apex_debug.error('Error in get_output_parameter_definitions: ' || sqlerrm);
      return json_array_t().to_clob();
  end get_output_parameter_definitions;

  function parameters_to_json_schema
  (
    pi_parameters      in clob
  , pi_user_data_only  in boolean default false
  ) return clob
  is
    l_input_array     json_array_t;
    l_schema          json_object_t;
    l_properties      json_object_t;
    l_required_array  json_array_t;
    l_param           json_object_t;
    l_property        json_object_t;
    l_param_name      varchar2(128);
    l_param_type      varchar2(32);
    l_is_required     boolean;
    l_default_value   varchar2(4000);
    l_description     varchar2(4000);
    l_apex_props      json_object_t;
    l_source          json_object_t;
    l_expression_type varchar2(50);
  begin
    -- Return empty schema if no parameters provided
    if pi_parameters is null or pi_parameters is not json then
      l_schema := json_object_t();
      l_schema.put('type', 'object');
      l_schema.put('properties', json_object_t());
      return l_schema.to_clob();
    end if;

    -- Parse input parameters array
    l_input_array := json_array_t(pi_parameters);
    
    -- Initialize schema structure
    l_schema := json_object_t();
    l_schema.put('type', 'object');
    l_properties := json_object_t();
    l_required_array := json_array_t();

    -- Process each parameter
    for i in 0 .. l_input_array.get_size - 1 loop
      l_param := json_object_t(l_input_array.get(i));
      
      -- Check if we should include this parameter
      if pi_user_data_only then
        -- Only include userInput parameters when user_data_only = true
        if l_param.has('source') then
          l_source := json_object_t(l_param.get('source'));
          l_expression_type := l_source.get_string('expressionType');
          if l_expression_type != 'userInput' then
            continue; -- Skip this parameter
          end if;
        else
          continue; -- Skip parameters without source (shouldn't happen)
        end if;
      end if;
      
      -- Extract parameter details
      l_param_name := l_param.get_string('name');
      l_param_type := l_param.get_string('type');
      l_is_required := l_param.get_boolean('required');
      
      -- Create property object
      l_property := json_object_t();
      l_property.put('type', l_param_type);
      l_property.put('title', initcap(replace(l_param_name, '_', ' ')));
      
      -- Add default value if present
      if l_param.has('default') then
        l_default_value := l_param.get_string('default');
        l_property.put('default', l_default_value);
      end if;
      
      -- Handle APEX-specific properties and description
      l_apex_props := json_object_t();

      -- Put onto new line with full width for modern style
      l_apex_props.put('newRow', true);
      l_apex_props.put('colSpan', 12);
      
      -- Add description as help text under apex object
      if l_param.has('description') then
        l_description := l_param.get_string('description');
        l_apex_props.put('help', l_description);
      end if;
      
      -- Add other APEX rendering properties if present
      if l_param.has('apexRendering') then
        declare
          l_apex_rendering json_object_t := json_object_t(l_param.get('apexRendering'));
          l_keys json_key_list := l_apex_rendering.get_keys();
          l_enum_object json_object_t;
          l_enum_keys json_key_list;
          l_enum_array json_array_t;
        begin
          -- Copy all apexRendering properties into the apex object
          for j in 1 .. l_keys.count loop
            l_apex_props.put(l_keys(j), l_apex_rendering.get(l_keys(j)));
          end loop;
          
          -- Special handling for enum - extract keys to main schema level
          if l_apex_rendering.has('enum') then
            begin
              -- Preferred shape: enum stored as JSON object.
              l_enum_object := json_object_t(l_apex_rendering.get('enum'));
            exception
              when others then
                begin
                  -- Backward-compatible/tolerant path: enum stored as JSON text.
                  l_enum_object := json_object_t.parse(l_apex_rendering.get_string('enum'));
                exception
                  when others then
                    l_enum_object := null;
                end;
            end;

            if l_enum_object is not null then
              l_enum_keys := l_enum_object.get_keys();
              l_enum_array := json_array_t();

              -- Add enum keys to main schema
              for k in 1 .. l_enum_keys.count loop
                l_enum_array.append(l_enum_keys(k));
              end loop;

              l_property.put('enum', l_enum_array);
            end if;
          end if;
        end;
      end if;
      
      -- Add apex object to property if it has any content
      if l_apex_props.get_size() > 0 then
        l_property.put('apex', l_apex_props);
      end if;
      
      -- Add to properties
      l_properties.put(l_param_name, l_property);
      
      -- Add to required array if required
      if l_is_required then
        l_required_array.append(l_param_name);
      end if;
    end loop;

    -- Build final schema
    l_schema.put('properties', l_properties);
    if l_required_array.get_size > 0 then
      l_schema.put('required', l_required_array);
    end if;

    return l_schema.to_clob();

  exception
    when others then
      -- Return basic schema on error
      l_schema := json_object_t();
      l_schema.put('type', 'object');
      l_schema.put('properties', json_object_t());
      l_schema.put('error', 'Failed to parse parameters: ' || sqlerrm);
      return l_schema.to_clob();
  end parameters_to_json_schema;

  function parameters_to_json_schema
  (
    pi_parameters        in clob
  , pi_user_data_only_yn in varchar2 default 'N'
  ) return clob
  is
  begin
    -- Convert varchar2 to boolean and delegate to boolean version
    return parameters_to_json_schema(
      pi_parameters      => pi_parameters,
      pi_user_data_only  => (pi_user_data_only_yn = 'Y')
    );
  end parameters_to_json_schema;

end flow_parameters;
/
create or replace package body flow_parser_util
as

  procedure split_property_name
  (
    pi_property_name  in        varchar2
  , po_namespace     out nocopy varchar2
  , po_key           out nocopy varchar2
  )
  as
    l_token_pos pls_integer;
  begin
    l_token_pos := instr( pi_property_name, ':' );
    if l_token_pos > 0 then
      po_namespace := substr( pi_property_name, 1, l_token_pos - 1);
      po_key       := substr( pi_property_name, l_token_pos + 1 );
    else
      po_namespace := null;
      po_key       := pi_property_name;
    end if;

  end split_property_name;

  function get_property_key( pi_property_name in varchar2 )
    return varchar2
  as
    l_namespace varchar2(32767);
    l_key       varchar2(32767);
  begin
    split_property_name
    (
      pi_property_name => pi_property_name
    , po_namespace     => l_namespace
    , po_key           => l_key
    );
    return l_key;
  end get_property_key;

  procedure guarantee_apex_object
  (
    pio_attributes in out nocopy sys.json_object_t
  )
  as
    c_key constant varchar2(20) := 'apex';
  begin
    -- Initialize the main object if not done already
    pio_attributes := coalesce( pio_attributes, sys.json_object_t() );
    -- Create empty "apex" object if not existing
    if not pio_attributes.has( c_key ) then
      pio_attributes.put( c_key, sys.json_object_t() );
    end if;
  end guarantee_apex_object;

  procedure guarantee_bpmn_object
  (
    pio_attributes in out nocopy sys.json_object_t
  )
  as
    c_key constant varchar2(20) := 'bpmn';
  begin
    -- Initialize the main object if not done already
    pio_attributes := coalesce( pio_attributes, sys.json_object_t() );
    -- Create empty "bpmn" object if not existing
    if not pio_attributes.has( c_key ) then
      pio_attributes.put( c_key, sys.json_object_t() );
    end if;
  end guarantee_bpmn_object;

  procedure guarantee_named_object
  (
    pio_attributes in out nocopy sys.json_object_t
  , pi_key         in varchar2
  )
  as
  begin
    -- Initialize the main object if not done already
    pio_attributes := coalesce( pio_attributes, sys.json_object_t() );
    -- Create empty "pi_key" object if not existing
    if not pio_attributes.has( pi_key ) then
      pio_attributes.put( pi_key, sys.json_object_t() );
    end if;
  end guarantee_named_object;

  /**
   * Description: Takes a CLOB and splits it of linefeed or 4000 characters and emits a JSON_ARRAY_T representation
   *
   * Author:  Moritz Klein
   * Created: 4/20/2022
   *
   * Param: pi_str Input to tokenize at linefeed or 4000 characters
   * Return: JSON_ARRAY_T representation of input
   */
  function get_lines_array
  (
    pi_str in clob
  ) return sys.json_array_t
  as
    l_values apex_t_varchar2;
    l_return sys.json_array_t := sys.json_array_t();
  begin
    l_values := apex_string.split( p_str => pi_str );
    for i in 1..l_values.count loop
      if l_values(i) is not null then
        l_return.append( l_values(i) );
      else -- seems awkward, but this gives you an empty string instead of null into the JSON
        l_return.append( '' );
      end if;
    end loop;
    return l_return;
  end get_lines_array;

  procedure property_to_json
  (
    pi_property_name  in        varchar2
  , pi_value          in        clob
  , po_namespace     out nocopy varchar2
  , po_key           out nocopy varchar2
  , po_json_element  out nocopy sys.json_element_t
  )
  as
    l_json_text clob;
  begin

    split_property_name
    (
      pi_property_name => pi_property_name
    , po_namespace     => po_namespace
    , po_key           => po_key
    );

    if pi_property_name in ( flow_constants_pkg.gc_apex_task_plsql_code
                           , flow_constants_pkg.gc_bpmn_text
                           , flow_constants_pkg.gc_apex_servicetask_body_text
                           , flow_constants_pkg.gc_apex_servicetask_body_html
                           , flow_constants_pkg.gc_apex_servicetask_attachment
                           , flow_constants_pkg.gc_apex_expression
                           )
    then
      po_json_element := get_lines_array( pi_str => pi_value );
    elsif pi_property_name in ( flow_constants_pkg.gc_apex_servicetask_placeholder
                              , flow_constants_pkg.gc_apex_custom_extension
                              , flow_constants_pkg.gc_apex_parameter_enum
                              )
    then
      -- This value should be a JSON object. Some model payloads serialize JSON as escaped text,
      -- so we normalize common escape sequences before a second parse attempt.
      l_json_text := replace( pi_value, chr(38)||'amp;', chr(38) );
      begin
        po_json_element := sys.json_object_t.parse( l_json_text );
      exception
        when others then
          l_json_text := replace( l_json_text, '\\n', chr(10) );
          l_json_text := replace( l_json_text, '\\r', chr(13) );
          l_json_text := replace( l_json_text, '\\t', chr(9) );
          l_json_text := replace( l_json_text, '\\"', '"' );
          po_json_element := sys.json_object_t.parse( l_json_text );
      end;
    
    elsif po_key = 'priority'
    then
      -- if the attribute priority ends up here it is the pre 23.1 way
      -- we don't touch the diagram but will store the new definition in objt_attributes
      po_json_element := sys.json_object_t.parse( '{ "expressionType":"plsqlRawExpression","expression":["' || pi_value || '"]}' );
    else
      po_json_element := null;
    end if; 
  end property_to_json;

  function is_log_enabled
    return boolean
  as
    l_value flow_configuration.cfig_value%type;
  begin

    select cfig_value
      into l_value
      from flow_configuration
     where cfig_key = 'parser_log_enabled'
    ;

    return ( l_value = flow_constants_pkg.gc_vcbool_true );

  exception
    when no_data_found then
      return false;
  end is_log_enabled;

  procedure log_internal
  (
    pi_plog_dgrm_id    in flow_parser_log.plog_dgrm_id%type
  , pi_plog_bpmn_id    in flow_parser_log.plog_bpmn_id%type
  , pi_plog_parse_step in flow_parser_log.plog_parse_step%type
  , pi_plog_payload    in flow_parser_log.plog_payload%type
  )
  as
    pragma autonomous_transaction;
  begin
    insert into flow_parser_log ( plog_dgrm_id, plog_bpmn_id, plog_parse_step, plog_payload, plog_log_time )
      values ( pi_plog_dgrm_id, pi_plog_bpmn_id, pi_plog_parse_step, pi_plog_payload, systimestamp )
    ;
    commit;
  end log_internal;

  procedure log
  (
    pi_plog_dgrm_id    in flow_parser_log.plog_dgrm_id%type
  , pi_plog_bpmn_id    in flow_parser_log.plog_bpmn_id%type
  , pi_plog_parse_step in flow_parser_log.plog_parse_step%type
  , pi_plog_payload    in flow_parser_log.plog_payload%type
  )
  as
  begin

    flow_parser_util.log_internal
    (
      pi_plog_dgrm_id    => pi_plog_dgrm_id
    , pi_plog_bpmn_id    => pi_plog_bpmn_id
    , pi_plog_parse_step => pi_plog_parse_step
    , pi_plog_payload    => pi_plog_payload
    );

  end log;

  procedure log
  (
    pi_plog_dgrm_id    in flow_parser_log.plog_dgrm_id%type
  , pi_plog_bpmn_id    in flow_parser_log.plog_bpmn_id%type
  , pi_plog_parse_step in flow_parser_log.plog_parse_step%type
  , pi_plog_payload    in sys.xmltype
  )
  as
  begin

    flow_parser_util.log_internal
    (
        pi_plog_dgrm_id    => pi_plog_dgrm_id
      , pi_plog_bpmn_id    => pi_plog_bpmn_id
      , pi_plog_parse_step => pi_plog_parse_step
      , pi_plog_payload    => case when pi_plog_payload is not null then pi_plog_payload.getclobval else null end
    );

  end log;

  procedure clear_log
  (
    pi_plog_dgrm_id in flow_parser_log.plog_dgrm_id%type
  )
  as
  begin
    delete from flow_parser_log where plog_dgrm_id = pi_plog_dgrm_id;
  end clear_log;

end flow_parser_util;
/

create or replace package body flow_plsql_runner_pkg
as
/* 
-- Flows for APEX - flow_plsql_runner_pkg.pkb
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright MT AG, 2020-2022.
--
-- Created    15-Nov-2020  Moritz Klein (MT AG)
-- Modified   12-Apr-2022  Richard Allen (Oracle)
-- Modified   20-May-2022  Moritz Klein (MT AG)
-- Modified   2022-07-18   Moritz Klein (MT AG)
--
*/

  type t_runner_config is
    record
    (
      use_apex_exec varchar2(1) default 'N'
    , do_autobinds  varchar2(1) default 'N'
    , plsql_code    clob
    )
  ;

  g_current_prcs_id flow_processes.prcs_id%type;
  g_current_sbfl_id flow_subflows.sbfl_id%type;

  procedure init_globals
  (
    pi_prcs_id in flow_processes.prcs_id%type
  , pi_sbfl_id in flow_subflows.sbfl_id%type
  )
  as
  begin
    g_current_prcs_id := pi_prcs_id;
    g_current_sbfl_id := pi_sbfl_id;
  end init_globals;

  function get_current_prcs_id
    return flow_processes.prcs_id%type
  as
  begin
    return flow_globals.process_id;
  end get_current_prcs_id;

  function get_current_sbfl_id
    return flow_subflows.sbfl_id%type
  as
  begin
    return flow_globals.subflow_id;
  end get_current_sbfl_id;

  procedure execute_plsql
  (
    p_plsql_code in clob
  )
  as
  begin
    apex_debug.enter 
    ('execute_plsql'
    , 'p_plsql_code', dbms_lob.substr(p_plsql_code, 2000, 1)
    );
    -- Always wrap code into begin..end
    -- Developers are allowed to omit those if no declaration section needed

    execute immediate
      'begin' || apex_application.lf ||
      p_plsql_code || apex_application.lf ||
      'end;'
    ;
  
  end execute_plsql;

  procedure get_runner_config
  (
    pi_objt_id        in flow_objects.objt_id%type
  , po_use_apex_exec out nocopy boolean
  , po_do_autobinds  out nocopy boolean
  , po_plsql_code    out nocopy clob
  )
  as
    l_plain_json  clob;
    l_json_config sys.json_object_t;
    l_code_json   sys.json_array_t;
  begin
    select json_query( objt.objt_attributes format json, '$.apex' returning clob ) as json_data
      into l_plain_json
      from flow_objects objt
     where objt.objt_id = pi_objt_id
    ;

    l_json_config    := sys.json_object_t( l_plain_json );
    po_use_apex_exec := coalesce( l_json_config.get_boolean( 'engine' ), false );
    po_do_autobinds  := coalesce( l_json_config.get_boolean( 'autoBinds' ), false );
    l_code_json      := l_json_config.get_array( 'plsqlCode' );
    po_plsql_code    := flow_engine_util.json_array_join( p_json_array => l_code_json );
  end get_runner_config;

  procedure run_task_script
  (
    pi_sbfl_rec in flow_subflows%rowtype
  , pi_objt_id  in flow_objects.objt_id%type
  )
  as
    l_use_apex_exec boolean := false;
    l_plsql_code    clob;
    l_do_autobind   boolean := false;
    l_input_parameter_definitions clob;
    l_input_parameters            clob;

    l_sql_parameters apex_exec.t_parameters;
  begin
    apex_debug.enter 
    ( 'run_task_script'
    , 'pi_objt_id', pi_objt_id
    , 'pi_sbfl_id', pi_sbfl_rec.sbfl_id
    );

    -- AHSP starts may provide precomputed input parameters. For standard PL/SQL tasks,
    -- compute them from the BPMN definitions at execution time.
    l_input_parameters := pi_sbfl_rec.sbfl_task_input_parameters;

    if l_input_parameters is null then
      l_input_parameter_definitions := flow_parameters.get_input_parameter_definitions
                                       ( pi_objt_id => pi_objt_id );

      if l_input_parameter_definitions is not null
         and l_input_parameter_definitions is json then
        l_input_parameters := flow_parameters.process_input_parameters
                              ( pi_parameter_definitions => l_input_parameter_definitions
                              , pi_user_input_data       => null
                              , pi_process_id            => pi_sbfl_rec.sbfl_prcs_id
                              , pi_subflow_id            => pi_sbfl_rec.sbfl_id
                              , pi_scope                 => pi_sbfl_rec.sbfl_scope
                              , pi_allow_user_input      => (pi_sbfl_rec.sbfl_is_adhoc = flow_constants_pkg.gc_true)
                              );

        update flow_subflows
           set sbfl_task_input_parameters = l_input_parameters
         where sbfl_id = pi_sbfl_rec.sbfl_id;
      end if;
    end if;

    flow_globals.set_context
    ( pi_prcs_id          => pi_sbfl_rec.sbfl_prcs_id
    , pi_sbfl_id          => pi_sbfl_rec.sbfl_id
    , pi_step_key         => pi_sbfl_rec.sbfl_step_key
    , pi_scope            => flow_engine_util.get_scope ( p_process_id => pi_sbfl_rec.sbfl_prcs_id, p_subflow_id => pi_sbfl_rec.sbfl_id)
    , pi_loop_counter     => flow_engine_util.get_loop_counter (pi_sbfl_id => pi_sbfl_rec.sbfl_id)
    , pi_input_parameters => l_input_parameters
    );

    apex_debug.message
    ( p_message => 'run_task_script input parameters JSON (first 2000 chars): %0'
    , p0        => dbms_lob.substr(l_input_parameters, 2000, 1)
    );

    get_runner_config
    (
      pi_objt_id       => pi_objt_id
    , po_use_apex_exec => l_use_apex_exec
    , po_do_autobinds  => l_do_autobind
    , po_plsql_code    => l_plsql_code
    );

    flow_proc_vars_int.do_substitution
    (
      pi_prcs_id  => pi_sbfl_rec.sbfl_prcs_id
    , pi_sbfl_id  => pi_sbfl_rec.sbfl_id
    , pi_scope    => flow_globals.scope
    , pi_step_key => pi_sbfl_rec.sbfl_step_key
    , pio_string  => l_plsql_code
    );

    if not l_do_autobind then
      -- bind in process variables rather than APEX session state
      l_sql_parameters := flow_proc_vars_int.get_parameter_list
                          ( pi_expr       => l_plsql_code
                          , pi_prcs_id     => pi_sbfl_rec.sbfl_prcs_id
                          , pi_sbfl_id    => pi_sbfl_rec.sbfl_id
                          , pi_step_key   => pi_sbfl_rec.sbfl_step_key
                          , pi_scope      => flow_globals.scope
                          );
    end if;
      
    if l_use_apex_exec then
      apex_exec.execute_plsql
      (
        p_plsql_code      => l_plsql_code
      , p_auto_bind_items => l_do_autobind
      , p_sql_parameters  => l_sql_parameters
      );
    else
      execute_plsql
      (
        p_plsql_code => l_plsql_code
      );
    end if;

    apex_debug.message
    ( p_message => 'run_task_script output parameters JSON (first 2000 chars): %0'
    , p0        => dbms_lob.substr(flow_globals.get_output_parameters, 2000, 1)
    );
               
    -- Save output parameters back to the database if any were set
    if flow_globals.get_output_parameters is not null then
      update flow_subflows
         set sbfl_task_output_parameters = flow_globals.get_output_parameters
       where sbfl_id = pi_sbfl_rec.sbfl_id;
    end if;

  exception
    when e_plsql_script_requested_stop then 
      apex_debug.error
      (
        p_message => 'User script run by flow_plsql_runner_pkg.run_task_script requested stop.'
      , p0        => sqlerrm
      );
      raise flow_globals.request_stop_engine;  
    when flow_globals.request_stop_engine then   
      apex_debug.error
      (
        p_message => 'User script run by flow_plsql_runner_pkg.run_task_script requested stop.'
      , p0        => sqlerrm
      );
      raise flow_globals.request_stop_engine;  
    when flow_globals.throw_bpmn_error_event then
      apex_debug.error
      (
        p_message => 'User script run by flow_plsql_runner_pkg.run_task_script threw BPMN error.'
      , p0        => sqlerrm
      );
      raise flow_globals.throw_bpmn_error_event;
    when others then
      -- common error is that l_plsql_code is missing a final semicolon. Test if final char is a semicolon and give a helpful message if not.
      if l_plsql_code is not null and dbms_lob.substr(l_plsql_code,-1) <> ';' then
        apex_debug.error
        (
          p_message => 'Error during flow_plsql_runner_pkg.run_task_script. Possible missing semicolon at end of PL/SQL code. Code: "%1" SQLERRM: %0'
        , p0        => sqlerrm
        , p1        => l_plsql_code
        );
      else
        apex_debug.error
        (
          p_message => 'Error during flow_plsql_runner_pkg.run_task_script. Code: "%1" SQLERRM: %0'
        , p0        => sqlerrm
        , p1        => l_plsql_code
        );
      end if;
      raise e_plsql_script_failed;
  end run_task_script;

end flow_plsql_runner_pkg;
/

create or replace package body flow_proc_vars_int
as

/* 
-- Flows for APEX - flow_proc_vars_int.pkb
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright Flowquest Consulting Limited. 2024-25
--
-- Created    12-Apr-2022  Richard Allen (Oracle)
-- Modified   11-Aug-2022  Moritz Klein (MT AG)
-- Modified   11-jan-2024  Richard Allen (Flowquest Consulting Ltd)
--
*/

  lock_timeout exception;
  pragma exception_init (lock_timeout, -3006);

function scope_is_valid
( pi_prcs_id in flow_processes.prcs_id%type
, pi_scope   in flow_subflows.sbfl_scope%type
) return boolean
is 
  l_count number;
begin
  -- first check if the scope is valid from a call activity
  select count(prdg_id)
    into l_count
    from flow_instance_diagrams
   where prdg_prcs_id = pi_prcs_id
     and prdg_diagram_level = pi_scope;
  -- if not, check if it comes from an iteration
  -- initially check by seeing if a variable already exists in the scope
  -- replace this later with a check on the iteration scopes
  if l_count = 0 then 
    select count (prov_var_name)
      into l_count
      from flow_process_variables
     where prov_prcs_id = pi_prcs_id
       and prov_scope   = pi_scope;
  end if;
  return (l_count > 0);
end;

-- set_var signature 1 - set varchar2

procedure set_var
( pi_prcs_id      in flow_processes.prcs_id%type
, pi_scope        in flow_process_variables.prov_scope%type default 0
, pi_var_name     in flow_process_variables.prov_var_name%type
, pi_vc2_value    in flow_process_variables.prov_var_vc2%type
, pi_sbfl_id      in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set     in flow_object_expressions.expr_set%type default null
)
is 
  l_action  varchar2(20);
begin
  begin
      insert into flow_process_variables 
      ( prov_prcs_id
      , prov_scope
      , prov_var_name
      , prov_var_type
      , prov_var_vc2
      ) values
      ( pi_prcs_id
      , pi_scope
      , pi_var_name
      , flow_constants_pkg.gc_prov_var_type_varchar2 
      , pi_vc2_value
      );      
  exception
    when dup_val_on_index then
      l_action := 'var-update-error';
      update flow_process_variables prov 
         set prov.prov_var_vc2          = pi_vc2_value
       where prov.prov_prcs_id          = pi_prcs_id
         and prov.prov_scope            = pi_scope
         and upper(prov.prov_var_name)  = upper(pi_var_name)
         and prov.prov_var_type         = flow_constants_pkg.gc_prov_var_type_varchar2 
           ;
    when others
    then
      l_action := 'var-set-error';
      raise;
  end;
  flow_logging.log_variable_event
  ( p_process_id        => pi_prcs_id
  , p_scope             => pi_scope
  , p_var_name          => pi_var_name
  , p_objt_bpmn_id      => pi_objt_bpmn_id
  , p_subflow_id        => pi_sbfl_id
  , p_expr_set          => pi_expr_set
  , p_var_type          => flow_constants_pkg.gc_prov_var_type_varchar2 
  , p_var_vc2           => pi_vc2_value
  );
exception
  when others then
    flow_errors.handle_instance_error
    ( pi_prcs_id        => pi_prcs_id
    , pi_sbfl_id        => pi_sbfl_id
    , pi_message_key    => l_action
    , p0 => pi_var_name
    , p1 => pi_prcs_id
    , p2 => pi_scope
    );
    -- $F4AMESSAGE 'var-set-error' || 'Error setting process variable %0 for process id %1 in scope %2.'
    -- $F4AMESSAGE 'var-update-error' || 'Error updating process variable %0 for process id %1 in scope %2.'   
end set_var;

procedure set_var
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_num_value in flow_process_variables.prov_var_num%type
, pi_sbfl_id in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set in flow_object_expressions.expr_set%type default null
, pi_scope in flow_process_variables.prov_scope%type default 0
)
is 
  l_action  varchar2(20);
begin 
  begin
      insert into flow_process_variables 
      ( prov_prcs_id
      , prov_scope
      , prov_var_name
      , prov_var_type
      , prov_var_num
      ) values
      ( pi_prcs_id
      , pi_scope
      , pi_var_name
      , flow_constants_pkg.gc_prov_var_type_number
      , pi_num_value
      );
  exception
    when dup_val_on_index then
      l_action := 'var-update-error';
      update flow_process_variables prov 
         set prov.prov_var_num          = pi_num_value
       where prov.prov_prcs_id          = pi_prcs_id
         and prov.prov_scope            = pi_scope
         and upper(prov.prov_var_name)  = upper(pi_var_name)
         and prov.prov_var_type         = flow_constants_pkg.gc_prov_var_type_number
           ;
    when others then
      l_action := 'var-set-error';
      raise;
  end;
  flow_logging.log_variable_event
  ( p_process_id        => pi_prcs_id
  , p_scope             => pi_scope
  , p_var_name          => pi_var_name
  , p_objt_bpmn_id      => pi_objt_bpmn_id
  , p_subflow_id        => pi_sbfl_id
  , p_expr_set          => pi_expr_set
  , p_var_type          => flow_constants_pkg.gc_prov_var_type_number
  , p_var_num           => pi_num_value
  );
exception
  when others then
    flow_errors.handle_instance_error
    ( pi_prcs_id        => pi_prcs_id
    , pi_sbfl_id        => pi_sbfl_id
    , pi_message_key    => l_action         
    , p0 => pi_var_name
    , p1 => pi_prcs_id
    , p2 => pi_scope
    );
    -- $F4AMESSAGE 'var-set-error' || 'Error setting process variable %0 for process id %1 in scope %2.'
    -- $F4AMESSAGE 'var-update-error' || 'Error updating process variable %0 for process id %1 in scope %2.'   
end set_var;

procedure set_var
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_date_value in flow_process_variables.prov_var_date%type
, pi_sbfl_id in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set in flow_object_expressions.expr_set%type default null
, pi_scope in flow_process_variables.prov_scope%type default 0
)
is 
  l_action  varchar2(20);
begin 
  begin
      insert into flow_process_variables 
      ( prov_prcs_id
      , prov_scope
      , prov_var_name
      , prov_var_type
      , prov_var_date
      ) values
      ( pi_prcs_id
      , pi_scope
      , pi_var_name
      , flow_constants_pkg.gc_prov_var_type_date
      , pi_date_value
      );
  exception
    when dup_val_on_index then
      l_action := 'var-update-error';
      update flow_process_variables prov 
         set prov.prov_var_date         = pi_date_value
       where prov.prov_prcs_id          = pi_prcs_id
         and prov.prov_scope            = pi_scope
         and upper(prov.prov_var_name)  = upper(pi_var_name)
         and prov.prov_var_type         = flow_constants_pkg.gc_prov_var_type_date
           ;
    when others
    then
      l_action := 'var-set-error';
      raise;
  end;
  flow_logging.log_variable_event
  ( p_process_id        => pi_prcs_id
  , p_scope             => pi_scope
  , p_var_name          => pi_var_name
  , p_objt_bpmn_id      => pi_objt_bpmn_id
  , p_subflow_id        => pi_sbfl_id
  , p_expr_set          => pi_expr_set
  , p_var_type          => flow_constants_pkg.gc_prov_var_type_date 
  , p_var_date          => pi_date_value
  );
exception
  when others then
    flow_errors.handle_instance_error
    ( pi_prcs_id        => pi_prcs_id
    , pi_sbfl_id        => pi_sbfl_id
    , pi_message_key    => l_action         
    , p0 => pi_var_name
    , p1 => pi_prcs_id
    , p2 => pi_scope
    );
    -- $F4AMESSAGE 'var-set-error' || 'Error setting process variable %0 for process id %1 in scope %2.'
    -- $F4AMESSAGE 'var-update-error' || 'Error updating process variable %0 for process id %1 in scope %2.'   
end set_var;

procedure set_var
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_clob_value in flow_process_variables.prov_var_clob%type
, pi_sbfl_id in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set in flow_object_expressions.expr_set%type default null
, pi_scope in flow_process_variables.prov_scope%type default 0
)
is 
  l_action  varchar2(20);
begin 
  begin
      insert into flow_process_variables 
      ( prov_prcs_id
      , prov_scope
      , prov_var_name
      , prov_var_type
      , prov_var_clob
      ) values
      ( pi_prcs_id
      , pi_scope
      , pi_var_name
      , flow_constants_pkg.gc_prov_var_type_clob
      , pi_clob_value
      );
  exception
    when dup_val_on_index then
      update flow_process_variables prov 
         set prov.prov_var_clob          = pi_clob_value
       where prov.prov_prcs_id           = pi_prcs_id
         and prov.prov_scope             = pi_scope
         and upper(prov.prov_var_name)   = upper(pi_var_name)
         and prov.prov_var_type          = flow_constants_pkg.gc_prov_var_type_clob
           ;
    when others then
      l_action := 'var-set-error';
      raise;
  end;
  flow_logging.log_variable_event
  ( p_process_id        => pi_prcs_id
  , p_scope             => pi_scope
  , p_var_name          => pi_var_name
  , p_objt_bpmn_id      => pi_objt_bpmn_id
  , p_subflow_id        => pi_sbfl_id
  , p_expr_set          => pi_expr_set
  , p_var_type          => flow_constants_pkg.gc_prov_var_type_clob 
  , p_var_clob           => pi_clob_value
  );
exception
  when others then
    flow_errors.handle_instance_error
    ( pi_prcs_id        => pi_prcs_id
    , pi_sbfl_id        => pi_sbfl_id
    , pi_message_key    => l_action         
    , p0 => pi_var_name
    , p1 => pi_prcs_id
    , p2 => pi_scope
    );
    -- $F4AMESSAGE 'var-set-error' || 'Error setting process variable %0 for process id %1 in scope %2.'
end set_var;

procedure set_var
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_tstz_value in flow_process_variables.prov_var_tstz%type
, pi_sbfl_id in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set in flow_object_expressions.expr_set%type default null
, pi_scope in flow_process_variables.prov_scope%type default 0
)
is 
  l_action  varchar2(20);
begin 
  begin
      insert into flow_process_variables 
      ( prov_prcs_id
      , prov_scope
      , prov_var_name
      , prov_var_type
      , prov_var_tstz
      ) values
      ( pi_prcs_id
      , pi_scope
      , pi_var_name
      , flow_constants_pkg.gc_prov_var_type_tstz
      , pi_tstz_value
      );
  exception
    when dup_val_on_index then
      l_action := 'var-update-error';
      update flow_process_variables prov 
         set prov.prov_var_tstz         = pi_tstz_value
       where prov.prov_prcs_id          = pi_prcs_id
         and prov.prov_scope            = pi_scope
         and upper(prov.prov_var_name)  = upper(pi_var_name)
         and prov.prov_var_type         = flow_constants_pkg.gc_prov_var_type_tstz
           ;
    when others
    then
      l_action := 'var-set-error';
      raise;
  end;
  flow_logging.log_variable_event
  ( p_process_id        => pi_prcs_id
  , p_scope             => pi_scope
  , p_var_name          => pi_var_name
  , p_objt_bpmn_id      => pi_objt_bpmn_id
  , p_subflow_id        => pi_sbfl_id
  , p_expr_set          => pi_expr_set
  , p_var_type          => flow_constants_pkg.gc_prov_var_type_tstz 
  , p_var_tstz          => pi_tstz_value
  );
exception
  when others then
    flow_errors.handle_instance_error
    ( pi_prcs_id        => pi_prcs_id
    , pi_sbfl_id        => pi_sbfl_id
    , pi_message_key    => l_action         
    , p0 => pi_var_name
    , p1 => pi_prcs_id
    , p2 => pi_scope
    );
    -- $F4AMESSAGE 'var-set-error' || 'Error setting process variable %0 for process id %1 in scope %2.'
    -- $F4AMESSAGE 'var-update-error' || 'Error updating process variable %0 for process id %1 in scope %2.'   
end set_var;

procedure set_var
( pi_prcs_id      in flow_processes.prcs_id%type
, pi_var_name     in flow_process_variables.prov_var_name%type
, pi_json_value   in flow_process_variables.prov_var_json%type
, pi_sbfl_id      in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set     in flow_object_expressions.expr_set%type default null
, pi_scope        in flow_process_variables.prov_scope%type default 0
)
is 
  l_action  varchar2(20);
begin 
  begin
      insert into flow_process_variables 
      ( prov_prcs_id
      , prov_scope
      , prov_var_name
      , prov_var_type
      , prov_var_json
      ) values
      ( pi_prcs_id
      , pi_scope
      , pi_var_name
      , flow_constants_pkg.gc_prov_var_type_json
      , pi_json_value
      );
  exception
    when dup_val_on_index then
      l_action := 'var-update-error';
      update flow_process_variables prov 
         set prov.prov_var_json         = pi_json_value
       where prov.prov_prcs_id          = pi_prcs_id
         and prov.prov_scope            = pi_scope
         and upper(prov.prov_var_name)  = upper(pi_var_name)
         and prov.prov_var_type         = flow_constants_pkg.gc_prov_var_type_json
           ;
    when others
    then
      l_action := 'var-set-error';
      raise;
  end;
  flow_logging.log_variable_event
  ( p_process_id        => pi_prcs_id
  , p_scope             => pi_scope
  , p_var_name          => pi_var_name
  , p_objt_bpmn_id      => pi_objt_bpmn_id
  , p_subflow_id        => pi_sbfl_id
  , p_expr_set          => pi_expr_set
  , p_var_type          => flow_constants_pkg.gc_prov_var_type_json 
  , p_var_json          => pi_json_value
  );
exception
  when others then
    flow_errors.handle_instance_error
    ( pi_prcs_id        => pi_prcs_id
    , pi_sbfl_id        => pi_sbfl_id
    , pi_message_key    => l_action         
    , p0 => pi_var_name
    , p1 => pi_prcs_id
    , p2 => pi_scope
    );
    -- $F4AMESSAGE 'var-set-error' || 'Error setting process variable %0 for process id %1 in scope %2.'
    -- $F4AMESSAGE 'var-update-error' || 'Error updating process variable %0 for process id %1 in scope %2.'   
end set_var;

procedure set_var
( pi_prcs_id      in flow_processes.prcs_id%type
, pi_var_name     in flow_process_variables.prov_var_name%type
, pi_json_element in sys.json_element_t
, pi_sbfl_id      in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set     in flow_object_expressions.expr_set%type default null
, pi_scope        in flow_process_variables.prov_scope%type default 0
)
is
  l_json_val      clob;
begin 
  l_json_val := pi_json_element.to_clob;

  set_var
  ( pi_prcs_id      => pi_prcs_id 
  , pi_var_name     => pi_var_name
  , pi_json_value   => l_json_val
  , pi_sbfl_id      => pi_sbfl_id
  , pi_objt_bpmn_id => pi_objt_bpmn_id
  , pi_expr_set     => pi_expr_set
  , pi_scope        => pi_scope 
  );
exception
  when others then
    flow_errors.handle_instance_error
    ( pi_prcs_id        => pi_prcs_id
    , pi_sbfl_id        => pi_sbfl_id
    , pi_message_key    => 'var-set-error'         
    , p0 => pi_var_name
    , p1 => pi_prcs_id
    , p2 => pi_scope
    );
    -- $F4AMESSAGE 'var-set-error' || 'Error setting process variable %0 for process id %1 in scope %2.'
end set_var;

procedure set_var
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_value in t_proc_var_value
, pi_sbfl_id in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set in flow_object_expressions.expr_set%type default null
, pi_scope in flow_process_variables.prov_scope%type default 0
)
is 
  l_action  varchar2(20);
begin 
  begin
      insert into flow_process_variables 
      ( prov_prcs_id
      , prov_scope
      , prov_var_name
      , prov_var_type
      , prov_var_vc2
      , prov_var_num
      , prov_var_date
      , prov_var_tstz
      , prov_var_clob
      , prov_var_json
      ) values
      ( pi_prcs_id
      , pi_scope
      , pi_var_value.var_name
      , pi_var_value.var_type
      , pi_var_value.var_vc2
      , pi_var_value.var_num
      , pi_var_value.var_date
      , pi_var_value.var_tstz
      , pi_var_value.var_clob
      , pi_var_value.var_json
      );
  exception
    when dup_val_on_index then
      update flow_process_variables prov 
         set prov.prov_var_type          = pi_var_value.var_type
           , prov.prov_var_vc2           = pi_var_value.var_vc2
           , prov.prov_var_num           = pi_var_value.var_num
           , prov.prov_var_date          = pi_var_value.var_date
           , prov.prov_var_clob          = pi_var_value.var_clob
           , prov.prov_var_tstz          = pi_var_value.var_tstz
       where prov.prov_prcs_id           = pi_prcs_id
         and prov.prov_scope             = pi_scope
         and upper(prov.prov_var_name)   = upper(pi_var_value.var_name)
      ;
    when others then
      l_action := 'var-set-error';
      raise;
  end;
  flow_logging.log_variable_event
  ( p_process_id        => pi_prcs_id
  , p_scope             => pi_scope
  , p_var_name          => pi_var_value.var_name
  , p_objt_bpmn_id      => pi_objt_bpmn_id
  , p_subflow_id        => pi_sbfl_id
  , p_expr_set          => pi_expr_set
  , p_var_type          => pi_var_value.var_type 
  , p_var_vc2           => pi_var_value.var_vc2
  , p_var_num           => pi_var_value.var_num
  , p_var_date          => pi_var_value.var_date
  , p_var_clob          => pi_var_value.var_clob
  , p_var_tstz          => pi_var_value.var_tstz
  , p_var_json          => pi_var_value.var_json
  );
exception
  when others then
    flow_errors.handle_instance_error
    ( pi_prcs_id        => pi_prcs_id
    , pi_sbfl_id        => pi_sbfl_id
    , pi_message_key    => l_action         
    , p0 => pi_var_value.var_name
    , p1 => pi_prcs_id
    , p2 => pi_scope
    );
    -- $F4AMESSAGE 'var-set-error' || 'Error setting process variable %0 for process id %1 in scope %2.'
end set_var;

-- getters return

function get_var_vc2
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_vc2%type
is 
   po_vc2_value  flow_process_variables.prov_var_vc2%type;
begin 
   select prov.prov_var_vc2
     into po_vc2_value
     from flow_process_variables prov
    where prov.prov_prcs_id         = pi_prcs_id
      and prov.prov_scope           = pi_scope
      and upper(prov.prov_var_name) = upper(pi_var_name)
        ;
   return po_vc2_value;
exception
  when no_data_found then
    if pi_exception_on_null then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_message_key    => 'var-get-error'      
      , p0 => pi_var_name
      , p1 => pi_prcs_id
      , p2 => pi_scope
      );
    -- $F4AMESSAGE 'var-get-error' || 'Error getting process variable %0 for process id %1 with scope %2.'
      raise;
    else
      return null;
    end if;
end get_var_vc2;

function get_var_num
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_num%type
is 
   po_num_value  flow_process_variables.prov_var_num%type;
begin 
   select prov.prov_var_num
     into po_num_value
     from flow_process_variables prov
    where prov.prov_prcs_id         = pi_prcs_id
      and prov.prov_scope           = pi_scope
      and upper(prov.prov_var_name) = upper(pi_var_name)
        ;
   return po_num_value;
exception
  when no_data_found then
    if pi_exception_on_null then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_message_key    => 'var-get-error'      
      , p0 => pi_var_name
      , p1 => pi_prcs_id
      , p2 => pi_scope
      );
      -- $F4AMESSAGE 'var-get-error' || 'Error getting process variable %0 for process id %1 with scope %2.'
      raise;
    else
      return null;
    end if;
end get_var_num;

function get_var_date
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_date%type
is 
   po_date_value  flow_process_variables.prov_var_date%type;
begin 
   select prov.prov_var_date
     into po_date_value
     from flow_process_variables prov
    where prov.prov_prcs_id         = pi_prcs_id
      and prov.prov_scope           = pi_scope
      and upper(prov.prov_var_name) = upper(pi_var_name)
        ;
   return po_date_value;
exception
  when no_data_found then
    if pi_exception_on_null then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_message_key    => 'var-get-error'      
      , p0 => pi_var_name
      , p1 => pi_prcs_id
      , p2 => pi_scope
      );
      -- $F4AMESSAGE 'var-get-error' || 'Error getting process variable %0 for process id %1 with scope %2.'
      raise;
    else
      return null;
    end if;
end get_var_date;

function get_var_clob
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_clob%type
is 
   po_clob_value  flow_process_variables.prov_var_clob%type;
begin 
   select prov.prov_var_clob
     into po_clob_value
     from flow_process_variables prov
    where prov.prov_prcs_id         = pi_prcs_id
      and prov.prov_scope           = pi_scope
      and upper(prov.prov_var_name) = upper(pi_var_name)
        ;
   return po_clob_value;
exception
  when no_data_found then
    if pi_exception_on_null then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_message_key    => 'var-get-error'      
      , p0 => pi_var_name
      , p1 => pi_prcs_id
      , p2 => pi_scope
      );
      -- $F4AMESSAGE 'var-get-error' || 'Error getting process variable %0 for process id %1 with scope %2.'
      raise;
    else
      return null;
    end if;
end get_var_clob;

function get_var_tstz
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_tstz%type
is 
   po_tstz_value  flow_process_variables.prov_var_tstz%type;
begin 
   select prov.prov_var_tstz
     into po_tstz_value
     from flow_process_variables prov
    where prov.prov_prcs_id         = pi_prcs_id
      and prov.prov_scope           = pi_scope
      and upper(prov.prov_var_name) = upper(pi_var_name)
        ;
   return po_tstz_value;
exception
  when no_data_found then
    if pi_exception_on_null then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_message_key    => 'var-get-error'      
      , p0 => pi_var_name
      , p1 => pi_prcs_id
      , p2 => pi_scope
      );
      -- $F4AMESSAGE 'var-get-error' || 'Error getting process variable %0 for process id %1 with scope %2.'
      raise;
    else
      return null;
    end if;
end get_var_tstz;

function get_var_json
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_json%type
is 
   po_json_value  flow_process_variables.prov_var_json%type;
begin 
   select prov.prov_var_json
     into po_json_value
     from flow_process_variables prov
    where prov.prov_prcs_id         = pi_prcs_id
      and prov.prov_scope           = pi_scope
      and upper(prov.prov_var_name) = upper(pi_var_name)
        ;
   return po_json_value;
exception
  when no_data_found then
    if pi_exception_on_null then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_message_key    => 'var-get-error'      
      , p0 => pi_var_name
      , p1 => pi_prcs_id
      , p2 => pi_scope
      );
      -- $F4AMESSAGE 'var-get-error' || 'Error getting process variable %0 for process id %1 with scope %2.'
      raise;
    else
      return null;
    end if;
end get_var_json;

function get_var_json_element
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return sys.json_element_t
is 
   l_json_value   flow_process_variables.prov_var_json%type;
begin 
   l_json_value := get_var_json ( pi_prcs_id            => pi_prcs_id
                                , pi_var_name           => pi_var_name
                                , pi_scope              => pi_scope
                                , pi_exception_on_null  => pi_exception_on_null
                                );
   return sys.json_element_t.parse(l_json_value);
end get_var_json_element;

function get_var_value
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return t_proc_var_value
is 
   l_value_rec  t_proc_var_value;
begin 
   select prov.prov_var_name
        , prov.prov_var_type
        , prov.prov_var_vc2
        , prov.prov_var_num
        , prov.prov_var_date
        , prov.prov_var_clob
        , prov.prov_var_tstz
        , prov.prov_var_json
     into l_value_rec
     from flow_process_variables prov
    where prov.prov_prcs_id         = pi_prcs_id
      and prov.prov_scope           = pi_scope
      and upper(prov.prov_var_name) = upper(pi_var_name)
        ;
   return l_value_rec;
exception
  when no_data_found then
    if pi_exception_on_null then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_message_key    => 'var-get-error'      
      , p0 => pi_var_name
      , p1 => pi_prcs_id
      , p2 => pi_scope
      );
      -- $F4AMESSAGE 'var-get-error' || 'Error getting process variable %0 for process id %1 with scope %2.'
      raise;
    else
      return null;
    end if;
end get_var_value;

-- get type of a variable

function get_var_type
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_type%type
is 
   l_var_type  flow_process_variables.prov_var_clob%type;
begin 
   select prov.prov_var_type
     into l_var_type
     from flow_process_variables prov
    where prov.prov_prcs_id           = pi_prcs_id
      and prov.prov_scope             = pi_scope
      and upper(prov.prov_var_name)   = upper(pi_var_name)
        ;
   return l_var_type;
exception
  when no_data_found then
    if pi_exception_on_null then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_message_key    => 'var-get-error'      
      , p0 => pi_var_name
      , p1 => pi_prcs_id
      , p2 => pi_scope
      );
      -- $F4AMESSAGE 'var-get-error' || 'Error getting process variable %0 for process id %1 with scope %2.'
      raise;
    else
      return null;
    end if;
end get_var_type;

-- delete a variable

procedure delete_var 
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
)
is
  l_var_type   flow_process_variables.prov_var_type%type;
begin 
  select prov_var_type
    into l_var_type
    from flow_process_variables prov
   where prov.prov_prcs_id          = pi_prcs_id
     and prov.prov_scope            = pi_scope
     and upper(prov.prov_var_name)  = upper(pi_var_name)
     for update wait 2;

  delete 
    from flow_process_variables prov
   where prov.prov_prcs_id          = pi_prcs_id
     and prov.prov_scope            = pi_scope
     and upper(prov.prov_var_name)  = upper(pi_var_name)
  ;
  flow_logging.log_variable_event
  ( p_process_id        => pi_prcs_id
  , p_scope             => pi_scope               
  , p_var_name          => pi_var_name
  , p_var_type          => l_var_type
  );
exception
  when no_data_found then
      flow_errors.handle_instance_error
      ( pi_prcs_id        => pi_prcs_id
      , pi_message_key    => 'var-delete-error'        
      , p0 => pi_var_name
      , p1 => pi_prcs_id
      , p2 => pi_scope
      );
      -- $F4AMESSAGE 'var-delete-error' || 'Error deleting process variable %0 for process id %1 with scope %2.'
  when lock_timeout then
    flow_errors.handle_instance_error
    ( pi_prcs_id        => pi_prcs_id
    , pi_message_key    => 'var-lock-error'       
    , p0 => pi_var_name
    , p1 => pi_prcs_id
    , p2 => pi_scope
    );
    -- $F4AMESSAGE 'var-lock-error' || 'Error locking process variable %0 for process id %1.'
end delete_var;

-- special cases / built-in standard variables

  procedure set_business_ref
  ( pi_prcs_id in flow_processes.prcs_id%type
  , pi_vc2_value in flow_process_variables.prov_var_vc2%type
  , pi_scope in flow_subflows.sbfl_scope%type default 0
  , pi_sbfl_id in flow_subflows.sbfl_id%type default null
  , pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
  , pi_expr_set in flow_object_expressions.expr_set%type default null
  )
  is
  begin
    flow_proc_vars_int.set_var
    ( pi_prcs_id      => pi_prcs_id
    , pi_scope        => pi_scope 
    , pi_var_name     => flow_constants_pkg.gc_prov_builtin_business_ref
    , pi_vc2_value    => pi_vc2_value
    , pi_sbfl_id      => pi_sbfl_id
    , pi_objt_bpmn_id => pi_objt_bpmn_id
    , pi_expr_set     => pi_expr_set
    );
  end set_business_ref;

  function get_business_ref
  ( pi_prcs_id in flow_processes.prcs_id%type
  , pi_scope   in flow_subflows.sbfl_scope%type default 0
  )
  return flow_process_variables.prov_var_vc2%type
  is 
  begin
    return get_var_vc2 
           ( pi_prcs_id  => pi_prcs_id
           , pi_var_name => flow_constants_pkg.gc_prov_builtin_business_ref
           , pi_scope    => pi_scope
           );
  end get_business_ref;

function lock_var 
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_scope      in flow_process_variables.prov_scope%type default 0
) return boolean
is
  l_is_locked   boolean;
  l_prcs_id     flow_processes.prcs_id%type;
begin
  select prov_prcs_id
    into l_prcs_id
    from flow_process_variables
   where prov_prcs_id  = pi_prcs_id
     and upper(prov_var_name)  = upper(pi_var_name)
     and prov_scope    = pi_scope
  for update of prov_var_type wait 2;
  return true;
exception
  when  others then
    flow_errors.handle_instance_error
    ( pi_prcs_id        => pi_prcs_id
    , pi_message_key    => 'var-lock-error'       
    , p0 => pi_var_name
    , p1 => pi_prcs_id
    , p2 => pi_scope
    );
    -- $F4AMESSAGE 'var-lock-error' || 'Error locking process variable %0 for process id %1.'
    return false;
end lock_var;

  procedure set_vars_from_json_object
  ( pi_prcs_id      in  flow_processes.prcs_id%type
  , pi_sbfl_id      in  flow_subflows.sbfl_id%type default null
  , pi_scope        in  flow_subflows.sbfl_scope%type default 0
  , pi_json         in  sys.json_object_t
  , pi_objt_bpmn_id in  flow_objects.objt_bpmn_id%type default null
  )
  is
    l_key               varchar2(4000);
    l_keys              json_key_list;
    l_element_type      varchar2(50);
    l_var               t_proc_var_value;
  begin
    l_keys := pi_json.get_keys;

    for i in 1..l_keys.count loop
      l_var             := t_proc_var_value();

      l_var.var_name     := l_keys(i);

      l_element_type := pi_json.get_type(l_keys(i));

      apex_debug.info
      ( p_message => 'Creating proc var name %0 Json type %1'
      , p0        => l_var.var_name
      , p1        => l_element_type
      );

      case l_element_type
      when 'SCALAR' then 
        case 
        when pi_json.get(l_keys(i)).is_string then
          l_var.var_type  := flow_constants_pkg.gc_prov_var_type_varchar2;
          l_var.var_vc2   := pi_json.get_string(l_keys(i));
        when pi_json.get(l_keys(i)).is_number then
          l_var.var_type  := flow_constants_pkg.gc_prov_var_type_number;
          l_var.var_num   := pi_json.get_number(l_keys(i));      
        when pi_json.get(l_keys(i)).is_date then
          l_var.var_type  := flow_constants_pkg.gc_prov_var_type_date;
          l_var.var_date  := pi_json.get_date(l_keys(i));  
        when pi_json.get(l_keys(i)).is_timestamp then
          l_var.var_type  := flow_constants_pkg.gc_prov_var_type_tstz;
          l_var.var_tstz  := pi_json.get_timestamp(l_keys(i));  
        when  pi_json.get(l_keys(i)).is_null then
          apex_debug.info (p_message => 'Element name %0 is null - not creating proc var', p0 => l_var.var_name);
          continue;
        end case;
      when 'OBJECT' then
          l_var.var_type  := flow_constants_pkg.gc_prov_var_type_json;
          l_var.var_json  := pi_json.get_object(l_keys(i)).to_clob;
      when 'ARRAY' then
          l_var.var_type  := flow_constants_pkg.gc_prov_var_type_json;
          l_var.var_json   := pi_json.get_array(l_keys(i)).to_clob;
      end case;

      apex_debug.info
      ( p_message => 'Creating proc var name %0 Proc var type %1'
      , p0        => l_var.var_name
      , p1        => l_var.var_type
      );
      
      set_var 
      ( pi_prcs_id      => pi_prcs_id
      , pi_var_value    => l_var
      , pi_sbfl_id      => pi_sbfl_id
      , pi_objt_bpmn_id => pi_objt_bpmn_id
      , pi_expr_set     => 'Iteration '|| to_char(i,'9999')
      , pi_scope        => pi_scope
      );
    end loop;
  end set_vars_from_json_object;

-- group delete for all vars in a process (used at process deletion, process reset)

  procedure delete_all_for_process
  ( pi_prcs_id in flow_processes.prcs_id%type
  , pi_retain_builtins in boolean default false
  )
  is
  begin
    if pi_retain_builtins then 
      delete
        from flow_process_variables prov
       where prov.prov_prcs_id = pi_prcs_id
         and prov.prov_var_name not in ( flow_constants_pkg.gc_prov_builtin_business_ref )
      ;
    else
      delete
        from flow_process_variables prov
       where prov.prov_prcs_id = pi_prcs_id
      ;
    end if;
  end delete_all_for_process;

  procedure do_substitution
  (
    pi_prcs_id  in flow_processes.prcs_id%type
  , pi_sbfl_id  in flow_subflows.sbfl_id%type
  , pi_scope    in flow_subflows.sbfl_scope%type
  , pi_step_key in flow_subflows.sbfl_step_key%type default null
  , pio_string  in out nocopy varchar2
  )
  as
    l_f4a_substitutions apex_t_varchar2;
    l_replacement_value flow_types_pkg.t_bpmn_attribute_vc2;
  
    function get_replacement_pattern
    (
      pi_substitution_variable in varchar2
    ) return varchar2
    as
    begin
      return
        flow_constants_pkg.gc_substitution_prefix || flow_constants_pkg.gc_substitution_flow_identifier || 
        pi_substitution_variable || flow_constants_pkg.gc_substitution_postfix
      ;
    end get_replacement_pattern;
  begin
    l_f4a_substitutions :=
      apex_string.grep
      (
        p_str           => pio_string
      , p_pattern       => flow_constants_pkg.gc_substitution_pattern
      , p_modifier      => 'i'
      , p_subexpression => '1'
      )
    ;
    if l_f4a_substitutions is not null then
      for i in 1..l_f4a_substitutions.count
      loop
        case upper(l_f4a_substitutions(i))
          when flow_constants_pkg.gc_substitution_process_id then
            pio_string := replace( pio_string, get_replacement_pattern( l_f4a_substitutions(i) ), pi_prcs_id );
          when flow_constants_pkg.gc_substitution_subflow_id then
            pio_string := replace( pio_string, get_replacement_pattern( l_f4a_substitutions(i) ), pi_sbfl_id );
          when flow_constants_pkg.gc_substitution_step_key then
            pio_string := replace( pio_string, get_replacement_pattern( l_f4a_substitutions(i) ), pi_step_key );
          when flow_constants_pkg.gc_substitution_scope then
            pio_string := replace( pio_string, get_replacement_pattern( l_f4a_substitutions(i) ), pi_scope );
          when flow_constants_pkg.gc_substitution_process_priority then
            pio_string := replace ( pio_string
                                  , get_replacement_pattern( l_f4a_substitutions(i) )
                                  , flow_instances.priority (p_process_id => pi_prcs_id)
                                  );
          else
            -- own implementation of get_vc_var
            -- Reason:
            -- The general implementation immediately adds to APEX error stack
            begin
              select prov.prov_var_vc2
                into l_replacement_value
                from flow_process_variables prov
               where prov.prov_prcs_id          = pi_prcs_id
                 and prov.prov_scope            = pi_scope
                 and upper(prov.prov_var_name)  = upper(l_f4a_substitutions(i))
              ;
              pio_string := replace( pio_string, get_replacement_pattern( l_f4a_substitutions(i) ), l_replacement_value );
            exception
              when no_data_found then
                -- no data found will be ignored
                -- do like APEX and leave original in place
                null;
            end;
        end case;
      end loop;
    end if;
  end do_substitution;

  procedure do_substitution
  (
    pi_prcs_id  in flow_processes.prcs_id%type
  , pi_sbfl_id  in flow_subflows.sbfl_id%type default null
  , pi_scope    in flow_subflows.sbfl_scope%type
  , pi_step_key in flow_subflows.sbfl_step_key%type default null
  , pio_string  in out nocopy clob
  )
  as
    l_f4a_substitutions apex_t_varchar2;
    l_replacement_value flow_types_pkg.t_bpmn_attribute_vc2;
  
    function get_replacement_pattern
    (
      pi_substitution_variable in varchar2
    ) return varchar2
    as
    begin
      return
        flow_constants_pkg.gc_substitution_prefix || flow_constants_pkg.gc_substitution_flow_identifier || 
        pi_substitution_variable || flow_constants_pkg.gc_substitution_postfix
      ;
    end get_replacement_pattern;
  begin
    l_f4a_substitutions :=
      apex_string.grep
      (
        p_str           => pio_string
      , p_pattern       => flow_constants_pkg.gc_substitution_pattern
      , p_modifier      => 'i'
      , p_subexpression => '1'
      )
    ;
    if l_f4a_substitutions is not null then
      for i in 1..l_f4a_substitutions.count
      loop
        case upper(l_f4a_substitutions(i))
          when flow_constants_pkg.gc_substitution_process_id then
            pio_string := replace( pio_string, get_replacement_pattern( l_f4a_substitutions(i) ), pi_prcs_id );
          when flow_constants_pkg.gc_substitution_subflow_id then
            pio_string := replace( pio_string, get_replacement_pattern( l_f4a_substitutions(i) ), pi_sbfl_id );
          when flow_constants_pkg.gc_substitution_step_key then
            pio_string := replace( pio_string, get_replacement_pattern( l_f4a_substitutions(i) ), pi_step_key );
          when flow_constants_pkg.gc_substitution_scope then
            pio_string := replace( pio_string, get_replacement_pattern( l_f4a_substitutions(i) ), pi_scope );
          when flow_constants_pkg.gc_substitution_process_priority then
            pio_string := replace ( pio_string
                                  , get_replacement_pattern( l_f4a_substitutions(i) )
                                  , flow_instances.priority (p_process_id => pi_prcs_id)
                                  );
          else
            l_replacement_value :=
              get_var_as_vc2
              (
                pi_prcs_id           => pi_prcs_id
              , pi_var_name          => l_f4a_substitutions(i)
              , pi_scope             => pi_scope
              , pi_exception_on_null => false
              );
            if l_replacement_value is not null then
              pio_string := replace( pio_string, get_replacement_pattern( l_f4a_substitutions(i) ), l_replacement_value );
            end if;
        end case;
      end loop;
    end if;
  end do_substitution;

  function get_var_as_parameter
  (
    pi_prcs_id            in flow_process_variables.prov_prcs_id%type
  , pi_var_name           in flow_process_variables.prov_var_name%type
  , pi_scope              in flow_process_variables.prov_scope%type
  , pi_exception_on_null  in boolean default true
  ) return apex_exec.t_parameter 
  is 
    l_parameter          apex_exec.t_parameter := apex_exec.t_parameter();
  begin
    begin
      select case prov.prov_var_type
               when flow_constants_pkg.gc_prov_var_type_varchar2 then apex_exec.c_data_type_varchar2
               when flow_constants_pkg.gc_prov_var_type_number   then apex_exec.c_data_type_number
               when flow_constants_pkg.gc_prov_var_type_date     then apex_exec.c_data_type_date
               when flow_constants_pkg.gc_prov_var_type_tstz     then apex_exec.c_data_type_timestamp_tz
               when flow_constants_pkg.gc_prov_var_type_clob     then apex_exec.c_data_type_clob
               when flow_constants_pkg.gc_prov_var_type_json     then apex_exec.c_data_type_json
               else 1
             end as data_type
           , prov.prov_var_vc2
           , prov.prov_var_num
           , prov.prov_var_date
           , prov.prov_var_tstz
           , case prov.prov_var_type
               when flow_constants_pkg.gc_prov_var_type_clob     then prov.prov_var_clob
               when flow_constants_pkg.gc_prov_var_type_json     then prov.prov_var_json
               else null
             end 
           , upper(prov.prov_var_name)
        into l_parameter.data_type
           , l_parameter.value.varchar2_value
           , l_parameter.value.number_value
           , l_parameter.value.date_value
           , l_parameter.value.timestamp_tz_value
           , l_parameter.value.clob_value
           , l_parameter.name
        from flow_process_variables prov
       where prov.prov_prcs_id    = pi_prcs_id
         and prov.prov_scope      = pi_scope
         and upper(prov_var_name) = upper(pi_var_name)
      ;
    exception
      when no_data_found then
        if pi_exception_on_null then
          flow_errors.handle_instance_error
          ( 
            pi_prcs_id     => pi_prcs_id
          , pi_message_key => 'var-get-error'      
          , p0             => pi_var_name
          , p1             => pi_prcs_id
          , p2             => pi_scope
          );
        end if;
    end;
    return l_parameter;
  end get_var_as_parameter;

  function get_var_as_vc2
  (
    pi_prcs_id           in flow_process_variables.prov_prcs_id%type
  , pi_var_name          in flow_process_variables.prov_var_name%type
  , pi_scope             in flow_process_variables.prov_scope%type
  , pi_exception_on_null in boolean default true
  ) return varchar2
  as
    l_return flow_process_variables.prov_var_vc2%type;
  begin
    select case prov.prov_var_type
             when flow_constants_pkg.gc_prov_var_type_varchar2 then prov.prov_var_vc2
             when flow_constants_pkg.gc_prov_var_type_number   then to_char(prov.prov_var_num)
             when flow_constants_pkg.gc_prov_var_type_date     then to_char(prov.prov_var_date, flow_constants_pkg.gc_prov_default_date_format)
             when flow_constants_pkg.gc_prov_var_type_tstz     then to_char(prov.prov_var_tstz, flow_constants_pkg.gc_prov_default_tstz_format)
             when flow_constants_pkg.gc_prov_var_type_clob     then sys.dbms_lob.substr(prov.prov_var_clob, 4000, 1)
             when flow_constants_pkg.gc_prov_var_type_json     then sys.dbms_lob.substr(prov.prov_var_json, 4000, 1)
             else null
           end as prov_var_value
      into l_return
      from flow_process_variables prov
     where prov.prov_prcs_id    = pi_prcs_id
       and prov.prov_scope      = pi_scope
       and upper(prov_var_name) = upper(pi_var_name)
    ;

    return l_return;
  exception
    when no_data_found then
      if pi_exception_on_null then
        flow_errors.handle_instance_error
        ( 
          pi_prcs_id     => pi_prcs_id
        , pi_message_key => 'var-get-error'      
        , p0             => pi_var_name
        , p1             => pi_prcs_id
        , p2             => pi_scope
        );
      else
        return null;
      end if;
  end get_var_as_vc2;

  function get_bind_list
  (
    pi_expr in clob
  , pi_prcs_id  in  flow_processes.prcs_id%type
  , pi_sbfl_id  in  flow_subflows.sbfl_id%type
  , pi_scope    in  flow_subflows.sbfl_scope%type
  , pi_step_key in  flow_subflows.sbfl_step_key%type default null
  ) return apex_plugin_util.t_bind_list
  is
    l_bind                  apex_plugin_util.t_bind;
    l_bind_list             apex_plugin_util.t_bind_list;
    l_var_list              apex_t_varchar2 := apex_t_varchar2();
    l_indx                  pls_integer;
  begin
    l_bind_list := apex_plugin_util.c_empty_bind_list;
    l_var_list  := apex_string.grep 
                ( p_str => pi_expr
                , p_pattern =>  flow_constants_pkg.gc_bind_pattern
                , p_modifier => 'i'
                , p_subexpression => '1'
                );
    if l_var_list is not null then
      l_indx := l_var_list.first;
      -- create bind list and get bind values
      apex_debug.info('Expression : ' ||pi_expr|| ' Contains Bind Tokens : '|| apex_string.join(l_var_list, ':'));
      while l_indx is not null 
      loop
        l_bind.name  := flow_constants_pkg.gc_substitution_flow_identifier || l_var_list(l_indx);
        case upper(l_var_list(l_indx))
          when flow_constants_pkg.gc_substitution_process_id then
            l_bind.value := pi_prcs_id;
          when flow_constants_pkg.gc_substitution_subflow_id then
            l_bind.value := pi_sbfl_id;
          when flow_constants_pkg.gc_substitution_scope then
            l_bind.value := pi_scope;   
          when flow_constants_pkg.gc_substitution_step_key then
            l_bind.value := pi_step_key;
          when flow_constants_pkg.gc_substitution_process_priority then
            l_bind.value := flow_instances.priority (p_process_id => pi_prcs_id);   
          else  
            l_bind.value := get_var_as_vc2
                          ( pi_prcs_id            => pi_prcs_id
                          , pi_var_name           => l_var_list(l_indx)
                          , pi_scope              => pi_scope
                          , pi_exception_on_null  => false
                          );
          end case;

        apex_debug.info (p_message => 'bind variables found : %0 value : %1 scope : %2 '
          , p0 => l_bind.name
          , p1 => l_bind.value
          , p2 => pi_scope
          );                              
        l_bind_list(l_indx) := l_bind;
        l_indx := l_var_list.next (l_indx);
      end loop; 
    end if;
    return l_bind_list;
  end get_bind_list; 

  function get_parameter_list
  (
    pi_expr     in  varchar2
  , pi_prcs_id  in  flow_processes.prcs_id%type
  , pi_sbfl_id  in  flow_subflows.sbfl_id%type
  , pi_scope    in  flow_subflows.sbfl_scope%type
  , pi_step_key in  flow_subflows.sbfl_step_key%type default null
  , pi_state_params   in  apex_exec.t_parameters default apex_exec.c_empty_parameters
  ) return apex_exec.t_parameters
  is
    l_parameter             apex_exec.t_parameter;
    l_parameters            apex_exec.t_parameters;
    l_var_list              apex_t_varchar2 := apex_t_varchar2();
    l_indx                  pls_integer;
    l_bind_name             apex_exec.t_column_name;

    function check_state_params
    ( pi_state_params  in  apex_exec.t_parameters default apex_exec.c_empty_parameters
    , pi_var           in  varchar2    
    ) return apex_exec.t_parameter
    is 
      l_value     apex_exec.t_parameter;
    begin
      for i in pi_state_params.first..pi_state_params.last loop
        if upper(pi_var) = pi_state_params(i).name then
          apex_debug.message ('Found State Param %0', p0=> pi_var);
          return pi_state_params(i);
        end if;
      end loop;
      return null;
    end check_state_params;

  begin
    l_parameters := apex_exec.t_parameters();
    apex_debug.info('t_parameters initialised');
    l_var_list  := apex_string.grep 
                ( p_str => pi_expr
                , p_pattern =>  flow_constants_pkg.gc_bind_pattern
                , p_modifier => 'i'
                , p_subexpression => '1'
                );
    if l_var_list is not null then
      l_indx := l_var_list.first;
      -- create bind list and get bind values
      apex_debug.info('Expression : ' ||pi_expr|| ' Contains Bind Tokens : '|| apex_string.join(l_var_list, ':'));
      while l_indx is not null 
      loop
        l_parameter.name  := flow_constants_pkg.gc_substitution_flow_identifier || l_var_list(l_indx);
        l_bind_name := upper(l_var_list(l_indx));
        case 
          when l_bind_name = flow_constants_pkg.gc_substitution_process_id then
            l_parameter.value.number_value  := pi_prcs_id;
            l_parameter.data_type           := apex_exec.c_data_type_number;
          when l_bind_name = flow_constants_pkg.gc_substitution_subflow_id then
            l_parameter.value.number_value  := pi_sbfl_id;
            l_parameter.data_type           := apex_exec.c_data_type_number;
          when l_bind_name = flow_constants_pkg.gc_substitution_scope then
            l_parameter.value.number_value  := pi_scope;
            l_parameter.data_type           := apex_exec.c_data_type_number; 
          when l_bind_name = flow_constants_pkg.gc_substitution_step_key then
            l_parameter.value.varchar2_value:= pi_step_key;
            l_parameter.data_type           := apex_exec.c_data_type_varchar2;               
          when l_bind_name = flow_constants_pkg.gc_substitution_process_priority then
            l_parameter.value.number_value  := flow_instances.priority (p_process_id => pi_prcs_id);
            l_parameter.data_type           := apex_exec.c_data_type_number;   
          when l_bind_name  in ( flow_constants_pkg.gc_substitution_loop_counter 
                               , flow_constants_pkg.gc_substitution_total_instances
                               , flow_constants_pkg.gc_substitution_active_instances
                               , flow_constants_pkg.gc_substitution_completed_instances
                               , flow_constants_pkg.gc_substitution_terminated_instances ) then
            l_parameter := check_state_params ( pi_state_params => pi_state_params
                                              , pi_var => upper(l_var_list(l_indx)));  
            l_parameter.name := flow_constants_pkg.gc_substitution_flow_identifier||l_parameter.name;                            
          else  
            l_parameter := get_var_as_parameter
                          ( pi_prcs_id            => pi_prcs_id
                          , pi_var_name           => l_var_list(l_indx) 
                          , pi_scope              => pi_scope
                          , pi_exception_on_null  => false
                          );
            l_parameter.name := flow_constants_pkg.gc_substitution_flow_identifier||l_parameter.name;
          end case;

        apex_debug.info (p_message => 'bind variables found : %0 scope : %5 data type: %2 numvalue : %1  dateval : %3 vc2val : %4'
          , p0 => l_parameter.name
          , p1 => to_char(l_parameter.value.number_value)
          , p2 => l_parameter.data_type
          , p3 => to_char(l_parameter.value.date_value, flow_constants_pkg.gc_prov_default_date_format)
          , p4 => l_parameter.value.varchar2_value
          , p5 => pi_scope
          );                              
        l_parameters(l_indx) := l_parameter;
        l_indx := l_var_list.next (l_indx);
      end loop; 
    else
      apex_debug.info('Parameter list is empty');
    end if;
    return l_parameters;
  end get_parameter_list; 

  function get_vars_as_json_object
  ( pi_prcs_id   in flow_processes.prcs_id%type
  , pi_scope     in flow_subflows.sbfl_scope%type
  , pi_var_names in apex_t_varchar2
  ) return sys.json_object_t
  is
    l_var_value  t_proc_var_value;
    l_var_obj    sys.json_object_t;
  begin
    apex_debug.enter ( 'get_vars_as_json_object'
    ,'pi_prcs_id', pi_prcs_id
    ,'pi_scope', pi_scope
    ,'pi_var_names count', pi_var_names.count
    );

    l_var_obj := new sys.json_object_t;
    if pi_var_names.count > 0 then 
      for i in pi_var_names.first..pi_var_names.last Loop
        apex_debug.message ('Var name %0', p0 => pi_var_names(i));
        l_var_value := get_var_value  ( pi_prcs_id   => pi_prcs_id
                                      , pi_var_name  => pi_var_names(i)
                                      , pi_scope     => pi_scope
                                      );
        apex_debug.message ('Var type: %0 vc2: %1 num: %2', 
        p0 => l_var_value.var_type, p1 => l_var_value.var_vc2, p2 => l_var_value.var_num
        );
        case l_var_value.var_type
        when flow_constants_pkg.gc_prov_var_type_varchar2 then
          l_var_obj.put(l_var_value.var_name,l_var_value.var_vc2);
        when flow_constants_pkg.gc_prov_var_type_date then
          l_var_obj.put(l_var_value.var_name,l_var_value.var_date);
        when flow_constants_pkg.gc_prov_var_type_number then
          l_var_obj.put(l_var_value.var_name,l_var_value.var_num);
        when flow_constants_pkg.gc_prov_var_type_tstz then
          l_var_obj.put(l_var_value.var_name,cast( l_var_value.var_tstz as timestamp));
        when flow_constants_pkg.gc_prov_var_type_json then
          l_var_obj.put(l_var_value.var_name,l_var_value.var_json);
        when flow_constants_pkg.gc_prov_var_type_clob then
          l_var_obj.put(l_var_value.var_name,l_var_value.var_clob);
        else
          l_var_obj.put_null(pi_var_names(i));
        end case;
      end loop;
    end if;
    return l_var_obj;
  end get_vars_as_json_object;

  function get_vars_as_json_object
  ( pi_prcs_id   in flow_processes.prcs_id%type
  , pi_scope     in flow_subflows.sbfl_scope%type
  , pi_var_list  in flow_types_pkg.t_bpmn_attribute_vc2
  ) return sys.json_object_t
  is
    l_var_list   apex_t_varchar2;
  begin
    apex_debug.enter ( 'get_vars_as_json_object'
    ,'pi_prcs_id', pi_prcs_id
    ,'pi_scope', pi_scope
    ,'pi_var_list', pi_var_list
    );
    -- split var list
    l_var_list := apex_string.split ( p_str => pi_var_list, p_sep => ':');

    -- call overloaded version
    return get_vars_as_json_object 
           ( pi_prcs_id   => pi_prcs_id
           , pi_scope     => pi_scope  
           , pi_var_names => l_var_list
           );
  end get_vars_as_json_object;

end flow_proc_vars_int;
/

create or replace package body flow_process_vars as
/* 
-- Flows for APEX - flow_process_vars.pkb
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright MT AG, 2020-2022.
-- (c) Copyright Flowquest Consulting Limited, 2020-2024.
-- (c) Copyright Insum Solutions 2020-2024.
--
-- Created september-2020  Richard Allen (Flowquest) 
-- Edited  April 2022 - Richard Allen (Oracle)
-- Edited 24-May-2024 - Richard Allen (Flowquest Consulting Limited)
-- Edited  18-Sep-2024 - Louis Moreaux (Insum Solutions)
--
*/
  lock_timeout exception;
  pragma exception_init (lock_timeout, -3006);



-- Signature 1a - set varchar2 process variable with known or default scope

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_vc2_value  in flow_process_variables.prov_var_vc2%type
, pi_scope      in flow_process_variables.prov_scope%type default 0
)
is 
  l_current     flow_subflows.sbfl_current%type;
  e_bad_scope   exception;
begin
  -- if scope is not 0, validate
  if pi_scope = 0 
  or  flow_proc_vars_int.scope_is_valid (pi_prcs_id => pi_prcs_id, pi_scope => pi_scope) then
    -- call internal set_var signature 1
    flow_proc_vars_int.set_var
      ( pi_prcs_id      => pi_prcs_id
      , pi_var_name     => pi_var_name
      , pi_vc2_value    => pi_vc2_value
      , pi_scope        => pi_scope
      );
  else
    raise e_bad_scope;
  end if;
exception
  when e_bad_scope then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_message_key => 'var-bad-scope'
      , p0 => pi_scope
      , p1 => pi_var_name 
      );
      -- $F4AMESSAGE 'var-bad-scope' || 'Invalid scope (%0) supplied for process variable %1.'  
end set_var;

-- signature 1b - set varchar2 process variable using subflow_id for scope

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_vc2_value  in flow_process_variables.prov_var_vc2%type
, pi_sbfl_id    in flow_subflows.sbfl_id%type 
)
is 
  l_scope       flow_process_variables.prov_scope%type;
  l_current     flow_subflows.sbfl_current%type;
begin
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
       , sbfl.sbfl_current
    into l_scope
       , l_current
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  -- call internal set_var signature 1
  flow_proc_vars_int.set_var
    ( pi_prcs_id      => pi_prcs_id
    , pi_var_name     => pi_var_name
    , pi_vc2_value    => pi_vc2_value
    , pi_scope        => l_scope
    , pi_sbfl_id      => pi_sbfl_id
    , pi_objt_bpmn_id => l_current
    );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_prcs_id
      , p1 => pi_sbfl_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
end set_var;

-- Signature 2a - set number process variable with known or default scope

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_num_value  in flow_process_variables.prov_var_num%type
, pi_scope      in flow_process_variables.prov_scope%type default 0
)
is 
  l_current     flow_subflows.sbfl_current%type;
  e_bad_scope   exception;
begin
  -- if scope is not 0, validate
  if pi_scope = 0 
  or  flow_proc_vars_int.scope_is_valid (pi_prcs_id => pi_prcs_id, pi_scope => pi_scope) then
    -- call internal set_var signature 2
    flow_proc_vars_int.set_var
      ( pi_prcs_id      => pi_prcs_id
      , pi_var_name     => pi_var_name
      , pi_num_value    => pi_num_value
      , pi_scope        => pi_scope
      );
  else
    raise e_bad_scope;
  end if;
exception
  when e_bad_scope then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_message_key => 'var-bad-scope'
      , p0 => pi_scope
      , p1 => pi_var_name 
      );
      -- $F4AMESSAGE 'var-bad-scope' || 'Invalid scope (%0) supplied for process variable %1.'  
end set_var;

-- signature 2b - set number process variable using subflow_id for scope

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_num_value  in flow_process_variables.prov_var_num%type
, pi_sbfl_id    in flow_subflows.sbfl_id%type 
)
is 
  l_scope       flow_process_variables.prov_scope%type;
  l_current     flow_subflows.sbfl_current%type;
begin
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
       , sbfl.sbfl_current
    into l_scope
       , l_current
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  -- call internal set_var signature 2
  flow_proc_vars_int.set_var
    ( pi_prcs_id      => pi_prcs_id
    , pi_var_name     => pi_var_name
    , pi_num_value    => pi_num_value
    , pi_scope        => l_scope
    , pi_sbfl_id      => pi_sbfl_id
    , pi_objt_bpmn_id => l_current
    );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
end set_var;

-- Signature 3a - set date process variable with known or default scope

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_date_value in flow_process_variables.prov_var_date%type
, pi_scope      in flow_process_variables.prov_scope%type default 0
)
is 
  l_current     flow_subflows.sbfl_current%type;
  e_bad_scope   exception;
begin
  if pi_scope = 0 
  or  flow_proc_vars_int.scope_is_valid (pi_prcs_id => pi_prcs_id, pi_scope => pi_scope) then
    -- call internal set_var signature 3
    flow_proc_vars_int.set_var
      ( pi_prcs_id      => pi_prcs_id
      , pi_var_name     => pi_var_name
      , pi_date_value   => pi_date_value
      , pi_scope        => pi_scope
      );
  else
    raise e_bad_scope;
  end if;
exception
  when e_bad_scope then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_message_key => 'var-bad-scope'
      , p0 => pi_scope
      , p1 => pi_var_name 
      );
      -- $F4AMESSAGE 'var-bad-scope' || 'Invalid scope (%0) supplied for process variable %1.'  
end set_var;

-- signature 3b - set date process variable using subflow_id for scope

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_date_value in flow_process_variables.prov_var_date%type
, pi_sbfl_id    in flow_subflows.sbfl_id%type 
)
is 
  l_scope       flow_process_variables.prov_scope%type;
  l_current     flow_subflows.sbfl_current%type;
begin
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
       , sbfl.sbfl_current
    into l_scope
       , l_current
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  -- call internal set_var signature 3
  flow_proc_vars_int.set_var
    ( pi_prcs_id      => pi_prcs_id
    , pi_var_name     => pi_var_name
    , pi_date_value   => pi_date_value
    , pi_scope        => l_scope
    , pi_sbfl_id      => pi_sbfl_id
    , pi_objt_bpmn_id => l_current
    );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
end set_var;

-- Signature 4a - set CLOB process variable with known or default scope

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_clob_value in flow_process_variables.prov_var_clob%type
, pi_scope      in flow_process_variables.prov_scope%type default 0
)
is 
  l_current     flow_subflows.sbfl_current%type;
  e_bad_scope   exception;
begin
  -- if scope is not 0, validate
  if pi_scope = 0 
  or  flow_proc_vars_int.scope_is_valid (pi_prcs_id => pi_prcs_id, pi_scope => pi_scope) then
    -- call internal set_var signature 4
    flow_proc_vars_int.set_var
      ( pi_prcs_id      => pi_prcs_id
      , pi_var_name     => pi_var_name
      , pi_clob_value   => pi_clob_value
      , pi_scope        => pi_scope
      );
  else
    raise e_bad_scope;
  end if;
exception
  when e_bad_scope then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_message_key => 'var-bad-scope'
      , p0 => pi_scope
      , p1 => pi_var_name 
      );
      -- $F4AMESSAGE 'var-bad-scope' || 'Invalid scope (%0) supplied for process variable %1.'  
end set_var;

-- signature 4b - set CLOB process variable using subflow_id for scope

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_clob_value  in flow_process_variables.prov_var_clob%type
, pi_sbfl_id    in flow_subflows.sbfl_id%type 
)
is 
  l_scope       flow_process_variables.prov_scope%type;
  l_current     flow_subflows.sbfl_current%type;
begin
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
       , sbfl.sbfl_current
    into l_scope
       , l_current
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  -- call internal set_var signature 4
  flow_proc_vars_int.set_var
    ( pi_prcs_id      => pi_prcs_id
    , pi_var_name     => pi_var_name
    , pi_clob_value   => pi_clob_value
    , pi_scope        => l_scope
    , pi_sbfl_id      => pi_sbfl_id
    , pi_objt_bpmn_id => l_current
    );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
end set_var;

-- Signature 5a - set timestamp process variable with known or default scope

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_tstz_value   in flow_process_variables.prov_var_tstz%type
, pi_scope      in flow_process_variables.prov_scope%type default 0
)
is 
  l_current     flow_subflows.sbfl_current%type;
  e_bad_scope   exception;
begin
  if pi_scope = 0 
  or  flow_proc_vars_int.scope_is_valid (pi_prcs_id => pi_prcs_id, pi_scope => pi_scope) then
    -- call internal set_var signature 3
    flow_proc_vars_int.set_var
      ( pi_prcs_id      => pi_prcs_id
      , pi_var_name     => pi_var_name
      , pi_tstz_value   => pi_tstz_value
      , pi_scope        => pi_scope
      );
  else
    raise e_bad_scope;
  end if;
exception
  when e_bad_scope then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_message_key => 'var-bad-scope'
      , p0 => pi_scope
      , p1 => pi_var_name 
      );
      -- $F4AMESSAGE 'var-bad-scope' || 'Invalid scope (%0) supplied for process variable %1.'  
end set_var;

-- signature 5b - set timestamp process variable using subflow_id for scope

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_tstz_value in flow_process_variables.prov_var_tstz%type
, pi_sbfl_id    in flow_subflows.sbfl_id%type 
)
is 
  l_scope       flow_process_variables.prov_scope%type;
  l_current     flow_subflows.sbfl_current%type;
begin
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
       , sbfl.sbfl_current
    into l_scope
       , l_current
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  -- call internal set_var signature 5
  flow_proc_vars_int.set_var
    ( pi_prcs_id      => pi_prcs_id
    , pi_var_name     => pi_var_name
    , pi_tstz_value   => pi_tstz_value
    , pi_scope        => l_scope
    , pi_sbfl_id      => pi_sbfl_id
    , pi_objt_bpmn_id => l_current
    );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
end set_var;

-- Signature 6a - set JSON process variable with known or default scope

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_json_value in flow_process_variables.prov_var_json%type
, pi_scope      in flow_process_variables.prov_scope%type default 0
)
is 
  l_current     flow_subflows.sbfl_current%type;
  e_bad_scope   exception;
begin
  -- if scope is not 0, validate
  if pi_scope = 0 
  or  flow_proc_vars_int.scope_is_valid (pi_prcs_id => pi_prcs_id, pi_scope => pi_scope) then
    -- call internal set_var signature 4
    flow_proc_vars_int.set_var
      ( pi_prcs_id      => pi_prcs_id
      , pi_var_name     => pi_var_name
      , pi_json_value   => pi_json_value
      , pi_scope        => pi_scope
      );
  else
    raise e_bad_scope;
  end if;
exception
  when e_bad_scope then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_message_key => 'var-bad-scope'
      , p0 => pi_scope
      , p1 => pi_var_name 
      );
      -- $F4AMESSAGE 'var-bad-scope' || 'Invalid scope (%0) supplied for process variable %1.'  
end set_var;

-- signature 6b - set JSON process variable using subflow_id for scope

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_json_value  in flow_process_variables.prov_var_json%type
, pi_sbfl_id    in flow_subflows.sbfl_id%type 
)
is 
  l_scope       flow_process_variables.prov_scope%type;
  l_current     flow_subflows.sbfl_current%type;
begin
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
       , sbfl.sbfl_current
    into l_scope
       , l_current
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  -- call internal set_var signature 4
  flow_proc_vars_int.set_var
    ( pi_prcs_id      => pi_prcs_id
    , pi_var_name     => pi_var_name
    , pi_json_value   => pi_json_value
    , pi_scope        => l_scope
    , pi_sbfl_id      => pi_sbfl_id
    , pi_objt_bpmn_id => l_current
    );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
end set_var;

-- getters return

-- get_var_vc2:  varchar2 type - signature 1 - scope (or no scope) supplied

function get_var_vc2
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_scope              in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_vc2%type
is 
begin
  return flow_proc_vars_int.get_var_vc2
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => pi_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
end get_var_vc2;

-- get_var_vc2:  varchar2 type - signature 2 - subflow_id supplied

function get_var_vc2
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_sbfl_id            in flow_subflows.sbfl_id%type
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_vc2%type
is 
  l_scope       flow_process_variables.prov_scope%type;
begin 
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
    into l_scope
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  return flow_proc_vars_int.get_var_vc2
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => l_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
    raise;
end get_var_vc2;

-- get_var_num:  number type - signature 1 - scope (or no scope) supplied

function get_var_num
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_scope              in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_num%type
is 
begin
  return flow_proc_vars_int.get_var_num
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => pi_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
end get_var_num;

-- get_var_num:  number type - signature 2 - subflow_id supplied

function get_var_num
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_sbfl_id in flow_subflows.sbfl_id%type
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_num%type
is
  l_scope       flow_process_variables.prov_scope%type;
begin 
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
    into l_scope
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  return flow_proc_vars_int.get_var_num
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => l_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
    raise;
end get_var_num;

-- get_var_date: date type - signature 1 - scope (or no scope) supplied

function get_var_date
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_scope              in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_date%type
is 
begin
  return flow_proc_vars_int.get_var_date
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => pi_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
end get_var_date;

-- get_var_date: date type - signature 2 - subflow_id supplied

function get_var_date
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_sbfl_id in flow_subflows.sbfl_id%type
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_date%type
is 
  l_scope       flow_process_variables.prov_scope%type;
begin 
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
    into l_scope
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  return flow_proc_vars_int.get_var_date
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => l_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
    raise;
end get_var_date;

-- get_var_CLOB:  CLOB type - signature 1 - scope (or no scope) supplied

function get_var_clob
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_clob%type
is 
begin
  return flow_proc_vars_int.get_var_clob
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => pi_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
end get_var_clob;

-- get_var_CLOB:  CLOB type - signature 2 - subflow_id supplied

function get_var_clob
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_sbfl_id in flow_subflows.sbfl_id%type
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_clob%type
is 
  l_scope       flow_process_variables.prov_scope%type;
begin 
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
    into l_scope
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  return flow_proc_vars_int.get_var_clob
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => l_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
    raise;
end get_var_clob;

-- get_var_JSON:  JSON type - signature 1 - scope (or no scope) supplied

function get_var_json
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_json%type
is 
begin
  return flow_proc_vars_int.get_var_json
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => pi_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
end get_var_json;

-- get_var_JSON:  JSON type - signature 2 - subflow_id supplied

function get_var_json
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_sbfl_id in flow_subflows.sbfl_id%type
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_json%type
is 
  l_scope       flow_process_variables.prov_scope%type;
begin 
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
    into l_scope
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  return flow_proc_vars_int.get_var_json
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => l_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
    raise;
end get_var_json;

-- get_var_JSON_element:  JSON type returning json_element_t - signature 1 - scope (or no scope) supplied

function get_var_json_element
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return sys.json_element_t
is 
begin
  return flow_proc_vars_int.get_var_json_element
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => pi_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
end get_var_json_element;

-- get_var_JSON_element:  JSON type returning json_element_t - signature 2 - subflow_id supplied

function get_var_json_element
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_sbfl_id in flow_subflows.sbfl_id%type
, pi_exception_on_null in boolean default false
) return sys.json_element_t
is 
  l_scope       flow_process_variables.prov_scope%type;
begin 
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
    into l_scope
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  return flow_proc_vars_int.get_var_json_element
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => l_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
    raise;
end get_var_json_element;

-- get_var_date: timestamp type - signature 1 - scope (or no scope) supplied

function get_var_tstz
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_scope              in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_tstz%type
is 
begin
  return flow_proc_vars_int.get_var_tstz
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => pi_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
end get_var_tstz;

-- get_var_date: timestamp type - signature 2 - subflow_id supplied

function get_var_tstz
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_sbfl_id            in flow_subflows.sbfl_id%type
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_tstz%type
is 
  l_scope       flow_process_variables.prov_scope%type;
begin 
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
    into l_scope
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  return flow_proc_vars_int.get_var_tstz
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => l_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
    raise;
end get_var_tstz;

-- get type of a variable - signature 1 - with scope including default scope

function get_var_type
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_type%type
is 
begin
  return flow_proc_vars_int.get_var_type
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => pi_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
end get_var_type;

-- get_var_type - signature 2 - subflow_id supplied

function get_var_type
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_sbfl_id in flow_subflows.sbfl_id%type
, pi_exception_on_null in boolean default false
) return flow_process_variables.prov_var_type%type
is 
  l_scope       flow_process_variables.prov_scope%type;
begin 
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
    into l_scope
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  return flow_proc_vars_int.get_var_type
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => l_scope
              , pi_exception_on_null  => pi_exception_on_null
              );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
    raise;
end get_var_type;

-- delete a variable - signature 1 - with scope including default scope

procedure delete_var 
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
)
is
begin
  flow_proc_vars_int.delete_var
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => pi_scope
              );
end delete_var;

-- get_var_type - signature 2 - subflow_id supplied

procedure delete_var 
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_sbfl_id in flow_subflows.sbfl_id%type
)
is 
  l_scope       flow_process_variables.prov_scope%type;
begin 
  -- get the scope and current object for the supplied subflow
  select sbfl.sbfl_scope
    into l_scope
    from flow_subflows sbfl
   where sbfl.sbfl_id = pi_sbfl_id
     and sbfl.sbfl_prcs_id = pi_prcs_id
  ;
  flow_proc_vars_int.delete_var
              ( pi_prcs_id            => pi_prcs_id
              , pi_var_name           => pi_var_name
              , pi_scope              => l_scope
              );
exception
  when no_data_found then
    flow_errors.handle_instance_error
      ( pi_prcs_id     => pi_prcs_id
      , pi_sbfl_id     => pi_sbfl_id
      , pi_message_key => 'engine-util-sbfl-not-found'
      , p0 => pi_sbfl_id
      , p1 => pi_prcs_id
      );
      -- $F4AMESSAGE 'engine-util-sbfl-not-found' || 'Subflow ID supplied ( %0 ) not found. Check for process events that changed process flow (timeouts, errors, escalations).'  
end delete_var;


-- special cases / built-in standard variables

-- set_business_ref - signature 1 - in scope 0 or in a known scope

  procedure set_business_ref
  ( pi_prcs_id    in flow_processes.prcs_id%type
  , pi_vc2_value  in flow_process_variables.prov_var_vc2%type
  , pi_scope      in flow_subflows.sbfl_scope%type default 0
  )
  is
  begin
    flow_proc_vars_int.set_business_ref
    ( pi_prcs_id      => pi_prcs_id
    , pi_scope        => pi_scope
    , pi_vc2_value    => pi_vc2_value
    );
  end set_business_ref;

-- set_business_ref - signature 2 - in scope determined by given subflow id

  procedure set_business_ref
  ( pi_prcs_id    in flow_processes.prcs_id%type
  , pi_vc2_value  in flow_process_variables.prov_var_vc2%type
  , pi_sbfl_id    in flow_subflows.sbfl_id%type
  )
  is
    l_scope  flow_subflows.sbfl_scope%type;
  begin
    l_scope := flow_engine_util.get_scope
                 ( p_process_id => pi_prcs_id
                 , p_subflow_id => pi_sbfl_id
                 );
    flow_proc_vars_int.set_business_ref
    ( pi_prcs_id      => pi_prcs_id
    , pi_scope        => l_scope
    , pi_vc2_value    => pi_vc2_value
    );
  end set_business_ref;

-- get_business_ref - signature 1 - in scope 0 or in a known scope

  function get_business_ref
  ( pi_prcs_id in flow_processes.prcs_id%type
  , pi_scope in flow_subflows.sbfl_scope%type default 0
  )
  return flow_process_variables.prov_var_vc2%type
  is 
  begin
    return flow_proc_vars_int.get_business_ref 
           ( pi_prcs_id => pi_prcs_id
           , pi_scope   => pi_scope
           );
  end get_business_ref;

-- get_business_ref - signature 2 - in scope determined by given subflow id

  function get_business_ref
  ( pi_prcs_id    in flow_processes.prcs_id%type
  , pi_sbfl_id    in flow_subflows.sbfl_id%type
  )
  return flow_process_variables.prov_var_vc2%type
  is
    l_scope  flow_subflows.sbfl_scope%type;
  begin
    l_scope := flow_engine_util.get_scope
                 ( p_process_id => pi_prcs_id
                 , p_subflow_id => pi_sbfl_id
                 );
    return flow_proc_vars_int.get_business_ref 
           ( pi_prcs_id => pi_prcs_id
           , pi_scope   => l_scope
           );
  end get_business_ref;

end flow_process_vars;
/

create or replace package body flow_reservations
/* 
-- Flows for APEX - flow_reservations.pkb
-- 
-- (c) Copyright Flowquest Limited and / or its affiliates, 2021-2025.
--
-- Created 05-May-2021  Richard Allen (Flowquest)
-- Updated 25-Feb-2025  Richard Allen (Flowquest Limited)
--
*/
as 
  lock_timeout exception;
  pragma exception_init (lock_timeout, -3006);

  procedure reserve_step
    ( p_process_id         in flow_processes.prcs_id%type
    , p_subflow_id         in flow_subflows.sbfl_id%type
    , p_step_key           in flow_subflows.sbfl_step_key%type 
    , p_reservation        in flow_subflows.sbfl_reservation%type 
    , p_called_internally  in boolean default false
    )
  is
    l_sbfl_rec              flow_subflows%rowtype;
    e_reserved_by_other     exception;
    e_reserved_by_same      exception;
  begin
    apex_debug.enter
    ('reserve_step'
    , 'Subflow ', p_subflow_id
    , 'Process ', p_process_id
    , 'Step Key', p_step_key
    , 'Reservation', p_reservation
    );

    -- check step is not already reserved and lock the subflow
    l_sbfl_rec := flow_engine_util.get_subflow_info ( p_process_id => p_process_id
                                                    , p_subflow_id => p_subflow_id
                                                    , p_lock_subflow => true
                                                    );
    -- first check the step key
    if flow_engine_util.step_key_valid( pi_prcs_id  => p_process_id
                                      , pi_sbfl_id  => p_subflow_id
                                      , pi_step_key_supplied  => p_step_key
                                      , pi_step_key_required => l_sbfl_rec.sbfl_step_key
                                      ) 
    then 
      -- step key valid
      if l_sbfl_rec.sbfl_reservation is not null then
        if p_reservation = l_sbfl_rec.sbfl_reservation then 
          -- step already reserved by required reservation
          raise e_reserved_by_same;
        else 
          raise e_reserved_by_other;
        end if;
      end if;
      -- place the reservation
      update flow_subflows sbfl
         set sbfl_reservation         = p_reservation
           , sbfl.sbfl_last_update    = systimestamp
           , sbfl.sbfl_last_update_by = coalesce ( sys_context('apex$session','app_user') 
                                                 , sys_context('userenv','os_user')
                                                 , sys_context('userenv','session_user')
                                                 )  
       where sbfl_prcs_id = p_process_id
         and sbfl_id = p_subflow_id
      ;
      flow_logging.log_step_event
      ( p_sbfl_rec         => l_sbfl_rec
      , p_event            => flow_constants_pkg.gc_step_event_reserved
      , p_event_level      => flow_constants_pkg.gc_logging_level_routine
      , p_new_reservation  => p_reservation
      );
      -- commit reservation if this is an external call
      if not p_called_internally then 
        commit;
      end if;
    end if;

  exception
    when no_data_found then
        flow_errors.handle_general_error
        ( pi_message_key    => 'reservation-failed-not-found'
        , p0 => p_subflow_id         
	      , p1 => p_process_id
        , p2 => p_reservation
        );
        -- $F4AMESSAGE 'reservation-failed-not-found' || 'Reservation for %2 unsuccessful.  Subflow %0 in Process %1 not found.'
    when e_reserved_by_other then
        flow_errors.handle_general_error
        ( pi_message_key    => 'reservation-by-other_user'
        , p0 => p_reservation
        , p1 => l_sbfl_rec.sbfl_reservation
        );
        -- $F4AMESSAGE 'reservation-by-other_user' || 'Reservation for %0 unsuccessful.  Step already reserved by another user (%1).'           
    when e_reserved_by_same then
        flow_errors.handle_general_error
        ( pi_message_key    => 'reservation-already-placed'
        );
        -- $F4AMESSAGE 'reservation-already-placed' || 'Reservation already placed on next task for you.'
    when lock_timeout then
        flow_errors.handle_general_error
        ( pi_message_key    => 'reservation-lock-timeout'
        );
        -- $F4AMESSAGE 'reservation-lock-timeout' || 'Subflow currently locked (not reserved) by another user.  Try your reservation again later.'     
  end reserve_step;

  procedure release_step
    ( p_process_id         in flow_processes.prcs_id%type
    , p_subflow_id         in flow_subflows.sbfl_id%type
    , p_step_key           in flow_subflows.sbfl_step_key%type default null
    , p_called_internally  in boolean default false
    )
  is
    l_existing_reservation      flow_subflows.sbfl_reservation%type;
    l_step_key_required         flow_subflows.sbfl_step_key%type;
    l_sbfl_rec                  flow_subflows%rowtype;
    e_reserved_wrong_step_key   exception;
  begin
    apex_debug.enter
    ( 'release_step'
    , 'Subflow ', p_subflow_id
    , 'Process ', p_process_id 
    , 'Step Key', p_step_key
    );
    -- get the subflow details (subflow should already be locked when calling internally)
    l_sbfl_rec := flow_engine_util.get_subflow_info ( p_process_id => p_process_id
                                                    , p_subflow_id => p_subflow_id
                                                    , p_lock_subflow => not p_called_internally
                                                    );
    -- check step key called externally
    if not p_called_internally then 
      -- check step key is valid (internal calls have already checked this so no need to check again)
      if not flow_engine_util.step_key_valid( pi_prcs_id           => p_process_id
                                            , pi_sbfl_id           => p_subflow_id
                                            , pi_step_key_supplied => p_step_key
                                            , pi_step_key_required => l_sbfl_rec.sbfl_step_key
                                            ) 
      then 
        raise e_reserved_wrong_step_key;
      end if;

    end if;
    -- release the reservation
    update flow_subflows sbfl
       set sbfl_reservation         = null
         , sbfl.sbfl_last_update    = systimestamp
         , sbfl.sbfl_last_update_by = coalesce ( sys_context('apex$session','app_user') 
                                               , sys_context('userenv','os_user')
                                               , sys_context('userenv','session_user')
                                               )  
    where sbfl_prcs_id = p_process_id
      and sbfl_id = p_subflow_id
    ;

    -- log the release
    flow_logging.log_step_event
    ( p_sbfl_rec         => l_sbfl_rec
    , p_event            => flow_constants_pkg.gc_step_event_released
    , p_event_level      => flow_constants_pkg.gc_logging_level_routine
    );

    -- commit reservation if this is an external call
    if not p_called_internally then 
      commit;
    end if;

  exception
    when no_data_found then
      flow_errors.handle_general_error
      ( pi_message_key    => 'reservation-release-not-found'
      , p0 => p_subflow_id
      , p1 => p_process_id
      );
      -- $F4AMESSAGE 'reservation-release-not-found' || 'Reservation release unsuccessful.  Subflow %0 in Process %1 not found.'
    when lock_timeout then
      flow_errors.handle_general_error
      ( pi_message_key    => 'reservation-lock-timeout'
      , p0 => p_subflow_id
      , p1 => p_process_id
      );
      -- $F4AMESSAGE 'reservation-lock-timeout' || 'Subflow currently locked (not reserved) by another user.  Try your reservation again later.'
    when e_reserved_wrong_step_key then
      flow_errors.handle_general_error
      ( pi_message_key    => 'reservation-incorrect-step-key'
      , p0 => p_subflow_id
      , p1 => p_process_id
      );      
      -- $F4AMESSAGE 'reservation-incorrect-step-key' || 'Task is no longer current.  Please refresh your Inbox.'
  end release_step;

end flow_reservations;
/

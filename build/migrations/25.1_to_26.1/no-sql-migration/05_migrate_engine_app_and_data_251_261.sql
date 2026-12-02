create or replace package flow_engine_app_api
  authid definer
as

  function apex_error_handling (
    p_error in apex_error.t_error 
  )
  return apex_error.t_error_result;

  procedure handle_ajax;

  /* general */
  function get_objt_list(
    p_prcs_id in flow_processes.prcs_id%type
  ) return varchar2;
  
  function get_objt_list(
    p_dgrm_id in flow_diagrams.dgrm_id%type
  ) return varchar2;

    function get_objt_list(
    p_prdg_id in flow_instance_diagrams.prdg_id%type
  ) return varchar2;
  
  function get_objt_name(
    p_objt_bpmn_id in flow_objects.objt_bpmn_id%type
  , p_dgrm_id      in flow_diagrams.dgrm_id%type
  ) return flow_objects.objt_name%type;

  function get_objt_name(
    p_objt_bpmn_id in flow_objects.objt_bpmn_id%type
  , p_prcs_id      in flow_processes.prcs_id%type
  ) return flow_objects.objt_name%type;

  function get_objt_name(
    p_objt_bpmn_id in flow_objects.objt_bpmn_id%type
  , p_prdg_id      in flow_instance_diagrams.prdg_id%type
  ) return flow_objects.objt_name%type;

  procedure set_viewport(
    p_display_setting in varchar2);

  procedure add_viewport_script(
    p_item in varchar2
  );

  procedure get_url_p13(
    pi_dgrm_id flow_diagrams.dgrm_id%type
  , pi_objt_id varchar2
  , pi_title varchar2
  );

  procedure get_url_p13(
    pi_prcs_id flow_processes.prcs_id%type
  , pi_prdg_id flow_instance_diagrams.prdg_id%type
  , pi_objt_id varchar2
  , pi_title varchar2
  );

  /* page 2 */

  function validate_flow_exists_bulk(
    pi_dgrm_id_list in varchar2
  , pi_new_version  in flow_diagrams.dgrm_version%type 
  ) return varchar2;

  function validate_flow_exists(
    pi_dgrm_id     in flow_diagrams.dgrm_id%type
  , pi_new_version in flow_diagrams.dgrm_version%type 
  ) return varchar2;
    
  function validate_flow_copy_bulk(
    pi_dgrm_id_list in varchar2
  , pi_new_name     in flow_diagrams.dgrm_name%type 
  ) return varchar2;
    
  function validate_flow_copy(
    pi_new_name in flow_diagrams.dgrm_name%type 
  ) return varchar2;

  procedure copy_selection_to_collection;

  procedure add_new_version(
    pi_dgrm_id_list in varchar2
  , pi_new_version  in flow_diagrams.dgrm_version%type 
  );
  
  procedure copy_model(
    pi_dgrm_id_list in varchar2
  , pi_new_name     in flow_diagrams.dgrm_name%type 
  );

  /* page 3 */
  function check_version_mismatch(
    p_app_id number default apex_application.g_flow_id
  ) return varchar2;

  function check_apex_upgrade(
    p_app_id number default apex_application.g_flow_id
  ) return varchar2;

  function flow_apex_automation_disabled(
    p_app_id number default apex_application.g_flow_id
  ) return boolean;

  function flow_apex_automation_failure(
    p_app_id number default apex_application.g_flow_id
  ) return boolean;

  /* page 4 */

  function get_region_title(
    pi_dgrm_id in flow_diagrams.dgrm_id%type
  )
  return varchar2;

  /* page 5 */

  function get_file_name(
      p_dgrm_id                  in number,
      p_include_version          in varchar2,
      p_include_status           in varchar2,
      p_include_category         in varchar2,
      p_include_last_change_date in varchar2,
      p_download_as              in varchar2
  ) return varchar2;

  procedure download_file(
      p_dgrm_id     in number,
      p_file_name   in varchar2,
      p_download_as in varchar2,
      p_multi_file  in boolean default false
  );

  /* page 6 */

  function is_file_uploaded(
      pi_file_name in varchar2
  )
  return boolean;
    
  function is_valid_xml(
      pi_import_from  in varchar2,
      pi_dgrm_content in flow_diagrams.dgrm_content%type,
      pi_file_name    in varchar2
  )
  return boolean;
  
  function is_valid_multi_file_archive(
      pi_file_name in varchar2
  )
  return varchar2;

  function upload_and_parse(
      pi_import_from            in varchar2,
      pi_dgrm_name              in flow_diagrams.dgrm_name%type,
      pi_dgrm_short_description in flow_diagrams.dgrm_short_description%type,
      pi_dgrm_description       in flow_diagrams.dgrm_description%type default null,
      pi_dgrm_icon              in flow_diagrams.dgrm_icon%type default null,
      pi_dgrm_category          in flow_diagrams.dgrm_category%type,
      pi_dgrm_version           in flow_diagrams.dgrm_version%type,
      pi_dgrm_content           in flow_diagrams.dgrm_content%type,
      pi_file_name              in varchar2,
      pi_force_overwrite        in varchar2
  )
  return flow_diagrams.dgrm_id%type;
  
  procedure multiple_flow_import(
      pi_file_name       in varchar2,
      pi_force_overwrite in varchar2
  );

  /* page 7 */
  
  function validate_new_version(
    pi_dgrm_name    in flow_diagrams.dgrm_name%type
  , pi_dgrm_version in flow_diagrams.dgrm_version%type
  )
  return varchar2;
    
  procedure process_page_p7
  (
    pio_dgrm_id               in out nocopy flow_diagrams.dgrm_id%type
  , pi_dgrm_name              in flow_diagrams.dgrm_name%type
  , pi_dgrm_short_description in flow_diagrams.dgrm_short_description%type
  , pi_dgrm_description       in flow_diagrams.dgrm_description%type
  , pi_dgrm_icon              in flow_diagrams.dgrm_icon%type
  , pi_dgrm_version           in flow_diagrams.dgrm_version%type
  , pi_dgrm_category          in flow_diagrams.dgrm_category%type
  , pi_new_version            in flow_diagrams.dgrm_version%type
  , pi_cascade                in varchar2
  , pi_request                in varchar2
  );
  
  function get_page_title(
    pi_dgrm_id      in flow_diagrams.dgrm_id%type
  , pi_dgrm_name    in flow_diagrams.dgrm_name%type
  , pi_dgrm_version in flow_diagrams.dgrm_version%type
  )
  return varchar2;

  function get_current_diagram
    ( pi_dgrm_name              in flow_diagrams.dgrm_name%type
    , pi_dgrm_calling_method    in flow_types_pkg.t_bpmn_attribute_vc2
    , pi_dgrm_version           in flow_diagrams.dgrm_version%type
    )
  return flow_diagrams.dgrm_id%type;

  /* page 8 */

  function check_is_date(
    pi_value       in varchar2,
    pi_format_mask in varchar2)
    return varchar2;

  function check_is_tstz(
    pi_value       in varchar2,
    pi_format_mask in varchar2)
    return varchar2;

  function check_is_number(
    pi_value in varchar2)
    return varchar2;
    
  procedure pass_variable;
  
  function get_connection_select_option(
    pi_gateway in flow_objects.objt_bpmn_id%type
  , pi_prdg_id in flow_instance_diagrams.prdg_id%type
  )
  return varchar2;

  function get_scope(
      pi_gateway in flow_objects.objt_bpmn_id%type
    , pi_prdg_id in flow_instance_diagrams.prdg_id%type
  ) return number;

  procedure download_instance_summary(
    pi_prcs_id in flow_processes.prcs_id%type
  );

  /* page 11 */

  function create_instance(
    pi_dgrm_id        in flow_diagrams.dgrm_id%type
  , pi_prcs_name      in flow_processes.prcs_name%type default null
  , pi_business_ref   in flow_process_variables.prov_var_vc2%type
  , pi_logging_level  in flow_processes.prcs_logging_level%type
  )
  return flow_processes.prcs_id%type;

  /* page 12 */
  
  function get_prcs_name(
    pi_prcs_id in flow_processes.prcs_id%type
  )
  return flow_processes.prcs_name%type;

  /* page 13 */

  function has_error(
    pi_prcs_id in flow_processes.prcs_id%type,
    pi_objt_id in flow_subflows.sbfl_current%type)
  return boolean;

  /* page 51 */

  procedure process_page_p51
  (
    pio_sfte_id       in out nocopy flow_simple_form_templates.sfte_id%type
  , pi_sfte_name      in flow_simple_form_templates.sfte_name%type
  , pi_sfte_static_id in flow_simple_form_templates.sfte_static_id%type
  , pi_sfte_content   in flow_simple_form_templates.sfte_content%type
  , pi_request        in varchar2
  );

  /* configuration */
  procedure set_logging_settings(
    pi_logging_language          in flow_configuration.cfig_value%type
  , pi_logging_default_level     in flow_configuration.cfig_value%type
  , pi_logging_hide_userid       in flow_configuration.cfig_value%type
  , pi_logging_retain_logs       in flow_configuration.cfig_value%type
  , pi_logging_message_flow_recd in flow_configuration.cfig_value%type
  , pi_logging_retain_msg_flow   in flow_configuration.cfig_value%type
  , pi_logging_bpmn_enabled      in flow_configuration.cfig_value%type
  , pi_logging_bpmn_retain_days  in flow_configuration.cfig_value%type
  );

  procedure set_archiving_settings(
    pi_archiving_enabled             in flow_configuration.cfig_value%type
  , pi_completed_prcs_purging        in flow_configuration.cfig_value%type
  , pi_completed_prcs_purge_days     in flow_configuration.cfig_value%type
  );

  procedure set_statistics_settings(
    pi_stats_retain_daily in flow_configuration.cfig_value%type
  , pi_stats_retain_month in flow_configuration.cfig_value%type
  , pi_stats_retain_qtr   in flow_configuration.cfig_value%type
  );

-- set_statictis_settings was included in 23.1 and 24.1 and is retained here for upwards
-- compatibility (but just calls set_statistics_settings)
  procedure set_statictis_settings(
    pi_stats_retain_daily in flow_configuration.cfig_value%type
  , pi_stats_retain_month in flow_configuration.cfig_value%type
  , pi_stats_retain_qtr   in flow_configuration.cfig_value%type
  );

  procedure set_engine_app_settings(
    pi_engine_app_mode       in flow_configuration.cfig_value%type
  , pi_monaco_editor_version in flow_configuration.cfig_value%type
  );

  procedure set_engine_settings(
    pi_duplicate_step_prevention in flow_configuration.cfig_value%type
  , pi_default_workspace         in flow_configuration.cfig_value%type
  , pi_default_email_sender      in flow_configuration.cfig_value%type
  , pi_default_application       in flow_configuration.cfig_value%type
  , pi_default_pageid            in flow_configuration.cfig_value%type
  , pi_default_username          in flow_configuration.cfig_value%type
  , pi_default_business_admin    in flow_configuration.cfig_value%type
  );

  procedure set_timers_settings(
    pi_timer_max_cycles       in flow_configuration.cfig_value%type
  , pi_timer_status           in sys.all_scheduler_jobs.enabled%type
  , pi_timer_repeat_interval  in sys.all_scheduler_jobs.repeat_interval%type
  );

end flow_engine_app_api;
/

create or replace package flow_theme_api
  authid definer
as

  procedure switch_theme_mode(
    pi_request in varchar2
  );  

  procedure reset_theme_mode(
    pi_request in varchar2
  );  
  
  procedure set_init_theme_mode;
    
  procedure css_tricks(
    pi_theme_plugin_class in varchar2
  );
  
end flow_theme_api;
/
create or replace package flow_plugin_manage_instance authid current_user as
   function execution (
      p_process  in  apex_plugin.t_process
    , p_plugin   in  apex_plugin.t_plugin
   ) return apex_plugin.t_process_exec_result;

end flow_plugin_manage_instance;
/

create or replace package flow_plugin_manage_instance_step authid current_user as
   function execution (
      p_process  in  apex_plugin.t_process
    , p_plugin   in  apex_plugin.t_plugin
   ) return apex_plugin.t_process_exec_result;

end flow_plugin_manage_instance_step;
/

create or replace package flow_plugin_manage_instance_variables authid current_user as

   function execution (
      p_process  in  apex_plugin.t_process
    , p_plugin   in  apex_plugin.t_plugin
   ) return apex_plugin.t_process_exec_result;

end flow_plugin_manage_instance_variables;
/

create or replace package flow_modeler
as

  procedure render
  (
    p_plugin in            apex_plugin.t_plugin
  , p_region in            apex_plugin.t_region
  , p_param  in            apex_plugin.t_region_render_param
  , p_result in out nocopy apex_plugin.t_region_render_result
  );

  procedure ajax
  (
    p_plugin in            apex_plugin.t_plugin
  , p_region in            apex_plugin.t_region
  , p_param  in            apex_plugin.t_region_ajax_param
  , p_result in out nocopy apex_plugin.t_region_ajax_result
  );

end flow_modeler;
/
create or replace package flow_viewer
as

  /* Legacy plugin functions pre-25.1 */

  function render
  (
    p_region              in  apex_plugin.t_region
  , p_plugin              in  apex_plugin.t_plugin
  , p_is_printer_friendly in  boolean
  )
    return apex_plugin.t_region_render_result;

  function ajax
  (
    p_region              in  apex_plugin.t_region
  , p_plugin              in  apex_plugin.t_plugin
  )
    return apex_plugin.t_region_ajax_result;

  /* Plugin procedures 25.1 */

  procedure render
  (
    p_plugin in            apex_plugin.t_plugin
  , p_region in            apex_plugin.t_region
  , p_param  in            apex_plugin.t_region_render_param
  , p_result in out nocopy apex_plugin.t_region_render_result
  );

  procedure ajax
  (
    p_plugin in            apex_plugin.t_plugin
  , p_region in            apex_plugin.t_region
  , p_param  in            apex_plugin.t_region_ajax_param
  , p_result in out nocopy apex_plugin.t_region_ajax_result
  );

end flow_viewer;
/


create or replace view flow_p0002_diagrams_vw
as
  with instance_numbers as
  (
    select prdg_dgrm_id as dgrm_id
         , created_cnt
         , running_cnt
         , suspended_cnt
         , completed_cnt
         , terminated_cnt
         , error_cnt
         , created_cnt + running_cnt + suspended_cnt + completed_cnt + terminated_cnt + error_cnt as total_cnt 
      from (
             select prdg.prdg_dgrm_id
                  , prcs.prcs_status
               from flow_processes prcs
               join flow_instance_diagrams prdg
                 on prdg.prdg_prcs_id = prcs.prcs_id
           group by prcs.prcs_id, prdg.prdg_dgrm_id, prcs.prcs_status
           )
     pivot (
             count(*) for
               prcs_status in ( 'created' created_cnt, 'running' running_cnt, 'completed' completed_cnt
                              , 'terminated' terminated_cnt, 'error' as error_cnt, 'suspended' as suspended_cnt
                              )
           )
  )
    select d.dgrm_id
         , d.dgrm_name
         , d.dgrm_version
         , d.dgrm_status
         , d.dgrm_category
         , d.dgrm_last_update at time zone sessiontimezone as dgrm_last_update
         , null as btn
         , apex_page.get_url(p_page => 7, p_items => 'P7_DGRM_ID', p_values => d.dgrm_id) as edit_link
         , apex_page.get_url(p_page => 11, p_items => 'P11_DGRM_ID', p_values => d.dgrm_id) as create_instance_link
         , decode(inst_nums.total_cnt, 0, null, inst_nums.total_cnt) as instances 
         , case when not exists( select null from flow_objects objt where objt.objt_dgrm_id = d.dgrm_id ) then 'No' else 'Yes' end as diagram_parsed
         , case when not exists( select null from flow_objects objt where objt.objt_dgrm_id = d.dgrm_id ) then 'fa-times-circle-o fa-lg u-danger-text' else 'fa-check-circle-o fa-lg u-success-text' end as diagram_parsed_icon
         , dgrm_status_icon
         , nullif(inst_nums.created_cnt, 0) as instance_created
         , apex_page.get_url(p_page => 10, p_items => 'P10_FILTER_DGRM_ID,IR_PRCS_STATUS', p_values => d.dgrm_id||',created', p_clear_cache => 'RP,RIR') as instance_created_link
         , nullif(inst_nums.running_cnt, 0) as instance_running
         , apex_page.get_url(p_page => 10, p_items => 'P10_FILTER_DGRM_ID,IR_PRCS_STATUS', p_values => d.dgrm_id||',running', p_clear_cache => 'RP,RIR') as instance_running_link
         , nullif(inst_nums.suspended_cnt, 0) as instance_suspended
         , apex_page.get_url(p_page => 10, p_items => 'P10_FILTER_DGRM_ID,IR_PRCS_STATUS', p_values => d.dgrm_id||',suspended', p_clear_cache => 'RP,RIR') as instance_suspended_link
         , nullif(inst_nums.completed_cnt, 0) as instance_completed
         , apex_page.get_url(p_page => 10, p_items => 'P10_FILTER_DGRM_ID,IR_PRCS_STATUS', p_values => d.dgrm_id||',completed', p_clear_cache => 'RP,RIR') as instance_completed_link
         , nullif(inst_nums.terminated_cnt, 0) as instance_terminated
         , apex_page.get_url(p_page => 10, p_items => 'P10_FILTER_DGRM_ID,IR_PRCS_STATUS', p_values => d.dgrm_id||',terminated', p_clear_cache => 'RP,RIR') as instance_terminated_link
         , nullif(inst_nums.error_cnt, 0) as instance_error
         , apex_page.get_url(p_page => 10, p_items => 'P10_FILTER_DGRM_ID,IR_PRCS_STATUS', p_values => d.dgrm_id||',error', p_clear_cache => 'RP,RIR') as instance_error_link
         , apex_item.checkbox2(p_idx => 1, p_value => d.dgrm_id, p_attributes => 'data-name = "' || dgrm_name || '" data-version = "' || dgrm_version || '"') as checkbox
      from flow_diagrams_vw d
 left join instance_numbers inst_nums
        on inst_nums.dgrm_id = d.dgrm_id
with read only
;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0002_diagrams_vw annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'Diagram management list with per-status instance counts, parsed status, and navigation links for engine app page 2'
  )]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (btn annotations (add content 'Null placeholder for an inline action button'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (edit_link annotations (add content 'APEX URL to open the diagram in the editor (page 7)'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (create_instance_link annotations (add content 'APEX URL to create a new process instance from this diagram'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (instances annotations (add content 'Total instance count across all statuses; null when zero'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (diagram_parsed annotations (add content 'Yes/No indicator whether diagram objects have been parsed'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (diagram_parsed_icon annotations (add content 'FA icon CSS class indicating whether the diagram is parsed'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (dgrm_status_icon annotations (add content 'FA icon CSS class for the diagram status'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (instance_created annotations (add content 'Count of created instances; null when zero'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (instance_created_link annotations (add content 'APEX URL filtered to created instances'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (instance_running annotations (add content 'Count of running instances; null when zero'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (instance_running_link annotations (add content 'APEX URL filtered to running instances'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (instance_suspended annotations (add content 'Count of suspended instances; null when zero'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (instance_suspended_link annotations (add content 'APEX URL filtered to suspended instances'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (instance_completed annotations (add content 'Count of completed instances; null when zero'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (instance_completed_link annotations (add content 'APEX URL filtered to completed instances'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (instance_terminated annotations (add content 'Count of terminated instances; null when zero'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (instance_terminated_link annotations (add content 'APEX URL filtered to terminated instances'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (instance_error annotations (add content 'Count of instances in error state; null when zero'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (instance_error_link annotations (add content 'APEX URL filtered to error instances'))]';
    execute immediate q'[alter view flow_p0002_diagrams_vw modify (checkbox annotations (add content 'APEX checkbox widget with diagram name and version data attributes'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0007_called_diagrams_vw
as
  with diagrams as
      (
         select dgrm.dgrm_id,
                null    as calling_dgrm,
                null    as calling_objt,
                dgrm.dgrm_name,
                dgrm.dgrm_version
           from flow_diagrams dgrm
         union all
         select dgrm.dgrm_id,
                objt.objt_dgrm_id as calling_dgrm,
                objt.objt_bpmn_id as calling_objt,
                dgrm.dgrm_name,
                dgrm.dgrm_version
           from flow_objects  objt
           join flow_diagrams dgrm
             on objt.objt_tag_name = 'bpmn:callActivity'
            and dgrm_id = flow_engine_app_api.get_current_diagram(
                   pi_dgrm_name           => objt.objt_attributes."apex"."calledDiagram",
                   pi_dgrm_calling_method => objt.objt_attributes."apex"."calledDiagramVersionSelection",
                   pi_dgrm_version        => objt.objt_attributes."apex"."calledDiagramVersion"
                )
      )
   select dgrm.dgrm_id,
          dgrm.calling_dgrm,
          dgrm.calling_objt,
          dgrm.dgrm_name,
          dgrm_version,
          connect_by_root(dgrm.dgrm_id) as root_dgrm,
          connect_by_iscycle as has_recursion,
          case when connect_by_iscycle = 1 then
            'fa fa-exclamation-triangle-o fa-lg u-warning-text'
          end has_recursion_icon
     from diagrams dgrm
    start with dgrm.calling_dgrm is null
  connect by nocycle dgrm.calling_dgrm = prior dgrm.dgrm_id
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0007_called_diagrams_vw annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'Diagram call hierarchy tree with recursion detection for engine app page 7'
  )]';
    execute immediate q'[alter view flow_p0007_called_diagrams_vw modify (root_dgrm annotations (add content 'Root diagram ID at the top of the call hierarchy'))]';
    execute immediate q'[alter view flow_p0007_called_diagrams_vw modify (has_recursion annotations (add content '1 if a recursive call cycle is detected in the hierarchy'))]';
    execute immediate q'[alter view flow_p0007_called_diagrams_vw modify (has_recursion_icon annotations (add content 'FA warning icon CSS class shown when recursion is detected'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0007_calling_diagrams_vw
as
  select 
    dgrm.dgrm_id,
    dgrm.dgrm_name,
    dgrm.dgrm_version,
    objt.objt_name,
    objt.objt_attributes."apex"."calledDiagram" as called_diagram,
    objt.objt_attributes."apex"."calledDiagramVersionSelection" as called_diagram_version_selection,
    objt.objt_attributes."apex"."calledDiagramVersion" as called_diagram_version
  from flow_objects  objt
  join flow_diagrams dgrm
    on objt.objt_tag_name = 'bpmn:callActivity'
  and objt.objt_dgrm_id = dgrm.dgrm_id
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0007_calling_diagrams_vw annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'Call activity references showing which diagrams are called by this diagram, for engine app page 7'
  )]';
    execute immediate q'[alter view flow_p0007_calling_diagrams_vw modify (called_diagram annotations (add content 'Name or ID of the diagram called by this call activity'))]';
    execute immediate q'[alter view flow_p0007_calling_diagrams_vw modify (called_diagram_version_selection annotations (add content 'Version selection method for the called diagram'))]';
    execute immediate q'[alter view flow_p0007_calling_diagrams_vw modify (called_diagram_version annotations (add content 'Specific version constraint for the called diagram'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0007_diagrams_attributes_vw
as
   select 
   objt_dgrm_id,
   jt.application_id,
   jt.page_id,
   jt.username,
   jt.is_callable
from flow_objects objt,
json_table( objt.objt_attributes, '$.apex'
   columns
        application_id     varchar2(4000) path '$.applicationId'
      , page_id            varchar2(4000) path '$.pageId'
      , username           varchar2(4000) path '$.username'
      , is_callable        varchar2(4000) path '$.isCallable'
   ) jt
   where objt_attributes is not null
   and objt_tag_name = 'bpmn:process'
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0007_diagrams_attributes_vw annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'APEX application and page configuration extracted from diagram process JSON extension attributes'
  )]';
    execute immediate q'[alter view flow_p0007_diagrams_attributes_vw modify (application_id annotations (add content 'APEX application ID from the BPMN process JSON extension attributes'))]';
    execute immediate q'[alter view flow_p0007_diagrams_attributes_vw modify (page_id annotations (add content 'APEX page ID from the BPMN process JSON extension attributes'))]';
    execute immediate q'[alter view flow_p0007_diagrams_attributes_vw modify (username annotations (add content 'Process username attribute from the BPMN JSON extension attributes'))]';
    execute immediate q'[alter view flow_p0007_diagrams_attributes_vw modify (is_callable annotations (add content 'Whether this process is callable as a called sub-process'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0007_diagrams_var_vw
as
   select 
      objt_dgrm_id,
      'In' as var_direction,
      jt.var_name,
      jt.var_type,
      jt.var_desc
   from flow_objects objt,
   json_table( objt.objt_attributes, '$.apex.inVariables[*]'
      columns
           var_name varchar2(4000) path '$.varName'
         , var_type varchar2(4000) path '$.varDataType'
         , var_desc varchar2(4000) path '$.varDescription'
   ) jt
   where objt_attributes is not null
     and objt_tag_name = 'bpmn:process'
   union
   select 
      objt_dgrm_id,
      'Out' as var_direction,
      jt.var_name,
      jt.var_type,
      jt.var_desc
   from flow_objects objt,
   json_table( objt.objt_attributes, '$.apex.outVariables[*]'
      columns
           var_name varchar2(4000) path '$.varName'
         , var_type varchar2(4000) path '$.varDataType'
         , var_desc varchar2(4000) path '$.varDescription'
   ) jt
      where objt_attributes is not null
      and objt_tag_name = 'bpmn:process'
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0007_diagrams_var_vw annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'Input and output variable declarations extracted from diagram process JSON extension attributes'
  )]';
    execute immediate q'[alter view flow_p0007_diagrams_var_vw modify (var_direction annotations (add content 'Variable direction: In for input parameters, Out for output parameters'))]';
    execute immediate q'[alter view flow_p0007_diagrams_var_vw modify (var_name annotations (add content 'Variable name as defined in the process JSON extension attributes'))]';
    execute immediate q'[alter view flow_p0007_diagrams_var_vw modify (var_type annotations (add content 'Variable data type as defined in the process JSON extension attributes'))]';
    execute immediate q'[alter view flow_p0007_diagrams_var_vw modify (var_desc annotations (add content 'Variable description as defined in the process JSON extension attributes'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0007_vw
as
  select 
      dgrm.dgrm_content
    , dgrm.dgrm_id
  from flow_diagrams dgrm
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0007_vw annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'Diagram BPMN content and ID for the modeler editor in engine app page 7'
  )]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0008_instance_details_vw
as
  select 
       prcs_id,
       prcs_name,
       dgrm_name,
       dgrm_short_description,
       dgrm_version,
       prcs_status as status,
       prcs_priority as priority,
       prcs_init_ts at time zone sessiontimezone as initialized_on,
       prcs_last_update at time zone sessiontimezone as last_update_on,
       prcs_due_on at time zone sessiontimezone as due_on,
       prcs_business_ref as business_reference,
       prcs_was_altered as was_altered,
       prcs_logging_level as logging_level
  from flow_instances_vw
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0008_instance_details_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Process instance detail with display-friendly column names for engine app page 8'
  )]';
    execute immediate q'[alter view flow_p0008_instance_details_vw modify (status annotations (add content 'Process status (running, completed, error, etc.)'))]';
    execute immediate q'[alter view flow_p0008_instance_details_vw modify (priority annotations (add content 'Process instance priority level'))]';
    execute immediate q'[alter view flow_p0008_instance_details_vw modify (initialized_on annotations (add content 'Timestamp when the process was initialized, in session timezone'))]';
    execute immediate q'[alter view flow_p0008_instance_details_vw modify (last_update_on annotations (add content 'Timestamp of the last modification, in session timezone'))]';
    execute immediate q'[alter view flow_p0008_instance_details_vw modify (due_on annotations (add content 'Process due date and time in session timezone'))]';
    execute immediate q'[alter view flow_p0008_instance_details_vw modify (business_reference annotations (add content 'Business reference value for this process instance'))]';
    execute immediate q'[alter view flow_p0008_instance_details_vw modify (was_altered annotations (add content 'Y if the process diagram was altered while this instance was running'))]';
    execute immediate q'[alter view flow_p0008_instance_details_vw modify (logging_level annotations (add content 'Logging verbosity level configured for this process instance'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0008_instance_log_vw
as
  select lgpr.lgpr_prcs_id
       , lgpr.lgpr_prcs_name
       , lgpr.lgpr_business_id
       , lgpr.lgpr_prcs_event
       , case lgpr.lgpr_prcs_event
           when 'started' then 'fa-play-circle-o'
           when 'running' then 'fa-play-circle-o'
           when 'created' then 'fa-plus-circle-o'
           when 'completed' then 'fa-check-circle-o'
           when 'terminated' then 'fa-stop-circle-o'
           when 'error' then 'fa-exclamation-circle-o'
           when 'reset' then 'fa-undo'
           when 'restart step' then 'fa-undo'
           when 'rescheduled' then 'fa-clock-o'
         end as lgpr_prcs_event_icon
       , lgpr.lgpr_timestamp at time zone sessiontimezone as lgpr_timestamp
       , lgpr.lgpr_user
       , lgpr.lgpr_comment
       , lgpr_error_info
       , case when lgpr_error_info is not null then '<pre><code class="language-log">' end as pretag
       , case when lgpr_error_info is not null then '</code></pre>' end as posttag
       , lgpr.lgpr_objt_id
       , lgpr.lgpr_severity
    from flow_instance_event_log lgpr
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0008_instance_log_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Process instance event log with event icons and error HTML formatting for engine app page 8'
  )]';
    execute immediate q'[alter view flow_p0008_instance_log_vw modify (lgpr_prcs_event_icon annotations (add content 'FA icon CSS class representing the event type'))]';
    execute immediate q'[alter view flow_p0008_instance_log_vw modify (pretag annotations (add content 'HTML pre/code open tag for error info syntax display; null when no error'))]';
    execute immediate q'[alter view flow_p0008_instance_log_vw modify (posttag annotations (add content 'HTML pre/code close tag for error info syntax display; null when no error'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0008_message_subscriptions_vw
as
   select mes.msub_id,
          mes.msub_message_name,
          mes.msub_key_name,
          mes.msub_key_value,
          mes.msub_prcs_id,
          mes.msub_payload_var,
          mes.msub_created,
          null as action
     from flow_message_subscriptions_vw mes
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0008_message_subscriptions_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Active message subscriptions with action placeholder for engine app page 8'
  )]';
    execute immediate q'[alter view flow_p0008_message_subscriptions_vw modify (action annotations (add content 'Null placeholder for an inline action column'))]';
  end if;
end;
/

whenever sqlerror exit failure

-- dev version of flow_p0008_subflows_debug_vw exposing all moving parts
-- not installed by default
create or replace view flow_p0008_subflows_debug_vw
as
  select sbfl.sbfl_id
       , sbfl.sbfl_prcs_id
       , sbfl.sbfl_current_name as sbfl_current
       , sbfl.sbfl_iteration_path
       , sbfl.sbfl_step_key
       , sbfl.sbfl_sbfl_dgrm_id
       , sbfl.sbfl_diagram_level
       , sbfl.sbfl_process_level
       , sbfl.sbfl_loop_counter
       , sbfl.sbfl_loop_total_instances
       , sbfl.sbfl_scope
       , sbfl.sbfl_calling_sbfl
       , ( select nvl(objt.objt_name ,'Main Diagram')
             from flow_objects objt
             join flow_instance_diagrams prdg 
               on prdg.prdg_calling_objt = objt.objt_bpmn_id
              and prdg.prdg_calling_dgrm = objt.objt_dgrm_id
            where prdg.prdg_diagram_level = sbfl.sbfl_diagram_level ) as Calling_object
       , sbfl.sbfl_starting_object_name as sbfl_starting_object
       , sbfl.sbfl_last_update at time zone sessiontimezone as sbfl_last_update
       , sbfl.sbfl_status
       , case sbfl.sbfl_status
             when 'running' then 'fa-play-circle-o'
             when 'created' then 'fa-plus-circle-o'
             when 'completed' then 'fa-check-circle-o'
             when 'terminated' then 'fa-stop-circle-o'
             when 'error' then 'fa-exclamation-circle-o'
             when 'split' then 'fa fa-share-alt'
             when 'in subprocess' then 'fa fa-share-alt'
             when 'in call activity' then 'fa fa-share-alt'
             when 'waiting at gateway' then 'fa fa-hand-stop-o'
             when 'waiting for timer' then 'fa fa-clock-o'
             when 'waiting for event' then 'fa fa-hand-stop-o'
             when 'waiting for approval' then 'fa fa-question-square-o'
             when 'waiting for message' then 'fa fa-envelope-o'
             when 'waiting iterations' then 'fa fa-align-justify fa-rotate-90'
             when 'iterating' then 'fa fa-align-justify fa-rotate-90'
         end as sbfl_status_icon
       , sbfl.sbfl_iter_id
       , sbfl.sbfl_iobj_id
       , sbfl.sbfl_iteration_type
       , sbfl.sbfl_priority
       , sbfl.sbfl_due_on
       , sbfl.timr_start_on at time zone sessiontimezone as sbfl_timr_start_on
       , sbfl.sbfl_current_lane_name as sbfl_current_lane
       , sbfl.sbfl_reservation
       , sbfl.sbfl_potential_users
       , sbfl.sbfl_potential_groups
       , sbfl.sbfl_excluded_users
       , null as actions   
       , apex_item.checkbox2(p_idx => 2, p_value => sbfl.sbfl_id, p_attributes => 'data-status="'|| sbfl.sbfl_status ||'" data-prcs="'|| sbfl.sbfl_prcs_id ||'" data-key="'|| sbfl.sbfl_step_key ||'" data-reservation="'|| sbfl.sbfl_reservation ||'"') as checkbox
        , case 
            when sbfl.sbfl_status = 'error' then 'fa-redo-arrow'
            when sbfl.sbfl_status = 'running' then 'fa-sign-out'
            when sbfl.sbfl_status = 'waiting for timer' then 'fa-clock-o'
          end as quick_action_icon 
        , case 
            when sbfl.sbfl_status = 'error' then apex_lang.message('APP_RESTART_STEP')
            when sbfl.sbfl_status = 'running' then apex_lang.message('APP_COMPLETE_STEP')
            when sbfl.sbfl_status = 'waiting for timer' then apex_lang.message('APP_RESCHEDULE_TIMER')
          end as quick_action_label 
        , case 
            when sbfl.sbfl_status = 'error' then 'restart-step'
            when sbfl.sbfl_status = 'running' then 'complete-step'
            when sbfl.sbfl_status = 'waiting for timer' then 'reschedule-timer'
          end as quick_action 
        , case when sbfl.sbfl_status = 'waiting for timer' then ' @ ' || sbfl.timr_start_on at time zone sessiontimezone end as timer_status_info
    from flow_subflows_vw sbfl
with read only
;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0008_subflows_debug_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Debug subflow view exposing all internal columns, status icons, and action controls (not installed by default)'
  )]';
    execute immediate q'[alter view flow_p0008_subflows_debug_vw modify (sbfl_current annotations (add content 'Display name of the current BPMN object (from sbfl_current_name)'))]';
    execute immediate q'[alter view flow_p0008_subflows_debug_vw modify (calling_object annotations (add content 'Display name of the calling object or Main Diagram for the root level'))]';
    execute immediate q'[alter view flow_p0008_subflows_debug_vw modify (sbfl_starting_object annotations (add content 'Display name of the subflow starting object'))]';
    execute immediate q'[alter view flow_p0008_subflows_debug_vw modify (sbfl_status_icon annotations (add content 'FA icon CSS class for the subflow status'))]';
    execute immediate q'[alter view flow_p0008_subflows_debug_vw modify (actions annotations (add content 'Null placeholder for inline actions column'))]';
    execute immediate q'[alter view flow_p0008_subflows_debug_vw modify (checkbox annotations (add content 'APEX checkbox widget with status, process, step key, and reservation data attributes'))]';
    execute immediate q'[alter view flow_p0008_subflows_debug_vw modify (quick_action_icon annotations (add content 'FA icon CSS class for the applicable quick action'))]';
    execute immediate q'[alter view flow_p0008_subflows_debug_vw modify (quick_action_label annotations (add content 'Translated label for the quick action button'))]';
    execute immediate q'[alter view flow_p0008_subflows_debug_vw modify (quick_action annotations (add content 'Action identifier string used by the JavaScript action handler'))]';
    execute immediate q'[alter view flow_p0008_subflows_debug_vw modify (timer_status_info annotations (add content 'Formatted scheduled timer time for subflows waiting for a timer'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0008_subflows_vw
as
  select sbfl.sbfl_id
       , sbfl.sbfl_prcs_id
       , sbfl.sbfl_current_name as sbfl_current
       , sbfl.sbfl_current as sbfl_current_bpmn_id
       , sbfl.sbfl_iteration_path
       , sbfl.sbfl_step_key
       , sbfl.sbfl_sbfl_dgrm_id
       , sbfl.sbfl_diagram_level
       , sbfl.sbfl_process_level
       , sbfl.sbfl_apex_task_id
       , sbfl.sbfl_loop_counter
       , sbfl.sbfl_loop_total_instances
       , sbfl.sbfl_scope
       , sbfl.sbfl_calling_sbfl
       , ( select nvl(objt.objt_name ,'Main Diagram')
             from flow_objects objt
             join flow_instance_diagrams prdg 
               on prdg.prdg_calling_objt = objt.objt_bpmn_id
              and prdg.prdg_calling_dgrm = objt.objt_dgrm_id
            where prdg.prdg_diagram_level = sbfl.sbfl_diagram_level ) as Calling_object
       , sbfl.sbfl_starting_object_name as sbfl_starting_object
       , sbfl.sbfl_last_update at time zone sessiontimezone as sbfl_last_update
       , sbfl.sbfl_status
       , case sbfl.sbfl_status
             when 'running'             then 'fa-play-circle-o'
             when 'created'             then 'fa-plus-circle-o'
             when 'completed'           then 'fa-check-circle-o'
             when 'terminated'          then 'fa-stop-circle-o'
             when 'suspended'           then 'fa-pause-circle-o'
             when 'error'               then 'fa-exclamation-circle-o'
             when 'split'               then 'fa-share-alt'
             when 'in subprocess'       then 'fa-share-alt'
             when 'in call activity'    then 'fa-share-alt'
             when 'in adhoc subprocess' then 'fa-box-arrow-in-east'
             when 'waiting at gateway'  then 'fa-hand-stop-o'
             when 'waiting for timer'   then 'fa-clock-o'
             when 'waiting for event'   then 'fa-hand-stop-o'
             when 'waiting for approval'then 'fa-question-square-o'
             when 'waiting for message' then 'fa-envelope-o'
             when 'waiting iterations'  then 'fa-align-justify fa-rotate-90'
             when 'iterating'           then 'fa-align-justify fa-rotate-90'
             when 'delete on resume'    then 'fa-trash fam-pause fam-is-danger'
             when 'restart on resume'   then 'fa-pause-circle-o'
             when 'canceling task'      then 'fa-trash fam-play fam-is-danger'
         end as sbfl_status_icon
       , sbfl.sbfl_priority
       , sbfl.sbfl_due_on
       , sbfl.timr_start_on at time zone sessiontimezone as sbfl_timr_start_on
       , sbfl.sbfl_current_lane_name as sbfl_current_lane
       , sbfl.sbfl_reservation
       , sbfl.sbfl_potential_users
       , sbfl.sbfl_potential_groups
       , sbfl.sbfl_excluded_users
       , null as actions   
       , apex_item.checkbox2(p_idx => 2, p_value => sbfl.sbfl_id, p_attributes => 'data-status="'|| sbfl.sbfl_status ||'" data-prcs="'|| sbfl.sbfl_prcs_id ||'" data-key="'|| sbfl.sbfl_step_key ||'" data-reservation="'|| sbfl.sbfl_reservation ||'"') as checkbox
        , case 
            when sbfl.sbfl_status = 'error' then 'fa-redo-arrow'
            when sbfl.sbfl_status = 'running' then 'fa-sign-out'
            when sbfl.sbfl_status = 'waiting for timer' then 'fa-clock-o'
            when sbfl.sbfl_status = 'in adhoc subprocess' then 'fa-box-arrow-in-east'
          end as quick_action_icon 
        , case 
            when sbfl.sbfl_status = 'error' then apex_lang.message('APP_RESTART_STEP')
            when sbfl.sbfl_status = 'running' then apex_lang.message('APP_COMPLETE_STEP')
            when sbfl.sbfl_status = 'waiting for timer' then apex_lang.message('APP_RESCHEDULE_TIMER')
            when sbfl.sbfl_status = 'in adhoc subprocess' then apex_lang.message('APP_ADHOC_DETAILS')
          end as quick_action_label 
        , case 
            when sbfl.sbfl_status = 'error' then 'restart-step'
            when sbfl.sbfl_status = 'running' then 'complete-step'
            when sbfl.sbfl_status = 'waiting for timer' then 'reschedule-timer'
            when sbfl.sbfl_status = 'in adhoc subprocess' then 'open-adhoc-activities'
          end as quick_action 
        , case when sbfl.sbfl_status = 'waiting for timer' then ' @ ' || sbfl.timr_start_on at time zone sessiontimezone end as timer_status_info
    from flow_subflows_vw sbfl
with read only
;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0008_subflows_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Subflow list with status icons, quick action controls, and checkbox widget for engine app page 8'
  )]';
    execute immediate q'[alter view flow_p0008_subflows_vw modify (sbfl_current annotations (add content 'Display name of the current BPMN object'))]';
    execute immediate q'[alter view flow_p0008_subflows_vw modify (sbfl_current_bpmn_id annotations (add content 'Raw BPMN ID of the current object'))]';
    execute immediate q'[alter view flow_p0008_subflows_vw modify (calling_object annotations (add content 'Display name of the calling object or Main Diagram for the root level'))]';
    execute immediate q'[alter view flow_p0008_subflows_vw modify (sbfl_starting_object annotations (add content 'Display name of the subflow starting object'))]';
    execute immediate q'[alter view flow_p0008_subflows_vw modify (sbfl_status_icon annotations (add content 'FA icon CSS class for the subflow status'))]';
    execute immediate q'[alter view flow_p0008_subflows_vw modify (sbfl_timr_start_on annotations (add content 'Scheduled timer start time in session timezone'))]';
    execute immediate q'[alter view flow_p0008_subflows_vw modify (sbfl_current_lane annotations (add content 'Display name of the lane where the current step is executing'))]';
    execute immediate q'[alter view flow_p0008_subflows_vw modify (actions annotations (add content 'Null placeholder for inline actions column'))]';
    execute immediate q'[alter view flow_p0008_subflows_vw modify (checkbox annotations (add content 'APEX checkbox widget with status, process, step key, and reservation data attributes'))]';
    execute immediate q'[alter view flow_p0008_subflows_vw modify (quick_action_icon annotations (add content 'FA icon CSS class for the quick action'))]';
    execute immediate q'[alter view flow_p0008_subflows_vw modify (quick_action_label annotations (add content 'Translated label for the quick action button'))]';
    execute immediate q'[alter view flow_p0008_subflows_vw modify (quick_action annotations (add content 'Action identifier string for the JavaScript handler'))]';
    execute immediate q'[alter view flow_p0008_subflows_vw modify (timer_status_info annotations (add content 'Formatted timer time for subflows waiting for a timer'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0008_variables_vw
as
  select apex_item.checkbox( p_idx => 3, p_value => prov_var_name, p_attributes => 'data-prcs="'|| prov_prcs_id || '"') as checkbox,
       null as action,
       prov_prcs_id,
       prov_var_name,
       prov_var_name_uc,
       prov_var_type,
       prov_scope, 
       ( select nvl(objt.objt_name, 'Main Diagram')
           from flow_instance_diagrams prdg 
         left join flow_objects objt
             on prdg.prdg_calling_objt = objt.objt_bpmn_id
            and prdg.prdg_calling_dgrm = objt.objt_dgrm_id
          where prdg.prdg_diagram_level = prov_scope 
            and prdg.prdg_prcs_id =prov_prcs_id) as Calling_object,
       case
            when prov_var_vc2  is not null then prov_var_vc2
            when prov_var_num  is not null then cast(prov_var_num as varchar2(4000))
            when prov_var_date is not null then to_char(prov_var_date, coalesce(v('APP_DATE_TIME_FORMAT'), 'YYYY-MM-DD HH24:MI:SS'))
            when prov_var_clob is not null then cast(dbms_lob.substr(prov_var_clob, 1000) as varchar2(4000))
            when prov_var_tstz is not null then to_char(prov_var_tstz, coalesce(v('NLS_TIMESTAMP_TZ_FORMAT'),'YYYY-MM-DD HH24:MI:SS TZR'))
            when prov_var_json is not null then cast(dbms_lob.substr(prov_var_json, 1000) as varchar2(4000))
        end as prov_var_value,
        case when instr(prov_var_name, ':route') > 0 then 'true' else 'false' end is_gateway_route
    from flow_instance_variables_vw
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0008_variables_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Process variables with coalesced display value, gateway route flag, and checkbox widget for engine app page 8'
  )]';
    execute immediate q'[alter view flow_p0008_variables_vw modify (checkbox annotations (add content 'APEX checkbox widget with process ID data attribute'))]';
    execute immediate q'[alter view flow_p0008_variables_vw modify (action annotations (add content 'Null placeholder for an inline action column'))]';
    execute immediate q'[alter view flow_p0008_variables_vw modify (calling_object annotations (add content 'Display name of the variable scope diagram or Main Diagram'))]';
    execute immediate q'[alter view flow_p0008_variables_vw modify (prov_var_value annotations (add content 'Variable value coalesced across all typed columns as VARCHAR2'))]';
    execute immediate q'[alter view flow_p0008_variables_vw modify (is_gateway_route annotations (add content 'True/false string indicating whether this variable is a gateway routing control'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0010_instances_vw
as
   select prcs_id
        , prcs_name
        , prcs_dgrm_id
        , prcs_dgrm_name
        , prcs_dgrm_version
        , prcs_dgrm_status
        , prcs_dgrm_category
        , prcs_status
        , prcs_dgrm_status_icon
        , prcs_priority
        , prcs_logging_level
        , prcs_status_icon
        , prcs_due_on
        , prcs_was_altered
        , prcs_init_date
        , prcs_last_update
        , prcs_business_ref
        , null as btn
        , apex_item.checkbox2(p_idx => 1, p_value => prcs_id, p_attributes => 'data-prcs = "' || prcs_id || '" data-status = "' || prcs_status ||'"') as checkbox
        , null as quick_action
     from ( select prcs_id
                 , prcs_name
                 , dgrm_id as prcs_dgrm_id
                 , dgrm_name as prcs_dgrm_name
                 , dgrm_version as prcs_dgrm_version
                 , dgrm_status as prcs_dgrm_status
                 , case dgrm_status
                  when 'draft' then 'fa fa-wrench'
                  when 'released' then 'fa fa-check'
                  when 'deprecated' then 'fa fa-ban'
                  when 'archived' then 'fa fa-archive'
                end as prcs_dgrm_status_icon
                 , prcs_priority
                 , prcs_logging_level
                 , dgrm_category as prcs_dgrm_category
                 , prcs_status
                 , prcs_due_on at time zone sessiontimezone as prcs_due_on
                 , prcs_was_altered
                 , prcs_init_ts at time zone sessiontimezone as prcs_init_date
                 , prcs_last_update at time zone sessiontimezone as prcs_last_update
                 , prcs_business_ref
                 , case prcs_status
                     when 'running' then 'fa-play-circle-o'
                     when 'created' then 'fa-plus-circle-o'
                     when 'suspended' then 'fa-pause-circle-o'
                     when 'completed' then 'fa-check-circle-o'
                     when 'terminated' then 'fa-stop-circle-o'
                     when 'error' then 'fa-exclamation-circle-o'
                   end as prcs_status_icon
              from flow_instances_vw
          )
with read only
;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0010_instances_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Process instances with diagram and status icons, action placeholders, and checkbox widget for engine app page 10'
  )]';
    execute immediate q'[alter view flow_p0010_instances_vw modify (prcs_dgrm_status_icon annotations (add content 'FA icon CSS class for the diagram status'))]';
    execute immediate q'[alter view flow_p0010_instances_vw modify (prcs_status_icon annotations (add content 'FA icon CSS class for the process instance status'))]';
    execute immediate q'[alter view flow_p0010_instances_vw modify (btn annotations (add content 'Null placeholder for an action button column'))]';
    execute immediate q'[alter view flow_p0010_instances_vw modify (checkbox annotations (add content 'APEX checkbox widget with process ID and status data attributes'))]';
    execute immediate q'[alter view flow_p0010_instances_vw modify (quick_action annotations (add content 'Null placeholder for a quick action column'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0013_attributes_vw
as
   with datas as (
      select 
         objt_attributes as attributes,
         objt_dgrm_id as dgrm_id,
         objt_bpmn_id as bpmn_id
      from flow_objects
      where objt_attributes is not null
      union all
      select 
         conn_attributes as attributes,
         conn_dgrm_id as dgrm_id,
         conn_bpmn_id as bpmn_id
      from flow_connections
      where conn_attributes is not null
   )
   select 
      json_query(attributes, '$' returning clob pretty) as json_attributes,
      dgrm_id,
      bpmn_id 
   from datas
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0013_attributes_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'BPMN object and connection extension attributes as formatted JSON for the debug panel in engine app page 13'
  )]';
    execute immediate q'[alter view flow_p0013_attributes_vw modify (json_attributes annotations (add content 'Extension attributes of the BPMN object or connection formatted as pretty-printed JSON'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0013_called_diagrams_vw
as
   select 
      prdg.prdg_prdg_id,
      prdg.prdg_calling_dgrm,
      prdg.prdg_calling_objt,
      prdg.prdg_diagram_level,
      dgrm.dgrm_name,
      dgrm.dgrm_version,
      dgrm.dgrm_status,
      prdg.prdg_diagram_level as scope
   from flow_instance_diagrams prdg
   join flow_diagrams dgrm on dgrm.dgrm_id = prdg.prdg_dgrm_id
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0013_called_diagrams_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Called diagrams hierarchy for the active process instance in engine app page 13'
  )]';
    execute immediate q'[alter view flow_p0013_called_diagrams_vw modify (scope annotations (add content 'Diagram nesting level at which this called diagram is executing'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0013_expressions_vw
as
  select objt.objt_bpmn_id
       , expr.expr_set
       , expr.expr_var_name
       , expr.expr_var_type
       , expr.expr_type
       , expr.expr_expression
       , objt.objt_dgrm_id
       , case when instr(expr.expr_type, 'sql') > 0 then '<pre><code class="language-' || case when instr(expr.expr_type, 'plsql') > 0 then 'plsql' else 'sql' end ||'">' end as pretag
       , case when instr(expr.expr_type, 'sql') > 0 then '</code></pre>' end as posttag
    from flow_object_expressions expr
    join flow_objects objt
      on expr.expr_objt_id = objt.objt_id
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0013_expressions_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Step expression definitions with SQL syntax highlighting tags for the debug panel in engine app page 13'
  )]';
    execute immediate q'[alter view flow_p0013_expressions_vw modify (pretag annotations (add content 'HTML pre/code open tag with SQL or PL/SQL syntax highlighting class'))]';
    execute immediate q'[alter view flow_p0013_expressions_vw modify (posttag annotations (add content 'HTML pre/code close tag for expression code display'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0013_instance_log_vw
as
  select lgpr.lgpr_prcs_id
       , lgpr.lgpr_objt_id
       , lgpr.lgpr_prcs_name
       , lgpr.lgpr_business_id
       , lgpr.lgpr_prcs_event
       , case lgpr.lgpr_prcs_event
           when 'started' then 'fa-play-circle-o'
           when 'running' then 'fa-play-circle-o'
           when 'created' then 'fa-plus-circle-o'
           when 'completed' then 'fa-check-circle-o'
           when 'terminated' then 'fa-stop-circle-o'
           when 'error' then 'fa-exclamation-circle-o'
           when 'reset' then 'fa-undo'
           when 'restart step' then 'fa-undo'
         end as lgpr_prcs_event_icon
       , lgpr.lgpr_timestamp at time zone sessiontimezone as lgpr_timestamp
       , lgpr.lgpr_user
       , lgpr.lgpr_comment
       , lgpr_error_info
       , case when lgpr_error_info is not null then '<pre><code class="language-log">' end as pretag
       , case when lgpr_error_info is not null then '</code></pre>' end as posttag
    from flow_instance_event_log lgpr
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0013_instance_log_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Instance event log with event icons and error HTML formatting for engine app page 13'
  )]';
    execute immediate q'[alter view flow_p0013_instance_log_vw modify (lgpr_prcs_event_icon annotations (add content 'FA icon CSS class representing the event type'))]';
    execute immediate q'[alter view flow_p0013_instance_log_vw modify (pretag annotations (add content 'HTML pre/code open tag for error info display; null when no error'))]';
    execute immediate q'[alter view flow_p0013_instance_log_vw modify (posttag annotations (add content 'HTML pre/code close tag for error info display; null when no error'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0013_step_events_vw
as 
  select lgpr_prcs_id as lgpr_Process_ID
       , lgpr_objt_id as lgpr_Object_BPMN_ID
       , lgpr_sbfl_id as lgpr_Subflow_ID
       , lgpr_dgrm_id as lgpr_Diagram_ID
       , lgpr_step_key as lgpr_Step_Key
       , lgpr_prcs_event as lgpr_Event_type
       , lgpr_severity as Severity
       , lgpr_timestamp at time zone sessiontimezone as lgpr_Timestamp
       , lgpr_user as Lgpr_User
       , lgpr_error_info as lgpr_Error_Info
       , lgpr_apex_task_id as lgpr_APEX_Task_ID
       , lgpr_duration as lgpr_Duration
       , lgpr_comment as lgpr__Comment
    from flow_instance_event_log lgpr
    where lgpr_objt_id is not null
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0013_step_events_vw annotations
  ( add app     'Flows for APEX'
  , add type    'logging'
  , add content 'Step-level events with display-friendly column aliases for engine app page 13'
  )]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0013_step_log_vw
as
  select lgsf.lgsf_prcs_id
       , lgsf.lgsf_objt_id
       , lgsf.lgsf_sbfl_id
       , lgsf.lgsf_sbfl_process_level
       , lgsf.lgsf_step_key
       , lgsf.lgsf_last_completed
       , lgsf.lgsf_status_when_complete
       , lgsf.lgsf_was_current at time zone sessiontimezone as lgsf_was_current
       , lgsf.lgsf_started at time zone sessiontimezone as lgsf_started
       , lgsf.lgsf_completed at time zone sessiontimezone as lgsf_completed
       , lgsf.lgsf_reservation
       , lgsf.lgsf_user
       , lgsf.lgsf_apex_task_id
       , lgsf.lgsf_comment
    from flow_step_event_log lgsf
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0013_step_log_vw annotations
  ( add app     'Flows for APEX'
  , add type    'logging'
  , add content 'Step completion log with timezone-adjusted timestamps for engine app page 13'
  )]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0013_subflows_vw
as
  select sbfl.sbfl_id
       , sbfl.sbfl_prcs_id
       , sbfl.sbfl_step_key
       , sbfl.sbfl_process_level
       , sbfl.sbfl_diagram_level
       , sbfl.sbfl_scope
       , sbfl.sbfl_last_completed
       , sbfl.sbfl_current
       , sbfl.sbfl_status
       , sbfl.sbfl_became_current at time zone sessiontimezone as sbfl_became_current
       , sbfl.sbfl_work_started at time zone sessiontimezone as sbfl_work_started
       , sbfl.sbfl_reservation
       , sbfl.sbfl_last_update at time zone sessiontimezone as sbfl_last_update
       , sbfl.sbfl_apex_task_id
    from flow_subflows sbfl
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0013_subflows_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Subflows with timezone-adjusted timestamps for the debug panel in engine app page 13'
  )]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0013_variable_log_vw
as
  select lgvr_prcs_id
       , lgvr_objt_id
       , lgvr_var_name
       , lgvr_scope
       , lgvr_expr_set
       , lgvr_timestamp at time zone sessiontimezone as lgvr_timestamp
       , lgvr_var_type
       , case
           when lgvr_var_vc2  is not null then lgvr_var_vc2
           when lgvr_var_num  is not null then cast(lgvr_var_num as varchar2(4000))
           when lgvr_var_date is not null then to_char(lgvr_var_date, v('APP_DATE_TIME_FORMAT'))
           when lgvr_var_clob is not null then cast(dbms_lob.substr(lgvr_var_clob, 1000) as varchar2(4000))
           when lgvr_var_tstz is not null then to_char(lgvr_var_tstz, v('NLS_TIMESTAMP_TZ_FORMAT'))
           when lgvr_var_json is not null then cast(dbms_lob.substr(lgvr_var_json, 1000) as varchar2(4000))
         end as lgvr_value
    from flow_variable_event_log
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0013_variable_log_vw annotations
  ( add app     'Flows for APEX'
  , add type    'logging'
  , add content 'Variable change log with type-coalesced display value for engine app page 13'
  )]';
    execute immediate q'[alter view flow_p0013_variable_log_vw modify (lgvr_value annotations (add content 'Variable value coalesced across all typed columns as VARCHAR2'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0014_instance_log_vw
as
  select lgpr.lgpr_prcs_id
       , lgpr.lgpr_objt_id
       , lgpr.lgpr_prcs_name
       , lgpr.lgpr_business_id
       , lgpr.lgpr_prcs_event
       , case lgpr.lgpr_prcs_event
           when 'started' then 'fa-play-circle-o'
           when 'running' then 'fa-play-circle-o'
           when 'created' then 'fa-plus-circle-o'
           when 'completed' then 'fa-check-circle-o'
           when 'terminated' then 'fa-stop-circle-o'
           when 'error' then 'fa-exclamation-circle-o'
           when 'reset' then 'fa-undo'
           when 'restart step' then 'fa-undo'
           when 'rescheduled' then 'fa-clock-o'
         end as lgpr_prcs_event_icon
       , lgpr.lgpr_timestamp at time zone sessiontimezone as lgpr_timestamp
       , lgpr.lgpr_user
       , lgpr.lgpr_severity
       , lgpr.lgpr_comment
       , lgpr_error_info
       , case when lgpr_error_info is not null then '<pre><code class="language-log">' end as pretag
       , case when lgpr_error_info is not null then '</code></pre>' end as posttag
    from flow_instance_event_log lgpr
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0014_instance_log_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Instance event log with event icons and error HTML formatting for engine app page 14'
  )]';
    execute immediate q'[alter view flow_p0014_instance_log_vw modify (lgpr_prcs_event_icon annotations (add content 'FA icon CSS class representing the event type'))]';
    execute immediate q'[alter view flow_p0014_instance_log_vw modify (pretag annotations (add content 'HTML pre/code open tag for error info display; null when no error'))]';
    execute immediate q'[alter view flow_p0014_instance_log_vw modify (posttag annotations (add content 'HTML pre/code close tag for error info display; null when no error'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0014_step_log_vw
as
  select distinct lgsf.lgsf_prcs_id
                , coalesce(objt.objt_name, lgsf.lgsf_objt_id) as completed_object
                , lgsf.lgsf_step_key
                , lgsf.lgsf_sbfl_id
                , lgsf.lgsf_sbfl_process_level
                , lgsf.lgsf_last_completed
                , lgsf.lgsf_status_when_complete
                , lgsf.lgsf_was_current at time zone sessiontimezone as lgsf_was_current
                , lgsf.lgsf_started at time zone sessiontimezone as lgsf_started
                , lgsf.lgsf_completed at time zone sessiontimezone as lgsf_completed
                , lgsf.lgsf_reservation
                , lgsf.lgsf_user
                , lgsf.lgsf_apex_task_id
                , lgsf.lgsf_comment
             from flow_step_event_log lgsf
             join flow_objects objt
               on lgsf.lgsf_objt_id = objt.objt_bpmn_id
              and lgsf.lgsf_sbfl_dgrm_id = objt.objt_dgrm_id
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0014_step_log_vw annotations
  ( add app     'Flows for APEX'
  , add type    'logging'
  , add content 'Step completion log with object name lookup and timezone-adjusted timestamps for engine app page 14'
  )]';
    execute immediate q'[alter view flow_p0014_step_log_vw modify (completed_object annotations (add content 'Display name of the completed BPMN object, falling back to the BPMN ID'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0014_subflows_vw
as
  select distinct sbfl.sbfl_id
                , sbfl.sbfl_prcs_id
                , sbfl.sbfl_step_key
                , sbfl.sbfl_process_level
                , sbfl.sbfl_diagram_level
                , sbfl.sbfl_scope
                , sbfl.sbfl_last_completed
                , coalesce(objt.objt_name, sbfl.sbfl_current) as current_object
                , sbfl.sbfl_status
                , sbfl.sbfl_became_current at time zone sessiontimezone as sbfl_became_current
                , sbfl.sbfl_work_started at time zone sessiontimezone as sbfl_work_started
                , sbfl.sbfl_reservation
                , sbfl.sbfl_last_update at time zone sessiontimezone as sbfl_last_update
             from flow_subflows sbfl
             join flow_objects objt
               on sbfl.sbfl_current = objt.objt_bpmn_id
              and sbfl.sbfl_dgrm_id = objt.objt_dgrm_id
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0014_subflows_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Subflows with object name lookup and timezone-adjusted timestamps for engine app page 14'
  )]';
    execute immediate q'[alter view flow_p0014_subflows_vw modify (current_object annotations (add content 'Display name of the current BPMN object'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0014_variable_log_vw
as
  select lgvr_prcs_id
       , lgvr_sbfl_id
       , lgvr_objt_id
       , lgvr_var_name
       , lgvr_scope
       , lgvr_expr_set
       , lgvr_timestamp at time zone sessiontimezone as lgvr_timestamp
       , lgvr_user
       , lgvr_var_type
       , case
           when lgvr_var_vc2  is not null then lgvr_var_vc2
           when lgvr_var_num  is not null then cast(lgvr_var_num as varchar2(4000))
           when lgvr_var_date is not null then to_char(lgvr_var_date, v('APP_DATE_TIME_FORMAT'))
           when lgvr_var_clob is not null then cast(dbms_lob.substr(lgvr_var_clob, 1000) as varchar2(4000))
           when lgvr_var_tstz is not null then to_char(lgvr_var_tstz, v('NLS_TIMESTAMP_TZ_FORMAT'))
           when lgvr_var_json is not null then cast(dbms_lob.substr(lgvr_var_json, 1000) as varchar2(4000))
         end as lgvr_value
    from flow_variable_event_log
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0014_variable_log_vw annotations
  ( add app     'Flows for APEX'
  , add type    'logging'
  , add content 'Variable change log with type-coalesced display value for engine app page 14'
  )]';
    execute immediate q'[alter view flow_p0014_variable_log_vw modify (lgvr_value annotations (add content 'Variable value coalesced across all typed columns as VARCHAR2'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_p0019_vw as
with sbfl_counts as (
    select p.prcs_dgrm_id dgrm_id, 
           s.sbfl_current steps, 
           case s.sbfl_status
             when 'error'     then 'error'
             when 'suspended' then 'suspended'
             else                  'running'
           end as badge_category,
           count(s.sbfl_id) numprocs
    from   flow_subflows s
    join   flow_processes p
    on     s.sbfl_prcs_id = p.prcs_id
    where  p.prcs_status in ('error', 'suspended', 'running')
    and    s.sbfl_status in ('error', 'suspended', 'running', 'waiting for message', 'waiting for approval', 
                             'waiting at gateway', 'waiting for timer', 'in subprocess','in call activity', 'iterating')
    group  by p.prcs_dgrm_id
            , s.sbfl_current
            , case s.sbfl_status
                when 'error'     then 'error'
                when 'suspended' then 'suspended'
                else                  'running'
              end
),
step_labels as (
    select sc.dgrm_id,
           sc.steps,
           json_arrayagg(
             json_object(
               key 'position' value case sc.badge_category
                                   when 'running' then 'TopLeft'
                                   when 'suspended' then 'TopRight'
                                   else 'BottomLeft'
                                 end,
               key 'shape' value 'circle',
               key 'label' value sc.numprocs,
               key 'textColor' value '#ffffff',
               key 'backgroundColor' value case sc.badge_category 
                                           when 'running' then '#43A047'
                                           when 'suspended' then '#056ac8'
                                           else '#E53935'
                                         end
             )
           ) as labels
    from sbfl_counts sc
    group by sc.dgrm_id, sc.steps
), 
badges_data as (
    select dgrm_id,
           json_objectagg(
             key sl.steps value sl.labels
           ) as badges_data
    from     step_labels sl
    group by sl.dgrm_id
)
select  d.dgrm_id,
        d.dgrm_name,
        d.dgrm_content,
        bd.badges_data
from flow_diagrams d
left outer join badges_data bd
on   bd.dgrm_id = d.dgrm_id
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0019_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Diagrams with running step badge overlay data as JSON for the process viewer in engine app page 19'
  , add note    'This view is intended for use in the engine application and may be subject to change. Use only for querying diagram data for a single instance to display in the viewer, not for other purposes.'
  )]';
    execute immediate q'[alter view flow_p0019_vw modify (badges_data annotations (add content 'JSON object mapping BPMN element IDs to badge configuration arrays for the viewer overlay'))]';
  end if;
end;
/

whenever sqlerror exit failure

/* 
-- Flows for APEX - flow_p0020_instance_timeline_vw.sql
-- 
--
-- Modified    09-Jul-2025  Louis Moreaux, Talan
--
-- This view is used in the page 20 of the engine app
-- Don't use it in your own application
--
--
*/
create or replace view flow_p0020_instance_timeline_vw as
  select prcs_id
     , subflow
     , step_key
     , process_level
     , objt
     , object_type
     , object_sub_type
     , bpmn_icon
     , bpmn_super_type
     , performed_on
     , lower(performed_by) user_name
     , severity
     , operation as event_type
     , event_comment
     , case operation
        when 'current step' then 'is-new'
        when 'step started' then 'is-updated'
        when 'step completed' then 'is-new'
        when 'completed' then 'is-removed'
        when 'started' then 'is-new'
        when 'created' then 'is-new'
        when 'reset' then 'is-removed'
        when 'error' then 'is-removed'
        when 'variable set' then 'is-updated'
        when 'Gateway Processed' then 'is-updated'
        when 'start called model' then 'is-new'
        when 'finish called model' then 'is-new'
       end as event_status
     , case operation
        when 'current step' then 'fa fa-circle-o'
        when 'step started' then 'fa fa-play-circle-o'
        when 'step interrupted' then 'fa fa-pause-circle-o'
        when 'step completed' then 'fa fa-check-circle-o'
        when 'completed' then 'fa fa-dot-circle-o'
        when 'started' then 'fa fa-circle-o'
        when 'created' then 'fa fa-server-new'
        when 'reset' then 'fa fa-fast-backward'
        when 'error' then 'fa fa-exclamation-circle'
        when 'variable set' then 'fa fa-window-terminal'
        when 'Gateway Processed' then 'fa fa-index'   
        when 'start called model' then 'fa fa-box-arrow-in-south'
        when 'finish called model' then 'fa fa-box-arrow-out-north'
       end as event_icon
from flow_instance_events_vw;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0020_instance_timeline_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Timeline of process instance events with operation types, icons, and APEX timeline CSS classes for engine app page 20'
  , add note    'This view is intended for use in the engine application and may be subject to change. Use only for single instance timelines, not for querying across multiple instances or for other applications.'
  )]';
    execute immediate q'[alter view flow_p0020_instance_timeline_vw modify (user_name annotations (add content 'Username in lowercase'))]';
    execute immediate q'[alter view flow_p0020_instance_timeline_vw modify (event_type annotations (add content 'Event operation type label (aliased from operation)'))]';
    execute immediate q'[alter view flow_p0020_instance_timeline_vw modify (event_status annotations (add content 'APEX timeline CSS class for the event (is-new, is-updated, is-removed)'))]';
    execute immediate q'[alter view flow_p0020_instance_timeline_vw modify (event_icon annotations (add content 'FA icon CSS class representing the event operation type'))]';
  end if;
end;
/

whenever sqlerror exit failure

/* 
-- Flows for APEX - flow_p0022_adhoc_activities_vw.sql
-- 
-- (c) Copyright Flowquest Limited and / or its affiliates, 2025-2026.
--
-- todo - should this be a materialized view?
--
-- Created    15-Nov-2025  Richard Allen,  Flowquest Limited
*/
create or replace view flow_p0022_adhoc_activities_vw as
  select  dgrm_id
        , subprocess_bpmn_id
        , activity_bpmn_id
        , activity_name
        , activity_description
        , activity_grouping
        , activity_display_order
        , activity_tag_name
        , activity_is_repeatable
        , task_list_visibility
        , null as actions
        --, apex_item.checkbox2(p_idx => 2, p_value => sbfl.sbfl_id, p_attributes => 'data-prcs="'|| sbfl.sbfl_prcs_id ||'" data-key="'|| sbfl.sbfl_step_key ||'" ') as checkbox
        , 'fa-play-circle-o' as quick_action_icon 
        , apex_lang.message('START-ADHOC-ACTIVITY') as quick_action_label 
        , 'start-adhoc-activity' as quick_action 
    from flow_adhoc_activities_vw
with read only;

/* 
-- Flows for APEX - flow_p0022_startable_adhoc_activities_vw.sql
-- 
-- (c) Copyright Flowquest Limited and / or its affiliates, 2025-2026.
--
--
-- Created    15-Nov-2025  Richard Allen,  Flowquest Limited
*/
create or replace view flow_p0022_startable_adhoc_activities_vw as
  select fsaa.dgrm_id                              as  dgrm_id
       , fsaa.subproc_sbfl_id                      as  subproc_sbfl_id
       , fsaa.prcs_id                              as  prcs_id  
       , fsaa.subproc_step_key                     as  subproc_step_key
       , fsaa.subproc_bpmn_id                      as  subproc_bpmn_id
       , fsaa.activity_bpmn_id                     as  activity_bpmn_id
       , fsaa.activity_name                        as  activity_name 
       , fsaa.activity_description                 as  activity_description
       , fsaa.activity_grouping                    as  activity_grouping
       , fsaa.activity_display_order               as  activity_display_order
       , fsaa.activity_tag_name                    as  activity_tag_name
       , (select bpmn_icon 
          from flow_bpmn_types 
          where bpmn_tag_name = fsaa.activity_tag_name 
          and rownum = 1)                          as  activity_icon
       , fsaa.activity_is_repeatable               as  activity_is_repeatable
              , case when fsaa.activity_is_repeatable = 'Y' 
              then apex_lang.message('IS-REPEATABLE')
         end                                       as  badge_label
       , case when fsaa.activity_is_repeatable = 'Y' 
              then 't-Badge t-Badge--simple t-Badge--sm t-Badge--info'
         end                                       as  badge_css_class
       , NULL                                      as  actions
       , 'fa-play-circle-o'                        as  quick_action_icon
       , apex_lang.message('START-ADHOC-ACTIVITY') as  quick_action_label
       , 'start-adhoc-activity'                    as  quick_action
    from flow_startable_adhoc_activities_vw fsaa
with read only;

-- 
-- (c) Copyright Flowquest Limited and / or its affiliates, 2025-2026.
--
--
-- Created    15-Nov-2025  Richard Allen,  Flowquest Limited
-- Modified   06-Jun-2026  Richard Allen,  Flowquest Limited

create or replace view flow_p0022_started_adhoc_activities_vw as
  select ahsf.ahsf_sbfl_id                             as  sbfl_id
       , ahsp.ahsp_prcs_id                             as  prcs_id 
       , ahsp.ahsp_dgrm_id                             as  dgrm_id
       , ahsp.ahsp_bpmn_id                             as  subproc_bpmn_id  
       , ahsp.ahsp_sbfl_id                             as  subproc_sbfl_id 
       , ahsp.ahsp_step_key                            as  subproc_step_key
       , ahsf.ahsf_starting_object                     as  starting_object
       , (select coalesce(objt.objt_name, ahsf.ahsf_starting_object)
               from flow_objects objt
              where objt.objt_dgrm_id  = ahsp.ahsp_dgrm_id
                and objt.objt_bpmn_id  = ahsf.ahsf_starting_object)
                                                       as  starting_object_name
       , ahsf.ahsf_starting_step_key                   as  starting_step_key
       , ahsf.ahsf_repeat_count                        as  repeat_count
       , ahsf.ahsf_status                              as  status
       , case ahsf.ahsf_status
             when 'running' then 'fa-play-circle-o'
             when 'created' then 'fa-plus-circle-o'
             when 'completed' then 'fa-check-circle-o'
             when 'terminated' then 'fa-stop-circle-o'
             when 'suspended' then 'fa-pause-circle-o'
             when 'error' then 'fa-exclamation-circle-o'
             when 'split' then 'fa fa-share-alt'
             when 'in subprocess' then 'fa fa-share-alt'
             when 'in call activity' then 'fa fa-share-alt'
             when 'in adhoc subprocess' then 'fa fa-user-play'
             when 'waiting at gateway' then 'fa fa-hand-stop-o'
             when 'waiting for timer' then 'fa fa-clock-o'
             when 'waiting for event' then 'fa fa-hand-stop-o'
             when 'waiting for approval' then 'fa fa-question-square-o'
             when 'waiting for message' then 'fa fa-envelope-o'
             when 'waiting iterations' then 'fa fa-align-justify fa-rotate-90'
             when 'iterating' then 'fa fa-align-justify fa-rotate-90'
             when 'delete on resume' then 'fa fa-trash fam-pause fam-is-danger'
             when 'restart on resume' then 'fa fa-pause-circle-o'
             when 'canceling task' then 'fa fa-trash fam-play fam-is-danger'
         end as status_icon
       , ahsf.ahsf_start_time                          as  start_time
       , ahsf.ahsf_complete_time                       as  complete_time
       , json_query(ahsf.ahsf_inputs, '$' returning clob pretty)  as  inputs
       , json_query(ahsf.ahsf_outputs,'$' returning clob pretty)  as  outputs
    from flow_adhoc_subflows ahsf
    join flow_adhoc_subprocs ahsp
      on ahsf.ahsf_ahsp_id = ahsp.ahsp_id
    join flow_objects objt
      on objt.objt_dgrm_id  = ahsp.ahsp_dgrm_id
     and objt.objt_bpmn_id  = ahsf.ahsf_starting_object
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_p0022_started_adhoc_activities_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Started ad-hoc activities with inputs and outputs for engine app page 22'
  )]';
  end if;
end;
/
/* 
-- Flows for APEX - flow_p0024_message_start_listeners_vw.sql
-- 
-- (c) Copyright Flowquest Limited and / or its affiliates, 2026.
--
-- Admin view of active message start listeners.
-- These are permanent subscriptions registered when a diagram is released,
-- acting as persistent listeners that start a new process instance when
-- a matching message is received (msub_callback = 'bpmn:startEvent').
--
-- Created    31-May-2026  Richard Allen
*/
create or replace view flow_p0024_message_start_listeners_vw
as
   select mes.msub_id,
          mes.msub_message_name,
          mes.msub_key_name,
          mes.msub_callback_par        as msub_start_event_bpmn_id,
          mes.msub_payload_var,
          mes.msub_created,
          dgrm.dgrm_id,
          dgrm.dgrm_name,
          dgrm.dgrm_version,
          dgrm.dgrm_category,
          dgrm.dgrm_icon
     from flow_message_subscriptions_vw mes
     join flow_diagrams                 dgrm on dgrm.dgrm_id = mes.msub_dgrm_id
    where mes.msub_callback = 'bpmn:startEvent'
with read only;

create or replace package body flow_engine_app_api
as

  function apex_error_handling (
    p_error in apex_error.t_error 
  )
  return apex_error.t_error_result
  is
    l_result          apex_error.t_error_result;
    l_reference_id    number;
    l_constraint_name varchar2(255);
  begin
    l_result := apex_error.init_error_result (
                    p_error => p_error );
                    
    -- If it's an internal error raised by APEX, like an invalid statement or
    -- code which can't be executed, the error text might contain security sensitive
    -- information. To avoid this security problem we can rewrite the error to
    -- a generic error message and log the original error message for further
    -- investigation by the help desk.
    if p_error.is_internal_error then
      -- mask all errors that are not common runtime errors (Access Denied
      -- errors raised by application / page authorization and all errors
      -- regarding session and session state)
      if not p_error.is_common_runtime_error then
        -- log error for example with an autonomous transaction and return
        -- l_reference_id as reference#
        -- l_reference_id := log_error (
        --                       p_error => p_error );
        --

        -- Change the message to the generic error message which doesn't expose
        -- any sensitive information.
        l_result.message         := 'An unexpected internal application error has occurred. '||
                                    'Please fill a bug at  https://github.com/flowsforapex/apex-flowsforapex/issues'||
                                    ' for further investigation.';
        l_result.additional_info := null;
      end if;
    else
      -- Note: If you want to have friendlier ORA error messages, you can also define
      --       a text message with the name pattern APEX.ERROR.ORA-number
      --       There is no need to implement custom code for that.

      -- If it's a constraint violation like
      --
      --   -) ORA-00001: unique constraint violated
      --   -) ORA-02091: transaction rolled back (-> can hide a deferred constraint)
      --   -) ORA-02290: check constraint violated
      --   -) ORA-02291: integrity constraint violated - parent key not found
      --   -) ORA-02292: integrity constraint violated - child record found
      --
      -- we try to get a friendly error message from APEX Text Messages.
      -- If we don't find the constraint in APEX text message then create it
      if p_error.ora_sqlcode in (-1, -2091, -2290, -2291, -2292) then
        l_constraint_name := apex_error.extract_constraint_name (
                                   p_error => p_error );

        l_result.message := apex_lang.message( l_constraint_name );

      end if;

      -- If no associated page item/tabular form column has been set, we can use
      -- apex_error.auto_set_associated_item to automatically guess the affected
      -- error field by examine the ORA error for constraint names or column names.
      if l_result.page_item_name is null and l_result.column_alias is null then
          apex_error.auto_set_associated_item (
              p_error        => p_error,
              p_error_result => l_result );
      end if;
    end if;

    return l_result;
  end apex_error_handling;

  procedure handle_ajax
  as 
    l_error_occured boolean := false;
    l_url           varchar2(4000);
    l_clob          clob;
    l_before_prcs_status flow_instances_vw.prcs_status%type;
    l_after_prcs_status flow_instances_vw.prcs_status%type;
    l_reload boolean := false;

  begin
    apex_debug.message( p_message => 'Action: %s', p0 => apex_application.g_x01 );
    if instr(apex_application.g_x01, 'bulk-') > 0 then
      apex_debug.message( p_message => 'This is a bulk action');
      if ( upper(apex_application.g_x01) = 'BULK-COMPLETE-STEP' or upper(apex_application.g_x01) = 'BULK-RESTART-STEP' ) then
        select prcs_status
        into l_before_prcs_status
        from flow_instances_vw
        where prcs_id = apex_application.g_f01(1);
      end if;
      for i in apex_application.g_f01.first..apex_application.g_f01.last
      loop
        apex_debug.message( p_message => 'Action: %s, PRCS: %s', p0 => apex_application.g_x01, p1 => apex_application.g_f01(i) );
        case upper(apex_application.g_x01)
          when 'BULK-RESET-FLOW-INSTANCE' then
            flow_api_pkg.flow_reset( p_process_id => apex_application.g_f01(i), p_comment => apex_application.g_x02 );
          when 'BULK-START-FLOW-INSTANCE' then
            flow_api_pkg.flow_start( p_process_id => apex_application.g_f01(i) );
          when 'BULK-DELETE-FLOW-INSTANCE' then
            flow_api_pkg.flow_delete( p_process_id => apex_application.g_f01(i), p_comment => apex_application.g_x02 );
          when 'BULK-TERMINATE-FLOW-INSTANCE' then 
            flow_api_pkg.flow_terminate ( p_process_id => apex_application.g_f01(i), p_comment => apex_application.g_x02 );
          when 'BULK-RESERVE-STEP' then
            flow_api_pkg.flow_reserve_step
            (
              p_process_id => apex_application.g_f01(i)
            , p_subflow_id => apex_application.g_f02(i)
            , p_step_key   => apex_application.g_f03(i)
            , p_reservation => coalesce(apex_application.g_x02, V('APP_USER'))
            );
          when 'BULK-RELEASE-STEP' then
            flow_api_pkg.flow_release_step
            (
              p_process_id => apex_application.g_f01(i)
            , p_subflow_id => apex_application.g_f02(i)
            , p_step_key   => apex_application.g_f03(i)
            );        
          when 'BULK-COMPLETE-STEP' then
            flow_api_pkg.flow_complete_step
            (
              p_process_id => apex_application.g_f01(i)
            , p_subflow_id => apex_application.g_f02(i)
            , p_step_key   => apex_application.g_f03(i)
            );
          when 'BULK-RESTART-STEP' then 
            flow_api_pkg.flow_restart_step 
            (
              p_process_id => apex_application.g_f01(i)
            , p_subflow_id => apex_application.g_f02(i)
            , p_step_key   => apex_application.g_f03(i)
            , p_comment       => apex_application.g_x02           
            );
          when 'BULK-DELETE-PROCESS-VARIABLE' then 
            flow_process_vars.delete_var(
              pi_prcs_id  => apex_application.g_f01(i)
            , pi_var_name => apex_application.g_f02(i)
            , pi_scope    => apex_application.g_f03(i)
          );
          when 'BULK-RESCHEDULE-TIMER' then
          flow_api_pkg.flow_reschedule_timer(
              p_process_id    => apex_application.g_f01(i)
            , p_subflow_id    => apex_application.g_f02(i)
            , p_step_key      => apex_application.g_f03(i)
            , p_is_immediate  => case apex_application.g_x02 when 'Y' then true end
            , p_new_timestamp => case apex_application.g_x03 when 'N' then to_timestamp(apex_application.g_x06, v('APP_NLS_TIMESTAMP_FORMAT')) end
            , p_comment       => apex_application.g_x04
          );
          else
            apex_error.add_error
            (
              p_message          => 'Unknow action requested.'
            , p_display_location => apex_error.c_on_error_page
            );
        end case;
      end loop;
      if ( upper(apex_application.g_x01) = 'BULK-COMPLETE-STEP' or upper(apex_application.g_x01) = 'BULK-RESTART-STEP' ) then
        select prcs_status
        into l_after_prcs_status
        from flow_instances_vw
        where prcs_id = apex_application.g_f01(1);

        if l_before_prcs_status != l_after_prcs_status then
          l_reload := true;
        end if;
      end if;
    else
      apex_debug.message( p_message => 'Action: %0, PRCS: %1, SBFL: %2, STEP KEY: %3', p0 => apex_application.g_x01, 
      p1 => apex_application.g_x02, p2 => apex_application.g_x03 , p3 => apex_application.g_x04);

      if upper( apex_application.g_x01 )in ('COMPLETE-STEP', 'RESTART-STEP' ,'FORCE-NEXT-STEP') then
        select prcs_status
        into l_before_prcs_status
        from flow_instances_vw
        where prcs_id = apex_application.g_x02;
      end if;


      case upper(apex_application.g_x01)
        when 'RESET-FLOW-INSTANCE' then
          flow_api_pkg.flow_reset( p_process_id => apex_application.g_x02, p_comment => apex_application.g_x03 );
        when 'STEP-TIMERS' then
          flow_api_pkg.step_timers;
        when 'START-FLOW-INSTANCE' then
          flow_api_pkg.flow_start( p_process_id => apex_application.g_x02 );
        when 'DELETE-FLOW-INSTANCE' then
          flow_api_pkg.flow_delete( p_process_id => apex_application.g_x02, p_comment => apex_application.g_x03 );
          l_url := apex_page.get_url(
                p_page => 10
              , p_clear_cache => 10
          );
        when 'SUSPEND-FLOW-INSTANCE' then 
          flow_admin_api.suspend_process( p_process_id => apex_application.g_x02, p_comment => apex_application.g_x03 );
        when 'RESUME-FLOW-INSTANCE' then 
          flow_admin_api.resume_process( p_process_id => apex_application.g_x02, p_comment => apex_application.g_x03 );
        when 'RESERVE-STEP' then
          flow_api_pkg.flow_reserve_step
          (
            p_process_id => apex_application.g_x02
          , p_subflow_id => apex_application.g_x03
          , p_step_key   => apex_application.g_x04
          , p_reservation => coalesce(apex_application.g_x05, V('APP_USER'))
          );
        when 'TERMINATE-FLOW-INSTANCE' then 
          flow_api_pkg.flow_terminate ( p_process_id => apex_application.g_x02, p_comment => apex_application.g_x03 );
        when 'RELEASE-STEP' then
          flow_api_pkg.flow_release_step
          (
            p_process_id => apex_application.g_x02
          , p_subflow_id => apex_application.g_x03
          , p_step_key   => apex_application.g_x04
          );    
        when 'DELETE-ON-RESUME' then
          flow_admin_api.mark_subflow_for_deletion
          ( p_process_id => apex_application.g_x02 
          , p_subflow_id => apex_application.g_x03
          , p_comment    => apex_application.g_x04
          );
        when 'RETURN-PREV-GW-RESUME' then
          flow_admin_api.return_to_prior_gateway
          ( p_process_id => apex_application.g_x02 
          , p_subflow_id => apex_application.g_x03
          , p_comment    => apex_application.g_x05
          );
        when 'REPOSITION-SUBFLOW' then
          flow_admin_api.return_to_prior_step
          ( p_process_id => apex_application.g_x02 
          , p_subflow_id => apex_application.g_x03
          , p_new_step   => apex_application.g_x04
          , p_comment    => apex_application.g_x05
          );
        when 'REWIND-LAST-STEP' then
          flow_admin_api.return_to_last_step
          ( p_process_id => apex_application.g_x02 
          , p_subflow_id => apex_application.g_x03
--          , p_step_key   => apex_application.g_x04
          , p_comment    => apex_application.g_x05
          );
        when 'REWIND-SUBPROCESS-ON-RESUME' then
          flow_admin_api.rewind_from_subprocess
          ( p_process_id => apex_application.g_x02 
          , p_subflow_id => apex_application.g_x03
          , p_comment    => apex_application.g_x04
          );
        when 'REWIND-CALL-ACTIVITY-ON-RESUME' then
          flow_admin_api.rewind_from_call_activity
          ( p_process_id => apex_application.g_x02 
          , p_subflow_id => apex_application.g_x03
          , p_comment    => apex_application.g_x04
          );
        when 'REWIND-LINK-EVENT-ON-RESUME' then
          flow_admin_api.rewind_to_matched_throwing_link_event
          ( p_process_id => apex_application.g_x02 
          , p_subflow_id => apex_application.g_x03
          , p_comment    => apex_application.g_x04
          );
        when 'COMPLETE-STEP' then
          flow_api_pkg.flow_complete_step
          (
            p_process_id    => apex_application.g_x02
          , p_subflow_id    => apex_application.g_x03
          , p_step_key      => apex_application.g_x04
          );
                  apex_debug.message (p_message => 'ajax handler happy');
        when 'RESTART-STEP' then 
          flow_api_pkg.flow_restart_step 
          (
            p_process_id    => apex_application.g_x02
          , p_subflow_id    => apex_application.g_x03
          , p_step_key      => apex_application.g_x04
          , p_comment       => apex_application.g_x05       
          );
        when 'FORCE-NEXT-STEP' then 
          flow_admin_api.flow_force_next_step 
          (
            p_process_id    => apex_application.g_x02
          , p_subflow_id    => apex_application.g_x03
          , p_step_key      => apex_application.g_x04
          , p_comment       => apex_application.g_x05       
          );
        when 'START-ADHOC-ACTIVITY' then
          flow_api_pkg.flow_start_adhoc_activity 
          (
            p_process_id       => apex_application.g_x02
          , p_subflow_id       => apex_application.g_x03
          , p_activity_bpmn_id => apex_application.g_x04
          );
        when 'OPEN-ADHOC-ACTIVITIES' then
          l_url := apex_page.get_url(
              p_page => 22
            , p_items => 'P22_PRCS_ID,P22_SBFL_ID,P22_SUBPROC_STEP_KEY,P22_DGRM_ID,P22_SUBPROCESS_BPMN_ID'
            , p_values => apex_application.g_x02||','||apex_application.g_x03||','||apex_application.g_x04||
                          ','||apex_application.g_x05||','||apex_application.g_x06
            , p_clear_cache => 22
          );
        when 'FLOW-INSTANCE-AUDIT' then
          l_url := apex_page.get_url(
              p_page => 14
            , p_items => 'P14_PRCS_ID,P14_TITLE'
            , p_values => apex_application.g_x02||','||apex_application.g_x03
            , p_clear_cache => 'RP'
          );
        when 'SET-PROCESS-LOGGING-LEVEL' then
          flow_admin_api.set_process_logging_level
          (
            p_process_id     => apex_application.g_x02
          , p_logging_level  => apex_application.g_x03
          );  
        when 'EDIT-FLOW-DIAGRAM' then
          l_url := apex_page.get_url(
              p_page => 7
            , p_items => 'P7_DGRM_ID'
            , p_values => apex_application.g_x02
          );

        when 'PROCESS-VARIABLE-HISTORY' then
          l_url := apex_page.get_url(
              p_page => 21
            , p_items => 'P21_PRCS_ID,P21_VAR_NAME,P21_VAR_NAME_UC,P21_SCOPE'
            , p_values => apex_application.g_x02||','||apex_application.g_x03||','||apex_application.g_x04||','||apex_application.g_x05
          );  
        when 'INSTANCES-PER-STEP' then
          l_url := apex_page.get_url(
              p_page => 19
            , p_items => 'P19_DGRM_ID'
            , p_values => apex_application.g_x02
          );
        when 'OPEN-FLOW-INSTANCE-DETAILS' then
          l_url := apex_page.get_url(
              p_page => 8
            , p_items => 'P8_PRCS_ID'
            , p_values => apex_application.g_x02
            , p_clear_cache => 8
          );
        when 'VIEW-FLOW-INSTANCE' then
          l_url := apex_page.get_url(
              p_page => 12
            , p_items => 'P12_PRCS_ID'
            , p_values => apex_application.g_x02
            , p_clear_cache => 12
          );
        when 'PROCESS-VARIABLE' then
          case apex_application.g_x04
            when 'VARCHAR2' then
              flow_process_vars.set_var
              (
                pi_prcs_id   => apex_application.g_x02
              , pi_var_name  => apex_application.g_x03
              , pi_vc2_value => apex_application.g_x05
              , pi_scope     => apex_application.g_x06
              );
            when 'NUMBER' then
              flow_process_vars.set_var
              (
                pi_prcs_id   => apex_application.g_x02
              , pi_var_name  => apex_application.g_x03
              , pi_num_value => to_number(apex_application.g_x05)
              , pi_scope     => apex_application.g_x06
              );
            when 'DATE' then
              flow_process_vars.set_var
              (
                pi_prcs_id    => apex_application.g_x02
              , pi_var_name   => apex_application.g_x03
              , pi_date_value => to_date(apex_application.g_x05, v('APP_DATE_TIME_FORMAT'))
              , pi_scope      => apex_application.g_x06
              );
            when 'TIMESTAMP WITH TIME ZONE' then
              flow_process_vars.set_var
              (
                pi_prcs_id    => apex_application.g_x02
              , pi_var_name   => apex_application.g_x03
              , pi_tstz_value => to_timestamp_tz(apex_application.g_x05, flow_constants_pkg.gc_prov_default_tstz_format)
              , pi_scope      => apex_application.g_x06
              );
            when 'CLOB' then
              for i in apex_application.g_f01.first..apex_application.g_f01.last
              loop
                l_clob := l_clob || apex_application.g_f01(i);
              end loop;
              flow_process_vars.set_var
              (
                pi_prcs_id    => apex_application.g_x02
              , pi_var_name   => apex_application.g_x03
              , pi_clob_value => l_clob
              , pi_scope      => apex_application.g_x06
              );
            when 'JSON' then
              for i in apex_application.g_f01.first..apex_application.g_f01.last
              loop
                l_clob := l_clob || apex_application.g_f01(i);
              end loop;
              /*Using internal for now since we don't have public API for that*/
              flow_process_vars.set_var
              (
                pi_prcs_id    => apex_application.g_x02
              , pi_var_name   => apex_application.g_x03
              , pi_json_value => l_clob
              , pi_scope      => apex_application.g_x06
              );  
            else
              null;
          end case;
        when 'DELETE-PROCESS-VARIABLE' then
          flow_process_vars.delete_var(
              pi_prcs_id  => apex_application.g_x02
            , pi_var_name => apex_application.g_x03
            , pi_scope    => apex_application.g_x04
          );
        when 'RESCHEDULE-TIMER' then
          flow_api_pkg.flow_reschedule_timer(
              p_process_id    => apex_application.g_x02
            , p_subflow_id    => apex_application.g_x03
            , p_step_key      => apex_application.g_x04
            , p_is_immediate  => case apex_application.g_x05 when 'Y' then true end
            , p_new_timestamp => case apex_application.g_x05 when 'N' then to_timestamp(apex_application.g_x06, v('APP_NLS_TIMESTAMP_FORMAT')) end
            , p_comment       => apex_application.g_x07
          );
        when 'RECEIVE-MESSAGE' then
          for i in apex_application.g_f01.first..apex_application.g_f01.last
          loop
            l_clob := l_clob || apex_application.g_f01(i);
          end loop;

          flow_api_pkg.receive_message(
            p_message_name => apex_application.g_x02,
            p_key_name     => apex_application.g_x03,
            p_key_value    => apex_application.g_x04,
            p_payload      => l_clob
          );
        else
          apex_error.add_error
          (
            p_message          => 'Unknow action requested.'
          , p_display_location => apex_error.c_on_error_page
          );
      end case;

        apex_debug.message (p_message => 'after ajax handler case end');
      if upper( apex_application.g_x01 ) in ('COMPLETE-STEP', 'RESTART-STEP', 'FORCE-NEXT-STEP' )  then
        select prcs_status
        into l_after_prcs_status
        from flow_instances_vw
        where prcs_id = apex_application.g_x02;
        
        apex_debug.message (p_message => 'after ajax handler before status %0 after status %1'
        , p0 => l_before_prcs_status
        , p1 => l_after_prcs_status
        );

        if l_before_prcs_status != l_after_prcs_status then
          l_reload := true;
        end if;
      end if;

    end if;

    apex_json.open_object;
    apex_json.write( p_name => 'success', p_value => not apex_error.have_errors_occurred );
    if l_url is not null then
      apex_json.write( p_name => 'url', p_value => l_url );
    end if;
    if l_reload then 
      apex_json.write( p_name => 'reloadPage', p_value => true );
    end if;
    apex_json.close_all;
    
  exception
      when others then
        apex_json.open_object;
        apex_json.write( p_name => 'success', p_value => false );
        apex_json.write( p_name => 'message', p_value => sqlerrm);
        apex_json.write( p_name => 'fullstack', p_value => dbms_utility.format_error_stack);
        apex_json.close_all;
        l_error_occured := true;
  end handle_ajax;


  function get_objt_list(
    p_prcs_id in flow_processes.prcs_id%type
  ) return varchar2
  as
    l_objt_list apex_t_varchar2;
  begin    
    select bpmn_id
      bulk collect into l_objt_list
      from ( select objt_bpmn_id as bpmn_id
               from flow_objects
              where objt_dgrm_id = ( select prcs_dgrm_id 
                                       from flow_processes
                                      where prcs_id = p_prcs_id)
                and objt_tag_name not in ('bpmn:process', 'bpmn:textAnnotation', 'bpmn:participant', 'bpmn:laneSet', 'bpmn:lane')
              union all
             select conn_bpmn_id as bpmn_id
               from flow_connections
              where conn_dgrm_id = ( select prcs_dgrm_id 
                                       from flow_processes
                                      where prcs_id = p_prcs_id)
           );
    return apex_string.join( p_table => l_objt_list, p_sep => ':' );
  end get_objt_list;


  function get_objt_list(
    p_dgrm_id in flow_diagrams.dgrm_id%type
  ) return varchar2
  as
    l_objt_list apex_t_varchar2;
  begin    
    select bpmn_id
      bulk collect into l_objt_list
      from ( select objt_bpmn_id as bpmn_id
               from flow_objects
              where objt_dgrm_id = p_dgrm_id
                and objt_tag_name not in ('bpmn:process', 'bpmn:textAnnotation', 'bpmn:participant', 'bpmn:laneSet', 'bpmn:lane')
              union all
             select conn_bpmn_id as bpmn_id
               from flow_connections
              where conn_dgrm_id = p_dgrm_id
           );
    return apex_string.join( p_table => l_objt_list, p_sep => ':' );
  end get_objt_list;


  function get_objt_list(
    p_prdg_id in flow_instance_diagrams.prdg_id%type
  ) return varchar2
  as
    l_objt_list apex_t_varchar2;
  begin    
    select bpmn_id
      bulk collect into l_objt_list
      from ( select objt_bpmn_id as bpmn_id
               from flow_objects
              where objt_dgrm_id = ( select prdg_dgrm_id 
                                       from flow_instance_diagrams
                                      where prdg_id = p_prdg_id)
                and objt_tag_name not in ('bpmn:process', 'bpmn:textAnnotation', 'bpmn:participant', 'bpmn:laneSet', 'bpmn:lane')
              union all
             select conn_bpmn_id as bpmn_id
               from flow_connections
              where conn_dgrm_id = ( select prdg_dgrm_id 
                                       from flow_instance_diagrams
                                      where prdg_id = p_prdg_id)
           );
    return apex_string.join( p_table => l_objt_list, p_sep => ':' );
  end get_objt_list;
  
  
  function get_objt_name(
    p_objt_bpmn_id in flow_objects.objt_bpmn_id%type
  , p_dgrm_id      in flow_diagrams.dgrm_id%type
  ) return flow_objects.objt_name%type
  as
    l_objt_name flow_objects.objt_name%type;
  begin
    select name
      into l_objt_name
      from ( select objt_bpmn_id as bpmn_id
                  , objt_name as name
                  , objt_dgrm_id as dgrm_id
               from flow_objects
              union
             select conn_bpmn_id as bpmn_id
                  , conn_name as name
                  , conn_dgrm_id as dgrm_id
               from flow_connections
           )
    where bpmn_id = p_objt_bpmn_id
      and dgrm_id = p_dgrm_id;
    return l_objt_name;
  end get_objt_name;


  function get_objt_name(
    p_objt_bpmn_id in flow_objects.objt_bpmn_id%type
  , p_prcs_id      in flow_processes.prcs_id%type
  ) return flow_objects.objt_name%type
  as
    l_objt_name flow_objects.objt_name%type;
  begin
    select name
      into l_objt_name
      from ( select objt_bpmn_id as bpmn_id
                  , objt_name as name
                  , objt_dgrm_id as dgrm_id
               from flow_objects
              union
             select conn_bpmn_id as bpmn_id
                  , conn_name as name
                  , conn_dgrm_id as dgrm_id
               from flow_connections
           )
    where bpmn_id = p_objt_bpmn_id
      and dgrm_id = (select prcs_dgrm_id
                       from flow_processes
                      where prcs_id = p_prcs_id);
    return l_objt_name;
  end get_objt_name;


  function get_objt_name(
    p_objt_bpmn_id in flow_objects.objt_bpmn_id%type
  , p_prdg_id      in flow_instance_diagrams.prdg_id%type
  ) return flow_objects.objt_name%type
  as
    l_objt_name flow_objects.objt_name%type;
  begin
    select name
      into l_objt_name
      from ( select objt_bpmn_id as bpmn_id
                  , objt_name as name
                  , objt_dgrm_id as dgrm_id
               from flow_objects
              union
             select conn_bpmn_id as bpmn_id
                  , conn_name as name
                  , conn_dgrm_id as dgrm_id
               from flow_connections
           )
    where bpmn_id = p_objt_bpmn_id
      and dgrm_id = (select prdg_dgrm_id
                       from flow_instance_diagrams
                      where prdg_id = p_prdg_id);
    return l_objt_name;
  end get_objt_name;


  procedure set_viewport(
    p_display_setting in varchar2)
  as
  begin
    apex_util.set_preference('VIEWPORT', p_display_setting);
  end set_viewport;
    
    
  procedure add_viewport_script(
    p_item in varchar2
  )
  as
    l_script varchar2(4000 byte);
    l_display_setting varchar2(20 byte);
  begin
    -- Initialize
    l_display_setting := coalesce(apex_util.get_preference('VIEWPORT'),'row');
    apex_util.set_session_state(p_item, l_display_setting);
    
    -- Set IDs for the the row divs
    l_script := q'#apex.jQuery("#flow-instances").parent().attr("id","col1");
                 apex.jQuery("#flow-monitor").parent().attr("id","col2");#';
    
    apex_javascript.add_onload_code(
      p_code => l_script,
      p_key  => 'init_viewport');    
    
    l_script := null;
    -- Set view to side-by-side if preference = 'column'
    case l_display_setting 
      when 'column' then    
        l_script := q'#apex.jQuery( "#col1" ).addClass( "col-6" ).removeClass( [ "col-12", "col-end" ] );
                      apex.jQuery( "#col2" ).addClass( "col-6" ).removeClass( [ "col-12", "col-start" ] );
                      apex.jQuery("#col2").appendTo(apex.jQuery("#col1").parent());
                      apex.jQuery("#flow-monitor").show();
                      apex.region( "flow-monitor" ).refresh();#';
      when 'window' then
        l_script := q'#apex.jQuery("#flow-monitor").hide();
                       apex.jQuery( "#col1" ).addClass( [ "col-12", "col-start", "col-end" ] ).removeClass( "col-6" );
                       apex.jQuery( "#col2" ).addClass( [ "col-12", "col-start", "col-end" ] ).removeClass( "col-6" );#';
    else
      null;
    end case;
    
    if l_script is not null then
      apex_javascript.add_onload_code(
        p_code => l_script,
        p_key  => 'viewport');
    end if;
  end add_viewport_script;


  procedure get_url_p13(
    pi_dgrm_id flow_diagrams.dgrm_id%type
  , pi_objt_id varchar2
  , pi_title varchar2
  )
  as
    l_url varchar2(2000);
  begin
    l_url := apex_page.get_url(
      p_application => v('APP_ID'),
      p_page => '13',
      p_session => v('APP_SESSION'),
      p_clear_cache => 'RP',
      p_items => 'P13_DGRM_ID,P13_OBJT_ID,P13_TITLE',
      p_values => pi_dgrm_id || ',' || pi_objt_id || ',' || pi_title
    );
    htp.p(l_url);
  end get_url_p13;


  procedure get_url_p13(
    pi_prcs_id flow_processes.prcs_id%type
  , pi_prdg_id flow_instance_diagrams.prdg_id%type
  , pi_objt_id varchar2
  , pi_title varchar2
  )
  as
    l_url varchar2(2000);
    l_dgrm_id flow_processes.prcs_dgrm_id%type;
  begin
    select prdg_dgrm_id 
      into l_dgrm_id 
      from flow_instance_diagrams
     where prdg_id = pi_prdg_id;
      
    l_url := apex_page.get_url(
      p_application => v('APP_ID'),
      p_page => '13',
      p_session => v('APP_SESSION'),
      p_clear_cache => 'RP',
      p_items => 'P13_DGRM_ID,P13_PRCS_ID,P13_OBJT_ID,P13_TITLE,P13_PRDG_ID',
      p_values => l_dgrm_id || ',' || pi_prcs_id || ',' || pi_objt_id || ',' || pi_title || ',' || pi_prdg_id
    );
    htp.p(l_url);
  end get_url_p13;


  /* page 2 */
  

  function check_flow_exists(
    p_dgrm_name    in flow_diagrams.dgrm_name%type,
    p_dgrm_version in flow_diagrams.dgrm_version%type)
  return boolean
  as
    l_exists binary_integer;
  begin
  
    select count(*)
      into l_exists
      from dual
     where exists(
           select null
             from flow_diagrams
            where dgrm_name = p_dgrm_name
              and dgrm_version = p_dgrm_version);
    return l_exists = 1;
  end check_flow_exists;
  

  function validate_flow_exists_bulk(
    pi_dgrm_id_list in varchar2
  , pi_new_version  in flow_diagrams.dgrm_version%type
  ) return varchar2 
  as
    l_err varchar2(4000 byte);
    l_flows apex_t_varchar2;
    l_dgrm_name flow_diagrams.dgrm_name%type;
  begin
    -- Initialize
    l_flows := apex_string.split(pi_dgrm_id_list, ':');
    
    for i in 1 .. l_flows.count loop
  
      select dgrm_name 
        into l_dgrm_name
        from flow_diagrams
       where dgrm_id = l_flows(i);

      if check_flow_exists(l_dgrm_name, pi_new_version) then
        l_err := apex_lang.message(
                   p_name => 'APP_ERR_MODEL_EXIST',
                   p0 => l_dgrm_name,
                   p1 => pi_new_version);
      end if;
      exit when l_err is not null;
    end loop;
    return l_err;
  end validate_flow_exists_bulk;


  function validate_flow_exists(
    pi_dgrm_id     in flow_diagrams.dgrm_id%type
  , pi_new_version in flow_diagrams.dgrm_version%type 
  ) return varchar2 
  as
    l_err varchar2(4000 byte);
    l_dgrm_name flow_diagrams.dgrm_name%type;
  begin
  
    select dgrm_name
      into l_dgrm_name
      from flow_diagrams
     where dgrm_id = pi_dgrm_id;
    
    if check_flow_exists(l_dgrm_name, pi_new_version) then
      l_err := apex_lang.message(
                 p_name => 'APP_ERR_MODEL_EXIST',
                 p0 => l_dgrm_name,
                 p1 => pi_new_version);
    end if;
    return l_err;
  end validate_flow_exists;
  
  
  function validate_flow_copy_bulk(
    pi_dgrm_id_list in varchar2
  , pi_new_name     in flow_diagrams.dgrm_name%type 
  ) return varchar2 
  as
    l_err varchar2(4000 byte);
    l_flows apex_t_varchar2;
    l_dgrm_name flow_diagrams.dgrm_name%type;
  begin
    -- Initialize
    l_flows := apex_string.split(pi_dgrm_id_list, ':');
    
    for i in 1 .. l_flows.count loop
  
      select dgrm_name|| ' - ' || pi_new_name
        into l_dgrm_name
        from flow_diagrams 
       where dgrm_id = l_flows(i);

      if check_flow_exists(l_dgrm_name, '0') then
        l_err := apex_lang.message(
                   p_name => 'APP_ERR_MODEL_EXIST',
                   p0 => pi_new_name,
                   p1 => '0');
      end if;
      exit when l_err is not null;
    end loop;
    return l_err;
  end validate_flow_copy_bulk;
  
  
  function validate_flow_copy(
    pi_new_name in flow_diagrams.dgrm_name%type 
  ) return varchar2 
  as
    l_err varchar2(4000);
  begin
    if check_flow_exists(pi_new_name, '0') then
      l_err := apex_lang.message(
                 p_name => 'APP_ERR_MODEL_EXIST',
                 p0 => pi_new_name,
                 p1 => '0');
    end if;
    return l_err;
  end validate_flow_copy;
  
  
  procedure copy_selection_to_collection
  as
  begin
    apex_collection.create_or_truncate_collection(p_collection_name => 'C_SELECT' );
    for i in 1 .. apex_application.g_f01.count() loop
      apex_collection.add_member(
         p_collection_name => 'C_SELECT',
         p_n001 => apex_application.g_f01(i));
    end loop;
  end;

  
  procedure add_new_version(
    pi_dgrm_id_list in varchar2
  , pi_new_version  in flow_diagrams.dgrm_version%type 
  )
  as
    r_diagrams flow_diagrams%rowtype;
    l_flows apex_t_varchar2;
    l_dgrm_id flow_diagrams.dgrm_id%type;
  begin
    -- Initialize
    l_flows := apex_string.split(pi_dgrm_id_list, ':');
    
    for i in 1 .. l_flows.count loop
      select * 
        into r_diagrams
        from flow_diagrams
       where dgrm_id = l_flows(i);

      l_dgrm_id := flow_diagram.import_diagram(
        pi_dgrm_name => r_diagrams.dgrm_name,
        pi_dgrm_version => pi_new_version,
        pi_dgrm_category => r_diagrams.dgrm_category,
        pi_dgrm_content => r_diagrams.dgrm_content);
    end loop;
    
  end add_new_version;
  
  
  procedure copy_model(
    pi_dgrm_id_list in varchar2
  , pi_new_name     in flow_diagrams.dgrm_name%type 
  )
  as
    l_flows apex_t_varchar2;
    l_dgrm_id flow_diagrams.dgrm_id%type;
    r_diagrams flow_diagrams%rowtype;
  begin
    -- Initialize
    l_flows := apex_string.split(pi_dgrm_id_list, ':');
    
    for i in 1 .. l_flows.count loop
      select * 
        into r_diagrams
        from flow_diagrams
       where dgrm_id = l_flows(i);

      l_dgrm_id := flow_diagram.import_diagram(
        pi_dgrm_name => case when l_flows.count() > 1 then r_diagrams.dgrm_name || ' - ' end || pi_new_name,
        pi_dgrm_version => '0',
        pi_dgrm_category => r_diagrams.dgrm_category,
        pi_dgrm_content => r_diagrams.dgrm_content);

    end loop;
  end copy_model;

  /* page 3 */
  function check_version_mismatch(
    p_app_id number default apex_application.g_flow_id
  ) return varchar2
  is
    l_app_version       apex_applications.version%type;
    l_datamodel_version flow_configuration.cfig_value%type;
    l_code_version      varchar2(10) := flow_constants_pkg.gc_version;
    l_message           varchar2(4000);
  begin
    select version
    into l_app_version
    from apex_applications
    where application_id = p_app_id;
   
    select cfig_value
    into l_datamodel_version
    from flow_configuration
    where cfig_key = 'version_now_installed';
   
    if (( l_app_version = l_datamodel_version )  and ( l_datamodel_version = l_code_version )) = false then
        l_message := apex_lang.message(
            p_name => 'APP_VERSION_MISMATCH',
            p0     => l_app_version,
            p1     => l_datamodel_version,
            p2     => l_code_version
        );
    end if;

    return l_message;

  end check_version_mismatch;

  function check_apex_upgrade(
    p_app_id number default apex_application.g_flow_id
  ) return varchar2
  is
    l_actual_version pls_integer;
    l_actual_release pls_integer;
    l_stored_version pls_integer := flow_apex_env.version;
    l_stored_release pls_integer := flow_apex_env.release;
    l_message        varchar2(4000);
  begin
    select  
         to_number(substr(version_no, 1, instr(version_no, '.', 1, 1) - 1))
       , to_number(substr(version_no, instr(version_no, '.', 1, 1) + 1, instr(version_no, '.', 1, 1) - 2))
    into l_actual_version, l_actual_release
    from apex_release;

    if (( l_actual_version = l_stored_version ) and ( l_actual_release = l_stored_release )) = false then
        l_message := apex_lang.message(
            p_name => 'APP_APEX_UPGRADE_DETECTED',
            p0     => l_actual_version,
            p1     => l_actual_release,
            p2     => l_stored_version,
            p3     => l_stored_release
        );
    end if;

    return l_message;

  end check_apex_upgrade;

  function flow_apex_automation_disabled(
    p_app_id number default apex_application.g_flow_id
  ) return boolean
  is
    l_cnt number;
  begin
    select count(*)
      into l_cnt
      from apex_appl_automations  
     where application_id = p_app_id
       and static_id like 'flows-for-apex-%'
       and trigger_type_code = 'POLLING'
       and polling_status_code = 'DISABLED';

    return (l_cnt > 0);
  end flow_apex_automation_disabled;


  function flow_apex_automation_failure(
    p_app_id number default apex_application.g_flow_id
  ) return boolean
  is
    l_cnt number;
  begin
    with automation_log as (
      select a.static_id
           , l.status_code
           , start_timestamp
           , row_number() over(partition by a.static_id order by start_timestamp desc) as rn
        from apex_appl_automations	a
        join apex_automation_log l  
          on l.automation_id  = a.automation_id 
         and l.application_id = a.application_id
       where a.application_id = p_app_id
         and a.static_id like 'flows-for-apex-%'
         and a.trigger_type_code = 'POLLING'
    )
    select count(*)
      into l_cnt
      from automation_log
      where rn = 1
        and status_code = 'FAILURE'
    ;

    return (l_cnt > 0);
  
  end flow_apex_automation_failure;


  /* page 4 */


  function get_region_title(
    pi_dgrm_id in flow_diagrams.dgrm_id%type
  )
  return varchar2 
  as
    l_region_title varchar2(128 byte);
  begin
  
    select dgrm_name || ' (Version: ' || dgrm_version || ', Status: ' || dgrm_status || ')' as d
      into l_region_title
      from flow_diagrams
     where dgrm_id = pi_dgrm_id;

    return l_region_title;
  end get_region_title;


  /* page 5 */


  function get_file_name
  (
    p_dgrm_id                  in number
  , p_include_version          in varchar2
  , p_include_status           in varchar2
  , p_include_category         in varchar2
  , p_include_last_change_date in varchar2
  , p_download_as              in varchar2
  ) 
  return varchar2
  is
    l_file_name        varchar2(300 char);
    l_dgrm_name        flow_diagrams.dgrm_name%type;
    l_dgrm_version     flow_diagrams.dgrm_version%type;
    l_dgrm_status      flow_diagrams.dgrm_status%type;
    l_dgrm_category    flow_diagrams.dgrm_category%type;
    l_dgrm_last_update flow_diagrams.dgrm_last_update%type;
  begin
    select dgrm_name
         , dgrm_version
         , dgrm_status
         , dgrm_category
         , dgrm_last_update
      into l_dgrm_name
         , l_dgrm_version
         , l_dgrm_status
         , l_dgrm_category
         , l_dgrm_last_update
      from flow_diagrams
     where dgrm_id = p_dgrm_id
    ;
    
    l_file_name := to_char(sysdate, 'YYYYMMDD-HH24MI') || '_' || l_dgrm_name;
    
    if (p_include_category = 'Y' and l_dgrm_category is not null) then
      l_file_name := l_file_name || '_' || l_dgrm_category;
    end if;
    if (p_include_status = 'Y') then
      l_file_name := l_file_name || '_' || l_dgrm_status;
    end if;
    if (p_include_version = 'Y') then
      l_file_name := l_file_name || '_' || l_dgrm_version;
    end if;
    if (p_include_last_change_date = 'Y') then
      l_file_name := l_file_name || '_' || to_char(l_dgrm_last_update, 'YYYYMMDD-HH24MI');
    end if;
    if (p_download_as = 'SQL') then
      l_file_name := l_file_name || '.sql';
    end if;
    if (p_download_as = 'BPMN') then
      l_file_name := l_file_name || '.bpmn';
    end if;
    return l_file_name;
  end get_file_name;

  function safe_enquote_literal(
    p_value in varchar2
  ) 
  return varchar2
  is
  begin
    if p_value is null then
      return 'null';
    else
      begin
        -- First try the standard approach
        return dbms_assert.enquote_literal(p_value);
      exception
        when others then
          -- If dbms_assert.enquote_literal fails, use alternative quoting
          -- Replace single quotes with two single quotes and wrap in quotes
          -- Also handle any potential length issues by truncating if necessary
          declare
            l_safe_value varchar2(4000);
          begin
            -- Limit to 4000 characters if longer to avoid issues
            l_safe_value := case when length(p_value) > 4000 
                              then substr(p_value, 1, 4000) 
                              else p_value 
                            end;
            return '''' || replace(l_safe_value, '''', '''''') || '''';
          end;
      end;
    end if;
  end safe_enquote_literal;


  function get_sql_script(
      p_dgrm_id in number
  ) 
  return clob
  is
    l_split_content apex_t_varchar2;
    l_sql clob;
    l_buffer clob;
    r_diagrams flow_diagrams%rowtype;
  begin 
    dbms_lob.createtemporary(l_sql,true, DBMS_LOB.CALL);
    select *
    into r_diagrams
    from flow_diagrams
    where dgrm_id = p_dgrm_id;
    l_buffer := 'declare'||utl_tcp.crlf;
    l_buffer := l_buffer||'  l_dgrm_content clob;'||utl_tcp.crlf;
    l_buffer := l_buffer||'begin'||utl_tcp.crlf;
    dbms_lob.writeappend(l_sql, length(l_buffer), l_buffer);
    l_split_content := apex_string.split(p_str => replace(r_diagrams.dgrm_content,  apex_application.CRLF,  apex_application.LF));
    l_buffer := '  l_dgrm_content := apex_string.join_clob('||utl_tcp.crlf;
    l_buffer := l_buffer||'    apex_t_varchar2('||utl_tcp.crlf;
    dbms_lob.writeappend(l_sql, length(l_buffer), l_buffer);
    for i in l_split_content.first..l_split_content.last
    loop
      if (i = l_split_content.first) then
        l_buffer := '      q''['||l_split_content(i)||']'''||utl_tcp.crlf;
      else
        l_buffer := '      ,q''['||l_split_content(i)||']'''||utl_tcp.crlf;
      end if;
      dbms_lob.writeappend(l_sql, length(l_buffer), l_buffer);
    end loop;
    l_buffer := '  ));';
    l_buffer := l_buffer||utl_tcp.crlf;
    l_buffer := l_buffer||'  flow_diagram.upload_and_parse('||utl_tcp.crlf;
    l_buffer := l_buffer||'    pi_dgrm_name => '||dbms_assert.enquote_literal(r_diagrams.dgrm_name)||','||utl_tcp.crlf;
    l_buffer := l_buffer||'    pi_dgrm_short_description => '||dbms_assert.enquote_literal(r_diagrams.dgrm_short_description)||','||utl_tcp.crlf;
    l_buffer := l_buffer||'    pi_dgrm_description => '||safe_enquote_literal(r_diagrams.dgrm_description)||','||utl_tcp.crlf;
    l_buffer := l_buffer||'    pi_dgrm_icon => '||dbms_assert.enquote_literal(r_diagrams.dgrm_icon)||','||utl_tcp.crlf;
    l_buffer := l_buffer||'    pi_dgrm_version => '||dbms_assert.enquote_literal(r_diagrams.dgrm_version)||','||utl_tcp.crlf;
    l_buffer := l_buffer||'    pi_dgrm_category => '||dbms_assert.enquote_literal(r_diagrams.dgrm_category)||','||utl_tcp.crlf;
    l_buffer := l_buffer||'    pi_dgrm_content => l_dgrm_content'||utl_tcp.crlf||');'||utl_tcp.crlf;
    l_buffer := l_buffer||'end;'||utl_tcp.crlf||'/'||utl_tcp.crlf;
    dbms_lob.writeappend(l_sql, length(l_buffer), l_buffer);
    
    return l_sql;
  end get_sql_script;

  
  function get_bmpn_content(
      p_dgrm_id in number
  ) return clob
  is 
    l_dgrm_content flow_diagrams.dgrm_content%type;
  begin
    select dgrm_content
    into l_dgrm_content
    from flow_diagrams
    where dgrm_id = p_dgrm_id;
    return l_dgrm_content;
  end get_bmpn_content;


  function sanitize_file_name(
    p_file_name in varchar2
  )
  return varchar2
  is
    l_file_name varchar2(300 char);
  begin
    l_file_name := p_file_name;
    l_file_name := replace(l_file_name, '/', '_');
    l_file_name := replace(l_file_name, '\', '_');
    l_file_name := replace(l_file_name, '*', '_');
    l_file_name := replace(l_file_name, ':', '_');
    l_file_name := replace(l_file_name, '?', '_');
    l_file_name := replace(l_file_name, '|', '_');
    l_file_name := replace(l_file_name, '<', '_');
    l_file_name := replace(l_file_name, '>', '_');
    return l_file_name;
  end sanitize_file_name;


  function clob_to_blob(
    p_clob in clob
  )
  return blob
  is
    l_blob         BLOB;
    l_dest_offset  PLS_INTEGER := 1;
    l_src_offset   PLS_INTEGER := 1;
    l_lang_context PLS_INTEGER := DBMS_LOB.default_lang_ctx;
    l_warning      PLS_INTEGER := DBMS_LOB.warn_inconvertible_char;
  begin
    dbms_lob.createtemporary(
      lob_loc => l_blob,
      cache   => TRUE
    );
    dbms_lob.converttoblob(
      dest_lob      => l_blob,
      src_clob      => p_clob,
      amount        => DBMS_LOB.lobmaxsize,
      dest_offset   => l_dest_offset,
      src_offset    => l_src_offset, 
      blob_csid     => DBMS_LOB.default_csid,
      lang_context  => l_lang_context,
      warning       => l_warning
    );
  
    return l_blob;
  end clob_to_blob;

  procedure download_file(
    p_file_name in varchar2,
    p_mime_type in varchar2,
    p_blob_content in blob
  )
  is
    l_length integer;
    l_blob_content blob := p_blob_content;
  begin
    l_length := sys.dbms_lob.getlength(l_blob_content);
    owa_util.mime_header(p_mime_type, false) ;
    htp.p('Content-length: ' || l_length);
    htp.p('Content-Disposition: attachment; filename="'||sanitize_file_name(p_file_name)||'"');
    owa_util.http_header_close;
    wpg_docload.download_file(l_blob_content);
    apex_application.stop_apex_engine;
  end download_file;

  procedure download_file(
      p_dgrm_id     in number,
      p_file_name   in varchar2,
      p_download_as in varchar2,
      p_multi_file  in boolean default false
  )
  is 
    l_clob        clob;
    l_blob        blob;
    l_zip_file    blob;
    l_buffer      varchar2(32767);  
    l_desc_offset pls_integer := 1;
    l_src_offset  pls_integer := 1;
    l_lang        pls_integer := 0;
    l_warning     pls_integer := 0;
    l_mime_type   varchar2(100) := 'application/octet';
    type r_flow   is record (
      dgrm_id                flow_diagrams.dgrm_id%type, 
      dgrm_name              flow_diagrams.dgrm_name%type,
      dgrm_short_description flow_diagrams.dgrm_short_description%type,
      dgrm_description       flow_diagrams.dgrm_description%type,
      dgrm_icon              flow_diagrams.dgrm_icon%type,
      dgrm_version           flow_diagrams.dgrm_version%type,
      dgrm_status            flow_diagrams.dgrm_status%type,
      dgrm_category          flow_diagrams.dgrm_category%type,
      filename               varchar2(300)
    );
    type t_flows  is table of r_flow index by binary_integer;
    l_flows       t_flows;
    l_flow        r_flow;
    l_json_array  json_array_t;
    l_json_object json_object_t;
    l_json_clob   clob;
    l_sql_clob    clob;
    l_file_name   varchar2(300);
  begin
    l_file_name := p_file_name;
    if ( p_download_as = 'BPMN' ) then
      l_json_array := json_array_t('[]');
    end if;
    if ( p_multi_file ) then
      select 
        dgrm_id, 
        dgrm_name,
        dgrm_short_description,
        dgrm_description,
        dgrm_icon,
        dgrm_version,
        dgrm_status,
        dgrm_category,
        dgrm_name||'_'||dgrm_version as filename
      bulk collect into l_flows
      from flow_diagrams 
      where dgrm_id in (
        select n001
        from apex_collections
        where collection_name = 'C_SELECT'
      )
      order by dgrm_name, dgrm_version;
    else
      l_flow.dgrm_id := p_dgrm_id;
      l_flows(1)     := l_flow;
    end if;
    for i in 1..l_flows.count()
    loop
      if (p_download_as = 'BPMN') then
          l_clob := get_bmpn_content(p_dgrm_id => l_flows(i).dgrm_id);
          apex_debug.message(dbms_lob.getlength(l_clob));
      end if;
      if (p_download_as = 'SQL') then
        l_clob := get_sql_script(p_dgrm_id => l_flows(i).dgrm_id);
      end if;
      l_blob := clob_to_blob(l_clob);
      if ( p_multi_file ) then
        apex_zip.add_file (
          p_zipped_blob => l_zip_file,
          p_file_name   => sanitize_file_name(l_flows(i).filename) || '.' || lower(p_download_as),
          p_content     => l_blob
        );
        if ( p_download_as = 'BPMN' ) then
          l_json_object := json_object_t('{}');
          l_json_object.put('dgrm_name' ,  l_flows(i).dgrm_name);
          l_json_object.put('dgrm_short_description' ,  l_flows(i).dgrm_short_description);
          l_json_object.put('dgrm_description' ,  l_flows(i).dgrm_description);
          l_json_object.put('dgrm_icon' ,  l_flows(i).dgrm_icon);
          l_json_object.put('dgrm_version' ,  l_flows(i).dgrm_version);
          l_json_object.put('dgrm_status' ,  l_flows(i).dgrm_status);
          l_json_object.put('dgrm_category' ,  l_flows(i).dgrm_category);
          l_json_object.put('file' ,  sanitize_file_name(l_flows(i).filename) || '.bpmn');
          l_json_array.append(l_json_object);
        elsif ( p_download_as = 'SQL' ) then
          l_sql_clob := l_sql_clob||'@"'||sanitize_file_name(l_flows(i).filename) || '.' || lower(p_download_as)||'";'||utl_tcp.crlf;
        end if;
      end if;
    end loop;
    if ( p_multi_file ) then
      if ( p_download_as = 'BPMN' ) then
        l_json_clob := treat(l_json_array as json_element_t).to_clob(); 
        l_blob := clob_to_blob(l_json_clob);
        apex_zip.add_file (
          p_zipped_blob => l_zip_file,
          p_file_name   => 'import.json',
          p_content     => l_blob
        );
      elsif ( p_download_as = 'SQL' ) then
        l_sql_clob := 'set define off;' || utl_tcp.crlf || l_sql_clob || utl_tcp.crlf;
        l_blob := clob_to_blob(l_sql_clob);
        apex_zip.add_file (
          p_zipped_blob => l_zip_file,
          p_file_name   => 'import.sql',
          p_content     => l_blob
        );
      end if;
      apex_zip.finish (
        p_zipped_blob => l_zip_file 
      );
      l_blob := l_zip_file;
      l_mime_type := 'application/zip';
      l_file_name := 'F4A_'||to_char(systimestamp, 'YYYYMMDD_HH24MISS')||'.zip';
    end if;

    download_file(
      p_file_name    => l_file_name,
      p_mime_type    => l_mime_type,
      p_blob_content => l_blob
    );
  end download_file;


  /* page 6 */


  function is_file_uploaded(
        pi_file_name in varchar2
    )
    return boolean
    is
        l_dgrm_content flow_diagrams.dgrm_content%type;
        l_err boolean := true;
    begin
        begin
            select to_clob(blob_content)
            into l_dgrm_content
            from apex_application_temp_files
            where name = pi_file_name;
        exception when no_data_found then
            l_err := false;
        end;
 
        return l_err;
    end is_file_uploaded;
    
    
    function is_valid_xml(
        pi_import_from  in varchar2,
        pi_dgrm_content in flow_diagrams.dgrm_content%type,
        pi_file_name    in varchar2
    )
    return boolean
    is
        l_dgrm_content flow_diagrams.dgrm_content%type;
        l_xmltype xmltype;
        l_err boolean := true;
    begin
        if (pi_import_from = 'text') then
            l_dgrm_content := pi_dgrm_content;
        else
            select to_clob(blob_content)
            into l_dgrm_content
            from apex_application_temp_files
            where name = pi_file_name;
        end if;
        begin
            l_xmltype := xmltype.createXML(l_dgrm_content);
        exception when others then
            l_err := false;
        end;
        return l_err;
    end is_valid_xml;
    
    
    function is_valid_multi_file_archive(
        pi_file_name in varchar2
    )
    return varchar2
    is
        l_mime_type    apex_application_temp_files.mime_type%type;
        l_blob_content apex_application_temp_files.blob_content%type;
        l_error        varchar2(4000);
        l_files        apex_zip.t_files;
        l_found_json   boolean := false;
    begin
        select mime_type, blob_content
        into l_mime_type, l_blob_content
        from apex_application_temp_files
        where name = pi_file_name;
        if ( l_mime_type != 'application/zip') then
            l_error := 'You should provide a valid Flows for APEX zip export file.';
        else
            l_files := apex_zip.get_files(
                p_zipped_blob => l_blob_content
            );
            for i in 1..l_files.count loop
                apex_debug.message(l_files(i));
                if ( l_files(i) = 'import.json' ) then
                    l_found_json := true;
                end if;
                exit when l_found_json;
            end loop;
            if ( l_found_json = false ) then
                l_error := 'Missing import.json file in the zip export file.';
            end if;
        end if;
        return l_error;
    end is_valid_multi_file_archive;
    
    
    function upload_and_parse(
        pi_import_from            in varchar2,
        pi_dgrm_name              in flow_diagrams.dgrm_name%type,
        pi_dgrm_short_description in flow_diagrams.dgrm_short_description%type,
        pi_dgrm_description       in flow_diagrams.dgrm_description%type default null,
        pi_dgrm_icon              in flow_diagrams.dgrm_icon%type default null,
        pi_dgrm_category          in flow_diagrams.dgrm_category%type,
        pi_dgrm_version           in flow_diagrams.dgrm_version%type,
        pi_dgrm_content           in flow_diagrams.dgrm_content%type,
        pi_file_name              in varchar2,
        pi_force_overwrite        in varchar2
    ) return flow_diagrams.dgrm_id%type
    is
        l_dgrm_id flow_diagrams.dgrm_id%type;
        l_dgrm_content flow_diagrams.dgrm_content%type;
        l_dgrm_exists number;
    begin
        if (pi_import_from = 'text') then
            l_dgrm_content := pi_dgrm_content;
        else
            select to_clob(blob_content)
            into l_dgrm_content
            from apex_application_temp_files
            where name = pi_file_name;
        end if;
            
        l_dgrm_id := flow_diagram.import_diagram(
            pi_dgrm_name => pi_dgrm_name,
            pi_dgrm_short_description => pi_dgrm_short_description,
            pi_dgrm_description => pi_dgrm_description,
            pi_dgrm_icon => pi_dgrm_icon,
            pi_dgrm_version => pi_dgrm_version,
            pi_dgrm_category => pi_dgrm_category,
            pi_dgrm_content => l_dgrm_content,
            pi_force_overwrite => pi_force_overwrite);
        return l_dgrm_id;
    exception
      when flow_diagram.diagram_exists then
        apex_error.add_error(
            p_message => apex_lang.message('APP_ERR_MODEL_EXIST', pi_dgrm_name, pi_dgrm_version)
            , p_display_location => apex_error.c_on_error_page);
      when flow_diagram.diagram_not_draft then
        apex_error.add_error(
            p_message => apex_lang.message('APP_ERR_ONLY_DRAFT')
            , p_display_location => apex_error.c_on_error_page);
    end upload_and_parse;
    
    
    procedure multiple_flow_import(
        pi_file_name       in varchar2,
        pi_force_overwrite in varchar2
    )
    as
        l_dgrm_id                flow_diagrams.dgrm_id%type;
        l_dgrm_name              flow_diagrams.dgrm_name%type;
        l_dgrm_short_description flow_diagrams.dgrm_short_description%type;
        l_dgrm_description       flow_diagrams.dgrm_description%type;
        l_dgrm_icon              flow_diagrams.dgrm_icon%type;
        l_dgrm_category          flow_diagrams.dgrm_category%type;
        l_dgrm_version           flow_diagrams.dgrm_version%type;
        l_dgrm_content           flow_diagrams.dgrm_content%type;
        l_file                   varchar2(300);
        l_json_array             json_array_t;
        l_json_object            json_object_t;
        l_blob_content           blob;
        l_json_file              blob;
        l_bpmn_file              blob;
        l_clob                   clob;
    begin
        select blob_content
        into l_blob_content
        from apex_application_temp_files
        where name = pi_file_name;
        l_json_file := apex_zip.get_file_content(
            p_zipped_blob => l_blob_content,
            p_file_name   => 'import.json'
        );
        l_json_array := json_array_t.parse(l_json_file);
        for i in 0..l_json_array.get_size() - 1 loop
            l_json_object            := treat(l_json_array.get(i) as json_object_t);
            l_dgrm_name              := l_json_object.get_String('dgrm_name');
            l_dgrm_short_description := l_json_object.get_String('dgrm_short_description');
            l_dgrm_description       := l_json_object.get_String('dgrm_description');
            l_dgrm_icon              := l_json_object.get_String('dgrm_icon');
            l_dgrm_version           := l_json_object.get_String('dgrm_version');
            l_dgrm_category          := l_json_object.get_String('dgrm_category');
            l_dgrm_name              := l_json_object.get_String('dgrm_name');
            l_file                   := l_json_object.get_String('file');   
            l_bpmn_file := apex_zip.get_file_content(
                p_zipped_blob => l_blob_content,
                p_file_name   => l_file
            );
            select to_clob(l_bpmn_file)
            into l_clob
            from dual;
            
            l_dgrm_id := upload_and_parse(
                  pi_import_from => 'text'
                , pi_dgrm_name => l_dgrm_name
                , pi_dgrm_short_description => l_dgrm_short_description
                , pi_dgrm_description => l_dgrm_description
                , pi_dgrm_icon => l_dgrm_icon
                , pi_dgrm_category => l_dgrm_category
                , pi_dgrm_version => l_dgrm_version
                , pi_dgrm_content => l_clob
                , pi_file_name => null
                , pi_force_overwrite => pi_force_overwrite
            );
        end loop;
    end multiple_flow_import;


  /* page 7 */
  

  function validate_new_version(
    pi_dgrm_name    in flow_diagrams.dgrm_name%type
  , pi_dgrm_version in flow_diagrams.dgrm_version%type
  ) return varchar2
  as
    l_err varchar2(4000);
  begin
    
    if (pi_dgrm_version is null) then
        l_err := apex_lang.message(p_name => 'APEX.PAGE_ITEM_IS_REQUIRED'); --'#LABEL# must have a value';
    elsif check_flow_exists(pi_dgrm_name, pi_dgrm_version) then
        l_err := apex_lang.message(p_name => 'APP_ERR_MODEL_VERSION_EXIST');
    end if;
    return l_err;
  end validate_new_version;
  

  procedure process_page_p7(
    pio_dgrm_id               in out nocopy flow_diagrams.dgrm_id%type
  , pi_dgrm_name              in flow_diagrams.dgrm_name%type
  , pi_dgrm_short_description in flow_diagrams.dgrm_short_description%type
  , pi_dgrm_description       in flow_diagrams.dgrm_description%type
  , pi_dgrm_icon              in flow_diagrams.dgrm_icon%type
  , pi_dgrm_version           in flow_diagrams.dgrm_version%type
  , pi_dgrm_category          in flow_diagrams.dgrm_category%type
  , pi_new_version            in flow_diagrams.dgrm_version%type
  , pi_cascade                in varchar2
  , pi_request                in varchar2)
  as
  begin
    case pi_request
      when 'CREATE' then
        pio_dgrm_id := flow_diagram.create_diagram(
                         pi_dgrm_name => pi_dgrm_name,
                         pi_dgrm_short_description => pi_dgrm_short_description,
                         pi_dgrm_description => pi_dgrm_description,
                         pi_dgrm_icon => pi_dgrm_icon,
                         pi_dgrm_category => pi_dgrm_category,
                         pi_dgrm_version => pi_dgrm_version);
      when 'SAVE' then
        flow_diagram.edit_diagram(
          pi_dgrm_id => pio_dgrm_id,
          pi_dgrm_name => pi_dgrm_name,
          pi_dgrm_short_description => pi_dgrm_short_description,
          pi_dgrm_description => pi_dgrm_description,
          pi_dgrm_icon => pi_dgrm_icon,
          pi_dgrm_category => pi_dgrm_category,
          pi_dgrm_version => pi_dgrm_version);
      when 'DELETE' then
        flow_diagram.delete_diagram(
          pi_dgrm_id => pio_dgrm_id,
          pi_cascade => pi_cascade);
      when 'ADD_VERSION' then
        pio_dgrm_id := flow_diagram.add_diagram_version(
          pi_dgrm_id => pio_dgrm_id,
          pi_dgrm_version => pi_new_version);
      when 'RELEASE' then
        flow_diagram.release_diagram(
          pi_dgrm_id => pio_dgrm_id);
      when 'DEPRECATE' then
        flow_diagram.deprecate_diagram(
          pi_dgrm_id => pio_dgrm_id);
      when 'ARCHIVE' then
        flow_diagram.archive_diagram(
          pi_dgrm_id => pio_dgrm_id);
      else
        raise_application_error(-20002, 'Unknown operation requested.');
    end case;
    exception
      when flow_diagram.diagram_exists then
        apex_error.add_error(
            p_message => apex_lang.message('APP_ERR_MODEL_EXIST', pi_dgrm_name, pi_dgrm_version)
            , p_display_location => apex_error.c_on_error_page);
  end process_page_p7;
  
  
  function get_page_title(
    pi_dgrm_id      in flow_diagrams.dgrm_id%type
  , pi_dgrm_name    in flow_diagrams.dgrm_name%type
  , pi_dgrm_version in flow_diagrams.dgrm_version%type
  ) return varchar2
  as
    l_page_title varchar2(128 byte);
  begin
    case 
    when pi_dgrm_id is null then 
      l_page_title := apex_lang.message(
                        p_name => 'APP_TITLE_NEW_MODEL'
                      );
    else 
      l_page_title := apex_lang.message(
                        p_name => 'APP_TITLE_MODEL',
                        p0 => pi_dgrm_name,
                        p1 => pi_dgrm_version
                      );
    end case;
    return l_page_title;
  end get_page_title;

  function get_current_diagram
    ( pi_dgrm_name              in flow_diagrams.dgrm_name%type
    , pi_dgrm_calling_method    in flow_types_pkg.t_bpmn_attribute_vc2
    , pi_dgrm_version           in flow_diagrams.dgrm_version%type
    )
  return flow_diagrams.dgrm_id%type
    -- gets the current dgrm_id to be used for a diagram name.
    -- returns the current 'released' diagram or a 'draft' of version '0' 
  is
    l_dgrm_id     flow_diagrams.dgrm_id%type;
  begin
    case pi_dgrm_calling_method 
    when flow_constants_pkg.gc_dgrm_version_latest_version then
      begin 
        -- look for the 'released' version of the diagram
        select dgrm_id 
          into l_dgrm_id
          from flow_diagrams
         where dgrm_name = pi_dgrm_name
           and dgrm_status = flow_constants_pkg.gc_dgrm_status_released
        ;
        return l_dgrm_id;
      exception
        when no_data_found then
          -- look for the version 0 (default) of 'draft' of the diagram
          begin
            select dgrm_id
              into l_dgrm_id
              from flow_diagrams
             where dgrm_name = pi_dgrm_name
               and dgrm_status = flow_constants_pkg.gc_dgrm_status_draft
               and dgrm_version = '0'
            ;
            return l_dgrm_id;
          exception
            when no_data_found then
              null;
          end;  
      end;

    when flow_constants_pkg.gc_dgrm_version_named_version then
      -- dgrm_version was specified
      begin
        select dgrm_id
          into l_dgrm_id
          from flow_diagrams
         where dgrm_name = pi_dgrm_name
           and dgrm_version = pi_dgrm_version
        ;
      exception
        when no_data_found then
          null;
      end;
    end case;
    return l_dgrm_id;
  end get_current_diagram;


  /* page 8 */


  function check_is_date(
    pi_value       in varchar2,
    pi_format_mask in varchar2)
  return varchar2 
  as
    l_dummy_date date;
  begin 
    l_dummy_date := to_date(pi_value, pi_format_mask);
    return flow_constants_pkg.gc_true;
  exception
    when others then  
      return flow_constants_pkg.gc_false;
  end check_is_date;

  function check_is_tstz(
    pi_value       in varchar2,
    pi_format_mask in varchar2)
  return varchar2
  as
    l_dummy_tstz timestamp with time zone;
  begin 
    l_dummy_tstz := to_timestamp_tz(pi_value, pi_format_mask);
    return flow_constants_pkg.gc_true;
  exception
    when others then  
      return flow_constants_pkg.gc_false;
  end check_is_tstz;

  function check_is_number(
    pi_value in varchar2)
  return varchar2 
  as
    l_dummy_number number;
  begin 
    l_dummy_number := to_number(pi_value);
    return flow_constants_pkg.gc_true;
  exception
    when others then  
      return flow_constants_pkg.gc_false;
  end check_is_number;
  
  
  procedure pass_variable
  as
    l_prov_prcs_id  flow_process_variables.prov_prcs_id%type;
    l_prov_var_name flow_process_variables.prov_var_name%type;
    l_prov_var_type flow_process_variables.prov_var_type%type;
    l_prov_scope    flow_process_variables.prov_scope%type;
    l_prov_var_vc2  flow_process_variables.prov_var_vc2%type;
    l_prov_var_num  flow_process_variables.prov_var_num%type;
    l_prov_var_date flow_process_variables.prov_var_date%type;
    l_prov_var_tstz flow_process_variables.prov_var_tstz%type;
    l_prov_var_clob flow_process_variables.prov_var_clob%type;
    l_prov_var_json flow_process_variables.prov_var_json%type;
  begin
    -- Initialize
    l_prov_prcs_id  := apex_application.g_x01;
    l_prov_var_name := apex_application.g_x02;
    l_prov_var_type := apex_application.g_x03;
    l_prov_scope    := apex_application.g_x04;
    
    case l_prov_var_type
      when 'VARCHAR2' then
        l_prov_var_vc2 := flow_process_vars.get_var_vc2(
                            pi_prcs_id  => l_prov_prcs_id,
                            pi_var_name => l_prov_var_name,
                            pi_scope    => l_prov_scope);
      when 'NUMBER' then
        l_prov_var_num := flow_process_vars.get_var_num(
                            pi_prcs_id  => l_prov_prcs_id,
                            pi_var_name => l_prov_var_name,
                            pi_scope    => l_prov_scope);
      when 'DATE' then
        l_prov_var_date := flow_process_vars.get_var_date(
                             pi_prcs_id  => l_prov_prcs_id,
                             pi_var_name => l_prov_var_name,
                             pi_scope    => l_prov_scope);
      when 'TIMESTAMP WITH TIME ZONE' then
        l_prov_var_tstz := flow_process_vars.get_var_tstz(
                             pi_prcs_id  => l_prov_prcs_id,
                             pi_var_name => l_prov_var_name,
                             pi_scope    => l_prov_scope);
      when 'CLOB' then
          l_prov_var_clob := flow_process_vars.get_var_clob(
                               pi_prcs_id  => l_prov_prcs_id,
                               pi_var_name => l_prov_var_name,
                               pi_scope    => l_prov_scope);
      when 'JSON' then
          l_prov_var_json := flow_process_vars.get_var_json(
                               pi_prcs_id  => l_prov_prcs_id,
                               pi_var_name => l_prov_var_name,
                               pi_scope    => l_prov_scope);                         
    end case;
    
    apex_json.open_object;
    apex_json.write( p_name => 'success', p_value => not apex_error.have_errors_occurred );
    apex_json.write( p_name => 'vc2_value', p_value => l_prov_var_vc2);
    apex_json.write( p_name => 'num_value', p_value => to_char(l_prov_var_num));
    apex_json.write( p_name => 'date_value', p_value => to_char(l_prov_var_date, v('APP_DATE_TIME_FORMAT')));
    apex_json.write( p_name => 'tstz_value', p_value => to_char(l_prov_var_tstz, flow_constants_pkg.gc_prov_default_tstz_format));
    apex_json.write( p_name => 'clob_value', p_value => l_prov_var_clob);
    apex_json.write( p_name => 'json_value', p_value => l_prov_var_json);
    apex_json.close_all;
    
  end pass_variable;
    
  
  function get_connection_select_option(
    pi_gateway in flow_objects.objt_bpmn_id%type
  , pi_prdg_id in flow_instance_diagrams.prdg_id%type
  ) return varchar2
  as
    l_select_option flow_instance_gateways_lov.select_option%type;
  begin
    select select_option
      into l_select_option
      from flow_instance_gateways_lov
     where objt_bpmn_id = pi_gateway
       and prdg_id = pi_prdg_id;
    return l_select_option;
  end get_connection_select_option;

   function get_scope(
      pi_gateway in flow_objects.objt_bpmn_id%type
    , pi_prdg_id in flow_instance_diagrams.prdg_id%type
  ) return number
  as 
    l_prdg_diagram_level flow_instance_gateways_lov.prdg_diagram_level%type;
  begin
    select prdg_diagram_level
      into l_prdg_diagram_level
      from flow_instance_gateways_lov
     where objt_bpmn_id = pi_gateway
       and prdg_id = pi_prdg_id;
    return l_prdg_diagram_level;
    
  end get_scope;

  procedure download_instance_summary(
    pi_prcs_id in flow_processes.prcs_id%type
  )
  is
    l_summary   clob;
    l_file_name varchar2(300 char);
    l_blob      blob;
  begin
    select prcs_id ||'_'|| prcs_name || '_' || to_char(current_date, 'YYYYDDMM_HH24MISS')
      into l_file_name
      from flow_instances_vw
     where prcs_id = pi_prcs_id;

    l_file_name := sanitize_file_name(l_file_name)||'.json';

    l_summary := flow_admin_api.instance_summary(p_process_id => pi_prcs_id);
    l_blob := clob_to_blob(l_summary);
    download_file(
      p_file_name    => l_file_name,
      p_mime_type    => 'application/json',
      p_blob_content => l_blob
    );
  end download_instance_summary;

  /* page 11 */


  function create_instance(
    pi_dgrm_id        in flow_diagrams.dgrm_id%type
  , pi_prcs_name      in flow_processes.prcs_name%type default null
  , pi_business_ref   in flow_process_variables.prov_var_vc2%type 
  , pi_logging_level  in flow_processes.prcs_logging_level%type
  ) return flow_processes.prcs_id%type
  as
    l_prcs_id flow_processes.prcs_id%type;
  begin
    l_prcs_id := flow_api_pkg.flow_create( 
                   pi_dgrm_id   => pi_dgrm_id,
                   pi_prcs_name => pi_prcs_name,
                   pi_logging_level => pi_logging_level);
    
    if pi_business_ref is not null then
      flow_process_vars.set_var( 
        pi_prcs_id   => l_prcs_id,
        pi_var_name  => 'BUSINESS_REF',
        pi_vc2_value => pi_business_ref,
        pi_scope => 0);
    end if;
    return l_prcs_id; 
  end create_instance;


  /* page 12 */
  
  
  function get_prcs_name(
    pi_prcs_id in flow_processes.prcs_id%type
  ) return flow_processes.prcs_name%type
  as
    l_prcs_name flow_processes.prcs_name%type;
  begin
    select prcs_name 
      into l_prcs_name
      from flow_instances_vw 
     where prcs_id = pi_prcs_id;
    return l_prcs_name;
  end get_prcs_name;
  

  /* page 13 */


  function has_error(
    pi_prcs_id in flow_processes.prcs_id%type,
    pi_objt_id in flow_subflows.sbfl_current%type)
  return boolean 
  as
    l_has_error binary_integer;
  begin
    select count(*)
      into l_has_error
      from flow_subflows_vw
     where sbfl_prcs_id = pi_prcs_id 
       and sbfl_current = pi_objt_id
       and sbfl_status = 'error'
       and exists (
           select null
             from FLOW_P0013_INSTANCE_LOG_VW
            where lgpr_prcs_id = pi_prcs_id 
              and lgpr_objt_id = pi_objt_id);
              
    return l_has_error = 1;
  end has_error;


  /* page 51 */
  

  procedure process_page_p51
  (
    pio_sfte_id       in out nocopy flow_simple_form_templates.sfte_id%type
  , pi_sfte_name      in flow_simple_form_templates.sfte_name%type
  , pi_sfte_static_id in flow_simple_form_templates.sfte_static_id%type
  , pi_sfte_content   in flow_simple_form_templates.sfte_content%type
  , pi_request        in varchar2)
  as
  begin
    case pi_request
      when 'CREATE' then
        pio_sfte_id := flow_simple_form_template.create_template(
                         pi_sfte_name => pi_sfte_name,
                         pi_sfte_static_id => pi_sfte_static_id,
                         pi_sfte_content => pi_sfte_content);
      when 'SAVE' then
        flow_simple_form_template.edit_template(
          pi_sfte_id => pio_sfte_id,
          pi_sfte_name => pi_sfte_name,
          pi_sfte_static_id => pi_sfte_static_id,
          pi_sfte_content => pi_sfte_content);
      when 'DELETE' then
        flow_simple_form_template.delete_template(
          pi_sfte_id => pio_sfte_id);
      else
        raise_application_error(-20002, 'Unknown operation requested.');
    end case;
    exception
      when flow_simple_form_template.template_exists then
        apex_error.add_error(
            p_message => apex_lang.message('APP_ERR_TEMPLATE_EXIST', pi_sfte_static_id)
            , p_display_location => apex_error.c_on_error_page);
  end process_page_p51;


  /* configuration */


  procedure set_logging_settings(
    pi_logging_language          in flow_configuration.cfig_value%type
  , pi_logging_default_level     in flow_configuration.cfig_value%type
  , pi_logging_hide_userid       in flow_configuration.cfig_value%type
  , pi_logging_retain_logs       in flow_configuration.cfig_value%type
  , pi_logging_message_flow_recd in flow_configuration.cfig_value%type
  , pi_logging_retain_msg_flow   in flow_configuration.cfig_value%type
  , pi_logging_bpmn_enabled      in flow_configuration.cfig_value%type
  , pi_logging_bpmn_retain_days  in flow_configuration.cfig_value%type
  )
  as
  begin
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_logging_language          , p_value => pi_logging_language);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_logging_default_level     , p_value => pi_logging_default_level);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_logging_hide_userid       , p_value => pi_logging_hide_userid);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_logging_retain_logs       , p_value => pi_logging_retain_logs);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_logging_message_flow_recd , p_value => pi_logging_message_flow_recd);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_logging_retain_msg_flow   , p_value => pi_logging_retain_msg_flow);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_logging_bpmn_enabled      , p_value => pi_logging_bpmn_enabled);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_logging_bpmn_retain_days  , p_value => pi_logging_bpmn_retain_days);
  end set_logging_settings;


  procedure set_archiving_settings(
    pi_archiving_enabled             in flow_configuration.cfig_value%type
  , pi_completed_prcs_purging        in flow_configuration.cfig_value%type
  , pi_completed_prcs_purge_days     in flow_configuration.cfig_value%type
  )
  as
  begin
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_logging_archive_enabled    , p_value => pi_archiving_enabled);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_completed_prcs_purging     , p_value => pi_completed_prcs_purging);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_completed_prcs_purge_days  , p_value => pi_completed_prcs_purge_days);
  end set_archiving_settings;


  procedure set_statistics_settings(
    pi_stats_retain_daily in flow_configuration.cfig_value%type
  , pi_stats_retain_month in flow_configuration.cfig_value%type
  , pi_stats_retain_qtr   in flow_configuration.cfig_value%type
  )
  as
  begin
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_stats_retain_summary_daily  , p_value => pi_stats_retain_daily);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_stats_retain_summary_month  , p_value => pi_stats_retain_month);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_stats_retain_summary_qtr    , p_value => pi_stats_retain_qtr);
  end set_statistics_settings;

-- The typo set_statictis_settings was included in 23.1 and 24.1 releases and is retained here for upwards
-- compatibility (but just calls set_statistics_settings)    
  procedure set_statictis_settings(
    pi_stats_retain_daily in flow_configuration.cfig_value%type
  , pi_stats_retain_month in flow_configuration.cfig_value%type
  , pi_stats_retain_qtr   in flow_configuration.cfig_value%type
  )
  as
  begin
      set_statistics_settings 
      ( pi_stats_retain_daily => pi_stats_retain_daily
      , pi_stats_retain_month => pi_stats_retain_month
      , pi_stats_retain_qtr   => pi_stats_retain_qtr
      );
  end set_statictis_settings;


  procedure set_engine_app_settings(
    pi_engine_app_mode       in flow_configuration.cfig_value%type
  , pi_monaco_editor_version in flow_configuration.cfig_value%type
  )
  as
  begin
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_engine_app_mode       , p_value => pi_engine_app_mode);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_monaco_editor_version , p_value => pi_monaco_editor_version);

  end set_engine_app_settings;


  procedure set_engine_settings(
    pi_duplicate_step_prevention in flow_configuration.cfig_value%type
  , pi_default_workspace         in flow_configuration.cfig_value%type
  , pi_default_email_sender      in flow_configuration.cfig_value%type
  , pi_default_application       in flow_configuration.cfig_value%type
  , pi_default_pageid            in flow_configuration.cfig_value%type
  , pi_default_username          in flow_configuration.cfig_value%type
  , pi_default_business_admin    in flow_configuration.cfig_value%type
  )
  as
  begin
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_dup_step_prevention  , p_value => pi_duplicate_step_prevention);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_default_workspace    , p_value => pi_default_workspace);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_default_email_sender , p_value => pi_default_email_sender);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_default_application  , p_value => pi_default_application);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_default_pageid       , p_value => pi_default_pageid);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_default_username     , p_value => pi_default_username);
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_default_apex_business_admin 
                                                                                                           , p_value => pi_default_business_admin);

  end set_engine_settings;


  procedure set_timers_settings(
    pi_timer_max_cycles      in flow_configuration.cfig_value%type
  , pi_timer_status          in sys.all_scheduler_jobs.enabled%type
  , pi_timer_repeat_interval in sys.all_scheduler_jobs.repeat_interval%type
  )
  as
  begin
      flow_engine_util.set_config_value( p_config_key => flow_constants_pkg.gc_config_timer_max_cycles , p_value => pi_timer_max_cycles);

      case pi_timer_status
      when 'TRUE'  then flow_timers_pkg.enable_scheduled_job;
      when 'FALSE' then flow_timers_pkg.disable_scheduled_job;
      end case;

      flow_timers_pkg.set_timer_repeat_interval( p_repeat_interval => pi_timer_repeat_interval);

  end set_timers_settings;


end flow_engine_app_api;
/

create or replace package body flow_theme_api 
as
  subtype small_char is varchar2(128 byte);
  
  C_UNIVERSAL_THEME    constant number := 42;
  C_THEME_PLUGIN_CLASS constant small_char := 'THEME_PLUGIN_CLASS';
  C_FLOWS              constant small_char := 'FLOWS';
  C_FLOWS_DARK         constant small_char := 'FLOWS-DARK';
  C_VITA               constant small_char := 'Vita';
  C_VITA_DARK          constant small_char := 'Vita - Dark'; 
  C_LIGHT              constant small_char := 'light';
  C_DARK               constant small_char := 'dark';
  
  /* Helper */
  function file_exists(
    p_file_name in varchar2
  ) return boolean
  as
    l_file_exists binary_integer;
  begin
    select count(*)
      into l_file_exists
      from dual
     where exists(
           select null
             from apex_application_static_files
            where file_name = p_file_name
              and application_id = apex_application.g_flow_id);
    return l_file_exists = 1;
  end file_exists;
  
  function get_user_theme_preference(
    pi_theme_mode in varchar2
  ) return varchar2
  as
    l_theme_style_id apex_application_theme_styles.theme_style_id%type;
    l_theme_name     apex_application_theme_styles.name%type;
  begin
    l_theme_style_id := apex_theme.get_user_style(apex_application.g_flow_id, apex_application.g_user, C_UNIVERSAL_THEME);
    
    select s.name
      into l_theme_name
      from apex_application_theme_styles s
      join apex_application_themes t
        on s.application_id = t.application_id
       and s.theme_number = t.theme_number
     where s.application_id = apex_application.g_flow_id
       and s.theme_style_id = l_theme_style_id
     order by s.subscribed_from asc nulls first
     fetch first 1 rows only;
    return l_theme_name;
  exception
    when no_data_found then 
      return pi_theme_mode;
  end get_user_theme_preference;
  
  
  /* Interface */
  procedure switch_theme_mode(
    pi_request in varchar2
  ) 
  as
    l_theme_style_id     number;
    l_theme_name         small_char;
    l_theme_plugin_class small_char;
  begin

    apex_util.set_preference (
        p_preference => 'THEME_MODE',
        p_value      => 'static',
        p_user       => apex_application.g_user
    );
    
    case pi_request
      when 'LIGHT_MODE' then 
        l_theme_name := C_VITA; 
        l_theme_plugin_class := C_FLOWS;
      when 'DARK_MODE' then 
        l_theme_name := C_VITA_DARK; 
        l_theme_plugin_class := C_FLOWS_DARK;
      else null;
    end case;
    
    select s.theme_style_id
      into l_theme_style_id
      from apex_application_theme_styles s
      join apex_application_themes t
        on s.application_id = t.application_id
       and s.theme_number = t.theme_number
     where s.application_id = apex_application.g_flow_id
       and s.name = l_theme_name
     order by s.subscribed_from asc nulls first
     fetch first 1 rows only;
    apex_theme.set_user_style (
      p_application_id => apex_application.g_flow_id
    , p_user           => apex_application.g_user
    , p_theme_number   => C_UNIVERSAL_THEME
    , p_id             => l_theme_style_id
    );
  
    apex_theme.set_session_style(
      p_theme_number => C_UNIVERSAL_THEME
    , p_name         => l_theme_name
    );
    
    apex_util.set_session_state(
      p_name  => C_THEME_PLUGIN_CLASS
    , p_value => l_theme_plugin_class
    );
  end switch_theme_mode;

  procedure reset_theme_mode(
    pi_request in varchar2
  )
  as
    l_theme_style_id     number;
    l_theme_name         small_char;
    l_theme_plugin_class small_char;
  begin

    apex_util.set_preference (
      p_preference => 'THEME_MODE'
    , p_value      => 'automatic'
    , p_user       => apex_application.g_user
    );
    
    case pi_request 
      when 'RESET_LIGHT' then 
        l_theme_name := C_VITA; 
        l_theme_plugin_class := C_FLOWS;
      when 'RESET_DARK' then 
        l_theme_name := C_VITA_DARK; 
        l_theme_plugin_class := C_FLOWS_DARK;
      else null;
    end case;

    select s.theme_style_id
      into l_theme_style_id
      from apex_application_theme_styles s
         , apex_application_themes t
     where s.application_id = t.application_id
       and s.theme_number = t.theme_number
       and s.application_id = apex_application.g_flow_id
       and s.name = l_theme_name
     order by s.subscribed_from asc nulls first
     fetch first 1 rows only;
     apex_theme.set_user_style (
        p_application_id => apex_application.g_flow_id
      , p_user           => apex_application.g_user
      , p_theme_number   => C_UNIVERSAL_THEME
      , p_id             => l_theme_style_id 
    );
    
    apex_theme.set_session_style(
      p_theme_number => C_UNIVERSAL_THEME
    , p_name         => l_theme_name
    );
    
    apex_util.set_session_state(
      p_name  => C_THEME_PLUGIN_CLASS
    , p_value => l_theme_plugin_class
    );
  end reset_theme_mode;

  procedure set_init_theme_mode 
  as
    l_theme_style_id        number;
    l_theme_name            apex_application_theme_styles.name%type;
    l_theme_plugin_class    small_char;
    l_url                   varchar2(4000);
    l_theme_mode_preference small_char;
  begin

    l_theme_mode_preference := apex_util.get_preference (
        p_preference => 'THEME_MODE',
        p_user       => apex_application.g_user
    );
    
    if l_theme_mode_preference = 'automatic' then
        l_theme_name := v('P9999_THEME_MODE');
    end if;
    
    if l_theme_name is null then
        begin
            select s.name
              into l_theme_name
              from apex_application_theme_styles s
                 , apex_application_themes t
             where s.application_id = t.application_id
               and s.theme_number = t.theme_number
               and s.application_id = apex_application.g_flow_id
               and s.theme_style_id = apex_theme.get_user_style(
                                        apex_application.g_flow_id
                                      , apex_application.g_user
                                      , C_UNIVERSAL_THEME
                                      )
             order by s.subscribed_from asc nulls first
             fetch first 1 rows only;
        exception
            when no_data_found
            then l_theme_name := C_VITA;
        end;
    end if;
    
    select s.theme_style_id
      into l_theme_style_id
      from apex_application_theme_styles s
         , apex_application_themes t
     where s.application_id = t.application_id
       and s.theme_number = t.theme_number
       and s.application_id = apex_application.g_flow_id
       and s.name = l_theme_name
     order by s.subscribed_from asc nulls first
     fetch first 1 rows only;
    apex_theme.set_user_style (
        p_application_id => apex_application.g_flow_id
      , p_user           => apex_application.g_user
      , p_theme_number   => C_UNIVERSAL_THEME
      , p_id            => l_theme_style_id 
    );
    
    apex_theme.set_session_style(
      p_theme_number => C_UNIVERSAL_THEME
    , p_name => l_theme_name
    );
    
    case l_theme_name 
      when C_VITA then l_theme_plugin_class := C_FLOWS;
      when C_VITA_DARK then l_theme_plugin_class := C_FLOWS_DARK;
      else null;
    end case;
    
    apex_util.set_session_state(
        p_name => 'THEME_PLUGIN_CLASS',
        p_value => l_theme_plugin_class
    );
  end set_init_theme_mode;
  
  procedure css_tricks(
    pi_theme_plugin_class in varchar2
  )
  as
    l_user_style_id number;
    l_theme_mode        small_char;
    l_theme_css         small_char;
    l_directory         small_char;
    l_filename          small_char;
    l_filename_css      small_char;
    l_filename_minified small_char;
  begin
    -- Initialize
    l_theme_mode := case pi_theme_plugin_class when C_FLOWS then C_VITA else C_VITA_DARK end;
    
    -- Overwrite l_theme_mode with user preference if it exists
    l_theme_mode := get_user_theme_preference(l_theme_mode);
    
    l_theme_css := case l_theme_mode when C_VITA then C_LIGHT else C_DARK end;

    -- load theme specific file
    l_directory := 'css/';
    l_filename := 'flows4apex.' || l_theme_css;
    l_filename_css := l_directory || l_filename || '.css';
    l_filename_minified := l_filename || '#MIN#';

    if file_exists(l_filename_css) then   
      apex_css.add_file(
        p_name      => l_filename_minified
      , p_directory => '#APP_IMAGES#' || l_directory
      );
    end if;
    
    -- load version specific file
    select 'css/' || substr(version_no, 1, 4) || '/'
      into l_directory
      from apex_release;
    l_filename_css := l_directory || l_filename || '.css';

    if file_exists(l_filename_css) then
      apex_css.add_file(
        p_name      => l_filename_minified
      , p_directory => '#APP_IMAGES#' || l_directory
      );
    end if;
    
    -- load prism file
    apex_css.add_file(
      p_name      => 'prism' || case l_theme_mode when C_VITA_DARK then '.dark' end ||'#MIN#'
    , p_directory => '#APP_IMAGES#lib/prismjs/css/'
    ); 
  end css_tricks;

end flow_theme_api;
/
create or replace package body flow_plugin_manage_instance as

   procedure log_attributes(
      p_process  in  apex_plugin.t_process
    , p_plugin   in  apex_plugin.t_plugin
   )
   is
   begin

      apex_debug.info(
           p_message => ' > Process plug-in attributes'
      );
      apex_debug.info(
           p_message => '...Action: %s'
         , p0        => p_process.attribute_01
      );
      
      apex_debug.info(
           p_message => '...Flow %s define by: %s'
         , p0        => case 
                           when p_process.attribute_01 in ( 'create', 'create_and_start' ) then  
                              'Diagram'
                           else 
                              'Instance ID'
                        end
         , p1        => p_process.attribute_03
      );

      if p_process.attribute_03 = 'item' then 
         apex_debug.info(
            p_message => '......Item used: %s - Session state value: %s'
            , p0        => p_process.attribute_04
            , p1        => apex_util.get_session_state(p_item => p_process.attribute_02)
         );
      elsif p_process.attribute_03 = 'sql'  then
         apex_debug.info(
            p_message => '......Query'
         );
         apex_debug.log_long_message(
              p_message => p_process.attribute_06
            , p_level   => apex_debug.c_log_level_info
         );
      elsif p_process.attribute_03 = 'static'  then
         apex_debug.info(
              p_message => '......Static value: %s'
            , p0        => p_process.attribute_05
         );
      elsif p_process.attribute_03 = 'component' then
        apex_debug.info(
            p_message => '......Component Setting: %s'
            , p0        => p_plugin.attribute_01
         );
      end if;

      if p_process.attribute_09 is not null then
         apex_debug.info(
            p_message => '...Return Instance ID into: %s'
            , p0        => p_process.attribute_09
         );
      end if;

      if p_process.attribute_01 in ( 'create', 'create_and_start' ) then

         if p_process.attribute_08 is not null then
            apex_debug.info(
               p_message => '...Process Variable BUSINESS_REF set with item: %s - Session State Value: %s'
               , p0        => p_process.attribute_08
               , p1        => apex_util.get_session_state( p_process.attribute_08 )
            );
         end if;
      end if;

      if p_process.attribute_01 in ( 'create', 'create_and_start', 'start' ) then
         apex_debug.info(
            p_message => '...Set Process Variables: %s'
            , p0        => p_process.attribute_10
         );
         if p_process.attribute_10 = 'json' then
            apex_debug.info(
               p_message => '......JSON'
            );
            apex_debug.log_long_message(
               p_message => p_process.attribute_11
               , p_level   => apex_debug.c_log_level_info
            );
         elsif p_process.attribute_10 = 'sql' then
            apex_debug.info(
               p_message => '......Query'
            );
            apex_debug.log_long_message(
               p_message => p_process.attribute_12
               , p_level   => apex_debug.c_log_level_info
            );
         end if;
      end if;

      apex_debug.info(
           p_message => ' < Process plug-in attributes'
      );
   end log_attributes;

   function execution (
      p_process  in  apex_plugin.t_process
    , p_plugin   in  apex_plugin.t_plugin
   ) return apex_plugin.t_process_exec_result 
   as
      l_result          apex_plugin.t_process_exec_result;

      --exceptions
      e_missing_version          exception;
      e_incorrect_variable_type  exception;
      e_invalid_json             exception;

      --attributes
      l_attribute1      p_process.attribute_01%type := p_process.attribute_01; -- Action (create/start/create_and_start/reset/delete)
      l_attribute2      p_process.attribute_02%type := p_process.attribute_02; -- Flow Instance Name
      l_attribute3      p_process.attribute_03%type := p_process.attribute_03; -- Select Flow using (static/item/sql/component)
      l_attribute4      p_process.attribute_04%type := p_process.attribute_04; -- APEX item(s) for Instance or Diagram
      l_attribute5      p_process.attribute_05%type := p_process.attribute_05; -- Static Text for Instance or Diagram
      l_attribute6      p_process.attribute_06%type := p_process.attribute_06; -- SQL Query for Instance or Diagram
      l_attribute7      p_process.attribute_07%type := p_process.attribute_07; -- Flow (Diagram) selection based on
      l_attribute8      p_process.attribute_08%type := p_process.attribute_08; -- Set Business Reference
      l_attribute9      p_process.attribute_09%type := p_process.attribute_09; -- Return Instance ID
      l_attribute10     p_process.attribute_10%type := p_process.attribute_10; -- Set Process Variables (json/sql)
      l_attribute11     p_process.attribute_11%type := p_process.attribute_11; -- JSON (variables)
      l_attribute12     p_process.attribute_12%type := p_process.attribute_12; -- SQL (variables)

      l_g_attribute1    p_plugin.attribute_01%type  := p_plugin.attribute_01;  -- Global Flow

      l_context                  apex_exec.t_context;
      l_dgrm_id                  flow_diagrams.dgrm_id%type;
      l_dgrm_name                flow_diagrams.dgrm_name%type;
      l_dgrm_version             flow_diagrams.dgrm_version%type;
      l_prcs_name                flow_processes.prcs_name%type;
      l_prcs_id                  flow_processes.prcs_id%type;
      l_json                     clob;
      l_process_variables        json_array_t;
      l_process_variables_count  number;
      l_process_variable         json_object_t;
      l_var_name                 varchar2(4000);
      l_var_type                 varchar2(4000);
      l_split_values             apex_t_varchar2;

   begin

      --debug
      log_attributes(
           p_plugin   => p_plugin
         , p_process  => p_process
      );

      apex_debug.info(
         p_message => ' > Start %s instance.'
         , p0      => case l_attribute1
                         when 'start' then 'starting'
                         when 'delete' then 'deleting'
                         when 'reset' then 'reseting'
                         when 'terminate' then 'terminating'
                         when 'create' then 'creating'
                         when 'create_and_start' then 'creating and starting'
                      end  
      );

      if l_attribute3 = 'item' then
         if l_attribute1 in ( 'start', 'delete', 'reset', 'terminate' ) then
            l_prcs_id  := apex_util.get_session_state( p_item => l_attribute4 );
         else
            --Flow is define by name only
            if l_attribute7 = 'name' then
               l_dgrm_name := apex_util.get_session_state( p_item => l_attribute4 );
            --Flow is define by name and version
            elsif l_attribute7 = 'name_and_version' then
               --Value is coma separated
               l_split_values  := apex_string.split( l_attribute4, ',' );
               --Check if item value contains two values otherwise raise error
               if (l_split_values.count != 2) then
                  raise e_missing_version;
               end if;
               l_dgrm_name     := apex_util.get_session_state(p_item => l_split_values(1));
               l_dgrm_version  := apex_util.get_session_state(p_item => l_split_values(2));
            -- Flow is define by id
            elsif l_attribute7 = 'id' then
               --Add test number to raise error
               l_dgrm_id := apex_util.get_session_state( p_item => l_attribute4 );
            end if;
         end if;
   
      elsif l_attribute3 = 'sql' then
         l_context         := apex_exec.open_query_context(
            p_location   => apex_exec.c_location_local_db
         , p_sql_query  => l_attribute6
         );

         while apex_exec.next_row(l_context) loop
            if l_attribute1 in ( 'start', 'delete', 'reset', 'terminate' ) then
               l_prcs_id  := apex_exec.get_number(l_context, 1);
            else
               if l_attribute7 in ( 'name', 'name_and_version' ) then
                  l_dgrm_name := apex_exec.get_varchar2( l_context, 1 );
                  -- Flow is define by name & version, second column contains flow version
                  if l_attribute7 = 'name_and_version' then
                     l_dgrm_version := apex_exec.get_varchar2( l_context, 2 );
                  end if;
               else
                  -- Flow is define by id, first column contains flow id
                  l_dgrm_id := apex_exec.get_number( l_context, 1 );
               end if;
            end if;
         end loop;
         apex_exec.close(l_context);

      elsif l_attribute3 = 'static' then
         if l_attribute1 in ( 'start', 'delete', 'reset', 'terminate' ) then
            l_prcs_id := l_attribute5;
         else
            --Flow is define by name only
            if l_attribute7 = 'name' then
               l_dgrm_name := l_attribute5;
            --Flow is define by name & version, coma separated
            elsif l_attribute7 = 'name_and_version' then
               l_split_values  := apex_string.split( l_attribute5, ',');
               --Check if item value contains two values otherwise raise error
               if l_split_values.count != 2 then
                  raise e_missing_version;
               end if;
               l_dgrm_name     := l_split_values(1);
               l_dgrm_version  := l_split_values(2);
            -- Flow is define by id
            elsif l_attribute7 = 'id' then
               l_dgrm_id := l_attribute5;
            end if;
         end if;
      elsif l_attribute3 = 'component' then
         if l_attribute1 in ( 'start', 'delete', 'reset', 'terminate' ) then
            l_prcs_id := l_g_attribute1;
         else
            --Flow is define by name only
            if l_attribute7 = 'name' then
               l_dgrm_name := l_g_attribute1;
            --Flow is define by name & version
            elsif l_attribute7 = 'name_and_version' then
               l_split_values  := apex_string.split( l_g_attribute1, ',' );
               --Check if item value contains two values otherwise raise error
               if l_split_values.count != 2 then
                  raise e_missing_version;
               end if;
               l_dgrm_name     := l_split_values(1);
               l_dgrm_version  := l_split_values(2);
            -- Flow is define by id
            elsif l_attribute7 = 'id' then
               l_dgrm_id := l_g_attribute1;
            end if;
         end if;
      end if;
      
      if l_attribute1 = 'delete' then
         -- Call API to delete the instance
         apex_debug.info(
            p_message => '...Delete Flow Instance Id %s'
            , p0        => l_prcs_id
         );
         flow_api_pkg.flow_delete(
            p_process_id  => l_prcs_id
         );
      elsif l_attribute1 = 'start' then
         -- Call API to start the instance
         apex_debug.info(
            p_message => '...Start Flow Instance Id %s'
            , p0        => l_prcs_id
         );
         flow_api_pkg.flow_start(
            p_process_id  => l_prcs_id
         );
      elsif l_attribute1 = 'reset' then
         -- Call API to reset the instance
         apex_debug.info(
            p_message => '...Reset Flow Instance Id %s'
            , p0        => l_prcs_id
         );
         flow_api_pkg.flow_reset(
            p_process_id  => l_prcs_id
         );
      elsif l_attribute1 = 'terminate' then
         -- Call API to terminate the instance
         apex_debug.info(
            p_message => '...Terminate Flow Instance Id %s'
            , p0        => l_prcs_id
         );
         flow_api_pkg.flow_terminate(
            p_process_id  => l_prcs_id
         );
      elsif l_attribute1 in ( 'create', 'create_and_start' ) then
         apex_debug.info(
            p_message => '...Retrieve FLow Instance Name'
         );
         l_prcs_name := l_attribute2;

         --Create flow instance
         if l_attribute7 in ( 'name', 'name_and_version' ) then
            l_dgrm_name := trim( l_dgrm_name );
            l_dgrm_version := trim( l_dgrm_version );
               
            apex_debug.info(
                 p_message => '...Create Flow instance "%s" with diagram: %s %s'
               , p0        => l_prcs_name
               , p1        => l_dgrm_name
               , p2        => case when l_dgrm_version is not null then apex_string.format( p_message => '(version %s)', p0 => l_dgrm_version) end
            );

            l_prcs_id :=
               flow_api_pkg.flow_create(
                 pi_dgrm_name     => l_dgrm_name
               , pi_dgrm_version  => l_dgrm_version
               , pi_prcs_name     => l_prcs_name
            );
         else
            apex_debug.info(
               p_message => '...Create Flow instance "%s" with diagram id: %s'
               , p0      => l_prcs_name
               , p1      => l_dgrm_id
            );

            l_prcs_id := flow_api_pkg.flow_create(
               pi_dgrm_id    => l_dgrm_id
            , pi_prcs_name  => l_prcs_name
            );
         end if;

         apex_debug.info(
            p_message => ' < Flow instance %s created.'
            , p0      => l_prcs_id
         );
      end if;

      apex_debug.info(
           p_message => ' > Additional actions.'
         , p0        => l_prcs_id
      );

      -- Return instance id in the APEX item provided
      if ( l_attribute9 is not null ) then
         apex_debug.info(
            p_message => '...Return Flow Instance Id into item "%s"'
         , p0        => l_attribute9
         );
         apex_util.set_session_state( l_attribute9, l_prcs_id );
      end if;

      if l_attribute1 in ( 'create', 'create_and_start', 'start' ) then

         --Get JSON for process variables
         if ( l_attribute10 = 'json' ) then
            l_json := l_attribute11;
         elsif ( l_attribute10 = 'sql' ) then
            l_context := apex_exec.open_query_context(
               p_location   => apex_exec.c_location_local_db
            , p_sql_query  => l_attribute12
            );

            while apex_exec.next_row(l_context) loop
               l_json := apex_exec.get_clob(l_context, 1);
            end loop;
            apex_exec.close(l_context);
         end if;

         --Set process variables
         if ( l_attribute10 in (
                  'json', 'sql'
               ) ) then
            apex_debug.info(
               p_message => '...Start setting Flow Instance Variable(s)'
            );
            begin
               l_process_variables        := json_array_t(l_json);
            exception when others then
               raise e_invalid_json;
            end;
            l_process_variables_count  := l_process_variables.get_size();
            for object in 0..l_process_variables_count - 1 loop
               l_process_variable  := json_object_t(l_process_variables.get(object));
               l_var_name          := l_process_variable.get_string('name');
               l_var_type          := l_process_variable.get_string('type');
               case l_var_type
                  when 'varchar2' then
                     apex_debug.info(
                        p_message => '.....Name: %s - Type: %s - Value %s'
                        , p0 => l_var_name
                        , p1 => l_var_type
                        , p2 => l_process_variable.get_string('value')
                     );
                     flow_process_vars.set_var(
                        pi_prcs_id    => l_prcs_id
                     , pi_var_name   => l_var_name
                     , pi_vc2_value  => l_process_variable.get_string('value')
                     );
                  when 'number' then
                     apex_debug.info(
                        p_message => '......Name: %s - Type: %s - Value %s'
                        , p0 => l_var_name
                        , p1 => l_var_type
                        , p2 => l_process_variable.get_number('value')
                     );
                     flow_process_vars.set_var(
                        pi_prcs_id    => l_prcs_id
                     , pi_var_name   => l_var_name
                     , pi_num_value  => l_process_variable.get_number('value')
                     );
                  when 'date' then
                     apex_debug.info(
                        p_message => '......Name: %s - Type: %s - Value %s'
                        , p0 => l_var_name
                        , p1 => l_var_type
                        , p2 => l_process_variable.get_date('value')
                     );
                     flow_process_vars.set_var(
                        pi_prcs_id     => l_prcs_id
                     , pi_var_name    => l_var_name
                     , pi_date_value  => l_process_variable.get_date('value')
                     );
                  when 'timestamp' then
                     apex_debug.info(
                        p_message => '......Name: %s - Type: %s - Value %s'
                        , p0 => l_var_name
                        , p1 => l_var_type
                        , p2 => l_process_variable.get_timestamp('value')
                     );
                     flow_process_vars.set_var(
                        pi_prcs_id     => l_prcs_id
                     , pi_var_name    => l_var_name
                     , pi_tstz_value  => l_process_variable.get_timestamp('value')
                     );
                  when 'clob' then
                     apex_debug.info(
                        p_message => '......Name: %s - Type: %s - Value %s'
                        , p0 => l_var_name
                        , p1 => l_var_type
                        , p2 => l_process_variable.get_clob('value')
                     );
                     flow_process_vars.set_var(
                        pi_prcs_id     => l_prcs_id
                     , pi_var_name    => l_var_name
                     , pi_clob_value  => l_process_variable.get_clob('value')
                     );
                  when 'json' then
                     apex_debug.info(
                        p_message => '......Name: %s - Type: %s - Value %s'
                        , p0 => l_var_name
                        , p1 => l_var_type
                        , p2 => l_process_variable.get_clob('value')
                     );
                     flow_process_vars.set_var(
                        pi_prcs_id    => l_prcs_id
                     , pi_var_name    => l_var_name
                     , pi_json_value  => l_process_variable.get_clob('value')
                     );   
                  else
                     raise e_incorrect_variable_type;
               end case;
            end loop;
            apex_debug.info(
               p_message => '...End setting Flow Instance Variable(s)'
            );
         end if;

         if l_attribute1 in ( 'create', 'create_and_start' ) and l_attribute8 is not null then
            apex_debug.info(
               p_message => '...Setting BUSINESS_REF Variable: "%s"'
            , p0        => apex_util.get_session_state(l_attribute8)
            );
            flow_process_vars.set_var(
               pi_prcs_id    => l_prcs_id
            , pi_var_name   => 'BUSINESS_REF'
            , pi_vc2_value  => apex_util.get_session_state(l_attribute8)
            );
         end if;

         --Start flow instance
         if l_attribute1 = 'create_and_start' then
            apex_debug.info(
               p_message => '...Starting Flow Instance %s'
            , p0        => l_prcs_id
            );
            flow_api_pkg.flow_start(p_process_id => l_prcs_id);
         end if;

      end if;

      apex_debug.info(
            p_message => ' < Additional actions.'
            , p0      => l_prcs_id
         );

      return l_result;
   exception 
      when e_missing_version then
         apex_debug.error(
            p_message => '-- Flows4apex - Plug-in configuration issue, diagram selection is done with name and version but version is not provided.'
         );
         apex_error.add_error( 
              p_message => flow_api_pkg.message( p_message_key => 'plugin-model-no-version', p_lang => apex_util.get_session_lang() )
            , p_display_location => apex_error.c_on_error_page
         );
      when e_incorrect_variable_type then
         apex_debug.error(
            p_message => '-- Flows4apex - Plug-in configuration issue, process variables JSON contains incorrect variable type.'
         );
         apex_error.add_error( 
              p_message => flow_api_pkg.message( p_message_key => 'plugin-parsing-json-variables', p_lang => apex_util.get_session_lang() )
            , p_display_location => apex_error.c_on_error_page
         );
      when e_invalid_json then
         apex_debug.error(
            p_message => '-- Flows4apex - Plug-in configuration issue, JSON provided is not valid.'
         );
         apex_error.add_error( 
              p_message => flow_api_pkg.message( p_message_key => 'plugin-invalid-json', p_lang => apex_util.get_session_lang() )
            , p_display_location => apex_error.c_on_error_page
         );
   end execution;
   
end flow_plugin_manage_instance;
/

create or replace package body flow_plugin_manage_instance_step as
   
   procedure log_attributes(
      p_process  in  apex_plugin.t_process
    , p_plugin   in  apex_plugin.t_plugin
   )
   is
   begin
      apex_debug.info(
           p_message => ' > Process plug-in attributes'
      );
      apex_debug.info(
           p_message => '...Flow Instance, Subflow and Step Key define by: %s'
         , p0        => p_process.attribute_01
      );

      if p_process.attribute_01 = 'item' then 
         apex_debug.info(
            p_message => '......Flow Instance Item used: %s - Session state value: %s'
            , p0        => p_process.attribute_02
            , p1        => apex_util.get_session_state(p_item => p_process.attribute_02)
         );
         apex_debug.info(
            p_message => '......Subflow Item used: %s - Session state value: %s'
            , p0        => p_process.attribute_03
            , p1        => apex_util.get_session_state(p_item => p_process.attribute_03)
         );
         apex_debug.info(
            p_message => '......Step Key Item used: %s - Session state value: %s'
            , p0        => p_process.attribute_12
            , p1        => apex_util.get_session_state(p_item => p_process.attribute_12)
         );
      elsif p_process.attribute_01 = 'sql'  then
         apex_debug.info(
            p_message => '......Query'
         );
         apex_debug.log_long_message(
              p_message => p_process.attribute_04
            , p_level   => apex_debug.c_log_level_info
         );
      end if;

      apex_debug.info(
           p_message => '...Flow Instance action: %s'
         , p0        => p_process.attribute_05
      );

      if ( p_process.attribute_05 = 'complete' ) then
         apex_debug.info(
            p_message => '...Set Gateway route?: %s'
            , p0        => p_process.attribute_06
         );

         if ( p_process.attribute_06 = 'Y' ) then
            if ( p_process.attribute_07 is not null ) then
               apex_debug.info(
                  p_message => '......Gateway "%s"'
                  , p0        => p_process.attribute_07
               );
            else
               apex_debug.info(
                  p_message => '......No Gateway define, next gateway will be used.'
               );
            end if;
         end if;
         apex_debug.info(
            p_message => '......Route %s'
            , p0        => p_process.attribute_08
         );

         apex_debug.info(
            p_message => '...Auto branching?: %s'
            , p0        => p_process.attribute_09
         );
      elsif ( p_process.attribute_05 = 'reserve' ) then
         apex_debug.info(
                 p_message => '......Reserved for: %s'
               , p0        => p_process.attribute_10
            );
      end if;

      apex_debug.info(
           p_message => ' < Process plug-in attributes'
      );
   end log_attributes;

   function execution (
      p_process  in  apex_plugin.t_process
    , p_plugin   in  apex_plugin.t_plugin
   ) return apex_plugin.t_process_exec_result 
   as
      l_result          apex_plugin.t_process_exec_result;

      --exceptions
      e_no_gateway         exception;
      e_gateway_not_exists exception;
      e_no_flow            exception;

      --attributes
      l_attribute1      p_process.attribute_01%type := p_process.attribute_01; -- Flow instance selection (APEX item/SQL)
      l_attribute2      p_process.attribute_02%type := p_process.attribute_02; -- Process ID (APEX item)
      l_attribute3      p_process.attribute_03%type := p_process.attribute_03; -- Subflow ID (APEX item)
      l_attribute4      p_process.attribute_04%type := p_process.attribute_04; -- SQL query (2 columns process id and subflow id)
      l_attribute5      p_process.attribute_05%type := p_process.attribute_05; -- Action (complete/reserve/release/start/pause)
      l_attribute6      p_process.attribute_06%type := p_process.attribute_06; -- Set Gateway route? (Y/N)
      l_attribute7      p_process.attribute_07%type := p_process.attribute_07; -- Gateway ID
      l_attribute8      p_process.attribute_08%type := p_process.attribute_08; -- Route ID
      l_attribute9      p_process.attribute_09%type := p_process.attribute_09; -- Auto branching (Y/N)
      l_attribute10     p_process.attribute_10%type := p_process.attribute_10; -- Reservation 
      
      l_attribute12     p_process.attribute_12%type := p_process.attribute_12; -- Step Key  

      l_process_id      flow_processes.prcs_id%type;
      l_subflow_id      flow_subflows.sbfl_id%type;
      l_step_key        flow_subflows.sbfl_step_key%type;
      l_dgrm_id         flow_processes.prcs_dgrm_id%type;
      l_gateway_name    flow_objects.objt_bpmn_id%type;
      l_gateway_exists  number;
      l_context         apex_exec.t_context;
      l_url             varchar2(4000);
      l_split_items     apex_t_varchar2;
      l_col_count       pls_integer;

       type flow_step_info is record (
           dgrm_id            flow_diagrams.dgrm_id%type
         , source_objt_tag    flow_objects.objt_tag_name%type
         , source_lane_id     flow_objects.objt_objt_lane_id%type
         , target_objt_id     flow_objects.objt_id%type
         , target_objt_ref    flow_objects.objt_bpmn_id%type
         , target_objt_tag    flow_objects.objt_tag_name%type
         , target_objt_subtag flow_objects.objt_sub_tag_name%type
         , target_lane_id     flow_objects.objt_objt_lane_id%type
      );
      l_step_info       flow_step_info;

      l_reservation flow_subflows.sbfl_reservation%type;
   begin

      --debug
      log_attributes(
           p_plugin  => p_plugin
         , p_process => p_process
      );

      apex_debug.info(
         p_message => '...Retrieve FLow Instance Id and Subflow Id'
      );
      -- Get process Id, subflow Id and Step key
      if ( l_attribute1 = 'item' ) then
         l_process_id  := apex_util.get_session_state(p_item => l_attribute2);
         l_subflow_id  := apex_util.get_session_state(p_item => l_attribute3);
         l_step_key    := apex_util.get_session_state(p_item => l_attribute12);
      elsif ( l_attribute1 = 'sql' ) then
         l_context         := apex_exec.open_query_context(
            p_location   => apex_exec.c_location_local_db
          , p_sql_query  => l_attribute4
         );
         l_col_count := apex_exec.get_column_count(l_context);

         while apex_exec.next_row(l_context) loop
            l_process_id  := apex_exec.get_number(l_context, 1);
            l_subflow_id  := apex_exec.get_number(l_context, 2);
            if ( l_col_count = 3 ) then
               l_step_key    := apex_exec.get_varchar2(l_context, 3);
            end if;
         end loop;
         apex_exec.close(l_context);
      end if;

      --Raise error if unable to find process id or subflow id
      if l_process_id is null or l_subflow_id is null then
         raise e_no_flow;
      end if;

      --Raise error for step key if strict mode

      if ( l_attribute5 = 'complete' ) then
         -- Get step informations
         select sbfl.sbfl_dgrm_id
            , objt_source.objt_tag_name
            , objt_source.objt_objt_lane_id
            , conn.conn_tgt_objt_id
            , objt_target.objt_bpmn_id
            , objt_target.objt_tag_name
            , objt_target.objt_sub_tag_name
            , objt_target.objt_objt_lane_id
         into l_step_info
         from flow_connections conn
         join flow_objects objt_source
            on conn.conn_src_objt_id = objt_source.objt_id
            and conn.conn_dgrm_id = objt_source.objt_dgrm_id
         join flow_objects objt_target
            on conn.conn_tgt_objt_id = objt_target.objt_id
            and conn.conn_dgrm_id = objt_target.objt_dgrm_id
         join flow_subflows sbfl
            on sbfl.sbfl_current = objt_source.objt_bpmn_id
            and sbfl.sbfl_dgrm_id = conn.conn_dgrm_id
         where conn.conn_tag_name = flow_constants_pkg.gc_bpmn_sequence_flow
            and sbfl.sbfl_prcs_id = l_process_id
            and sbfl.sbfl_id = l_subflow_id;

         --Set the gateway route
         if ( l_attribute6 = 'Y' ) then
            l_gateway_name := l_attribute7;

            -- If attribute 6 is filled, check if gateway define exists
            if ( l_gateway_name is not null ) then

               select count(*)
               into l_gateway_exists
               from flow_instance_diagrams prdg
               join flow_objects obj on obj.objt_dgrm_id = prdg.prdg_dgrm_id
               where prdg.prdg_prcs_id = l_process_id
               and obj.objt_tag_name in (flow_constants_pkg.gc_bpmn_gateway_exclusive, flow_constants_pkg.gc_bpmn_gateway_inclusive)
               and obj.objt_bpmn_id = l_gateway_name;

               if ( l_gateway_exists = 0) then
                  raise e_gateway_not_exists;
               end if;
            end if;
            
            --Gateway attribute is not filled so we look at the next target object if it's exclusive or inclusive gateway
            if (
               l_attribute7 is null and l_step_info.target_objt_tag in (
                        flow_constants_pkg.gc_bpmn_gateway_exclusive, flow_constants_pkg.gc_bpmn_gateway_inclusive
                     )
            ) then
               l_gateway_name := l_step_info.target_objt_ref;
            end if;

            if ( l_gateway_name is not null ) then

               apex_debug.info(
                  p_message => '...Setting Flow Instance Variable "%s" value "%s"'
                  , p0      => l_gateway_name || ':route'
                  , p1      => l_attribute8
               );

               flow_process_vars.set_var(
                 pi_prcs_id    => l_process_id
               , pi_sbfl_id    => l_subflow_id
               , pi_var_name   => l_gateway_name || ':route'
               , pi_vc2_value  => l_attribute8
               );
            else
               raise e_no_gateway;
            end if;
         end if;

         apex_debug.info(
              p_message => '...Complete Step - Flow Instance Id %s - Subflow Id %s - Step Key %s'
            , p0        => l_process_id
            , p1        => l_subflow_id
            , p2        => l_step_key
         );
         -- Call API to complete the step
         flow_api_pkg.flow_complete_step(
            p_process_id  => l_process_id
         , p_subflow_id  => l_subflow_id
         , p_step_key    => l_step_key
         );

         -- Auto-branching
         -- Only if next object is a user task and it's on the same lane than the current step
         if (
            l_attribute9 = 'Y' and l_step_info.target_objt_tag = flow_constants_pkg.gc_bpmn_usertask and ( ( l_step_info.source_lane_id =
            l_step_info.target_lane_id ) or (
               l_step_info.source_lane_id is null and l_step_info.target_lane_id is null
            ) )
         ) then
            -- Get APEX page url
            l_url :=
               flow_usertask_pkg.get_url(
                  pi_prcs_id  => l_process_id
               , pi_sbfl_id  => l_subflow_id
               , pi_objt_id  => l_step_info.target_objt_id
               );
            apex_debug.info(
                 p_message => '...Redirecting to %s'
               , p0        => l_url
            );
            -- Redirect
            apex_util.redirect_url(p_url => l_url);
         end if;

      elsif ( l_attribute5 = 'reserve' ) then
         l_reservation := l_attribute10;

         apex_debug.info(
              p_message => '...Reserve Step - Flow Instance Id %s - Subflow Id %s - Step Key %s'
            , p0        => l_process_id
            , p1        => l_subflow_id
            , p2        => l_step_key
         );

         flow_api_pkg.flow_reserve_step(
            p_process_id    => l_process_id
            , p_subflow_id  => l_subflow_id
            , p_step_key    => l_step_key
            , p_reservation => l_reservation
         );

      elsif ( l_attribute5 = 'release' ) then
         apex_debug.info(
              p_message => '...Release Step - Flow Instance Id %s - Subflow Id %s - Step Key %s'
            , p0        => l_process_id
            , p1        => l_subflow_id
            , p2        => l_step_key
         );

         flow_api_pkg.flow_release_step(
              p_process_id => l_process_id
            , p_subflow_id => l_subflow_id
            , p_step_key   => l_step_key
         );
      elsif ( l_attribute5 = 'start' ) then
         apex_debug.info(
              p_message => '...Start Step - Flow Instance Id %s - Subflow Id %s - Step Key %s'
            , p0        => l_process_id
            , p1        => l_subflow_id
            , p2        => l_step_key
         );

         flow_api_pkg.flow_start_step(
              p_process_id => l_process_id
            , p_subflow_id => l_subflow_id
            , p_step_key   => l_step_key
         );
      elsif ( l_attribute5 = 'pause' ) then
         apex_debug.info(
              p_message => '...Pause Step - Flow Instance Id %s - Subflow Id %s - Step Key %s'
            , p0        => l_process_id
            , p1        => l_subflow_id
            , p2        => l_step_key
         );

         flow_api_pkg.flow_pause_step(
              p_process_id => l_process_id
            , p_subflow_id => l_subflow_id
            , p_step_key   => l_step_key
         );
      end if;

      return l_result;
   exception 
      when e_no_gateway then
         apex_error.add_error( 
              p_message => flow_api_pkg.message( p_message_key => 'plugin-route-not-define', p_lang => apex_util.get_session_lang() )
            , p_display_location => apex_error.c_on_error_page
         );
      when e_gateway_not_exists then
         apex_error.add_error( 
              p_message => flow_api_pkg.message( p_message_key => 'plugin-gateway-not-exist', p_lang => apex_util.get_session_lang() )
            , p_display_location => apex_error.c_on_error_page
         );
      when e_no_flow then
         apex_error.add_error( 
              p_message => flow_api_pkg.message( p_message_key => 'plugin-no-instance-subflow-id', p_lang => apex_util.get_session_lang() )
            , p_display_location => apex_error.c_on_error_page
         );
      when others then
         apex_exec.close(l_context);
         raise;
   end execution;
   
end flow_plugin_manage_instance_step;
/

create or replace package body flow_plugin_manage_instance_variables as

   procedure log_attributes(
      p_process  in  apex_plugin.t_process
    , p_plugin   in  apex_plugin.t_plugin
   )
   is
   begin
      apex_debug.info(
           p_message => ' > Process plug-in attributes'
      );
      apex_debug.info(
           p_message => '...Flow Instance define by: %s'
         , p0        => p_process.attribute_01
      );

      if p_process.attribute_01 = 'item' then 
         apex_debug.info(
            p_message => '......Flow Instance Item used: %s - Session state value: %s'
            , p0        => p_process.attribute_02
            , p1        => apex_util.get_session_state(p_item => p_process.attribute_02)
         );
		 
         if p_process.attribute_11 is not null then 
            apex_debug.info(
               p_message => '......Flow Subflow Item used: %s - Session state value: %s'
               , p0        => p_process.attribute_11
               , p1        => apex_util.get_session_state(p_item => p_process.attribute_11)
            );
         else
            apex_debug.info(
               p_message => '......No Subflow Item provided'
            );
         end if;
      elsif p_process.attribute_01 = 'sql'  then
         apex_debug.info(
            p_message => '......Query'
         );
         apex_debug.log_long_message(
              p_message => p_process.attribute_03
            , p_level   => apex_debug.c_log_level_info
         );
      end if;

      apex_debug.info(
           p_message => '...Flow Instance Variables action: %s'
         , p0        => p_process.attribute_04
      );

      apex_debug.info(
           p_message => '...Manage Flow Instance Variables using: %s'
         , p0        => p_process.attribute_05
      );

      if p_process.attribute_05 = 'item' then 
         apex_debug.info(
            p_message => '......Flow Instance Variable(s): %s'
            , p0        => p_process.attribute_06
         );
         apex_debug.info(
            p_message => '......APEX item(s): %s'
            , p0        => p_process.attribute_07
         );
      elsif p_process.attribute_01 = 'sql'  then
         apex_debug.info(
            p_message => '......Query'
         );
         apex_debug.log_long_message(
              p_message => p_process.attribute_08
            , p_level   => apex_debug.c_log_level_info
         );
      elsif p_process.attribute_01 = 'json'  then
         apex_debug.info(
            p_message => '......JSON'
         );
         apex_debug.log_long_message(
              p_message => p_process.attribute_09
            , p_level   => apex_debug.c_log_level_info
         );
      end if;

      apex_debug.info(
           p_message => ' < Process plug-in attributes'
      );
   end log_attributes;
   
   function execution (
      p_process  in  apex_plugin.t_process
    , p_plugin   in  apex_plugin.t_plugin
   ) return apex_plugin.t_process_exec_result 
   as
      l_result  apex_plugin.t_process_exec_result;
      l_context apex_exec.t_context;

      --attributes
      l_attribute1  p_process.attribute_01%type := p_process.attribute_01; -- Flow instance selection (APEX item/SQL)
      l_attribute2  p_process.attribute_02%type := p_process.attribute_02; -- Process ID (APEX item)
      l_attribute3  p_process.attribute_03%type := p_process.attribute_03; -- SQL query (1 column process id)
      l_attribute4  p_process.attribute_04%type := p_process.attribute_04; -- Action (get/set)
      l_attribute5  p_process.attribute_05%type := p_process.attribute_05; -- Manage Process Variables using
      l_attribute6  p_process.attribute_06%type := p_process.attribute_06; -- Process Variable(s) Name(s)
      l_attribute7  p_process.attribute_07%type := p_process.attribute_07; -- APEX item(s)
      l_attribute8  p_process.attribute_08%type := p_process.attribute_08; -- JSON
      l_attribute9  p_process.attribute_09%type := p_process.attribute_09; -- SQL query (1 column JSON array)
      
	   l_attribute11 p_process.attribute_11%type := p_process.attribute_11; -- Subflow ID (APEX item)																								

      --exceptions
      e_var_config              exception;
      e_incorrect_variable_type exception;
      e_types_different         exception;
      e_invalid_number          exception;
      e_invalid_date            exception;
      e_invalid_json            exception;

      --types
      type t_prcs_var is table of varchar2(50) index by varchar2(50);
      type t_item     is record (item_type varchar2(50), format_mask varchar(50));
      type t_items    is table of t_item index by varchar2(50);

      --collections
      l_prcs_var   t_prcs_var;
      l_items      t_items;
      l_cur_app_id number;

      --json
      l_json              clob;
      l_process_variables json_array_t;
      l_process_variable  json_object_t;
      l_json_element      json_element_t;
      l_dummy_num         number;

      --variables
      l_prcs_id         flow_processes.prcs_id%type;
      l_sbfl_id         flow_subflows.sbfl_id%type;
      l_prov_var_type   flow_process_variables.prov_var_type%type;
      l_prov_var_name   flow_process_variables.prov_var_name%type;
      l_prov_scope      flow_process_variables.prov_scope%type;
      l_prov_var_vc2    flow_process_variables.prov_var_vc2%type;
      l_prov_var_num    flow_process_variables.prov_var_num%type;
      l_prov_var_date   flow_process_variables.prov_var_date%type;
      l_prov_var_clob    flow_process_variables.prov_var_clob%type;
      l_split_prcs_var  apex_t_varchar2;
      l_split_items     apex_t_varchar2;
      l_item_name       varchar2(4000);
      l_format_mask     apex_application_page_items.format_mask%type;
      l_types_different number;
      l_ts              timestamp;
      l_col_count       pls_integer;
   begin

      --debug
      log_attributes(
         p_plugin   => p_plugin
       , p_process  => p_process
      );


      apex_debug.info(
         p_message => '...Retrieve FLow Instance Id'
      );
      -- Get process Id and subflow Id
      if ( l_attribute1 = 'item' ) then
         l_prcs_id  := apex_util.get_session_state(p_item => l_attribute2);
		 
		   if l_attribute11 is not null then
            l_sbfl_id  := apex_util.get_session_state(p_item => l_attribute11);
         end if;								  
      elsif ( l_attribute1 = 'sql' ) then
         l_context         := apex_exec.open_query_context(
            p_location   => apex_exec.c_location_local_db
          , p_sql_query  => l_attribute3
         );

		   l_col_count := apex_exec.get_column_count( p_context => l_context );

         while apex_exec.next_row(l_context) loop
            l_prcs_id  := apex_exec.get_number(l_context, 1);
			   if l_col_count = 2 then
               l_sbfl_id := apex_exec.get_number(l_context, 2);
            end if;
         end loop;
         apex_exec.close(l_context);
      end if;

      apex_debug.info(
           p_message => '...Flow Instance Id is %s'
         , p0        => l_prcs_id
      );

	  if l_sbfl_id is not null then
         apex_debug.info(
            p_message => '...Flow Subflow Id is %s'
            , p0        => l_sbfl_id
         );

         -- get the scope and current object for the supplied subflow
         select sbfl.sbfl_scope
         into l_prov_scope
         from flow_subflows sbfl
         where sbfl.sbfl_id = l_sbfl_id
         and sbfl.sbfl_prcs_id = l_prcs_id;

      else
         l_prov_scope := 0;
      end if;
      
      apex_debug.info(
         p_message => '...Scope is %s'
         , p0        => l_prov_scope
      );
      apex_debug.info(
           p_message => '...Start %s Flow Instance Variable(s)'
         , p0        => case l_attribute4
                           when 'set' then 'setting'
                           when 'get' then 'getting'
                        end
      );
      --Set process variables
      if ( l_attribute5 in (
                'json', 'sql'
             ) ) then
         
         --Get JSON for process variables
         if ( l_attribute5 = 'json' ) then
            l_json := l_attribute8;
         elsif ( l_attribute5 = 'sql' ) then
            l_context := apex_exec.open_query_context(
               p_location   => apex_exec.c_location_local_db
            , p_sql_query  => l_attribute9
            );

            while apex_exec.next_row(l_context) loop
               l_json := apex_exec.get_clob(l_context, 1);
            end loop;
            apex_exec.close(l_context);
         end if;

         begin
            l_process_variables := json_array_t(l_json);
         exception when others then
            raise e_invalid_json;
         end;
         
         if ( l_attribute4 = 'set' ) then
            --Check variables types
            select count(*)
            into l_types_different
            from
               json_table ( l_json ,
               '$[*]'
                  columns (
                     name varchar2 ( 4000 ) path '$.name'
                  , type varchar2 ( 4000 ) path '$.type'
                  )
               ) set_var
               join flow_process_variables prcs_var 
               on prcs_var.prov_var_name = set_var.name 
               and prcs_var.prov_prcs_id = l_prcs_id
               where 
                  case 
                     when prcs_var.prov_var_type = 'TIMESTAMP WITH TIME ZONE' then 
                        'TIMESTAMP'
                  else
                     prcs_var.prov_var_type
                  end != upper( set_var.type )
			   and prcs_var.prov_scope = l_prov_scope;
            
            -- Raise exception if incoherent value found
            if ( l_types_different > 0 ) then
               raise e_types_different;
            end if;
         end if;

         for object in 0..l_process_variables.get_size() - 1 loop
            l_process_variable := json_object_t(l_process_variables.get(object));
            l_prov_var_name    := l_process_variable.get_string('name');
            l_prov_var_type    := l_process_variable.get_string('type');
            l_item_name        := l_process_variable.get_string('item');
            case l_prov_var_type
               when 'varchar2' then
                  apex_debug.info(
                     p_message => '......Name: %s - Type: %s - Value %s'
                     , p0 => l_prov_var_name
                     , p1 => l_prov_var_type
                     , p2 => case l_attribute4
                                when 'set' 
                                   then l_process_variable.get_string('value')
                                 when 'get' 
                                    then flow_process_vars.get_var_vc2(
                                              pi_prcs_id  => l_prcs_id
											           , pi_scope    => l_prov_scope  
                                            , pi_var_name => l_prov_var_name
                                         )
                             end 
                  );
                  case l_attribute4
                     when 'set' then
                        flow_process_vars.set_var(
                           pi_prcs_id   => l_prcs_id
						      , pi_scope      => l_prov_scope   
                        , pi_var_name   => l_prov_var_name
                        , pi_vc2_value  => l_process_variable.get_string('value')
                        );
                     when 'get' then
                        apex_util.set_session_state( 
                             p_name  => l_item_name
                           , p_value => flow_process_vars.get_var_vc2(
                                             pi_prcs_id  => l_prcs_id
										             , pi_scope    => l_prov_scope	 
                                           , pi_var_name => l_prov_var_name
                                        ) 
                        );
                  end case;
               when 'number' then
                  apex_debug.info(
                     p_message => '......Name: %s - Type: %s - Value %s'
                     , p0 => l_prov_var_name
                     , p1 => l_prov_var_type
                     , p2 => case l_attribute4
                                when 'set' 
                                   then l_process_variable.get_number('value')
                                 when 'get' 
                                    then flow_process_vars.get_var_num(
                                              pi_prcs_id  => l_prcs_id
											           , pi_scope    => l_prov_scope  
                                            , pi_var_name => l_prov_var_name
                                         )
                             end 
                  );
                  case l_attribute4
                     when 'set' then
                        l_json_element := l_process_variable.get('value');
                        if ( l_json_element.is_String and l_process_variable.get_String('value') is not null 
                           ) then
                           l_process_variable.On_error(3);
                           begin
                              l_dummy_num := l_process_variable.get_Number('value');
                           exception
                              when others then
                                l_process_variable.On_error(0);
                                raise e_invalid_number;
                           end;
                        end if;
                        flow_process_vars.set_var(
                             pi_prcs_id   => l_prcs_id
						         , pi_scope     => l_prov_scope	 
                           , pi_var_name  => l_prov_var_name
                           , pi_num_value => case 
                                                when l_process_variable.get_String('value') is null 
                                                   then 
                                                      null 
                                             else 
                                                l_process_variable.get_number('value') 
                                             end
                        );
                     when 'get' then
                        apex_util.set_session_state( 
                             p_name  => l_item_name
                           , p_value => flow_process_vars.get_var_num(
                                             pi_prcs_id  => l_prcs_id
										             , pi_scope    => l_prov_scope	 
                                           , pi_var_name => l_prov_var_name
                                        ) 
                        );
                  end case;   
               when 'date' then
                  apex_debug.info(
                     p_message => '......Name: %s - Type: %s - Value %s'
                     , p0 => l_prov_var_name
                     , p1 => l_prov_var_type
                     , p2 => case l_attribute4
                                when 'set' 
                                   then l_process_variable.get_date('value')
                                 when 'get' 
                                    then flow_process_vars.get_var_date(
                                              pi_prcs_id  => l_prcs_id
											           , pi_scope    => l_prov_scope  
                                            , pi_var_name => l_prov_var_name
                                         )
                             end 
                  );
                  case l_attribute4
                     when 'set' then
                        l_json_element := l_process_variable.get('value');
                        begin
                           if instr( l_process_variable.get_String('value'), 'T' ) > 0 then
                              l_ts := to_timestamp_tz( replace ( l_process_variable.get_String('value'), 'T', ' ' ), 'YYYY-MM-DD HH24:MI:SS TZR' ); 
                           else
                              l_ts := to_timestamp_tz( l_process_variable.get_String('value'), 'YYYY-MM-DD TZR' ); 
                           end if;
                        exception when others then
                           raise e_invalid_date;
                        end;
                        flow_process_vars.set_var(
                          pi_prcs_id    => l_prcs_id
						      , pi_scope      => l_prov_scope									
                        , pi_var_name   => l_prov_var_name
                        , pi_date_value => l_process_variable.get_timestamp('value')
                        );
                     when 'get' then
                        apex_exec.execute_plsql(   'begin
                           :' || l_item_name || ' :=  flow_process_vars.get_var_date(
                                                pi_prcs_id  => '||l_prcs_id||'
											            , pi_scope     => '||l_prov_scope||'										
                                             , pi_var_name => '''||l_prov_var_name||'''
                                          ); 
                           end;');
                  end case;
               when 'timestamp' then
                  apex_debug.info(
                     p_message => '......Name: %s - Type: %s - Value %s'
                     , p0 => l_prov_var_name
                     , p1 => l_prov_var_type
                     , p2 => case l_attribute4
                                when 'set' 
                                   then l_process_variable.get_timestamp('value')
                                 when 'get' 
                                    then flow_process_vars.get_var_tstz(
                                              pi_prcs_id  => l_prcs_id
											           , pi_scope    => l_prov_scope  
                                            , pi_var_name => l_prov_var_name
                                         )
                             end 
                  );
                  case l_attribute4
                     when 'set' then
                        l_json_element := l_process_variable.get('value');
                        begin
                           if instr( l_process_variable.get_String('value'), 'T' ) > 0 then
                              l_ts := to_timestamp_tz( replace ( l_process_variable.get_String('value'), 'T', ' ' ), 'YYYY-MM-DD HH24:MI:SS TZR' ); 
                           else
                              l_ts := to_timestamp_tz( l_process_variable.get_String('value'), 'YYYY-MM-DD TZR' ); 
                           end if;
                        exception when others then
                           raise e_invalid_date;
                        end;
                        flow_process_vars.set_var(
                          pi_prcs_id    => l_prcs_id
						      , pi_scope      => l_prov_scope									
                        , pi_var_name   => l_prov_var_name
                        , pi_date_value => l_process_variable.get_timestamp('value')
                        );
                     when 'get' then
                        apex_exec.execute_plsql(   'begin
                           :' || l_item_name || ' :=  flow_process_vars.get_var_tstz(
                                                pi_prcs_id  => '||l_prcs_id||'
											            , pi_scope     => '||l_prov_scope||'										
                                             , pi_var_name => '''||l_prov_var_name||'''
                                          ); 
                           end;');
                  end case;
               when 'clob' then
                  apex_debug.info(
                     p_message => '......Name: %s - Type: %s - Value %s'
                     , p0 => l_prov_var_name
                     , p1 => l_prov_var_type
                     , p2 => case l_attribute4
                                when 'set' 
                                   then l_process_variable.get_clob('value')
                                 when 'get' 
                                    then flow_process_vars.get_var_clob(
                                              pi_prcs_id  => l_prcs_id
											           , pi_scope    => l_prov_scope  
                                            , pi_var_name => l_prov_var_name
                                         )
                             end 
                  );
                  case l_attribute4
                     when 'set' then
                        flow_process_vars.set_var(
                          pi_prcs_id    => l_prcs_id
						      , pi_scope      => l_prov_scope									
                        , pi_var_name   => l_prov_var_name
                        , pi_clob_value => l_process_variable.get_clob('value')
                        );
                     when 'get' then
                        apex_exec.execute_plsql('begin
                           :' || l_item_name || ' := flow_process_vars.get_var_clob(
                                               pi_prcs_id  => '|| l_prcs_id ||'
											            , pi_scope    => '|| l_prov_scope ||'									   
                                             , pi_var_name => '''|| l_prov_var_name ||'''
                                          );
                           end;'
                        );
                  end case;   
               when 'json' then
                  apex_debug.info(
                     p_message => '......Name: %s - Type: %s - Value %s'
                     , p0 => l_prov_var_name
                     , p1 => l_prov_var_type
                     , p2 => case l_attribute4
                                when 'set' 
                                   then l_process_variable.get_clob('value')
                                 when 'get' 
                                    then flow_process_vars.get_var_json(
                                              pi_prcs_id  => l_prcs_id
											           , pi_scope    => l_prov_scope  
                                            , pi_var_name => l_prov_var_name
                                         )
                             end 
                  );
                  case l_attribute4
                     when 'set' then
                        flow_process_vars.set_var(
                          pi_prcs_id    => l_prcs_id
						      , pi_scope      => l_prov_scope									
                        , pi_var_name   => l_prov_var_name
                        , pi_json_value => l_process_variable.get_clob('value')
                        );
                     when 'get' then
                        apex_exec.execute_plsql('begin
                           :' || l_item_name || ' := flow_process_vars.get_var_json(
                                               pi_prcs_id  => '|| l_prcs_id ||'
											            , pi_scope    => '|| l_prov_scope ||'									   
                                             , pi_var_name => '''|| l_prov_var_name ||'''
                                          );
                           end;'
                        );
                  end case;                      
               else
                  raise e_incorrect_variable_type;
            end case;
         end loop;
      elsif ( l_attribute5 = 'item' ) then
         -- Get process variable(s) name(s)
         l_split_prcs_var := apex_string.split(l_attribute6, ',');

         -- Get APEX item(s) name(s)
         l_split_items := apex_string.split(l_attribute7, ',');

         --Raise exception if number of process variables is not the same of APEX items
         if ( l_split_prcs_var.count() != l_split_items.count() ) then
            raise e_var_config;
         end if;

         -- Get process variables types
         for rec in (
            select prov_var_name, prov_var_type
            from flow_process_variables prov
         where prov.prov_prcs_id = l_prcs_id
			and prov.prov_scope = l_prov_scope								 
            and prov.prov_var_name in (
               select trim(column_value)
               from table(l_split_prcs_var)
            )
         )
         loop
            l_prcs_var(rec.prov_var_name) := rec.prov_var_type;
         end loop;

         l_cur_app_id := nv('APP_ID');
         -- Get items types
         for rec in (
            select column_value as item_name
               , case
                     when aapi.display_as_code = 'NATIVE_NUMBER_FIELD' then
                        'NUMBER'
                     when aapi.display_as_code in ('NATIVE_DATE_PICKER', 'NATIVE_DATE_PICKER_JET', 'NATIVE_DATE_PICKER_APEX') then
                        'DATE'
                     else
                        'VARCHAR2'
                  end as item_type
               , aapi.format_mask
            from table(apex_string.split(l_attribute7, ',')) items
            left outer join apex_application_page_items aapi
               on aapi.item_name = items.column_value
              and aapi.application_id = l_cur_app_id
            left outer join apex_application_items aai
               on aai.item_name = items.column_value
              and aai.application_id = l_cur_app_id
         )
         loop
            l_items(rec.item_name).item_type   := rec.item_type;
            l_items(rec.item_name).format_mask := rec.format_mask;
         end loop;

         -- Loop through variables
         for i in l_split_prcs_var.first..l_split_prcs_var.last
         loop
            -- Get process variable name and item name 
            l_prov_var_name := trim( l_split_prcs_var( i ) );
            l_item_name     := trim( l_split_items( i ) );

            -- Look for variable type
            begin
               l_prov_var_type := l_prcs_var( l_prov_var_name );
               l_items ( l_item_name ).format_mask  :=
                  case l_prov_var_type
                     when 'date' 
                        then coalesce( l_items ( l_item_name ).format_mask, v('APP_NLS_DATE_FORMAT') )
                     when 'timestamp'
                        then coalesce( l_items ( l_item_name ).format_mask, v('APP_NLS_TIMESTAMP_TZ_FORMAT') ) 
                  else
                     l_items ( l_item_name ).format_mask
                  end;
            exception 
               -- Look for item type
               when no_data_found then
                  l_prov_var_type := l_items ( l_item_name ).item_type;
                  l_items ( l_item_name ).format_mask := 
                     case l_prov_var_type
                        when 'DATE' 
                           then coalesce( l_items ( l_item_name ).format_mask, v('APP_NLS_DATE_FORMAT') )
                     else
                        l_items ( l_item_name ).format_mask
                     end;
            end;
            
            case l_prov_var_type 
               when 'VARCHAR2' then
                  apex_debug.info(
                     p_message => '......Name: %s - Type: %s - Value %s'
                     , p0 => l_prov_var_name
                     , p1 => l_prov_var_type
                     , p2 => case l_attribute4
                                when 'set' 
                                   then apex_util.get_session_state( p_item => l_item_name )
                                 when 'get' 
                                    then flow_process_vars.get_var_vc2(
                                              pi_prcs_id  => l_prcs_id
											           , pi_scope    => l_prov_scope  
                                            , pi_var_name => l_prov_var_name
                                         )
                             end 
                  );
                  case l_attribute4
                     when 'set' then
                        flow_process_vars.set_var(
                             pi_prcs_id    => l_prcs_id
						         , pi_scope      => l_prov_scope								  
                           , pi_var_name   => l_prov_var_name
                           , pi_vc2_value  => apex_util.get_session_state( p_item => l_item_name )
                        );
                     when 'get' then
                        apex_util.set_session_state( 
                             p_name  => l_item_name
                           , p_value => flow_process_vars.get_var_vc2(
                                             pi_prcs_id  => l_prcs_id
										             , pi_scope    => l_prov_scope	 
                                           , pi_var_name => l_prov_var_name
                                        ) 
                        );
                  end case;

               when 'NUMBER' then
                  apex_debug.info(
                     p_message => '......Name: %s - Type: %s - Value %s'
                     , p0 => l_prov_var_name
                     , p1 => l_prov_var_type
                     , p2 => case l_attribute4
                                when 'set' 
                                   then 
                                      $if wwv_flow_api.c_current >= 20210415 $then 
                                         to_number( apex_util.get_session_state( p_item => l_item_name ), l_items ( l_item_name ).format_mask )  
                                      $else                                          
                                         to_number( apex_util.get_session_state( p_item => l_item_name ) )
                                      $end
                                 when 'get' 
                                    then flow_process_vars.get_var_num(
                                              pi_prcs_id  => l_prcs_id
											           , pi_scope    => l_prov_scope
                                            , pi_var_name => l_prov_var_name
                                         )
                             end 
                  );
                  case l_attribute4
                     when 'set' then
                        flow_process_vars.set_var(
                             pi_prcs_id    => l_prcs_id
						         , pi_scope      => l_prov_scope	 
                           , pi_var_name   => l_prov_var_name
                           , pi_num_value  => $if wwv_flow_api.c_current >= 20210415 $then 
                                                 case when l_items ( l_item_name ).format_mask is not null then
                                                    to_number( apex_util.get_session_state( p_item => l_item_name ), l_items ( l_item_name ).format_mask )
                                                 else
                                                    to_number( apex_util.get_session_state( p_item => l_item_name ) )
                                                 end
                                              $else
                                                 to_number( apex_util.get_session_state( p_item => l_item_name ) )
                                              $end
                        );
                     when 'get' then
                        apex_util.set_session_state( 
                             p_name  => l_item_name
                           , p_value => flow_process_vars.get_var_num(
                                             pi_prcs_id  => l_prcs_id
										             , pi_scope    => l_prov_scope	 
                                           , pi_var_name => l_prov_var_name
                                        ) 
                        );
                  end case;
               when 'DATE' then
                  apex_debug.info(
                     p_message => '......Name: %s - Type: %s - Value %s'
                     , p0 => l_prov_var_name
                     , p1 => l_prov_var_type
                     , p2 => case l_attribute4
                                when 'set' 
                                   then apex_util.get_session_state( p_item => l_item_name )
                                 when 'get' 
                                    then to_char(
                                            flow_process_vars.get_var_date(
                                               pi_prcs_id  => l_prcs_id
											            , pi_scope    => l_prov_scope   
                                             , pi_var_name => l_prov_var_name
                                            ), l_items(l_item_name).format_mask 
                                          )
                             end 
                  );
                  case l_attribute4
                     when 'set' then
                        flow_process_vars.set_var(
                             pi_prcs_id    => l_prcs_id
						         , pi_scope      => l_prov_scope
                           , pi_var_name   => l_prov_var_name
                           , pi_date_value => to_date( apex_util.get_session_state( p_item => l_item_name ) , l_items(l_item_name).format_mask )
                        );
                     when 'get' then
                        apex_util.set_session_state( 
                             p_name  => l_item_name
                           , p_value => to_char(
                                          flow_process_vars.get_var_date(
                                             pi_prcs_id  => l_prcs_id
										             , pi_scope    => l_prov_scope	 
                                           , pi_var_name => l_prov_var_name
                                        ), l_items(l_item_name).format_mask )
                        );
                  end case;
            when 'TIMESTAMP WITH TIME ZONE' then
                  apex_debug.info(
                     p_message => '......Name: %s - Type: %s - Value %s'
                     , p0 => l_prov_var_name
                     , p1 => l_prov_var_type
                     , p2 => case l_attribute4
                                when 'set' 
                                   then apex_util.get_session_state( p_item => l_item_name )
                                 when 'get' 
                                    then to_char(
                                            flow_process_vars.get_var_tstz(
                                               pi_prcs_id  => l_prcs_id
											            , pi_scope    => l_prov_scope   
                                             , pi_var_name => l_prov_var_name
                                            ), l_items(l_item_name).format_mask 
                                          )
                             end 
                  );
                  case l_attribute4
                     when 'set' then
                        flow_process_vars.set_var(
                             pi_prcs_id    => l_prcs_id
						         , pi_scope      => l_prov_scope
                           , pi_var_name   => l_prov_var_name
                           , pi_tstz_value => to_timestamp_tz( apex_util.get_session_state( p_item => l_item_name ) , l_items(l_item_name).format_mask )
                        );
                     when 'get' then
                        apex_util.set_session_state( 
                             p_name  => l_item_name
                           , p_value => to_char(
                                          flow_process_vars.get_var_tstz(
                                             pi_prcs_id  => l_prcs_id
										             , pi_scope    => l_prov_scope	 
                                           , pi_var_name => l_prov_var_name
                                        ), l_items(l_item_name).format_mask )
                        );
                  end case;      
            when 'CLOB' then
               apex_debug.info(
                  p_message => '......Name: %s - Type: %s - Value %s'
                  , p0 => l_prov_var_name
                  , p1 => l_prov_var_type
                  , p2 => case l_attribute4
                             when 'set' 
                                then apex_util.get_session_state( p_item => l_item_name )
                              when 'get' 
                                 then flow_process_vars.get_var_clob(
                                           pi_prcs_id  => l_prcs_id
										           , pi_scope    => l_prov_scope  
                                         , pi_var_name => l_prov_var_name
                                      )
                          end 
               );
               case l_attribute4
                  when 'set' then
                     flow_process_vars.set_var(
                          pi_prcs_id     => l_prcs_id
						      , pi_scope       => l_prov_scope
                        , pi_var_name    => l_prov_var_name
                        , pi_clob_value  => apex_util.get_session_state( p_item => l_item_name )
                     );
                  when 'get' then
                     apex_exec.execute_plsql('begin
                        :' || l_item_name || q'[ := ']' || flow_process_vars.get_var_clob(
                                            pi_prcs_id  => l_prcs_id
										            , pi_scope    => l_prov_scope	 
                                          , pi_var_name => l_prov_var_name
                                       ) || q'[';
                        end;]'
                     );
               end case;
            when 'JSON' then
               apex_debug.info(
                  p_message => '......Name: %s - Type: %s - Value %s'
                  , p0 => l_prov_var_name
                  , p1 => l_prov_var_type
                  , p2 => case l_attribute4
                             when 'set' 
                                then apex_util.get_session_state( p_item => l_item_name )
                              when 'get' 
                                 then flow_process_vars.get_var_json(
                                           pi_prcs_id  => l_prcs_id
										           , pi_scope    => l_prov_scope  
                                         , pi_var_name => l_prov_var_name
                                      )
                          end 
               );
               case l_attribute4
                  when 'set' then
                     flow_process_vars.set_var(
                          pi_prcs_id     => l_prcs_id
						      , pi_scope       => l_prov_scope
                        , pi_var_name    => l_prov_var_name
                        , pi_json_value  => apex_util.get_session_state( p_item => l_item_name )
                     );
                  when 'get' then
                     apex_exec.execute_plsql('begin
                        :' || l_item_name || q'[ := ']' || flow_process_vars.get_var_json(
                                            pi_prcs_id  => l_prcs_id
										            , pi_scope    => l_prov_scope	 
                                          , pi_var_name => l_prov_var_name
                                       ) || q'[';
                        end;]'
                     );
               end case;   
            end case;
         end loop;
      end if;
      apex_debug.info(
           p_message => '...End %s Flow Instance Variable(s)'
         , p0        => case l_attribute4
                           when 'set' then 'setting'
                           when 'get' then 'getting'
                        end 
      );

      return l_result;
   exception 
      when e_var_config then
         apex_error.add_error( 
              p_message => flow_api_pkg.message( p_message_key => 'plugin-wrong-variable-number', p_lang => apex_util.get_session_lang() )
            , p_display_location => apex_error.c_on_error_page
         );
      when e_incorrect_variable_type then
         if apex_application.g_debug then
            apex_debug.error(
               p_message => '-- Flows4apex - Plug-in configuration issue, process variables JSON contains incorrect variable type.'
            );
         end if;
         apex_error.add_error( 
              p_message => flow_api_pkg.message( p_message_key => 'plugin-parsing-json-variables', p_lang => apex_util.get_session_lang() )
            , p_display_location => apex_error.c_on_error_page
         );
      when e_types_different then
         apex_error.add_error( 
              p_message => flow_api_pkg.message( p_message_key => 'plugin-wrong-variable-type', p_lang => apex_util.get_session_lang() )
            , p_display_location => apex_error.c_on_error_page
         );
      when e_invalid_number then
         apex_error.add_error( 
              p_message => flow_api_pkg.message( 
                                p_message_key => 'plugin-variable-not-a-number'
                              , p0            => l_process_variable.get('value').stringify() 
                              , p_lang        => apex_util.get_session_lang() 
                           )
            , p_display_location => apex_error.c_on_error_page
         );
      when e_invalid_date then
         apex_error.add_error( 
              p_message => flow_api_pkg.message( 
                                p_message_key => 'plugin-variable-not-a-date'
                              , p0            =>  l_process_variable.get('value').stringify() 
                              , p_lang        => apex_util.get_session_lang() 
                           )
            , p_display_location => apex_error.c_on_error_page
         );
      when e_invalid_json then
         apex_error.add_error( 
              p_message => flow_api_pkg.message( p_message_key => 'plugin-invalid-json', p_lang => apex_util.get_session_lang() )
            , p_display_location => apex_error.c_on_error_page
         );
   end execution;

end flow_plugin_manage_instance_variables;
/
create or replace package body flow_modeler
as
  procedure render
  (
    p_plugin in            apex_plugin.t_plugin
  , p_region in            apex_plugin.t_region
  , p_param  in            apex_plugin.t_region_render_param
  , p_result in out nocopy apex_plugin.t_region_render_result
  )
  as
    l_region_id p_region.static_id%type := p_region.static_id;
    
    l_show_custom_extensions flow_configuration.cfig_value%type;
    l_monaco_editor_version  flow_configuration.cfig_value%type;
  begin
    apex_plugin_util.debug_region
    (
      p_plugin => p_plugin
    , p_region => p_region
    );

    apex_javascript.add_requirejs;
    
    -- get config value for plugin mode
    l_show_custom_extensions := flow_admin_api.get_config_value(
      p_config_key    => 'modeler_show_custom_extensions'
    , p_default_value => 'false'
    );
    
    -- get config value for monaco editor
    l_monaco_editor_version := flow_admin_api.get_config_value(
      p_config_key    => 'monaco_editor_version'
    , p_default_value => null
    );

    apex_javascript.add_onload_code
    (
      p_code =>
        'f4a.plugins.modeler.render({' ||
        apex_javascript.add_attribute
        (
          p_name      => 'regionId'
        , p_value     => l_region_id
        , p_add_comma => true
        ) ||
        apex_javascript.add_attribute
        (
          p_name      => 'ajaxIdentifier'
        , p_value     => apex_plugin.get_ajax_identifier
        , p_add_comma => true
        ) ||
        apex_javascript.add_attribute
        (
          p_name      => 'itemsToSubmit'
        , p_value     => apex_plugin_util.page_item_names_to_jquery( p_page_item_names => p_region.ajax_items_to_submit )
        , p_add_comma => true
        ) ||
        apex_javascript.add_attribute
        (
          p_name      => 'showCustomExtensions'
        , p_value     => ( l_show_custom_extensions = 'true' )
        , p_add_comma => true
        ) ||
        apex_javascript.add_attribute
        (
          p_name      => 'themePluginClass'
        , p_value     => v('THEME_PLUGIN_CLASS')
        , p_add_comma => true
        ) ||
        apex_javascript.add_attribute
        (
          p_name      => 'monacoEditorVersion'
        , p_value     => l_monaco_editor_version
        , p_add_comma => true
        ) ||
        '})'
    );
  end render;


  procedure load
  (
    p_region in apex_plugin.t_region
  , p_plugin in apex_plugin.t_plugin
  )
  as
    type t_col_position_tab is table of pls_integer index by varchar2(128);

    l_col_positions t_col_position_tab;
    l_context       apex_exec.t_context;
    
    l_id      number;
    l_content clob;
    l_found   boolean := false;
  begin
    apex_plugin_util.debug_region
    (
      p_plugin => p_plugin
    , p_region => p_region
    );

    l_context :=
      apex_exec.open_query_context
      (
        p_first_row => 1
      , p_max_rows  => 1
      );

    l_col_positions('id') :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => 'DGRM_ID'
      , p_is_required => true
      , p_data_type   => apex_exec.c_data_type_number
      );

    l_col_positions('content') :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => 'DGRM_CONTENT'
      , p_is_required => true
      , p_data_type   => apex_exec.c_data_type_clob
      );

    apex_json.open_object;
    
    apex_json.write
    (
      p_name  => 'success'
    , p_value => true
    );
    
    if apex_exec.next_row( p_context => l_context ) then
      l_found   := true;
      l_id      := apex_exec.get_number( p_context => l_context, p_column_idx => l_col_positions('id') );
      l_content := apex_exec.get_clob( p_context => l_context, p_column_idx => l_col_positions('content') );
    else
      l_found   := false;
    end if;
    
    apex_exec.close( p_context => l_context );
    
    apex_json.write
    (
      p_name  => 'found'
    , p_value => l_found
    );

    apex_json.open_object
    (
      p_name => 'data'
    );
    
    if l_found then
      apex_json.write
      (
        p_name  => 'id'
      , p_value => l_id
      );
      
      apex_json.write
      (
        p_name  => 'content'
      , p_value => l_content
      );
    else
      apex_json.write
      (
        p_name  => 'message'
      , p_value => flow_api_pkg.message( p_message_key => 'plugin-modeler-id-not-found', p_lang => apex_util.get_session_lang() )
      );
    end if;

    apex_json.close_all;
  
  exception
    when others then
      apex_exec.close( p_context => l_context );
      
      apex_json.open_object;
      
      apex_json.write
      (
        p_name  => 'success'
      , p_value => false
      );
      
      apex_json.write
      (
        p_name  => 'message'
      , p_value => flow_api_pkg.message( p_message_key => 'plugin-unexpected-error', p_lang => apex_util.get_session_lang() )
      );
      
      apex_json.close_all;
  end load;


  procedure save
  (
    p_region in apex_plugin.t_region
  , p_plugin in apex_plugin.t_plugin
  )
  as
    l_str_tab apex_t_varchar2 := apex_t_varchar2();
    l_clob    clob;
    l_values  apex_json.t_values;
    l_id      number;
    l_content clob;
  begin
    for i in 1..apex_application.g_json.count loop
      l_str_tab.extend();
      l_str_tab(i) := apex_application.g_json(i);
    end loop;

    l_clob := apex_string.join_clob( p_table => l_str_tab, p_sep => null );

    begin
      apex_json.parse
      (
        p_values => l_values
      , p_source => l_clob
      );
    exception
      when others then
        flow_errors.handle_general_error( pi_message_key => 'plugin-diagram-not-parsable');
        -- $F4AMESSAGE 'plugin-diagram-not-parsable' || 'Diagram content is not valid JSON.'
    end;

    l_id      := apex_json.get_number( p_values => l_values, p_path => 'regions[1].data.id' );
    l_content := apex_json.get_clob( p_values => l_values, p_path => 'regions[1].data.content');

    flow_diagram.update_diagram
    (
      pi_dgrm_id      => l_id
    , pi_dgrm_content => l_content
    );

    apex_json.open_object;
    apex_json.write( p_name => 'success', p_value => true );
    apex_json.write( p_name  => 'message', p_value => flow_api_pkg.message( p_message_key => 'plugin-diagram-saved', p_lang => apex_util.get_session_lang() ) );
    apex_json.close_all;
  end save;


  procedure get_applications
  as
    l_result clob;
    cursor c_applications is select * from apex_applications order by application_name;
    l_application apex_applications%rowtype;
  begin
    l_result := '[{"label":"","value":""},';
    open c_applications;
    loop
      fetch c_applications into l_application;
      exit when c_applications%NOTFOUND;
      l_result :=
        l_result ||
        '{"label":"' || l_application.application_id || ' - ' || l_application.application_name ||
        '","value":"' || l_application.application_id || '"},';
    end loop;
    l_result := rtrim(l_result, ',') || ']';
    htp.p(l_result);
  end get_applications;


  procedure get_pages
  as
    l_result clob;
    l_application_id number := cast(apex_application.g_x02 as number default null on conversion error);
    cursor c_pages is select * from apex_application_pages where application_id = l_application_id order by page_id;
    l_page apex_application_pages%rowtype;
  begin
    l_result := '[{"label":"","value":""},';
    open c_pages;
    loop
      fetch c_pages into l_page;
      exit when c_pages%NOTFOUND;
      l_result :=
        l_result ||
        '{"label":"' || l_page.page_id || ' - ' || l_page.page_name ||
        '","value":"' || l_page.page_id || '"},';
    end loop;
    l_result := rtrim(l_result, ',') || ']';
    htp.p(l_result);
  end get_pages;


  procedure get_items
  as
    l_result clob;
    l_application_id number := cast(apex_application.g_x02 as number default null on conversion error);
    l_page_id number := cast(apex_application.g_x03 as number default null on conversion error);
    cursor c_items is select * from apex_application_page_items where application_id = l_application_id and page_id = l_page_id order by item_name;
    l_item apex_application_page_items%rowtype;
  begin
    l_result := '[{"label":"","value":""},';
    open c_items;
    loop
      fetch c_items into l_item;
      exit when c_items%NOTFOUND;
      l_result := l_result || '{"label":"' || l_item.item_name || '","value":"' || l_item.item_name || '"},';
    end loop;
    l_result := rtrim(l_result, ',') || ']';
    htp.p(l_result);
  end get_items;


  procedure get_applications_mail
  as
    l_result clob;
    cursor c_applications is select * from apex_applications where application_id in (select application_id from apex_appl_email_templates) order by application_name;
    l_application apex_applications%rowtype;
  begin
    l_result := '[{"label":"","value":""},';
    open c_applications;
    loop
      fetch c_applications into l_application;
      exit when c_applications%NOTFOUND;
      l_result :=
        l_result ||
        '{"label":"' || l_application.application_id || ' - ' || l_application.application_name ||
        '","value":"' || l_application.application_id || '"},';
    end loop;
    l_result := rtrim(l_result, ',') || ']';
    htp.p(l_result);
  end get_applications_mail;


  procedure get_templates
  as
    l_result clob;
    l_application_id number := cast(apex_application.g_x02 as number default null on conversion error);
    cursor c_templates is select * from apex_appl_email_templates where application_id = l_application_id order by name;
    l_template apex_appl_email_templates%rowtype;
  begin
    l_result := '[{"label":"","value":""},';
    open c_templates;
    loop
      fetch c_templates into l_template;
      exit when c_templates%NOTFOUND;
      l_result := l_result || '{"label":"' || l_template.name || '","value":"' || l_template.static_id || '"},';
    end loop;
    l_result := rtrim(l_result, ',') || ']';
    htp.p(l_result);
  end get_templates;


  procedure get_json_placeholders
  as
    l_placeholders apex_t_varchar2;
    l_application_id number := cast(apex_application.g_x02 as number default null on conversion error);
  begin
    with email_content as (
      select subject || text_template || html_body || html_footer || html_header as d
        from apex_appl_email_templates
       where application_id = l_application_id 
         and static_id = apex_application.g_x03
    ),
    placeholders as (
      select distinct to_char(regexp_substr(ec.d, '\#(.*?)\#', 1, level, NULL, 1)) AS placeholder
        from email_content ec
     connect by level <= length(regexp_replace(ec.d, '\#(.*?)\#')) + 1
    ) 
    select p.placeholder bulk collect
      into l_placeholders
      from placeholders p
     where p.placeholder is not null
     order by p.placeholder;
   
    apex_json.open_object;
   
    for i in 1..l_placeholders.count()
    loop
      apex_json.write(p_name => l_placeholders(i), p_value => '', p_write_null => true);
    end loop;
   
    apex_json.close_object;
  end get_json_placeholders;


  procedure get_diagrams
  as
    l_result clob;
    
    cursor c_diagrams
        is
    select distinct dgrm_name
      from flow_diagrams dgrm
      join flow_objects objt
        on dgrm.dgrm_id = objt.objt_dgrm_id
       and objt.objt_tag_name = flow_constants_pkg.gc_bpmn_process
     where objt.objt_attributes."apex"."isCallable" = flow_constants_pkg.gc_vcbool_true
     order by dgrm_name;
    
    l_diagram flow_diagrams.dgrm_name%type;
  begin
    l_result := '[{"label":"","value":""},';
    open c_diagrams;
    loop
      fetch c_diagrams into l_diagram;
      exit when c_diagrams%NOTFOUND;
      l_result := l_result || '{"label":"' || l_diagram || '","value":"' || l_diagram || '"},';
    end loop;
    l_result := rtrim(l_result, ',') || ']';
    htp.p(l_result);
  end get_diagrams;


  procedure get_variable_mapping
  as
    l_result clob;

    l_dgrm_id flow_diagrams.dgrm_id%type;

    l_in_variables  clob;
    l_out_variables clob;
  begin
    l_dgrm_id := flow_diagram.get_current_diagram
      ( pi_dgrm_name           => apex_application.g_x02
      , pi_dgrm_calling_method => apex_application.g_x03
      , pi_dgrm_version        => apex_application.g_x04
      );

    select coalesce(objt.objt_attributes."apex"."inVariables", '""')
         , coalesce(objt.objt_attributes."apex"."outVariables", '""')
      into l_in_variables
         , l_out_variables
      from flow_objects objt
     where objt.objt_dgrm_id = l_dgrm_id
       and objt.objt_tag_name = flow_constants_pkg.gc_bpmn_process;

    l_result := '{"InVariables":' || l_in_variables ||',"OutVariables":' || l_out_variables || '}';
    htp.p(l_result);
  end get_variable_mapping;


  procedure get_usernames
  as
    l_result clob;
    cursor c_users is select * from apex_workspace_apex_users order by user_name;
    l_user apex_workspace_apex_users%rowtype;
  begin
    l_result := '[{"label":"","value":""},';
    open c_users;
    loop
      fetch c_users into l_user;
      exit when c_users%NOTFOUND;
      l_result := l_result || '{"label":"' || l_user.user_name || '","value":"' || l_user.user_name || '"},';
    end loop;
    l_result := rtrim(l_result, ',') || ']';
    htp.p(l_result);
  end get_usernames;


  procedure get_tasks
  as
    l_result clob;
    l_application_id number := cast(apex_application.g_x02 as number default null on conversion error);
    cursor c_task_defs is select * from apex_appl_taskdefs where application_id = l_application_id order by static_id;
    l_task_def apex_appl_taskdefs%rowtype;
  begin
    l_result := '[{"label":"","value":""},';
    open c_task_defs;
    loop
      fetch c_task_defs into l_task_def;
      exit when c_task_defs%NOTFOUND;
      l_result := l_result || '{"label":"' || l_task_def.name || '","value":"' || l_task_def.static_id || '"},';
    end loop;
    l_result := rtrim(l_result, ',') || ']';
    htp.p(l_result);
  end get_tasks;


  procedure get_json_parameters
  as
    l_placeholders apex_t_varchar2;
    l_application_id number := cast(apex_application.g_x02 as number default null on conversion error);
    
    cursor c_parameters
        is 
    select aatp.*
      from apex_appl_taskdef_params aatp
      join apex_appl_taskdefs aat
        on aatp.task_def_id = aat.task_def_id
     where aat.application_id = l_application_id
       and aat.static_id = apex_application.g_x03;
    
    l_parameter apex_appl_taskdef_params%rowtype;
  begin
    apex_json.open_array;
    open c_parameters;
    loop
      fetch c_parameters into l_parameter;
      exit when c_parameters%NOTFOUND;
      
      apex_json.open_object;
      
      apex_json.write
      (
        p_name  => 'STATIC_ID'
      , p_value => l_parameter.static_id
      , p_write_null => true
      );
      
      apex_json.write
      (
        p_name  => 'DATA_TYPE'
      , p_value => l_parameter.data_type
      , p_write_null => true
      );
      
      apex_json.write
      (
        p_name  => 'VALUE'
      , p_value => case l_parameter.static_id
                   when 'PROCESS_ID' then chr(38) || 'F4A$PROCESS_ID.'
                   when 'SUBFLOW_ID' then chr(38) || 'F4A$SUBFLOW_ID.'
                   when 'STEP_KEY' then chr(38) || 'F4A$STEP_KEY.'
                   else ''
                   end
      , p_write_null => true
      );
      
      apex_json.close_object;
    end loop;
    apex_json.close_array;
  end get_json_parameters;


  procedure get_form_templates
  as
    l_result clob;
    cursor c_form_templates is select * from flow_simple_form_templates order by sfte_name;
    l_form_template flow_simple_form_templates%rowtype;
  begin
    l_result := '[{"label":"","value":""},';
    open c_form_templates;
    loop
      fetch c_form_templates into l_form_template;
      exit when c_form_templates%NOTFOUND;
      l_result := l_result || '{"label":"' || l_form_template.sfte_name || '","value":"' || l_form_template.sfte_static_id || '"},';
    end loop;
    l_result := rtrim(l_result, ',') || ']';
    htp.p(l_result);
  end get_form_templates;


  procedure parse_code
  as
    v_cur     int;
    v_command varchar2(100);
    v_input   varchar2(4000);
    v_json    json_element_t;

    l_result  clob := '{"message":""}';
  begin
    if (apex_application.g_x02 is not null) then
      case apex_application.g_x03
      when 'sql' then
        v_command := upper(substr(ltrim(apex_application.g_x02), 1, instr(ltrim(apex_application.g_x02), ' ') - 1));
        if v_command in ( 'ALTER', 'COMPUTE', 'CREATE', 'DROP', 'GRANT', 'REVOKE') then
          l_result := '{"message":"Forbidden DDL statement","success":"false"}';
        elsif v_command in ( 'SELECT', 'INSERT', 'UPDATE', 'DELETE' ) then
          v_input := rtrim(apex_application.g_x02, ';');
          begin
            v_cur := dbms_sql.open_cursor();
            dbms_sql.parse(v_cur, v_input, dbms_sql.native);
            dbms_sql.close_cursor(v_cur);
            l_result := '{"message":"Validation successful","success":"true"}';
          exception
            when others then l_result := '{"message":"' || apex_escape.json(sqlerrm) || '","success":"false"}';
          end;
        else
          l_result := '{"message":"Unparsable SQL","success":"false"}';
        end if;
      when 'plsql' then
        case apex_application.g_x04
        when 'plsqlProcess' then
          v_input := 'begin' || apex_application.lf || apex_application.g_x02 || apex_application.lf || 'end;';
        when 'plsqlExpression' then
          v_input := 'declare dummy varchar2(4000) :='
                     || apex_application.lf || rtrim(apex_application.g_x02, ';') || ';' || apex_application.lf || 'begin null; end;';
        when 'plsqlRawExpression' then -- use the same snippet as non-raw
          v_input := 'declare dummy varchar2(4000) :='
                     || apex_application.lf || rtrim(apex_application.g_x02, ';') || ';' || apex_application.lf || 'begin null; end;';
        when 'plsqlExpressionBoolean' then
          v_input := 'declare dummy boolean :='
                     || apex_application.lf || rtrim(apex_application.g_x02, ';') || ';' || apex_application.lf || 'begin null; end;';
        when 'plsqlFunctionBody' then
          v_input := 'declare function dummy return varchar2 is begin'
                     || apex_application.lf || apex_application.g_x02 || apex_application.lf || 'end; begin null; end;';
        when 'plsqlRawFunctionBody' then -- use the same snippet as non-raw
          v_input := 'declare function dummy return varchar2 is begin'
                     || apex_application.lf || apex_application.g_x02 || apex_application.lf || 'end; begin null; end;';               
        when 'plsqlFunctionBodyBoolean' then
          v_input := 'declare function dummy return boolean is begin'
                     || apex_application.lf || apex_application.g_x02 || apex_application.lf || 'end; begin null; end;';
        end case;
        begin
          v_cur := dbms_sql.open_cursor();
          dbms_sql.parse(v_cur, v_input, dbms_sql.native);
          dbms_sql.close_cursor(v_cur);
          l_result := '{"message":"Validation successful","success":"true"}';
        exception
            when others then l_result := '{"message":"' || apex_escape.json(sqlerrm) || '","success":"false"}';
        end;
      when 'json' then
        begin
          v_json := json_element_t.parse(apex_application.g_x02);
          l_result := '{"message":"Validation successful","success":"true"}';
        exception
          when others then l_result := '{"message":"' || apex_escape.json(sqlerrm) || '","success":"false"}';
        end;
      end case;
    end if;
    htp.p(l_result);
  end parse_code;


  procedure ajax
  (
    p_plugin in            apex_plugin.t_plugin
  , p_region in            apex_plugin.t_region
  , p_param  in            apex_plugin.t_region_ajax_param
  , p_result in out nocopy apex_plugin.t_region_ajax_result
  )
  as
  begin
    case upper(apex_application.g_x01)
      when 'LOAD' then load( p_region => p_region, p_plugin => p_plugin );
      when 'SAVE' then save( p_region => p_region, p_plugin => p_plugin );
      when 'GET_APPLICATIONS' then get_applications;
      when 'GET_PAGES' then get_pages;
      when 'GET_ITEMS' then get_items;
      when 'GET_APPLICATIONS_MAIL' then get_applications_mail;
      when 'GET_TEMPLATES' then get_templates;
      when 'PARSE_CODE' then parse_code;
      when 'GET_JSON_PLACEHOLDERS' then get_json_placeholders;
      when 'GET_DIAGRAMS' then get_diagrams;
      when 'GET_VARIABLE_MAPPING' then get_variable_mapping;
      when 'GET_USERNAMES' then get_usernames;
      when 'GET_TASKS' then get_tasks;
      when 'GET_JSON_PARAMETERS' then get_json_parameters;
      when 'GET_FORM_TEMPLATES' then get_form_templates;
      else null;
    end case;
  end ajax;
end flow_modeler;
/

create or replace package body flow_viewer
as

  /* Legacy plugin functions pre-25.1 */

  function render
  (
    p_region              in  apex_plugin.t_region
  , p_plugin              in  apex_plugin.t_plugin
  , p_is_printer_friendly in  boolean
  )
    return apex_plugin.t_region_render_result
  as
    l_return apex_plugin.t_region_render_result;
  begin

    apex_plugin_util.debug_region
    (
      p_plugin => p_plugin
    , p_region => p_region
    );
    sys.htp.p( '<div id="' || p_region.static_id || '_viewer" class="flows4apex-viewer ' || v('THEME_PLUGIN_CLASS') || '">' );
    sys.htp.p( '<div id="' || p_region.static_id || '_canvas" class="canvas" style="display: none;"></div>' );
    sys.htp.p( '<span id="' || p_region.static_id || '_ndf" class="nodatafound" style="display: none;">' || coalesce(p_region.no_data_found_message, 'No data found.') || '</span>' );
    sys.htp.p( '</div>' );
    apex_javascript.add_onload_code
    (
      p_code => 'apex.jQuery("#' || p_region.static_id || '").viewer({' ||
                  apex_javascript.add_attribute
                  (
                    p_name      => 'ajaxIdentifier'
                  , p_value     => apex_plugin.get_ajax_identifier
                  , p_add_comma => true
                  ) ||
                  apex_javascript.add_attribute
                  (
                    p_name      => 'itemsToSubmit'
                  , p_value     => apex_plugin_util.page_item_names_to_jquery( p_page_item_names => p_region.ajax_items_to_submit )
                  , p_add_comma => true
                  ) ||
                  apex_javascript.add_attribute
                  (
                    p_name      => 'noDataFoundMessage'
                  , p_value     => p_region.no_data_found_message
                  , p_add_comma => true
                  ) ||
                  apex_javascript.add_attribute
                  (
                    p_name      => 'refreshOnLoad'
                  , p_value     => ( p_region.attribute_08 = 'Y' )
                  , p_add_comma => true
                  ) ||
                  apex_javascript.add_attribute
                  (
                    p_name      => 'showToolbar'
                  , p_value     => ( p_region.attribute_11 = 'Y' )
                  , p_add_comma => true
                  ) ||
                  apex_javascript.add_attribute
                  (
                    p_name      => 'addHighlighting'
                  , p_value     => ( p_region.attribute_09 = 'Y' )
                  , p_add_comma => true
                  ) ||    
                  apex_javascript.add_attribute
                  (
                    p_name      => 'enableCallActivities'
                  , p_value     => ( p_region.attribute_14 = 'Y' )
                  , p_add_comma => true
                  ) ||  
                  apex_javascript.add_attribute
                  (
                    p_name      => 'enableMousewheelZoom'
                  , p_value     => ( p_region.attribute_15 = 'Y' )
                  , p_add_comma => true
                  ) ||
                  apex_javascript.add_attribute
                  (
                    p_name      => 'useBPMNcolors'
                  , p_value     => ( p_region.attribute_16 = 'Y' )
                  , p_add_comma => true
                  ) ||
                  '"config":' || p_region.init_javascript_code || '({})' ||
                '})'
    );

    return l_return;
  end render;

  function ajax
  (
    p_region              in  apex_plugin.t_region
  , p_plugin              in  apex_plugin.t_plugin
  )
    return apex_plugin.t_region_ajax_result
  as

    l_context                  apex_exec.t_context;
    l_diagram_col_idx          pls_integer;
    l_current_col_idx          pls_integer;
    l_completed_col_idx        pls_integer;
    l_error_col_idx            pls_integer;
    l_dgrm_id_col_idx          pls_integer;
    l_calling_dgrm_col_idx     pls_integer;
    l_calling_objt_col_idx     pls_integer;
    l_breadcrumb_col_idx       pls_integer;
    l_sub_prcs_insight_col_idx pls_integer;
    l_iteration_data_col_idx   pls_integer;
    l_user_task_urls_col_idx   pls_integer;

    l_current_nodes   apex_t_varchar2;
    l_completed_nodes apex_t_varchar2;
    l_error_nodes     apex_t_varchar2;

    l_return apex_plugin.t_region_ajax_result;
  begin
    apex_plugin_util.debug_region
    (
      p_plugin => p_plugin
    , p_region => p_region
    );

    l_context :=
      apex_exec.open_query_context
      (
        p_total_row_count => true
      );

    l_diagram_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attribute_01
      , p_is_required => true
      , p_data_type   => apex_exec.c_data_type_clob
      );

    l_current_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attribute_02
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_varchar2
      );

    l_completed_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attribute_04
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_varchar2
      );

    l_error_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attribute_06
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_varchar2
      );

    l_dgrm_id_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attribute_03
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_number
      );

    l_calling_dgrm_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attribute_05 
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_number
      );

    l_calling_objt_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attribute_07 
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_varchar2
      );
    l_breadcrumb_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attribute_12 
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_varchar2
      );
    l_sub_prcs_insight_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attribute_13
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_number
      );
    l_iteration_data_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attribute_17
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_clob
      );
    l_user_task_urls_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attribute_18
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_clob
      );

    apex_json.open_object;

    if apex_exec.get_total_row_count( p_context => l_context ) > 0 then

      -- multiple rows found but call activity option disabled
      if apex_exec.get_total_row_count( p_context => l_context ) > 1 and p_region.attribute_14 = 'N' then

        apex_json.write
        (
          p_name  => 'found'
        , p_value => false
        );

        apex_json.write
        (
          p_name  => 'message'
        , p_value => flow_api_pkg.message( p_message_key => 'plugin-multiple-rows', p_lang => apex_util.get_session_lang() )
        );

      else

        apex_json.write
        (
          p_name  => 'found'
        , p_value => true
        );

        apex_json.open_array
        (
          p_name => 'data'
        );

        while apex_exec.next_row( p_context => l_context ) loop
          apex_json.open_object;

          apex_json.write
          (
            p_name  => 'diagram'
          , p_value => apex_exec.get_clob( p_context => l_context, p_column_idx => l_diagram_col_idx )
          );

          if l_dgrm_id_col_idx is not null then
              apex_json.write
              (
                p_name  => 'diagramIdentifier'
              , p_value => apex_exec.get_number( p_context => l_context, p_column_idx => l_dgrm_id_col_idx )
              );
          end if;

          if l_calling_dgrm_col_idx is not null then
              apex_json.write
              (
                p_name  => 'callingDiagramIdentifier'
              , p_value => apex_exec.get_number( p_context => l_context, p_column_idx => l_calling_dgrm_col_idx )
              );
          end if;

          if l_calling_objt_col_idx is not null then
              apex_json.write
              (
                p_name  => 'callingObjectId'
              , p_value => apex_exec.get_varchar2( p_context => l_context, p_column_idx => l_calling_objt_col_idx )
              );
          end if;

          if l_breadcrumb_col_idx is not null then
              apex_json.write
              (
                p_name  => 'breadcrumb'
              , p_value => apex_exec.get_varchar2( p_context => l_context, p_column_idx => l_breadcrumb_col_idx )
              );
          end if;

          if l_sub_prcs_insight_col_idx is not null then
              apex_json.write
              (
                p_name  => 'insight'
              , p_value => apex_exec.get_number( p_context => l_context, p_column_idx => l_sub_prcs_insight_col_idx )
              );
          end if;

          if l_iteration_data_col_idx is not null then
              apex_json.write
              (
                p_name  => 'iterationData'
              , p_value => apex_exec.get_clob( p_context => l_context, p_column_idx => l_iteration_data_col_idx )
              );
          end if;

          if l_user_task_urls_col_idx is not null then
              apex_json.write
              (
                p_name  => 'userTaskData'
              , p_value => apex_exec.get_clob( p_context => l_context, p_column_idx => l_user_task_urls_col_idx )
              );
          end if;

          apex_json.open_array
          (
            p_name => 'current'
          );

          if l_current_col_idx is not null then
            l_current_nodes :=
              apex_string.split
              (
                p_str => apex_exec.get_varchar2( p_context => l_context, p_column_idx => l_current_col_idx )
              , p_sep => ':'
              );

            for i in 1..l_current_nodes.count loop
              apex_json.write( p_value => l_current_nodes(i) );
            end loop;
          end if;

          apex_json.close_array;

          apex_json.open_array
          (
            p_name => 'completed'
          );

          if l_completed_col_idx is not null then
            l_completed_nodes :=
              apex_string.split
              (
                p_str => apex_exec.get_varchar2( p_context => l_context, p_column_idx => l_completed_col_idx )
              , p_sep => ':'
              );

            for i in 1..l_completed_nodes.count loop
              apex_json.write( p_value => l_completed_nodes(i) );
            end loop;
          end if;

          apex_json.close_array;

          apex_json.open_array
          (
            p_name => 'error'
          );

          if l_error_col_idx is not null then
            l_error_nodes :=
              apex_string.split
              (
                p_str => apex_exec.get_varchar2( p_context => l_context, p_column_idx => l_error_col_idx )
              , p_sep => ':'
              );

            for i in 1..l_error_nodes.count loop
              apex_json.write( p_value => l_error_nodes(i) );
            end loop;
          end if;

          apex_json.close_array;

          apex_json.close_object;
        end loop;

        apex_exec.close( p_context => l_context );

        apex_json.close_array;

      end if;

    else
      apex_json.write
      (
        p_name  => 'found'
      , p_value => false
      );

    end if;

    apex_json.close_object;
    return l_return;
  end ajax;

  /* Plugin procedures 25.1 */

  procedure render
  (
    p_plugin in            apex_plugin.t_plugin
  , p_region in            apex_plugin.t_region
  , p_param  in            apex_plugin.t_region_render_param
  , p_result in out nocopy apex_plugin.t_region_render_result
  )
  as
    l_region_id p_region.static_id%type := p_region.static_id;
  begin

    apex_plugin_util.debug_region
    (
      p_plugin => p_plugin
    , p_region => p_region
    );

    apex_javascript.add_onload_code
    (
      p_code => 
        'f4a.plugins.viewer.render({' ||
        apex_javascript.add_attribute
        (
          p_name      => 'regionId'
        , p_value     => l_region_id
        , p_add_comma => true
        ) ||
        apex_javascript.add_attribute
        (
          p_name      => 'ajaxIdentifier'
        , p_value     => apex_plugin.get_ajax_identifier
        , p_add_comma => true
        ) ||
        apex_javascript.add_attribute
        (
          p_name      => 'itemsToSubmit'
        , p_value     => apex_plugin_util.page_item_names_to_jquery( p_page_item_names => p_region.ajax_items_to_submit )
        , p_add_comma => true
        ) ||
        apex_javascript.add_attribute
        (
          p_name      => 'noDataFoundMessage'
        , p_value     => p_region.no_data_found_message
        , p_add_comma => true
        ) ||
        apex_javascript.add_attribute
        (
          p_name      => 'refreshOnLoad'
        , p_value     => ( p_region.attributes.get_varchar2('refresh_on_load') = 'Y' )
        , p_add_comma => true
        ) ||
        apex_javascript.add_attribute
        (
          p_name      => 'showToolbar'
        , p_value     => ( p_region.attributes.get_varchar2('show_toolbar') = 'Y' )
        , p_add_comma => true
        ) ||
        apex_javascript.add_attribute
        (
          p_name      => 'enableMousewheelZoom'
        , p_value     => ( p_region.attributes.get_varchar2('enable_mousewheel_zoom') = 'Y' )
        , p_add_comma => true
        ) ||
        apex_javascript.add_attribute
        (
          p_name      => 'useBPMNcolors'
        , p_value     => ( p_region.attributes.get_varchar2('use_bpmn_colors') = 'Y' )
        , p_add_comma => true
        ) ||
        apex_javascript.add_attribute
        (
          p_name      => 'themePluginClass'
        , p_value     => v('THEME_PLUGIN_CLASS')
        , p_add_comma => true
        ) ||
        '"config":' || p_region.init_javascript_code || '({})' ||
    '})'
    );
  end render;

  procedure ajax
  (
    p_plugin in            apex_plugin.t_plugin
  , p_region in            apex_plugin.t_region
  , p_param  in            apex_plugin.t_region_ajax_param
  , p_result in out nocopy apex_plugin.t_region_ajax_result
  )
  as
    l_context                    apex_exec.t_context;
    
    l_diagram_col_idx            pls_integer;
    l_dgrm_id_col_idx            pls_integer;
    
    l_highlighting_data_col_idx  pls_integer;
    l_call_activity_data_col_idx pls_integer;
    l_iteration_data_col_idx     pls_integer;
    l_user_task_data_col_idx     pls_integer;
    l_badges_data_col_idx        pls_integer;

    e_json_parse exception;
    pragma exception_init (e_json_parse, -40834);

    l_result   json_object_t := json_object_t();
    l_data     json_array_t  := json_array_t();
    
    l_data_row  json_object_t;
    l_data_clob clob;
  begin
    apex_plugin_util.debug_region
    (
      p_plugin => p_plugin
    , p_region => p_region
    );

    l_context :=
      apex_exec.open_query_context
      (
        p_total_row_count => true
      );

    l_diagram_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attributes.get_varchar2('diagram_xml')
      , p_is_required => true
      , p_data_type   => apex_exec.c_data_type_clob
      );

    l_dgrm_id_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attributes.get_varchar2('diagram_identifier')
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_number
      );

    l_highlighting_data_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attributes.get_varchar2('highlighting_data')
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_clob
      );

    l_call_activity_data_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attributes.get_varchar2('call_activity_data')
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_clob
      );

    l_iteration_data_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attributes.get_varchar2('iteration_data')
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_clob
      );
    
    l_user_task_data_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attributes.get_varchar2('user_task_data')
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_clob
      );
    
    l_badges_data_col_idx :=
      apex_exec.get_column_position
      (
        p_context     => l_context
      , p_column_name => p_region.attributes.get_varchar2('badges_data')
      , p_is_required => false
      , p_data_type   => apex_exec.c_data_type_clob
      );

    -- apex_json.open_object;

    if apex_exec.get_total_row_count( p_context => l_context ) > 0 then

      -- multiple rows found but no call activity data passed
      if apex_exec.get_total_row_count( p_context => l_context ) > 1 and l_call_activity_data_col_idx is null then

        l_result.put( 'found', false );

        l_result.put( 'message', flow_api_pkg.message( p_message_key => 'plugin-multiple-rows', p_lang => apex_util.get_session_lang() ) );

      else

        l_result.put( 'found', true );

        while apex_exec.next_row( p_context => l_context ) loop

          l_data_row := json_object_t();
          
          l_data_row.put( 'xml', apex_exec.get_clob( p_context => l_context, p_column_idx => l_diagram_col_idx ) );

          if l_dgrm_id_col_idx is not null then
            l_data_row.put( 'diagramIdentifier', apex_exec.get_number( p_context => l_context, p_column_idx => l_dgrm_id_col_idx ) );
          end if;

          if l_highlighting_data_col_idx is not null then
            l_data_clob := apex_exec.get_clob( p_context => l_context, p_column_idx => l_highlighting_data_col_idx );

            if l_data_clob is not null then
              begin
                l_data_row.put( 'highlightingData', json_object_t.parse( l_data_clob ) );
              exception
                when e_json_parse then
                  l_data_row.put( 'highlightingData', json_object_t() );
              end;
            end if;
          end if;

          if l_call_activity_data_col_idx is not null then
            l_data_clob := apex_exec.get_clob( p_context => l_context, p_column_idx => l_call_activity_data_col_idx );

            if l_data_clob is not null then
              begin
                l_data_row.put( 'callActivityData', json_object_t.parse( l_data_clob ) );
              exception
                when e_json_parse then
                    l_data_row.put( 'callActivityData', json_object_t() );
              end;
            end if;
          end if;
              
          if l_iteration_data_col_idx is not null then
            l_data_clob := apex_exec.get_clob( p_context => l_context, p_column_idx => l_iteration_data_col_idx );

            if l_data_clob is not null then
              begin
                l_data_row.put( 'iterationData', json_object_t.parse( l_data_clob ) );
              exception
                when e_json_parse then
                    l_data_row.put( 'iterationData', json_object_t() );
              end;
            end if;
          end if;
              
          if l_user_task_data_col_idx is not null then
            l_data_clob := apex_exec.get_clob( p_context => l_context, p_column_idx => l_user_task_data_col_idx );

            if l_data_clob is not null then
              begin
                l_data_row.put( 'userTaskData', json_object_t.parse( l_data_clob ) );
              exception
                when e_json_parse then
                    l_data_row.put( 'userTaskData', json_object_t() );
              end;
            end if;
          end if;
              
          if l_badges_data_col_idx is not null then
            l_data_clob := apex_exec.get_clob( p_context => l_context, p_column_idx => l_badges_data_col_idx );

            if l_data_clob is not null then
              begin
                l_data_row.put( 'badgesData', json_object_t.parse( l_data_clob ) );
              exception
                when e_json_parse then
                    l_data_row.put( 'badgesData', json_object_t() );
              end;
            end if;
          end if;

          l_data.append( l_data_row );
        
        end loop;

        l_result.put( 'data', l_data );

      end if;

    else
      
      l_result.put( 'found', false );
    
    end if;

    -- htp.p(l_result.to_clob());
    apex_util.prn(l_result.to_clob(), false);

  end ajax;

end flow_viewer;
/

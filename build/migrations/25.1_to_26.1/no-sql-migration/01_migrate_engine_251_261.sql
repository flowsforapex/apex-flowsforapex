/*
  Migration Script for Adhoc Sub processes feature

  Created  RAllen, Flowquest    10 Nov 2025 


  (c) Copyright Flowquest Limited and/or its affiliates.  2025.

*/
PROMPT >> Schema Changes for Adhoc Sub Processes Feature
PROMPT >> ---------------------------------------------------
PROMPT >> > Adding columns to Table flow_subflows

declare
  v_column_exists          number := 0; 
begin
  select count(*) 
    into v_column_exists
    from user_tab_cols
   where upper(column_name) = 'SBFL_IS_ADHOC'
     and upper(table_name)  = 'FLOW_SUBFLOWS';    
  if (v_column_exists = 0) then
      execute immediate 'alter table flow_subflows 
                          add ( sbfl_is_adhoc                   varchar2(1 char) 
                              , sbfl_ahsp_id  number
                              , sbfl_hide_in_task_list          varchar2(1 char)
                              , sbfl_task_input_parameters      CLOB
                              , sbfl_task_output_parameters     CLOB
                              )';
      execute immediate 'alter table flow_subflows 
                          add constraint sbfl_ck_adhoc_yn check (sbfl_is_adhoc in (''Y'',''N''))';
      execute immediate 'alter table flow_subflows 
                          add constraint sbfl_task_input_param_is_json_ck check ( sbfl_task_input_parameters is json )';
      execute immediate 'alter table flow_subflows 
                          add constraint sbfl_task_output_param_is_json_ck check ( sbfl_task_output_parameters is json )';
  end if;
end;
/

PROMPT >> > Adding sbfl_subject column to Table flow_subflows

declare
  v_column_exists          number := 0;
begin
  select count(*)
    into v_column_exists
    from user_tab_cols
   where upper(column_name) = 'SBFL_SUBJECT'
     and upper(table_name)  = 'FLOW_SUBFLOWS';
  if (v_column_exists = 0) then
      execute immediate 'alter table flow_subflows add ( sbfl_subject varchar2(1000 char) )';
  end if;
end;
/

PROMPT >> > Adding columns to Table flow_object_expressions

declare
  v_column_exists          number := 0;
begin
  select count(*)
    into v_column_exists
    from user_tab_cols
   where upper(column_name) = 'EXPR_SOURCE_TYPE'
     and upper(table_name)  = 'FLOW_OBJECT_EXPRESSIONS';
  if (v_column_exists = 0) then
      execute immediate 'alter table flow_object_expressions
                          add ( expr_source_type varchar2(50 char)
                              , expr_source      varchar2(50 char)
                              )';
  end if;
end;
/

PROMPT >> > Creating Table flow_adhoc_subprocs

create table flow_adhoc_subprocs (
    ahsp_id                     NUMBER
        GENERATED ALWAYS AS IDENTITY ( START WITH 1 NOCACHE )
    NOT NULL,
    ahsp_prcs_id                NUMBER NOT NULL,
    ahsp_sbfl_id                NUMBER NOT NULL,
    ahsp_dgrm_id                NUMBER NOT NULL,
    ahsp_bpmn_id                VARCHAR2(50 CHAR) NOT NULL,
    ahsp_step_key               VARCHAR2(20 CHAR) NOT NULL,
    ahsp_process_level          NUMBER NOT NULL,
    ahsp_control                VARCHAR2(20 CHAR) DEFAULT 'manual' NOT NULL,
    ahsp_last_ai_check          TIMESTAMP WITH TIME ZONE,
    ahsp_check_interval_minutes NUMBER,
    ahsp_iteration_count        NUMBER,
    ahsp_status                 VARCHAR2(20 CHAR),
    ahsp_next_recommended_check TIMESTAMP WITH TIME ZONE,
    ahsp_next_check_reason      VARCHAR2(500 CHAR),
    ahsp_turns_per_session      NUMBER,
    ahsp_max_total_turns        NUMBER,
    ahsp_ai_interface           VARCHAR2(30 CHAR),
    ahsp_ai_service             VARCHAR2(255 CHAR),
    ahsp_ai_provider            VARCHAR2(255 CHAR),
    ahsp_ai_model               VARCHAR2(4000 CHAR)
);

alter table flow_adhoc_subprocs
  add constraint flow_ahsp_pk primary key ( ahsp_id );


alter table flow_adhoc_subprocs
  add constraint flow_ahsp_control_ck check ( ahsp_control in ('manual', 'ai', 'hybrid', 'recommendation') );

alter table flow_adhoc_subprocs
    add constraint flow_ahsp_prcs_fk FOREIGN KEY ( ahsp_prcs_id )
        references flow_processes (prcs_id)
            ON DELETE CASCADE;

alter table flow_adhoc_subprocs
    add constraint flow_ahsp_dgrm_fk FOREIGN KEY ( ahsp_dgrm_id )
        references flow_diagrams (dgrm_id);

-- Create index for AI scheduling queries
create index ahsp_next_check_idx on flow_adhoc_subprocs (ahsp_next_recommended_check); 

PROMPT >> > Creating Table flow_adhoc_subflows

create table flow_adhoc_subflows (
    ahsf_sbfl_id                NUMBER NOT NULL,
    ahsf_ahsp_id                NUMBER NOT NULL,
    ahsf_asad_id                NUMBER,
    ahsf_starting_object        VARCHAR2(50 CHAR) NOT NULL,
    ahsf_starting_step_key      VARCHAR2(20 CHAR) NOT NULL,
    ahsf_repeat_count           NUMBER NOT NULL,
    ahsf_status                 VARCHAR2(20 CHAR) NOT NULL,
    ahsf_start_time             TIMESTAMP WITH TIME ZONE NOT NULL,
    ahsf_complete_time          TIMESTAMP WITH TIME ZONE,
    ahsf_inputs                 CLOB,
    ahsf_outputs                CLOB
);

alter table flow_adhoc_subflows
  add constraint flow_ahsf_pk primary key ( ahsf_sbfl_id );

alter table flow_adhoc_subflows add constraint ahsf_inputs_is_json_ck check ( ahsf_inputs is json );    
alter table flow_adhoc_subflows add constraint ahsf_outputs_is_json_ck check ( ahsf_outputs is json );

alter table flow_adhoc_subflows add constraint ahsf_unique_uk unique  ( ahsf_ahsp_id
                                                                     , ahsf_starting_object
                                                                     , ahsf_repeat_count );

alter table flow_adhoc_subflows
    add constraint flow_ahsf_ahsp_fk FOREIGN KEY ( ahsf_ahsp_id )
        references flow_adhoc_subprocs ( ahsp_id )
            ON DELETE CASCADE;

PROMPT >> > Creating table flow_adhoc_subproc_ai_decisions


create table flow_adhoc_subproc_ai_decisions (
    asad_id                     number generated always as identity
        constraint asad_pk primary key,
    asad_ahsp_id               number                  not null
        constraint asad_ahsp_id_fk
        references flow_adhoc_subprocs (ahsp_id)
        on delete cascade,
    asad_turn                  number                  not null,
    asad_rationale             varchar2(4000 byte),
    asad_actions               clob
        constraint asad_actions_is_json check (asad_actions is json),
    asad_timestamp             timestamp with time zone default systimestamp not null,
    asad_dispatch_completed    timestamp with time zone,
    asad_partial_review        timestamp with time zone,
    asad_created_by            varchar2(64 byte) default coalesce(
                                   sys_context('apex$session','app_user'),
                                   sys_context('userenv','os_user'), 
                                   sys_context('userenv','session_user')
                               )
);

  alter table flow_adhoc_subflows
    add constraint flow_ahsf_asad_fk FOREIGN KEY ( ahsf_asad_id )
      references flow_adhoc_subproc_ai_decisions ( asad_id )
        on delete set null;

  create index ahsf_asad_id_idx on flow_adhoc_subflows (ahsf_asad_id, ahsf_status);

-- Create index for foreign key
create index asad_ahsp_id_idx on flow_adhoc_subproc_ai_decisions (asad_ahsp_id, asad_turn);

-- Create index for timestamps
create index asad_timestamp_idx on flow_adhoc_subproc_ai_decisions (asad_timestamp);

comment on table flow_adhoc_subproc_ai_decisions is 'Tracks AI decisions and reasoning for autonomous adhoc subprocess management';
comment on column flow_adhoc_subproc_ai_decisions.asad_id is 'Primary key for AI decision record';
comment on column flow_adhoc_subproc_ai_decisions.asad_ahsp_id is 'Foreign key to flow_adhoc_subprocs';
comment on column flow_adhoc_subproc_ai_decisions.asad_turn is 'Turn/iteration number for this subprocess';
comment on column flow_adhoc_subproc_ai_decisions.asad_rationale is 'AI reasoning/rationale for the decision';
comment on column flow_adhoc_subproc_ai_decisions.asad_actions is 'JSON array of actions recommended by AI (CLOB with IS JSON constraint)';
comment on column flow_adhoc_subproc_ai_decisions.asad_timestamp is 'When this AI decision was made';
comment on column flow_adhoc_subproc_ai_decisions.asad_dispatch_completed is 'When this AI wave finished dispatching all recommended activities';
comment on column flow_adhoc_subproc_ai_decisions.asad_partial_review is 'When this AI wave triggered a partial re-evaluation while other activities were still running';
comment on column flow_adhoc_subproc_ai_decisions.asad_created_by is 'User/system that created the record';
comment on column flow_adhoc_subprocs.ahsp_next_recommended_check is 'AI-recommended timestamp for next check/wake-up';
comment on column flow_adhoc_subprocs.ahsp_next_check_reason is 'AI-provided reason for the recommended check timing';
comment on column flow_adhoc_subprocs.ahsp_ai_interface is 'Configured AI interface used by this adhoc subprocess instance';
comment on column flow_adhoc_subprocs.ahsp_ai_service is 'Configured APEX AI service static ID used by this adhoc subprocess instance';
comment on column flow_adhoc_subprocs.ahsp_ai_provider is 'Configured UC_AI provider used by this adhoc subprocess instance';
comment on column flow_adhoc_subprocs.ahsp_ai_model is 'Configured AI model identifier used by this adhoc subprocess instance';

PROMPT >> Enable support for adhoc sub process (ADHOCSP) in BPMN types
update flow_bpmn_types
   set bpmn_is_supported = 'Y'
 where bpmn_code = 'ADHOCSP'
   and bpmn_is_supported != 'Y';
commit;

PROMPT >> >> Schema Changes Completed
PROMPT >> --------------------------------------------------- 


/*
  Migration Script for fix-879-iteration-objects

  Created  RAllen, Flowquest    20 Jul 2026 


  (c) Copyright Flowquest Limited and/or its affiliates.  2026.

*/
prompt >> Schema Changes for Iteration Objects Fix
prompt >> ---------------------------------------------------

alter table flow_iterated_objects
  drop constraint flow_iobj_uk;

alter table flow_iterated_objects
  add constraint flow_iobj_uk unique    ( iobj_prcs_id
                                        , iobj_iteration_var
                                        , iobj_var_scope
                                        , iobj_step_key );

prompt >> Finished Schema Changes for Iteration Objects Fix 

declare
  lf  varchar2(1) := chr(10);
  vr  number;
  v   number;
  r   number;
  blk varchar(4000);

  procedure add_line ( p_line in varchar2 ) is
  begin
    blk := blk || case when blk is not null then lf end || p_line;
  end;

  function add_bool ( p_current_version in number, p_a_version in number ) return varchar2 is
  begin
    return case when p_current_version <= p_a_version then 'true' else 'false' end;
  end; 
begin
  select to_number(substr(version_no, 1, instr(version_no, '.', 1, 2) - 1), '99D9','NLS_NUMERIC_CHARACTERS=''.,''')
       , to_number(substr(version_no, 1, instr(version_no, '.', 1, 1) - 1))
       , to_number(substr(version_no, instr(version_no, '.', 1, 1) + 1, instr(version_no, '.', 1, 1) - 2))
    into vr
       , v
       , r
    from apex_release
  ;

  add_line( 'create or replace package flow_apex_env authid definer is' );
  add_line( '  version     constant pls_integer := ' || v || ';' );
  add_line( '  release     constant pls_integer := ' || r || ';' );
  add_line( '  ee          constant boolean := false;');
   
  for yr in 19..v+4 loop
    add_line('  ver_le_' || yr || '   constant boolean     := ' || add_bool(trunc(vr), yr    ) || ';');
    add_line('  ver_le_' || yr || '_1 constant boolean     := ' || add_bool(vr       , yr +.1) || ';');
    add_line('  ver_le_' || yr || '_2 constant boolean     := ' || add_bool(vr       , yr +.2) || ';');
  end loop;
   
  add_line('end;');
   
  execute immediate blk;
end;
/

create or replace package flow_types_pkg
/* 
-- Flows for APEX - flow_types_pkg.pks
-- 
-- (c) Copyright MT AG, 2020-2022.
-- (c) Copyright Flowquest Limited. 2024.
--
-- Created  11-Sep-2020  Moritz Klein (MT AG)
-- Modified 09-Jan-2024  Richard Allen, Flowquest Limited
--
*/
  authid definer
as

  subtype t_bpmn_id             is varchar2(50 char);
  subtype t_bpmn_attributes_key is varchar2(50 char);
  subtype t_bpmn_attribute_vc2  is varchar2(4000 char);

  subtype t_vc200              is varchar2(200 char);
  subtype t_vc50               is varchar2(50 char);
  subtype t_vc20               is varchar2(20 char);
  subtype t_single_vc2         is varchar2(1 char);
  subtype t_boolean_num        is number(1);

  subtype t_expr_type          is varchar2(130 char);
  subtype t_expr_set           is varchar2(20 char);

  type flow_step_info is record
  ( dgrm_id                   flow_diagrams.dgrm_id%type
  , source_objt_tag           flow_objects.objt_tag_name%type
  , source_objt_id            flow_objects.objt_id%type
  , source_is_adhoc_endpoint  t_single_vc2
  , target_objt_id            flow_objects.objt_id%type
  , target_objt_name          flow_objects.objt_name%type
  , target_objt_ref           flow_objects.objt_bpmn_id%type
  , target_objt_tag           flow_objects.objt_tag_name%type
  , target_objt_treat_as_tag  flow_objects.objt_tag_name%type
  , target_objt_subtag        flow_objects.objt_sub_tag_name%type
  , target_objt_lane          flow_objects.objt_bpmn_id%type
  , target_objt_lane_name     flow_objects.objt_name%type
  , target_objt_lane_isRole   varchar2(10 char)
  , target_objt_lane_role     flow_subflows.sbfl_potential_groups%type
  , target_objt_attributes    flow_objects.objt_attributes%type
  , target_objt_iteration     flow_subflows.sbfl_iteration_type%type
  , target_objt_step_key      flow_subflows.sbfl_step_key%type
  );


  type t_subflow_context is record
  ( sbfl_id           flow_subflows.sbfl_id%type
  , step_key          flow_subflows.sbfl_step_key%type
  , route             flow_subflows.sbfl_route%type
  , scope             flow_subflows.sbfl_scope%type
  );

  -- Type              -- t_iteration_vars
  -- Purpose           -- used to hold the input, output, or description expression sub-components of an iteration definition
  -- type              -- gc_expr_type_sql_json_array
                       -- gc_expr_type_list
                       -- gc_expr_type_array 
  -- collection_var    -- if the expression is a process varuable, this contains the variable name
  -- collection_expr   -- if the expression is a SQL Query, PLSql function, etc., this contains the expression text
                       -- note that the expresion can be longer than a variable name, so you need to use this for the actual
                       -- expression
  -- inside_var        -- variable name to be used inside the iteration (so inport to these / export from these)
  -- description       -- the description string, typically contains substitution parameters
  type t_iteration_vars is record
  ( type            flow_types_pkg.t_vc20
  , collection_var  flow_process_variables.prov_var_name%type
  , collection_expr t_bpmn_attribute_vc2
  , inside_var      flow_process_variables.prov_var_name%type
  , description     varchar2(4000)
  );
  
  type t_iteration_status is record
  ( iteration_var   flow_process_variables.prov_var_name%type
  , var_scope       flow_subflows.sbfl_scope%type
  , iobj_id         flow_iterated_objects.iobj_id%type
  , num_iterations  number
  , is_complete     boolean
  );

end flow_types_pkg;
/

create or replace package flow_constants_pkg
/* 
-- Flows for APEX - flow_constants_pkg.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates. 2022-23.
-- (c) Copyright Flowquest Limited and/or its affiliates. 2024-25.
--
-- Created 2020        Moritz Klein - MT AG  
-- Edited  14-Mar-2022 R Allen, Oracle
-- Edited  10-Mar-2023 Moritz Klein, MT GmbH
-- Edited  03-Jan-2024 R Allen, Flowquest Limited
--
*/
  authid definer
as

  gc_version constant varchar2(10 char) := '26.1';

  gc_true          constant varchar2(1 byte)  := 'Y';
  gc_false         constant varchar2(1 byte)  := 'N';
  gc_vcbool_true   constant varchar2(10 char) := 'true';
  gc_vcbool_false  constant varchar2(10 char) := 'false';
  gc_numbool_true  constant number            := 1;
  gc_numbool_false constant number            := 0;

  gc_nsmap       constant varchar2(200 char) := 'xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"';
  gc_nsbpmn      constant varchar2(200 char) := 'http://www.omg.org/spec/BPMN/20100524/MODEL';
  gc_nsapex      constant varchar2(200 char) := 'https://flowsforapex.org';
  gc_bpmn_prefix constant varchar2(10 char)  := 'bpmn:';
  gc_apex_prefix constant varchar2(10 char)  := 'apex:';

  ge_invalid_session_params   exception;
  pragma exception_init (ge_invalid_session_params, -20987);

  -- BPMN Keys
  gc_bpmn_participant                  constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'participant';
  gc_bpmn_collaboration                constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'collaboration';
  gc_bpmn_lane_set                     constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'laneSet';
  gc_bpmn_child_lane_set               constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'childLaneSet';
  gc_bpmn_lane                         constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'lane';

  gc_bpmn_process                      constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'process';
  gc_bpmn_subprocess                   constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'subProcess';
  gc_bpmn_adhoc_subprocess             constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'adHocSubProcess';
  gc_bpmn_call_activity                constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'callActivity';

  gc_bpmn_start_event                  constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'startEvent';
  gc_bpmn_end_event                    constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'endEvent';
  gc_bpmn_intermediate_throw_event     constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'intermediateThrowEvent';
  gc_bpmn_intermediate_catch_event     constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'intermediateCatchEvent';
  gc_bpmn_boundary_event               constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'boundaryEvent';

  gc_bpmn_terminate_event_definition   constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'terminateEventDefinition';
  gc_bpmn_error_event_definition       constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'errorEventDefinition';
  gc_bpmn_escalation_event_definition  constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'escalationEventDefinition';
  gc_bpmn_link_event_definition        constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'linkEventDefinition';
  gc_bpmn_message_event_definition     constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'messageEventDefinition';
  gc_bpmn_conditional_event_definition constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'conditionalEventDefinition';
  gc_bpmn_signal_event_definition      constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'signalEventDefinition';

  gc_bpmn_timer_event_definition       constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'timerEventDefinition';
  gc_timer_type_date                   constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'timeDate';
  gc_timer_type_duration               constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'timeDuration';
  gc_timer_type_cycle                  constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'timeCycle';

  gc_bpmn_object_documentation         constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'documentation';

  gc_bpmn_gateway_exclusive            constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'exclusiveGateway';
  gc_bpmn_gateway_inclusive            constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'inclusiveGateway';
  gc_bpmn_gateway_parallel             constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'parallelGateway';
  gc_bpmn_gateway_event_based          constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'eventBasedGateway';

  gc_bpmn_sequence_flow                constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'sequenceFlow';
  gc_bpmn_association                  constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'association';

  gc_bpmn_task                         constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'task';
  gc_bpmn_usertask                     constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'userTask';
  gc_bpmn_servicetask                  constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'serviceTask';
  gc_bpmn_manualtask                   constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'manualTask';
  gc_bpmn_scripttask                   constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'scriptTask';
  gc_bpmn_businessruletask             constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'businessRuleTask';
  gc_bpmn_sendtask                     constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'sendTask';
  gc_bpmn_receivetask                  constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'receiveTask';
  
  gc_bpmn_text                         constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'text';

  gc_bpmn_multi_instance_loop         constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'multiInstanceLoopCharacteristics';
  gc_bpmn_standard_loop               constant flow_types_pkg.t_bpmn_id := gc_bpmn_prefix || 'standardLoopCharacteristics';

  -- APEX Extensions to BPMN
  -- bpmnProcess
  gc_apex_process_workspace           constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'workspace';
  gc_apex_process_application_id      constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'applicationId';
  gc_apex_process_page_id             constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'pageId';
  gc_apex_process_username            constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'username';
  gc_apex_process_business_admin      constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'businessAdmin';

  -- bpmnAdhocSubProcess
  gc_apex_adhoc_completion_condition  constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'completionCondition';
  gc_apex_adhoc_adhoc_visibility      constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'adhocVisibility';
  gc_apex_adhoc_starting_activities   constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'startingActivities';
  
  -- adhoc subprocess visibility in APEX task lists
  gc_adhoc_task_visibility_none       constant flow_types_pkg.t_bpmn_id := 'none';
  gc_adhoc_task_visibility_subproc    constant flow_types_pkg.t_bpmn_id := 'subprocess';
  gc_adhoc_task_visibility_activities constant flow_types_pkg.t_bpmn_id := 'activities';
  gc_adhoc_task_visibility_all        constant flow_types_pkg.t_bpmn_id := 'all';

  -- adhoc subprocess control options
  gc_adhoc_control_manual             constant flow_types_pkg.t_bpmn_id := 'manual';
  gc_adhoc_control_autonomous         constant flow_types_pkg.t_bpmn_id := 'ai';
  gc_adhoc_control_hybrid             constant flow_types_pkg.t_bpmn_id := 'hybrid';
  gc_adhoc_control_recommendation     constant flow_types_pkg.t_bpmn_id := 'recommendation';

  -- Operating Mode Constants  (used to control certain aspects of engine behaviour at activity level, 
  -- such as AI decision making where demo mode allows "demo time" use for future scenarios, for testing/demo purposes)
  gc_operating_mode_demo              constant varchar2(10) := 'demo';
  gc_operating_mode_production        constant varchar2(10) := 'production';

  -- userTask
  gc_apex_usertask_apex_page          constant flow_types_pkg.t_bpmn_id := 'apexPage';
  gc_apex_usertask_apex_approval      constant flow_types_pkg.t_bpmn_id := 'apexApproval';
  gc_apex_usertask_apex_simple_form   constant flow_types_pkg.t_bpmn_id := 'apexSimpleForm';
  gc_apex_usertask_external_url       constant flow_types_pkg.t_bpmn_id := 'externalUrl';

  gc_apex_usertask_application_id     constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'applicationId';
  gc_apex_usertask_page_id            constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'pageId';
  gc_apex_usertask_request            constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'request';
  gc_apex_usertask_cache              constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'cache';

  gc_apex_usertask_page_items         constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'pageItems';
  gc_apex_usertask_item               constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'itemName';
  gc_apex_usertask_value              constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'itemValue';

  gc_apex_usertask_url                constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'url';

  gc_apex_usertask_static_id          constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'taskStaticId';
  gc_apex_usertask_subject            constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'subject';
  gc_apex_usertask_business_ref       constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'businessRef';
  gc_apex_usertask_task_comment       constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'taskComment';
  gc_apex_usertask_parameters         constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'parameters';

  --serviceTask
  gc_apex_servicetask_send_mail       constant flow_types_pkg.t_bpmn_id := 'sendMail';

  gc_apex_servicetask_email_from      constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'emailFrom';
  gc_apex_servicetask_email_to        constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'emailTo';
  gc_apex_servicetask_email_cc        constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'emailCC';
  gc_apex_servicetask_email_bcc       constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'emailBCC';
  gc_apex_servicetask_email_reply_to  constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'emailReplyTo';
  gc_apex_servicetask_use_template    constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'useTemplate';
  gc_apex_servicetask_application_id  constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'applicationId';
  gc_apex_servicetask_template_id     constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'templateId';
  gc_apex_servicetask_placeholder     constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'placeholder';
  gc_apex_servicetask_subject         constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'subject';
  gc_apex_servicetask_body_text       constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'bodyText';
  gc_apex_servicetask_body_html       constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'bodyHTML';
  gc_apex_servicetask_attachment      constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'attachment';
  gc_apex_servicetask_immediately     constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'immediately';

  gc_apex_servicetask_ai_generation   constant flow_types_pkg.t_bpmn_id := 'apexAIGeneration';

  gc_apex_servicetask_ai_model        constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'aiModel';
  gc_apex_servicetask_ai_prompt       constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'aiPrompt';
  gc_apex_servicetask_ai_temperature  constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'aiTemperature';
  gc_apex_servicetask_ai_result       constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'resultVariable';

  --messageFlow messaging protocol
  gc_simple_message   constant flow_types_pkg.t_bpmn_id := 'simpleMessage';
   
  -- execute PL/SQL tasks
  gc_apex_task_execute_plsql    constant flow_types_pkg.t_bpmn_id := 'executePlsql';

  gc_apex_task_plsql_engine     constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'engine';
  gc_apex_task_plsql_code       constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'plsqlCode';
  gc_apex_task_plsql_auto_binds constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'autoBinds';

  --terminateEndEvent
  gc_apex_process_status              constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'processStatus';

  -- Task Input/Output Parameters
  gc_apex_input_parameters            constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'inputParameters';
  gc_apex_output_parameters           constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'outputParameters';
  gc_apex_output_assignments          constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'outputAssignments';
  gc_apex_parameter                   constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'parameter';
  gc_apex_assignment                  constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'assignment';
  gc_apex_parameter_name              constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'name';
  gc_apex_parameter_type              constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'type';
  gc_apex_parameter_required          constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'required';
  gc_apex_parameter_description       constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'description';
  gc_apex_parameter_source            constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'source';
  gc_apex_parameter_expression_type   constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'expressionType';
  gc_apex_parameter_expression        constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'expression';
  gc_apex_parameter_enum              constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'enum';
  gc_apex_parameter_items             constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'items';
  gc_apex_parameter_properties        constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'properties';
  gc_apex_assignment_source_parameter constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'sourceParameter';
  gc_apex_assignment_target_variable  constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'targetVariable';
  gc_apex_assignment_expression       constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'expression';

  -- Oracle format timer definitions
  gc_timer_type_oracle_date           constant flow_types_pkg.t_bpmn_id := 'oracleDate';
  gc_timer_type_oracle_duration       constant flow_types_pkg.t_bpmn_id := 'oracleDuration';
  gc_timer_type_oracle_cycle          constant flow_types_pkg.t_bpmn_id := 'oracleCycle';

  gc_apex_timer_date                  constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'date';
  gc_apex_timer_format_mask           constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'formatMask';
  gc_apex_timer_interval_ym           constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'intervalYM';
  gc_apex_timer_interval_ds           constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'intervalDS';
  gc_apex_timer_start_interval_ds     constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'startIntervalDS';
  gc_apex_timer_repeat_interval_ds    constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'repeatIntervalDS';
  gc_apex_timer_max_runs              constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'maxRuns';

  -- Process Tags
  gc_apex_process_callable            constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'isCallable';
  gc_apex_process_startable           constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'isStartable';
  gc_apex_process_min_logging_level   constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'minLoggingLevel';
  gc_apex_process_instance_name       constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'instanceName';

  -- callActivity tags
  gc_apex_called_diagram                    constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'calledDiagram';
  gc_apex_called_diagram_version_selection  constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'calledDiagramVersionSelection';
  gc_apex_called_diagram_version            constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'calledDiagramVersion';

  -- Iterator Tags
  gc_apex_iterator_input            constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'inputCollection';
  gc_apex_iterator_output           constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'outputCollection';
  gc_apex_iterator_completion_cond  constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'completionCondition';
  gc_apex_iterator_description      constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'description';

  -- Custom Extension Tag
  gc_apex_custom_extension            constant flow_types_pkg.t_bpmn_id := gc_apex_prefix || 'customExtension';

  -- Diagram calling methods
  gc_dgrm_version_named_version       constant flow_types_pkg.t_bpmn_attributes_key := 'namedVersion';
  gc_dgrm_version_latest_version      constant flow_types_pkg.t_bpmn_attributes_key := 'latestVersion';

  -- Special Keys from FLOW_OBJECTS.OBJT_ATTRIBUTES
  gc_timer_type_key                   constant flow_types_pkg.t_bpmn_id := 'timerType';
  gc_timer_def_key                    constant flow_types_pkg.t_bpmn_id := 'timerDefinition';
  
  gc_task_type_key                    constant flow_types_pkg.t_bpmn_id := 'taskType';
  gc_async_before_key                 constant flow_types_pkg.t_bpmn_id := 'async_before';
  gc_async_after_key                  constant flow_types_pkg.t_bpmn_id := 'async_after';

  gc_terminate_result                 constant flow_types_pkg.t_bpmn_id := 'processStatus';

  gc_iteration_parallel               constant flow_types_pkg.t_vc20 := 'parallel';
  gc_iteration_sequential             constant flow_types_pkg.t_vc20 := 'sequential';
  gc_iteration_loop                   constant flow_types_pkg.t_vc20 := 'loop';

  gc_iteration_object_task            constant flow_types_pkg.t_vc20 := 'task';
  gc_iteration_object_subprocess      constant flow_types_pkg.t_vc20 := 'subProcess';

  gc_iteration_status_not_started     constant flow_types_pkg.t_vc20 := 'notStarted';
  gc_iteration_status_running         constant flow_types_pkg.t_vc20 := 'running';
  gc_iteration_status_completed       constant flow_types_pkg.t_vc20 := 'completed';
  gc_iteration_status_terminated      constant flow_types_pkg.t_vc20 := 'terminated';

  -- Flows 4 APEX Substitution Strings
  gc_substitution_flow_identifier       constant varchar2(10 char)                    := 'F4A$';
  gc_substitution_prefix                constant flow_types_pkg.t_single_vc2          := '&';
  gc_substitution_postfix               constant flow_types_pkg.t_single_vc2          := '.';
  gc_substitution_process_id            constant flow_types_pkg.t_bpmn_attributes_key := 'PROCESS_ID';
  gc_substitution_subflow_id            constant flow_types_pkg.t_bpmn_attributes_key := 'SUBFLOW_ID';
  gc_substitution_step_key              constant flow_types_pkg.t_bpmn_attributes_key := 'STEP_KEY';
  gc_substitution_scope                 constant flow_types_pkg.t_bpmn_attributes_key := 'SCOPE';
  gc_substitution_process_priority      constant flow_types_pkg.t_bpmn_attributes_key := 'PROCESS_PRIORITY';
  gc_substitution_loop_counter          constant flow_types_pkg.t_bpmn_attributes_key := 'LOOP_COUNTER';
  gc_substitution_total_instances       constant flow_types_pkg.t_bpmn_attributes_key := 'TOTAL_INSTANCES';
  gc_substitution_active_instances      constant flow_types_pkg.t_bpmn_attributes_key := 'ACTIVE_INSTANCES';
  gc_substitution_completed_instances   constant flow_types_pkg.t_bpmn_attributes_key := 'COMPLETED_INSTANCES';
  gc_substitution_terminated_instances  constant flow_types_pkg.t_bpmn_attributes_key := 'TERMINATED_INSTANCES';
  

  gc_substitution_pattern             constant flow_types_pkg.t_bpmn_attributes_key := gc_substitution_prefix || 'F4A\$([a-zA-Z0-9:\_\-]+)' || gc_substitution_postfix;
  gc_bind_prefix                      constant flow_types_pkg.t_single_vc2          := ':';
  gc_bind_pattern                     constant flow_types_pkg.t_bpmn_attributes_key := gc_bind_prefix || 'F4A\$([a-zA-Z0-9:\_]+)';

  -- Diagram Versioning Status
  gc_dgrm_status_draft                constant  varchar2(10 char) := 'draft';
  gc_dgrm_status_released             constant  varchar2(10 char) := 'released';
  gc_dgrm_status_deprecated           constant  varchar2(10 char) := 'deprecated';
  gc_dgrm_status_archived             constant  varchar2(10 char) := 'archived';

  -- Subflow status
  gc_sbfl_status_created              constant  varchar2(20 char) := 'created';
  gc_sbfl_status_running              constant  varchar2(20 char) := 'running';
  gc_sbfl_status_waiting_timer        constant  varchar2(20 char) := 'waiting for timer';
  gc_sbfl_status_waiting_gateway      constant  varchar2(20 char) := 'waiting at gateway';
  gc_sbfl_status_waiting_event        constant  varchar2(20 char) := 'waiting for event';
  gc_sbfl_status_waiting_approval     constant  varchar2(20 char) := 'waiting for approval';
  gc_sbfl_status_waiting_message      constant  varchar2(20 char) := 'waiting for message';
  gc_sbfl_status_queued_async         constant  varchar2(20 char) := 'queued for async';
  gc_sbfl_status_waiting_iter         constant  varchar2(20 char) := 'waiting iterations';
  gc_sbfl_status_proceed_gateway      constant  varchar2(20 char) := 'proceed from gateway';
  gc_sbfl_status_split                constant  varchar2(20 char) := 'split';
  gc_sbfl_status_iterating            constant  varchar2(20 char) := 'iterating';
  gc_sbfl_status_in_subprocess        constant  varchar2(20 char) := 'in subprocess';
  gc_sbfl_status_in_adhoc_subprocess  constant  varchar2(20 char) := 'in adhoc subprocess';
  gc_sbfl_status_in_callactivity      constant  varchar2(20 char) := 'in call activity';
  gc_sbfl_status_error                constant  varchar2(20 char) := 'error';
  gc_sbfl_status_suspended            constant  varchar2(20 char) := 'suspended';
  gc_sbfl_status_restart_on_resume    constant  varchar2(20 char) := 'restart on resume';
  gc_sbfl_status_delete_on_resume     constant  varchar2(20 char) := 'delete on resume';
  gc_sbfl_status_canceling_task       constant  varchar2(20 char) := 'canceling task';
  gc_sbfl_status_completed            constant  varchar2(20 char) := 'completed';  -- note sbfl deleted after completion

  -- Process Instance Status
  gc_prcs_status_created              constant  varchar2(20 char) := 'created';
  gc_prcs_status_running              constant  varchar2(20 char) := 'running';
  gc_prcs_status_suspended            constant  varchar2(20 char) := 'suspended';
  gc_prcs_status_completed            constant  varchar2(20 char) := 'completed';
  gc_prcs_status_terminated           constant  varchar2(20 char) := 'terminated';
  gc_prcs_status_error                constant  varchar2(20 char) := 'error';

  -- Process Instance Events
  gc_prcs_event_created               constant  varchar2(20 char) := gc_prcs_status_created;
  gc_prcs_event_started               constant  varchar2(20 char) := 'started';
  gc_prcs_event_completed             constant  varchar2(20 char) := gc_prcs_status_completed;
  gc_prcs_event_terminated            constant  varchar2(20 char) := gc_prcs_status_terminated;
  gc_prcs_event_suspended             constant  varchar2(20 char) := gc_prcs_status_suspended;
  gc_prcs_event_resumed               constant  varchar2(20 char) := 'resumed';
  gc_prcs_event_reset                 constant  varchar2(20 char) := 'reset';
  gc_prcs_event_error                 constant  varchar2(20 char) := gc_prcs_status_error;
  gc_prcs_event_restart_step          constant  varchar2(20 char) := 'restart step';
  gc_prcs_event_deleted               constant  varchar2(20 char) := 'deleted';
  gc_prcs_event_rescheduled           constant  varchar2(20 char) := 'rescheduled';
  gc_prcs_event_enter_call            constant  varchar2(20 char) := 'start called model';
  gc_prcs_event_leave_call            constant  varchar2(20 char) := 'finish called model';
  gc_prcs_event_priority_set          constant  varchar2(20 char) := 'priority set';
  gc_prcs_event_due_on_set            constant  varchar2(20 char) := 'due on set';
  gc_prcs_event_logging_level_set     constant  varchar2(20 char) := 'logging level set';
  gc_prcs_event_warning               constant  varchar2(20 char) := 'warning';
  gc_prcs_event_sbfl_marked_delete    constant  varchar2(20 char) := 'subflow mark delete';
  gc_prcs_event_sbfl_deleted          constant  varchar2(20 char) := 'subflow deleted';
  gc_prcs_event_sbfl_repositioned     constant  varchar2(20 char) := 'subflow repositioned';
  gc_prcs_event_rewind_subprocess     constant  varchar2(20 char) := 'rewind subprocess';
  gc_prcs_event_rewind_call_activity  constant  varchar2(20 char) := 'rewind call activity';
  gc_prcs_event_ahsp_ai_decision      constant  varchar2(20 char) := 'ahsp ai decision';
  gc_prcs_event_ahsp_ai_schedule      constant  varchar2(20 char) := 'ahsp ai schedule';
  gc_prcs_event_ahsp_ai_approved      constant  varchar2(20 char) := 'ahsp ai approved';
  gc_prcs_event_ahsp_ai_discarded     constant  varchar2(20 char) := 'ahsp ai discarded';
  gc_prcs_event_ahsp_cc_met           constant  varchar2(20 char) := 'ahsp cc met';

  -- Subflow and Step Events
  gc_step_event_became_current        constant  varchar2(20 char) := 'current step';
  gc_step_event_work_started          constant  varchar2(20 char) := 'step started';
  gc_step_event_work_paused           constant  varchar2(20 char) := 'step paused'; 
  gc_step_event_completed             constant  varchar2(20 char) := 'step completed';
  gc_step_event_reserved              constant  varchar2(20 char) := 'step reserved';
  gc_step_event_released              constant  varchar2(20 char) := 'step released';
  gc_step_event_error                 constant  varchar2(20 char) := 'step error'; 
  gc_step_event_suspended             constant  varchar2(20 char) := 'step suspended';
  gc_step_event_resumed               constant  varchar2(20 char) := 'step resumed';
  gc_step_event_repositioned          constant  varchar2(20 char) := 'repositioned';
  gc_step_event_error_restart         constant  varchar2(20 char) := 'step restart';
  gc_step_event_error_forced          constant  varchar2(20 char) := 'step force next step';
  gc_step_event_interrupted           constant  varchar2(20 char) := 'step interrupted';
  gc_step_event_rescheduled           constant  varchar2(20 char) := 'step rescheduled';
  gc_step_event_reprioritized         constant  varchar2(20 char) := 'step reprioritized';
  gc_step_event_abandoned             constant  varchar2(20 char) := 'step abandoned'; 
  gc_step_event_route_chosen          constant  varchar2(20 char) := 'route chosen';
  gc_step_event_warning               constant  varchar2(20 char) := 'step warning';
  gc_step_event_iteration_started     constant  varchar2(20 char) := 'iteration started';
  gc_step_event_iteration_completed   constant  varchar2(20 char) := 'iteration completed';
  gc_step_event_iteration_terminated  constant  varchar2(20 char) := 'iteration terminated';
  gc_step_event_async_enqueued        constant  varchar2(20 char) := 'async enqueued';
  gc_step_event_async_dequeued        constant  varchar2(20 char) := 'async dequeued';
  gc_step_event_message_dequeued      constant  varchar2(20 char) := 'message dequeued';
  gc_step_event_message_enqueued      constant  varchar2(20 char) := 'message enqueued';
  gc_step_event_cancelled             constant  varchar2(20 char) := 'APEX task cancelled';
  gc_step_event_expired               constant  varchar2(20 char) := 'APEX task expired';


  -- Process Variable Datatypes

  gc_prov_var_type_varchar2           constant  varchar2(50 char) := 'VARCHAR2';
  gc_prov_var_type_date               constant  varchar2(50 char) := 'DATE';
  gc_prov_var_type_number             constant  varchar2(50 char) := 'NUMBER';
  gc_prov_var_type_clob               constant  varchar2(50 char) := 'CLOB';
  gc_prov_var_type_tstz               constant  varchar2(50 char) := 'TIMESTAMP WITH TIME ZONE';
  gc_prov_var_type_json               constant  varchar2(50 char) := 'JSON';
  gc_prov_var_type_boolean            constant  varchar2(50 char) := 'BOOLEAN';   -- not a proper Proc Var type

  gc_prov_default_date_format         constant  varchar2(30 char) := 'YYYY-MM-DD HH24:MI:SS';
  gc_prov_default_tstz_format         constant  varchar2(30 char) := 'YYYY-MM-DD HH24:MI:SS TZR';

  gc_prov_content_list                constant  varchar2(50 char) := 'LIST';
  gc_prov_content_array               constant  varchar2(50 char) := 'ARRAY';

  -- Standard Process Variables

  gc_prov_builtin_business_ref        constant  varchar2(50 char) := 'BUSINESS_REF';

  -- Standard Process Variable Suffixes

  gc_prov_suffix_task_id              constant  varchar2(50 char) := ':task_id';  -- no longer used AFTER 24.1 migration
  gc_prov_suffix_route                constant  varchar2(50 char) := ':route';  

  -- Task List Contexts

  gc_task_list_context_single         constant varchar2(30 char) := 'SINGLE_PROCESS';
  gc_task_list_context_my_tasks       constant varchar2(30 char) := 'MY_TASKS';

  -- Process Variable and Gateway Routing Variable Expression Types
  gc_apex_expression constant flow_types_pkg.t_bpmn_attribute_vc2 := 'conditionExpression';

  gc_expr_type_static                   constant flow_types_pkg.t_expr_type := 'static';
  gc_expr_type_proc_var                 constant flow_types_pkg.t_expr_type := 'processVariable';
  gc_expr_type_item                     constant flow_types_pkg.t_expr_type := 'item';
  gc_expr_type_array                    constant flow_types_pkg.t_expr_type := 'processVariableArray';
  gc_expr_type_list                     constant flow_types_pkg.t_expr_type := 'processVariableList';
  gc_expr_type_sql                      constant flow_types_pkg.t_expr_type := 'sqlQuerySingle';
  gc_expr_type_sql_delimited_list       constant flow_types_pkg.t_expr_type := 'sqlQueryList';
  gc_expr_type_sql_json_array           constant flow_types_pkg.t_expr_type := 'sqlQueryArray';
  gc_expr_type_json_path                constant flow_types_pkg.t_expr_type := 'jsonPath';
  gc_expr_type_plsql_function_body      constant flow_types_pkg.t_expr_type := 'plsqlFunctionBody';  -- vc2 typed functionbody (e.g., date returns vc2)
  gc_expr_type_plsql_expression         constant flow_types_pkg.t_expr_type := 'plsqlExpression';    -- vc2 typed expression  (e.g., date returns vc2)
  gc_expr_type_plsql_raw_function_body  constant flow_types_pkg.t_expr_type := 'plsqlRawFunctionBody';  -- raw functionbody  (e.g., date returns date)
  gc_expr_type_plsql_raw_expression     constant flow_types_pkg.t_expr_type := 'plsqlRawExpression';    -- raw expression  (e.g., date returns date)


  gc_date_value_type_date             constant flow_types_pkg.t_expr_type := 'date';
  gc_date_value_type_time_of_day      constant flow_types_pkg.t_expr_type := 'timeOfDay';
  gc_date_value_type_interval         constant flow_types_pkg.t_expr_type := 'interval';
  gc_date_value_type_oracle_scheduler constant flow_types_pkg.t_expr_type := 'oracleScheduler';

-- Process Variable Expression sets and CallActivity in-Out sets
  gc_expr_set_before_task             constant flow_types_pkg.t_expr_set := 'beforeTask';
  gc_expr_set_after_task              constant flow_types_pkg.t_expr_set := 'afterTask';
  gc_expr_set_before_split            constant flow_types_pkg.t_expr_set := 'beforeSplit';
  gc_expr_set_after_merge             constant flow_types_pkg.t_expr_set := 'afterMerge';
  gc_expr_set_before_event            constant flow_types_pkg.t_expr_set := 'beforeEvent';
  gc_expr_set_on_event                constant flow_types_pkg.t_expr_set := 'onEvent';
  gc_expr_set_in_variables            constant flow_types_pkg.t_expr_set := 'inVariables';
  gc_expr_set_out_variables           constant flow_types_pkg.t_expr_set := 'outVariables';

-- ASync Session Parameter Keys

  gc_async_parameter_username          constant flow_types_pkg.t_expr_set := 'username';
  gc_async_parameter_applicationId     constant flow_types_pkg.t_expr_set := 'applicationId';
  gc_async_parameter_pageId            constant flow_types_pkg.t_expr_set := 'pageId';

-- Runtime Logging Levels

  gc_logging_level_none                constant number := 0;
  gc_logging_level_abnormal_events     constant number := 1;
  gc_logging_level_major_events        constant number := 2;
  gc_logging_level_routine             constant number := 4;
  gc_logging_level_ai_explainability   constant number := 7;
  gc_logging_level_full                constant number := 8;

-- Config Parameter Keys

  gc_config_logging_level               constant varchar2(50 char) := 'logging_level';    -- used pre 25.1
  gc_config_logging_default_level       constant varchar2(50 char) := 'logging_default_level';  -- used from 25.1 
  gc_config_logging_hide_userid         constant varchar2(50 char) := 'logging_hide_userid';
  gc_config_logging_language            constant varchar2(50 char) := 'logging_language';
  gc_config_logging_retain_logs         constant varchar2(50 char) := 'logging_retain_logs_after_prcs_completion_days';
  gc_config_logging_archive_location    constant varchar2(50 char) := 'logging_archive_location';
  gc_config_logging_archive_enabled     constant varchar2(50 char) := 'logging_archive_instance_summaries';
  gc_config_logging_message_flow_recd   constant varchar2(50 char) := 'logging_received_message_flow';
  gc_config_logging_retain_msg_flow     constant varchar2(50 char) := 'logging_retain_message_flow_days';
  gc_config_logging_bpmn_enabled        constant varchar2(50 char) := 'logging_bpmn_enabled';
  gc_config_logging_bpmn_retain_days    constant varchar2(50 char) := 'logging_bpmn_retain_days';  
  gc_config_logging_bpmn_location       constant varchar2(50 char) := 'logging_bpmn_location';
  gc_config_engine_app_mode             constant varchar2(50 char) := 'engine_app_mode';
  gc_config_dup_step_prevention         constant varchar2(50 char) := 'duplicate_step_prevention';
  gc_config_completed_prcs_purging      constant varchar2(50 char) := 'completed_prcs_purging';
  gc_config_completed_prcs_purge_days   constant varchar2(50 char) := 'completed_prcs_purge_after_completion_days';
  gc_config_timer_max_cycles            constant varchar2(50 char) := 'timer_max_cycles';
  gc_config_default_workspace           constant varchar2(50 char) := 'default_workspace';
  gc_config_default_application         constant varchar2(50 char) := 'default_application';
  gc_config_default_pageid              constant varchar2(50 char) := 'default_pageid';
  gc_config_default_username            constant varchar2(50 char) := 'default_username';
  gc_config_default_apex_business_admin constant varchar2(50 char) := 'default_apex_business_admin';
  gc_config_default_email_sender        constant varchar2(50 char) := 'default_email_sender';
  gc_config_stats_retain_summary_daily  constant varchar2(50 char) := 'stats_retain_daily_summaries_days';
  gc_config_stats_retain_summary_month  constant varchar2(50 char) := 'stats_retain_monthly_summaries_months';
  gc_config_stats_retain_summary_qtr    constant varchar2(50 char) := 'stats_retain_quarterly_summaries_months';
  gc_config_license_edition             constant varchar2(50 char) := 'license_edition';
  gc_config_license_key                 constant varchar2(50 char) := 'license_key';
  gc_config_licensed_to                 constant varchar2(50 char) := 'licensed_to';
  gc_config_license_expiry_date         constant varchar2(50 char) := 'license_expiry_date';
  gc_config_monaco_editor_version       constant varchar2(50 char) := 'monaco_editor_version';


-- Config Parameter Valid Values (when not true / false or numeric)

  gc_config_logging_level_none               constant varchar2(2000 char) := 'none';        -- none
  gc_config_logging_level_standard           constant varchar2(2000 char) := 'standard';    -- instances and tasks
  gc_config_logging_level_secure             constant varchar2(2000 char) := 'secure';      -- standard + diagram changes
  gc_config_logging_level_full               constant varchar2(2000 char) := 'full';        -- secure + variable changes

  
  gc_config_engine_app_mode_dev              constant varchar2(2000 char) := 'development';
  gc_config_engine_app_mode_prod             constant varchar2(2000 char) := 'production';
  gc_config_dup_step_prevention_legacy       constant varchar2(2000 char) := 'legacy';      -- null step key allowed
  gc_config_dup_step_prevention_strict       constant varchar2(2000 char) := 'strict';      -- step key enforced
  gc_config_archive_destination_table        constant varchar2(2000 char) := 'TABLE';       -- To Database Table
  gc_config_archive_destination_oci_api      constant varchar2(2000 char) := 'OCI-API';     -- OCI using API Key
  gc_config_archive_destination_oci_preauth  constant varchar2(2000 char) := 'OCI-PREAUTH'; -- OCI using PreAuth
  gc_config_edition_community                constant varchar2(2000 char) := 'community';
  gc_config_edition_enterprise               constant varchar2(2000 char) := 'enterprise';

-- Config Parameter Default Values

  gc_config_default_logging_level               constant varchar2(2000 char) := gc_logging_level_major_events;
  gc_config_default_logging_hide_userid         constant varchar2(2000 char) := gc_vcbool_false;
  gc_config_default_logging_language            constant varchar2(2000 char) := 'en';
  gc_config_default_logging_archive_enabled     constant varchar2(2000 char) := gc_vcbool_false;
  gc_config_default_logging_recd_msg            constant varchar2(2000 char) := gc_vcbool_false;
  gc_config_default_logging_bpmn_enabled        constant varchar2(2000 char) := gc_vcbool_false;
  gc_config_default_engine_app_mode             constant varchar2(2000 char) := 'production';
  gc_config_default_dup_step_prevention         constant varchar2(2000 char) := 'legacy';
  gc_config_default_default_workspace           constant varchar2(2000 char) := 'FLOWS4APEX';
  gc_config_default_default_application         constant varchar2(2000 char) := '100';
  gc_config_default_default_pageID              constant varchar2(2000 char) := '1';
  gc_config_default_default_username            constant varchar2(2000 char) := 'FLOWS4APEX';
  gc_config_default_timer_max_cycles            constant varchar2(2000 char) := '1000';
  gc_config_default_log_retain_logs             constant varchar2(2000 char) := '60';
  gc_config_default_log_retain_msg_flow_logs    constant varchar2(2000 char) := '7';
  gc_config_default_stats_retain_summary_daily  constant varchar2(2000 char) := '180';
  gc_config_default_stats_retain_summary_month  constant varchar2(2000 char) := '9';
  gc_config_default_stats_retain_summary_qtr    constant varchar2(2000 char) := '36';
  gc_config_default_completed_prcs_purging      constant varchar2(2000 char) := gc_vcbool_false;

-- Staistics Period
  gc_stats_period_day                   constant varchar2(20 char) := 'DAY';
  gc_stats_period_month                 constant varchar2(20 char) := 'MONTH';
  gc_stats_period_quarter               constant varchar2(20 char) := 'QUARTER';

  gc_stats_outcome_success              constant varchar2(50 char) := 'SUCCESS';
  gc_stats_outcome_error                constant varchar2(50 char) := 'ERROR';

  gc_stats_operation_generate           constant varchar2(20 char) := 'GENERATE';
  gc_stats_operation_purge              constant varchar2(20 char) := 'PURGE';

-- MIME types

  gc_mime_type_bpmn                     constant varchar2(50 char) := 'application/bpmn-xml';
  gc_mime_type_json                     constant varchar2(50 char) := 'application/json';

  -- Default XML for new diagrams
  gc_default_xml constant varchar2(4000) := '<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" 
xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" id="Definitions_1wzb475" targetNamespace="http://bpmn.io/schema/b" 
exporter="Flows for APEX" exporterVersion="' || gc_version || '">
<bpmn:process id="Process_#RANDOM_PRCS_ID#" isExecutable="false" />
<bpmndi:BPMNDiagram id="BPMNDiagram_1">
<bpmndi:BPMNPlane id="BPMNPlane_1" bpmnElement="Process_#RANDOM_PRCS_ID#" />
</bpmndi:BPMNDiagram>
</bpmn:definitions>
';

end flow_constants_pkg;
/

create or replace package flow_proc_vars_int
  authid definer
as 
/* 
-- Flows for APEX - flow_proc_vars_int.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright Flowquest Consulting Limited. 2024
--
-- Created    12-Apr-2022  Richard Allen (Oracle)
-- Modified   11-Aug-2022  Moritz Klein (MT AG)
-- Modified   10-Jan-2024  Richard Allen (Flowquest Consulting Ltd)
--
*/

 /********************************************************************************
**
**        PROCESS VARIABLE SYSTEM (get / set / etc) 
**        FOR USE ONLY BY THE FLOW ENGINE (PRIVATE TO ENGINE)
**
********************************************************************************/ 
 type t_proc_var_value is record
 ( var_name     flow_process_variables.prov_var_name%type
 , var_type     flow_process_variables.prov_var_type%type
 , var_vc2      flow_process_variables.prov_var_vc2%type
 , var_num      flow_process_variables.prov_var_num%type
 , var_date     flow_process_variables.prov_var_date%type
 , var_clob     flow_process_variables.prov_var_clob%type
 , var_tstz     flow_process_variables.prov_var_tstz%type
 , var_json     flow_process_variables.prov_var_json%type
 ); 
 
procedure set_var
( pi_prcs_id      in flow_processes.prcs_id%type
, pi_scope        in flow_process_variables.prov_scope%type default 0
, pi_var_name     in flow_process_variables.prov_var_name%type
, pi_vc2_value    in flow_process_variables.prov_var_vc2%type
, pi_sbfl_id      in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set     in flow_object_expressions.expr_set%type default null
);

procedure set_var
( pi_prcs_id      in flow_processes.prcs_id%type
, pi_var_name     in flow_process_variables.prov_var_name%type
, pi_num_value    in flow_process_variables.prov_var_num%type
, pi_sbfl_id      in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set     in flow_object_expressions.expr_set%type default null
, pi_scope        in flow_process_variables.prov_scope%type default 0
);

procedure set_var
( pi_prcs_id      in flow_processes.prcs_id%type
, pi_var_name     in flow_process_variables.prov_var_name%type
, pi_date_value   in flow_process_variables.prov_var_date%type
, pi_sbfl_id      in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set     in flow_object_expressions.expr_set%type default null
, pi_scope        in flow_process_variables.prov_scope%type default 0
);

procedure set_var
( pi_prcs_id      in flow_processes.prcs_id%type
, pi_var_name     in flow_process_variables.prov_var_name%type
, pi_clob_value   in flow_process_variables.prov_var_clob%type
, pi_sbfl_id      in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set     in flow_object_expressions.expr_set%type default null
, pi_scope        in flow_process_variables.prov_scope%type default 0
);

procedure set_var
( pi_prcs_id      in flow_processes.prcs_id%type
, pi_var_name     in flow_process_variables.prov_var_name%type
, pi_tstz_value   in flow_process_variables.prov_var_tstz%type
, pi_sbfl_id      in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set     in flow_object_expressions.expr_set%type default null
, pi_scope        in flow_process_variables.prov_scope%type default 0
);

procedure set_var
( pi_prcs_id      in flow_processes.prcs_id%type
, pi_var_name     in flow_process_variables.prov_var_name%type
, pi_json_value   in flow_process_variables.prov_var_json%type
, pi_sbfl_id      in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set     in flow_object_expressions.expr_set%type default null
, pi_scope        in flow_process_variables.prov_scope%type default 0
);

procedure set_var
( pi_prcs_id      in flow_processes.prcs_id%type
, pi_var_name     in flow_process_variables.prov_var_name%type
, pi_json_element in sys.json_element_t
, pi_sbfl_id      in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set     in flow_object_expressions.expr_set%type default null
, pi_scope        in flow_process_variables.prov_scope%type default 0
);

procedure set_var
( pi_prcs_id      in flow_processes.prcs_id%type
, pi_var_value    in t_proc_var_value
, pi_sbfl_id      in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set     in flow_object_expressions.expr_set%type default null
, pi_scope        in flow_process_variables.prov_scope%type default 0
);
-- getters return

function get_var_vc2
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_scope              in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_vc2%type;

function get_var_num
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_scope              in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_num%type;

function get_var_date
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_scope              in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_date%type;

function get_var_clob
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_scope              in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_clob%type;

function get_var_tstz
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_scope              in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_tstz%type;

function get_var_json
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_scope              in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_json%type;

function get_var_json_element
( pi_prcs_id in flow_processes.prcs_id%type
, pi_var_name in flow_process_variables.prov_var_name%type
, pi_scope in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null in boolean default false
) return sys.json_element_t;

function get_var_value
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_scope              in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null  in boolean default false
) return t_proc_var_value;
  
function get_var_type
( pi_prcs_id            in flow_processes.prcs_id%type
, pi_var_name           in flow_process_variables.prov_var_name%type
, pi_scope              in flow_process_variables.prov_scope%type default 0
, pi_exception_on_null  in boolean default false
) return flow_process_variables.prov_var_type%type;

procedure delete_var
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_scope      in flow_process_variables.prov_scope%type default 0
);

/********************************************************************************
**
**        SPECIAL CASE / BUILT-IN PROCESS VARIABLES
**
********************************************************************************/ 

procedure set_business_ref
( pi_prcs_id      in flow_processes.prcs_id%type
, pi_vc2_value    in flow_process_variables.prov_var_vc2%type
, pi_scope        in flow_subflows.sbfl_scope%type default 0
, pi_sbfl_id      in flow_subflows.sbfl_id%type default null
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null 
, pi_expr_set     in flow_object_expressions.expr_set%type default null
);

function get_business_ref
( pi_prcs_id in flow_processes.prcs_id%type
, pi_scope   in flow_subflows.sbfl_scope%type default 0
)
return flow_process_variables.prov_var_vc2%type;


 /********************************************************************************
**
**        FOR FLOW_ENGINE USE
**
********************************************************************************/ 

function lock_var 
( pi_prcs_id    in flow_processes.prcs_id%type
, pi_var_name   in flow_process_variables.prov_var_name%type
, pi_scope      in flow_process_variables.prov_scope%type default 0
) return boolean;

procedure set_vars_from_json_object
( pi_prcs_id      in flow_processes.prcs_id%type
, pi_sbfl_id      in flow_subflows.sbfl_id%type default null
, pi_scope        in flow_subflows.sbfl_scope%type default 0
, pi_json         in sys.json_object_t
, pi_objt_bpmn_id in flow_objects.objt_bpmn_id%type default null
);
-- note  that if a json element is null, the process variable does not get created.

procedure delete_all_for_process
( pi_prcs_id in flow_processes.prcs_id%type
, pi_retain_builtins in boolean default false
);

procedure do_substitution
(
  pi_prcs_id  in flow_processes.prcs_id%type
, pi_sbfl_id  in flow_subflows.sbfl_id%type default null
, pi_scope    in flow_subflows.sbfl_scope%type
, pi_step_key in flow_subflows.sbfl_step_key%type default null
, pio_string  in out nocopy varchar2
);

procedure do_substitution
(
  pi_prcs_id  in flow_processes.prcs_id%type
, pi_sbfl_id  in flow_subflows.sbfl_id%type default null
, pi_scope    in flow_subflows.sbfl_scope%type
, pi_step_key in flow_subflows.sbfl_step_key%type default null
, pio_string  in out nocopy clob
);

function scope_is_valid
( pi_prcs_id in flow_processes.prcs_id%type
, pi_scope   in flow_subflows.sbfl_scope%type
) return boolean;

  /*procedure get_var_as_parameter
  (
    pi_prcs_id            in flow_process_variables.prov_prcs_id%type
  , pi_var_name           in flow_process_variables.prov_var_name%type
  , pi_scope              in flow_process_variables.prov_scope%type
  , pi_exception_on_null  in boolean default true
  , po_data_type         out apex_exec.t_data_type
  , po_value             out apex_exec.t_value
  );*/
  function get_var_as_parameter
  (
    pi_prcs_id            in flow_process_variables.prov_prcs_id%type
  , pi_var_name           in flow_process_variables.prov_var_name%type
  , pi_scope              in flow_process_variables.prov_scope%type
  , pi_exception_on_null  in boolean default true
  ) return apex_exec.t_parameter;

  function get_parameter_list
  (
    pi_expr           in  varchar2
  , pi_prcs_id        in  flow_processes.prcs_id%type
  , pi_sbfl_id        in  flow_subflows.sbfl_id%type
  , pi_scope          in  flow_subflows.sbfl_scope%type
  , pi_step_key       in  flow_subflows.sbfl_step_key%type default null
  , pi_state_params   in  apex_exec.t_parameters default apex_exec.c_empty_parameters
  ) return apex_exec.t_parameters;

  function get_var_as_vc2
  (
    pi_prcs_id           in flow_process_variables.prov_prcs_id%type
  , pi_var_name          in flow_process_variables.prov_var_name%type
  , pi_scope             in flow_process_variables.prov_scope%type
  , pi_exception_on_null in boolean default true
  ) return varchar2;

  function get_bind_list
  (
    pi_expr in clob
  , pi_prcs_id  in  flow_processes.prcs_id%type
  , pi_sbfl_id  in  flow_subflows.sbfl_id%type
  , pi_scope    in  flow_subflows.sbfl_scope%type
  , pi_step_key in  flow_subflows.sbfl_step_key%type default null
  ) return apex_plugin_util.t_bind_list;

  function get_vars_as_json_object
  ( pi_prcs_id   in flow_processes.prcs_id%type
  , pi_scope     in flow_subflows.sbfl_scope%type
  , pi_var_names in apex_t_varchar2
  ) return sys.json_object_t;

  function get_vars_as_json_object
  ( pi_prcs_id   in flow_processes.prcs_id%type
  , pi_scope     in flow_subflows.sbfl_scope%type
  , pi_var_list  in flow_types_pkg.t_bpmn_attribute_vc2
  ) return sys.json_object_t;

end flow_proc_vars_int;
/

create or replace package flow_adhoc_subprocesses
as
/* 
-- Flows for APEX Enterprise Edition - flow_adhoc_subprocesses.pks
--
-- (c) Copyright Flowquest Limited and/or its associates, 2025-2026.
--
-- Created    10-Nov-2025  Richard Allen (Flowquest)
--
*/

  procedure start_adhoc_SubProcess
    ( p_sbfl_info            in flow_subflows%rowtype
    , p_step_info            in flow_types_pkg.flow_step_info
    );

  procedure start_adhoc_activity
    ( p_process_id                  in flow_processes.prcs_id%type
    , p_parent_subflow_id           in flow_subflows.sbfl_id%type
    , p_objt_bpmn_id                in flow_objects.objt_bpmn_id%type
    , p_user_input_parameters       in clob default null
    , p_ai_decision_id              in flow_adhoc_subproc_ai_decisions.asad_id%type default null
    );

  procedure end_adhoc_activity
    ( p_sbfl_rec             in flow_subflows%rowtype
    );

  procedure complete_adhoc_SubProcess
    ( p_process_id           in flow_processes.prcs_id%type
    , p_subproc_sbfl_id      in flow_subflows.sbfl_id%type
    );

  function activity_start_condition_met_YN
    ( p_process_id                in flow_processes.prcs_id%type
    , p_activity_start_condition  in varchar2
    , p_scope                     in flow_subflows.sbfl_scope%type default 0
    )
    return varchar2;

  -- Manual AI control API
  procedure request_ai_decision
    ( p_process_id  in flow_processes.prcs_id%type
    , p_subflow_id  in flow_subflows.sbfl_id%type
    , p_step_key    in flow_subflows.sbfl_step_key%type
    , p_comment     in varchar2 default 'Manual UI Request'
    );

  -- Recommendation mode approval API
  procedure approve_ai_recommendation
    ( p_process_id       in flow_processes.prcs_id%type
    , p_subflow_id       in flow_subflows.sbfl_id%type
    , p_step_key         in flow_subflows.sbfl_step_key%type
    , p_asad_id          in flow_adhoc_subproc_ai_decisions.asad_id%type
    , p_activity_bpmn_id in flow_objects.objt_bpmn_id%type
    );

  procedure discard_ai_recommendation
    ( p_process_id       in flow_processes.prcs_id%type
    , p_subflow_id       in flow_subflows.sbfl_id%type
    , p_step_key         in flow_subflows.sbfl_step_key%type
    , p_asad_id          in flow_adhoc_subproc_ai_decisions.asad_id%type
    );

  -- AI scheduling information API
  procedure get_ai_schedule_info
    ( p_process_id           in flow_processes.prcs_id%type
    , p_subflow_id           in flow_subflows.sbfl_id%type
    , p_step_key             in flow_subflows.sbfl_step_key%type
    , p_next_check_time      out timestamp with time zone
    , p_check_reason         out varchar2
    );

  -- Process any autonomous or hybrid AI checks that are due for the process.
  procedure process_due_ai_checks
    ( p_process_id           in flow_processes.prcs_id%type
    );

  -- Demo/Production mode utilities
  function get_effective_timestamp
    ( p_prcs_id in flow_processes.prcs_id%type
    , p_offset_hours in number default 0
    )
    return timestamp with time zone;

end flow_adhoc_subprocesses;
/
create or replace package flow_adhoc_subprocesses_ai
as
/* 
-- Flows for APEX Enterprise Edition - flow_adhoc_subprocesses_ai.pks
--
-- (c) Copyright Flowquest Limited and/or its associates, 2025-2026.
--
-- Created    02-Apr-2026  GitHub Copilot
--
*/

  procedure request_ai_decision
    ( p_process_id  in flow_processes.prcs_id%type
    , p_subflow_id  in flow_subflows.sbfl_id%type
    , p_step_key    in flow_subflows.sbfl_step_key%type
    , p_comment     in varchar2 default 'Manual UI Request'
    );

  procedure get_ai_schedule_info
    ( p_process_id           in flow_processes.prcs_id%type
    , p_subflow_id           in flow_subflows.sbfl_id%type
    , p_step_key             in flow_subflows.sbfl_step_key%type
    , p_next_check_time      out timestamp with time zone
    , p_check_reason         out varchar2
    );

  procedure process_due_ai_checks
    ( p_process_id           in flow_processes.prcs_id%type
    );

  procedure invoke_ai_control
    ( p_ahsp_id              in flow_adhoc_subprocs.ahsp_id%type
    , p_trigger_type         in varchar2 default 'activity_completed'
    , p_scope                in flow_subflows.sbfl_scope%type default 0
    );

  -- Recommendation mode approval API
  procedure approve_ai_recommendation
    ( p_process_id       in flow_processes.prcs_id%type
    , p_subflow_id       in flow_subflows.sbfl_id%type
    , p_step_key         in flow_subflows.sbfl_step_key%type
    , p_asad_id          in flow_adhoc_subproc_ai_decisions.asad_id%type
    , p_activity_bpmn_id in flow_objects.objt_bpmn_id%type
    );

  procedure discard_ai_recommendation
    ( p_process_id       in flow_processes.prcs_id%type
    , p_subflow_id       in flow_subflows.sbfl_id%type
    , p_step_key         in flow_subflows.sbfl_step_key%type
    , p_asad_id          in flow_adhoc_subproc_ai_decisions.asad_id%type
    );

end flow_adhoc_subprocesses_ai;
/
create or replace package flow_adhoc_subprocesses_core
as
/* 
-- Flows for APEX Enterprise Edition - flow_adhoc_subprocesses_core.pks
--
-- (c) Copyright Flowquest Limited and/or its associates, 2025-2026.
--
-- Created    02-Apr-2026  GitHub Copilot
--
*/

  function adhoc_completion_condition_met
    ( p_process_id            in flow_processes.prcs_id%type
    , p_subproc_sbfl_id       in flow_subflows.sbfl_id%type
    , p_adhoc_subproc_bpmn_id in flow_objects.objt_bpmn_id%type
    , p_adhoc_subproc_dgrm_id in flow_subflows.sbfl_dgrm_id%type
    , p_scope                 in flow_subflows.sbfl_scope%type
    )
    return boolean;

  function get_adhoc_activity_run_count
    ( p_process_id           in flow_processes.prcs_id%type
    , p_parent_subflow_id    in flow_subflows.sbfl_id%type
    , p_parent_step_key      in flow_subflows.sbfl_step_key%type
    , p_objt_bpmn_id         in flow_objects.objt_bpmn_id%type
    , p_is_repeatable        in varchar2
    )
    return number;

  function activity_start_condition_met
    ( p_process_id            in flow_processes.prcs_id%type
    , p_start_condition       in varchar2
    , p_scope                 in flow_subflows.sbfl_scope%type
    )
    return boolean;

  function activity_start_condition_met_YN
    ( p_process_id                  in flow_processes.prcs_id%type
    , p_activity_start_condition    in varchar2
    , p_scope                       in flow_subflows.sbfl_scope%type
    )
    return varchar2;

  procedure start_starting_adhoc_activities
    ( p_sbfl_info     in flow_subflows%rowtype
    , p_step_info     in flow_types_pkg.flow_step_info
    );

end flow_adhoc_subprocesses_core;
/
create or replace package flow_adhoc_subprocesses_util
as
/* 
-- Flows for APEX Enterprise Edition - flow_adhoc_subprocesses_util.pks
--
-- (c) Copyright Flowquest Limited and/or its associates, 2025-2026.
--
-- Created    02-Apr-2026  GitHub Copilot
--
*/

  function get_new_adhoc_process_level
    return number;

  function get_adhoc_subprocess_task_list_visibility
    ( p_subproc_attributes   in flow_objects.objt_attributes%type
    )
    return varchar2;

  procedure extract_ahsp_configuration
    ( p_apex_extension       in sys.json_object_t
    , p_control             out varchar2
    , p_interval_minutes    out number
    , p_max_iterations      out number
    , p_task_visibility     out varchar2
    , p_turns_per_session   out number
    , p_max_total_turns     out number
    , p_ai_interface        out varchar2
    , p_ai_service          out varchar2
    , p_ai_provider         out varchar2
    , p_ai_model            out varchar2
    , p_subject_template    out flow_types_pkg.t_bpmn_attribute_vc2
    );

  function get_operating_mode
    ( p_prcs_id in flow_processes.prcs_id%type
    )
    return varchar2;

  function get_effective_timestamp
    ( p_prcs_id in flow_processes.prcs_id%type
    , p_offset_hours in number default 0
    )
    return timestamp with time zone;

end flow_adhoc_subprocesses_util;
/

create or replace package flow_admin_api
   authid definer as
 /* Flows for APEX - flow_admin_api.pks
--
-- (c) Copyright Oracle Corporation and / or its affiliates, 2023.
--
-- Created    11-Feb-2023   Richard Allen, Oracle
*/

/**
FLOWS FOR APEX ADMIN API
=========================

The `flow_admin_api` package gives you access to the Flows for APEX engine admin procedures, and allows you to perform the following from the PL/SQL API:
-  Maintenance, Archiving and Purging of the Flows for APEX log files
-  Maintenance, Archiving, and Purging of the Flows for APEX performance statistics all_summaries
-  Maintenance of Flows for APEX instance configuration parameters
-  Release of Diagrams (useful when introducing a new model into a production system).

**/
-- Log File Functions


  function instance_summary
  ( p_process_id            in flow_processes.prcs_id%type
  ) return clob;
/**
Function instance_summary
This function returns a JSON summary of the process instance execution, including all the steps, gateways, and subflows that have been executed.
Contents of the instance summary depend on the level of logging enabled for the process instance.
Contents can include:
- Process instance details
- Details of process models and versions used, including for any Call Activity calls
- Details of all steps executed, including the step type, step name, and step status  
- Details of all gateways executed, including the gateway type, gateway name, and gateway status  
- Details of all subflows executed, including the subflow name, subflow status, and subflow steps
- Details of all process variables set during the process instance execution.

Available in Flows for APEX Community Edition and Flows for APEX Enterprise Edition.
**/
  procedure archive_completed_instances
  ( p_completed_before      in date default trunc(sysdate)
  );
/**
Procedure archive_completed_instances
This procedure archives all completed process instances that were completed before the specified date.
The procedure moves the process instance data from the live tables to the archive location specified in the configuration data
Archive location can be a database table or to OCI Object Storage.  See documentation on configuring the archive location.

Available in Flows for APEX Community Edition and Flows for APEX Enterprise Edition.
**/
  procedure purge_instance_logs
  ( p_retention_period_days  in number default null
  );
/**
Procedure purge_instance_logs
This procedure purges the process instance log records for instances which completed  before the the specified retention period.

Available in Flows for APEX Community Edition and Flows for APEX Enterprise Edition.
**/
-- Performance Summary Functions

  procedure run_daily_stats;
/**
Procedure run_daily_stats
This procedure runs the daily statistics summarization process.  It is typically run as a scheduled job.
Running the daily statistics summarization process creates daily summary records for all process instances that completed the previous day. 
If the daily statistics summarization process was not run for several days, running it will create daily summaries for each day since it was last run.

Available in Flows for APEX Community Edition and Flows for APEX Enterprise Edition.
**/
  procedure purge_statistics;
/**
Procedure purge_statistics
This procedure purges the performance statistics summary records that are older than the configured retention period.
Statistics summary records are created by the daily statistics summarization process.
Statistics retention periods are configured in the configuration data.

Available in Flows for APEX Community Edition and Flows for APEX Enterprise Edition.
**/
-- set configuration parameters

  procedure set_config_value
  ( p_config_key        in flow_configuration.cfig_key%type,
    p_value             in flow_configuration.cfig_value%type,
    p_update_if_set     in boolean default true
  );
/**
Procedure set_config_value
This procedure sets a configuration parameter value in the Flows for APEX configuration data.
If the configuration parameter does not exist, it is created.
If the configuration parameter exists and the p_update_if_set parameter is true, the value is updated.

Available in Flows for APEX Community Edition and Flows for APEX Enterprise Edition.
**/
  function get_config_value
  ( p_config_key        in flow_configuration.cfig_key%type
  , p_default_value     in flow_configuration.cfig_value%type
  ) return flow_configuration.cfig_value%type;
/**
Function get_config_value
This function returns the value of a configuration parameter from the Flows for APEX configuration data.
If the configuration parameter does not exist, the  value in p_default_value is returned.

Available in Flows for APEX Community Edition and Flows for APEX Enterprise Edition.
**/
-- release a diagram

  procedure release_diagram
  ( pi_dgrm_name    in flow_diagrams.dgrm_name%type,
    pi_dgrm_version in flow_diagrams.dgrm_version%type default '0'
  );
/**
Procedure release_diagram
This procedure releases a diagram, making it available for use in new process instances.
The procedure sets the diagram status to 'released`.
If a version of this diagram already exists in 'released' status, the previous version is set to 'deprecated'.

This procedure is useful for deploying new diagrams into a production environment in a scripted manner.  You can install the 
new diagram into the production environment having exported it in SQL format, then release it when you are ready to start using it.

Available in Flows for APEX Community Edition and Flows for APEX Enterprise Edition.
**/
-- suspend process instance (requires EE)

  procedure suspend_process
  ( p_process_id    in flow_processes.prcs_id%type
  , p_comment       in flow_instance_event_log.lgpr_comment%type default null
  );
/**
Procedure suspend_process
This procedure suspends a process instance.
The process instance is paused and no further steps are executed until the process instance is resumed.
The process instance can be resumed using the `resume_process` procedure.
While suspended, an administrator can 'fix' a process instance that has encountered an error, or make changes to the process instance data.

Available in Flows for APEX Enterprise Edition.
**/
-- resume process instance (requires EE)

  procedure resume_process
  ( p_process_id    in flow_processes.prcs_id%type
  , p_comment       in flow_instance_event_log.lgpr_comment%type default null
  );
/**
Procedure resume_process
This procedure resumes a process instance that has been suspended.
On resuming the process, and changes that were made to the prrocess instance execution are applied
before the process instance continues to execute.

Available in Flows for APEX Enterprise Edition.
**/
-- delete a running subflow (requires EE)

  procedure mark_subflow_for_deletion
  ( p_process_id    in flow_processes.prcs_id%type
  , p_subflow_id    in flow_subflows.sbfl_id%type
  , p_comment       in flow_instance_event_log.lgpr_comment%type default null
  );
/**
Procedure mark_subflow_for_deletion
This procedure marks a suspended subflow for deletion, as part of the process rewind feature.
The subflow is deleted when the parent process instance is next resumed.  

Available in Flows for APEX Enterprise Edition.
**/
  procedure return_to_prior_gateway
  (
    p_process_id  in flow_processes.prcs_id%type
  , p_subflow_id  in flow_subflows.sbfl_id%type
  , p_comment     in flow_instance_event_log.lgpr_comment%type default null
  );
/**
Procedure return_to_prior_gateway
This procedure steps a suspended subflow backwards to the immediately previous gateway.
This can be used to return a suspended subflow back to the immediately previous gateway.
This can be performed multiple times to rewind back to the previous gateway, then rewind back to the next previous gateway.

Available in Flows for APEX Enterprise Edition.
**/
  procedure return_to_prior_step
  (
    p_process_id  in flow_processes.prcs_id%type
  , p_subflow_id  in flow_subflows.sbfl_id%type
  , p_new_step    in flow_objects.objt_bpmn_id%type
  , p_comment     in flow_instance_event_log.lgpr_comment%type default null
  );

/**
Procedure return_to_prior_step
This procedure rewinds a suspended subflow backwards to a specified prior step.
This can be used to return a suspended subflow back to a specified prior step.  The specified prior step can be any earlier step, as long as this does not rewind through a gateway, intermediate event, or subprocess / call activity boundary.

Available in Flows for APEX Enterprise Edition.
**/
  procedure return_to_last_step
  (
    p_process_id  in flow_processes.prcs_id%type
  , p_subflow_id  in flow_subflows.sbfl_id%type
  , p_comment     in flow_instance_event_log.lgpr_comment%type default null
  );
/**
Procedure return_to_last_step
This procedure rewinds a suspended subflow backwards to the immediately previous step.
This is ONLY available for a subflow that is 'waiting at gateway'.  It can only be used one single step back.
If the subflow is not at a gateway, or is at the start of the subflow, the procedure will raise an exception.

Available in Flows for APEX Enterprise Edition.
**/
  procedure rewind_from_subprocess
  ( p_process_id    in flow_processes.prcs_id%type
  , p_subflow_id    in flow_subflows.sbfl_id%type
  , p_comment       in flow_instance_event_log.lgpr_comment%type default null
  );
/**
Procedure rewind_from_subprocess
This procedure rewinds a suspended subflow that is at the top level inside a subprocess backwards to the subprocess object in its calling process.
This can be performed multiple times to rewind back to the previous subprocess, then rewind back to the next previous subprocess.

Available in Flows for APEX Enterprise Edition.
**/
  procedure rewind_from_call_activity
  ( p_process_id    in flow_processes.prcs_id%type
  , p_subflow_id    in flow_subflows.sbfl_id%type
  , p_comment       in flow_instance_event_log.lgpr_comment%type default null
  );
/**
Procedure rewind_from_call_activity
This procedure rewinds a suspended subflow that is at the top level inside a call activity backwards to the call activity object in its calling process.
This can be performed multiple times to rewind back to the previous call activity, then rewind back to the next previous call activity.

Available in Flows for APEX Enterprise Edition.
**/
  procedure rewind_to_matched_throwing_link_event
  ( p_process_id    in flow_processes.prcs_id%type
  , p_subflow_id    in flow_subflows.sbfl_id%type
  , p_comment       in flow_instance_event_log.lgpr_comment%type default null
  );
/**
Procedure rewind_to_matched_throwing_link_event
This procedure rewinds a suspended subflow that is at a catching link event backwards to the matching throwing link event in the same process.

Available in Flows for APEX Enterprise Edition.
**/
  procedure flow_force_next_step
  ( p_process_id                   in flow_processes.prcs_id%type
  , p_subflow_id                   in flow_subflows.sbfl_id%type
  , p_step_key                     in flow_subflows.sbfl_step_key%type
  , p_comment                      in flow_instance_event_log.lgpr_comment%type default null
  );
/**
Procedure flow_force_next_step
This procedure forces a  subflow in error state to step forward to the next step, ignoring the current errored step.CURSOR
This can be used to 'skip' a step that is in error state, for example a script task that has a coding error or a failed reminder sendmail that you know is not important.
The process instance does **not** need to be suspended to use this procedure.

Available in Flows for APEX Enterprise Edition.
**/

  procedure set_process_logging_level
  ( p_process_id        in flow_processes.prcs_id%type
  , p_logging_level     in flow_processes.prcs_logging_level%type
  );
/**
Procedure set_process_logging_level
This procedure sets the logging level for a running process instance.
The logging level determines the amount of logging that is performed for the process instance.
Valid logging levels are:
  - none - no logging is performed
  - abnormal events - only logging of abnormal events (errors, warnings)
  - major events - logging of major events (step completions, gateway decisions)
  - routine - logging of all events except full variable values
  - full - full / debug logging of all events including full variable values
Available in Flows for APEX Community and Enterprise Edition.
**/

  function test_ai_connection
  ( p_ai_interface   in varchar2
  , p_ai_service     in varchar2 default null
  , p_ai_provider    in varchar2 default null
  , p_ai_model       in varchar2 default null
  , p_prompt         in clob default 'Hello AI World'
  ) return clob;
/**
Function test_ai_connection
This function executes a lightweight AI connectivity/configuration smoke test for an admin-supplied interface and model configuration.
The function is intended for design-time/admin validation (for example, from modeler property panel actions), and returns a JSON result payload.

Available in Flows for APEX Enterprise Edition.
**/

end flow_admin_api;
/

create or replace package flow_admin_api_ee
  authid definer
as
/* 
-- Flows for APEX Enterprise Edition - flow_admin_api_ee.pks
--
-- (c) Copyright Flowquest Limited and/or its associates, 2026.
--
-- Created    12-Apr-2026  GitHub Copilot
--
*/

  function test_ai_connection
  ( p_ai_interface   in varchar2
  , p_ai_service     in varchar2 default null
  , p_ai_provider    in varchar2 default null
  , p_ai_model       in varchar2 default null
  , p_prompt         in clob default 'Hello AI World'
  ) return clob;

end flow_admin_api_ee;
/


create or replace package flow_ai_prompt_ee as
/* Flows for APEX Enterprise Edition Message Flow - file flow_ai_prompt_ee.pks

(c) Copyright, Flowquest Limited.  All Rights Reserved.  2024
Package Body released under Flows for APEX Enterprise Edition licence.

    10 Oct 2024   Created    Richard Allen (Flowquest)
*/

  function get_quick_actions
    return clob;

  function get_system_prompt
    return varchar2;

  function get_AI_message
  ( p_prompt_key    flow_ai_prompts.aipr_prompt_key%type
  ) return varchar2;

end flow_ai_prompt_ee;
/

create or replace package flow_apex_session 
  authid current_user
-- accessible by ( flow_timers_pkg, flow_engine )
as

  procedure set_async_proc_vars
  ( p_process_id         in flow_processes.prcs_id%type
  , p_subflow_id         in flow_subflows.sbfl_id%type
  );

  function create_async_session
  ( p_process_id         in flow_processes.prcs_id%type
  , p_subflow_id         in flow_subflows.sbfl_id%type
  ) return number;

 function create_api_session
  ( p_dgrm_id            in flow_diagrams.dgrm_id%type default null
  , p_prcs_id            in flow_processes.prcs_id%type default null
  , p_process_bpmn_id    in flow_objects.objt_bpmn_id%type default null
  ) return number;

 function create_api_session
  ( p_process_id         in flow_processes.prcs_id%type default null
  ) return number;

  function create_api_session
  ( p_subflow_id         in flow_subflows.sbfl_id%type
  ) return number;

  function create_api_session
  ( p_function          in varchar2
  ) return number;

  procedure delete_session
  ( p_session_id         in number);

end flow_apex_session;
/

create or replace package flow_api_pkg
   authid definer as
 /* Flows for APEX - flow_api_pkg.pks
--
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright MT AG. 2020-22
--
-- Created    20-Jun-2020   Moritz Klein, MT AG 
-- Modified   01-May-2022   Richard Allen, Oracle
*/
 /**
FLOWS FOR APEX ENGINE API
=========================

Types
=====

Type flows_api_pkg.task_list_item.

**/

type t_task_list_item is record 
   ( manager                 varchar2( 20)
   , app_id                  number
   , task_id                 number
   , task_def_id             number
   , task_def_name           varchar2( 255)
   , task_def_static_id      varchar2( 255)
   , subject                 varchar2(1000)
   , task_type               varchar2(  32)
   , details_app_id          number
   , details_app_name        varchar2( 255)
   , details_link_target     varchar2(4000)
   , due_on                  timestamp with time zone
   , due_in_hours            number
   , due_in                  varchar2( 255)
   , due_code                varchar2(  32)
   , priority                number(1)
   , priority_level          varchar2( 255)
   , initiator               varchar2( 255)
   , initiator_lower         varchar2( 255)
   , initiator_can_complete  varchar2(   1)
   , actual_owner            varchar2( 255)
   , actual_owner_lower      varchar2( 255)
   , potential_owners        varchar2(4000)
   , potential_groups        varchar2(4000)
   , excluded_owners         varchar2(4000)
   , state_code              varchar2(  32)
   , state                   varchar2( 255)
   , is_completed            varchar2(   1)
   , outcome_code            varchar2(  32)
   , outcome                 varchar2( 255)
   , badge_css_classes       varchar2( 255)
   , badge_text              varchar2( 255)
   , created_ago_hours       number
   , created_ago             varchar2( 255)
   , created_by              varchar2( 255)
   , created_on              timestamp with time zone
   , last_updated_by         varchar2( 255)
   , last_updated_on         timestamp with time zone
   , process_id              number
   , subflow_id              number
   , step_key                varchar2(20)
   , current_obj             varchar2(50)
);

 type t_task_list_items is table of t_task_list_item;

/**
package
=======

The `flow_api_pkg` package gives you access to the Flows for APEX engine, and allows you to perform:
-  Flow Instance Operations, allowing you to Create, Start, Reset, Terminate and Delete a Process Instance.
-  Flow Step Operations, allowing you to Complete, Reserve, Release, or signal Starting a Process Step.

Flow Instance Operations:
-------------------------

These API functions allow you to control a process instance, i.e., one operation of the process defined in its process model / process diagram.  These commands allow you to:
- Create a process instance
- Start an instance
- Terminate an instance (stop all processing of an instance)
- Reset an instance back to its newly created state
- Delete an instance
- Set the Instance priority
- Set the Instance Due On timestamp.

Flow Step Operations:
---------------------

These API functions allow you to control individual steps in a process instance.  These commands allow you to:
- Complete a Step, and move to the next process step
- Reserve a Step 
- Release a reserved step
- record that you are Starting work on a Step
- Reschedule a step that is waiting on a timer

Application Helper Functions:
-----------------------------

These API functions are provided as Application Helper functions from the Flows for APEX API.   these commands allow you to:
- get the URL of the current userTask
- get an engine Error Message in a supported language
- return the result of an APEX Approval task to its Flows for APEX process instance upon completion

**/
   function flow_create (
      pi_dgrm_name in flow_diagrams.dgrm_name%type -- Name of the model to instanciate
,
      pi_dgrm_version in flow_diagrams.dgrm_version%type default null -- Version of the model to instanciate (optional)
,
      pi_prcs_name in flow_processes.prcs_name%type default null -- Name of the process instance to create
,
      pi_logging_level in flow_processes.prcs_logging_level%type default null -- Logging level for the process instance
,
      pi_auto_commit in boolean default true -- automatically commit the process creation (default is true)
   ) return flow_processes.prcs_id%type;
 /**
Function flow_create - Signature 1
This function creates a new process instance based on a diagram name and version (process specification)
If the version is not specified,
  first lookup is to use dgrm_status = 'released'
  second lookup is to use dgrm_version = '0' and dgrm_status = 'draft'
If nothing is found based on above rules an exception will be raised.  For accuracy, it is recommended that you specify a version or use the form of flow_create specifying dgrm_id directly.

The process instance is created with a logging level  that is the higher of the logging level of the diagram and the logging level specified in the call.  If the logging level is not specified, the logging level of the diagram is used.

This function returns the Process ID of the newly created process.

EXAMPLE

This example will create a new process instance called “My Instance Name” based on the model “My Model” in version “0”.

```sql
declare
   l_prcs_id flow_processes.prcs_id%type;
begin
   l_prcs_id := flow_api_pkg.flow_create(
        pi_dgrm_name    => 'My Model'
      , pi_dgrm_version => '0'
      , pi_prcs_name    => 'My Instance Name'
   );
end;
```
**/
   function flow_create (
      pi_dgrm_id in flow_diagrams.dgrm_id%type -- ID of the model to instanciate
,
      pi_prcs_name in flow_processes.prcs_name%type default null -- Name of the process instance to create
,
      pi_logging_level in flow_processes.prcs_logging_level%type default null -- Logging level for the process instance
,
      pi_auto_commit in boolean default true -- automatically commit the process creation (default is true)
   ) return flow_processes.prcs_id%type;
 /**
Function flow_create - Signature 2
This function creates a new process instance based on a diagram id (process specification) and returns the Process ID of the newly created process

The process instance is created with a logging level  that is the higher of the logging level of the diagram and the logging level specified in the call.  If the logging level is not specified, the logging level of the diagram is used.

EXAMPLE

This example will create a new process instance called “My Instance Name” based on the model ID 1.

```sql
declare
   l_prcs_id flow_processes.prcs_id%type;
begin
   l_prcs_id := flow_api_pkg.flow_create (
        pi_dgrm_id    => 1
      , pi_prcs_name    => 'My Instance Name'
   );
end;
```
**/
   procedure flow_create (
      pi_dgrm_name in flow_diagrams.dgrm_name%type -- Name of the model to instanciate
,
      pi_dgrm_version in flow_diagrams.dgrm_version%type default null -- Version of the model to instanciate (optional)
,
      pi_prcs_name in flow_processes.prcs_name%type default null -- Name of the process instance to create
,
      pi_logging_level in flow_processes.prcs_logging_level%type default null -- Logging level for the process instance
,
      pi_auto_commit in boolean default true -- automatically commit the process creation (default is true)
   );
 /**
Procedure flow_create - Signature 1
Creates a new process instance based on a diagram name and version (process specification).

If the version is not specified:

  - first lookup is to use dgrm_status = ‘released’
  - second lookup is to use dgrm_version = ‘0’ and dgrm_status = ‘draft’

If nothing is found based on above rules an exception will be raised. For accuracy, it’s recommended that you specify a version or use the form of flow_create specifying dgrm_id directly.

The process instance is created with a logging level  that is the higher of the logging level of the diagram and the logging level specified in the call.  If the logging level is not specified, the logging level of the diagram is used.

EXAMPLE

This example will create a new process instance called “My Instance Name” based on the model “My Model” in version “0”.  Logging level will be set to 4.

```sql
begin
   flow_api_pkg.flow_create(
        pi_dgrm_name    => 'My Model'
      , pi_dgrm_version => '0'
      , pi_prcs_name    => 'My Instance Name'
      , pi_logging_level => 4 
   );
end;
```
**/
   procedure flow_create (
      pi_dgrm_id in flow_diagrams.dgrm_id%type -- ID of the model to instanciate
,
      pi_prcs_name in flow_processes.prcs_name%type default null -- Name of the process instance to create
,
      pi_logging_level in flow_processes.prcs_logging_level%type default null -- Logging level for the process instance
,
      pi_auto_commit in boolean default true -- automatically commit the process creation (default is true)
   );
 /**
Procedure flow_create - Signature 2

This procedure creates a new process instance based on a diagram id and version (process specification)

The process instance is created with a logging level  that is the higher of the logging level of the diagram and the logging level specified in the call.  If the logging level is not specified, the logging level of the diagram is used.

EXAMPLE

This example will create a new process instance called “My Instance Name” based on the model ID 1, and with full logging.

```sql
begin
   flow_api_pkg.flow_create(
         pi_dgrm_id      => 1
      , pi_prcs_name     => 'My Instance Name'
      , pi_logging_level => 8
   );
end;
```
**/
   procedure flow_start (
      p_process_id in flow_processes.prcs_id%type -- Process ID to start
   );
 /**
Procedure flow_start

This procedure is use to start a process that was previously created by flow_create. It will will find the none Start event in the Flow diagram, and step the instance forward from the Start event.


EXAMPLE

This example will create a new process instance called “My Instance Name” based on the model “My Model” in version “0” and start it.

```sql
declare
   l_prcs_id flow_processes.prcs_id%type;
begin
   l_prcs_id := flow_api_pkg.flow_create(
        pi_dgrm_name    => 'My Model'
      , pi_dgrm_version => '0'
      , pi_prcs_name    => 'My Instance Name'
   );

   flow_api_pkg.flow_start(
      p_process_id => l_prcs_id
   );
end;
```
**/
   procedure flow_reset (
      p_process_id in flow_processes.prcs_id%type -- Process ID to reset
,
      p_comment in flow_instance_event_log.lgpr_comment%type default null -- Optional comment to be added to the instance event logs
   );
 /**
Procedure flow_reset
This procedure is used, typically during model development and testing only, to reset an existing Instance to the state it would be at after it was created, but not yet started. 
All Process Variables, except built-ins, are deleted. **This is not meant for use in Production Systems.**

EXAMPLE

This example will reset the process instance that have the ID 1.

```sql
begin
   flow_api_pkg.flow_reset(
        p_process_id   => 1
      , p_comment      => 'Reset Process Instance using the PL/SQL API'
   );
end;
```
**/
   procedure flow_terminate (
      p_process_id in flow_processes.prcs_id%type -- Process ID to terminate
,
      p_comment in flow_instance_event_log.lgpr_comment%type default null -- Optional comment to be added to the instance event logs
   );
 /**
Procedure flow_terminate
This procedure is used, typically by an administrator, to permanently stop processing of the Instance (which will be lefty in a status of terminated).

EXAMPLE

This example will terminate the process instance that have the ID 1.

```sql
begin
   flow_api_pkg.flow_terminate(
        p_process_id    => 1
      , p_comment => 'Process Instance Terminated using the PL/SQL API'
   );
end;
```
**/
   procedure flow_delete (
      p_process_id in flow_processes.prcs_id%type -- Process ID to delete
,
      p_comment in flow_instance_event_log.lgpr_comment%type default null -- Optional comment to be added to the instance event logs
   );
 /**
Procedure flow_delete
This procedure is used to remove an Instance from the system. All instances, subflows, and variables are deleted from the operational system. 
If event logging was enabled while the process was running, records in the event logs are maintained for auditting purposes.

EXAMPLE

This example will delete the process instance that have the ID 1.

```sql
begin
   flow_api_pkg.flow_delete(
        p_process_id => 1
      , p_comment    => 'Delete Process Instance using the PL/SQL API'
   );
end;
```
**/
   procedure flow_set_priority (
      p_process_id in flow_processes.prcs_id%type       -- Process ID to update,
,
      p_priority   in flow_processes.prcs_priority%type -- New Instance Priority ( values 1 (highest) to 5 (lowest).)
   );
 /**
Procedure flow_set_priority.
This procedure is used to update the priority of a process instance.  The initial process priority will be set from the process diagram definition, 
but this procedure can be used to reset the priority while the instance is running.  Values from 1 (highest priority) to 5 (lowest priority)

EXAMPLE

This example will update the process instance priority to 1 (most urgent) for process instance 345.

```sql
begin
   flow_api_pkg.flow_reset(
        p_process_id => 345
      , p_priority   => 1
   );
end;
```
**/
   procedure flow_set_due_on (
      p_process_id in flow_processes.prcs_id%type     -- Process ID to update
,
      p_due_on     in flow_processes.prcs_due_on%type -- New Instance Due On timestamp
   );
 /**
Procedure flow_set_due_on
This procedure is used to update the Due On timestamp of a process instance.  The initial process Due On date (actually a timestamp with time zone) will be set from the process diagram definition, 
but this procedure can be used to reset the Due On while the instance is running. Due On date values should be a Timestamp with Time Zone.

EXAMPLE

This example will update the process instance due_on timestamp to 31 Dec 2027 at 14:30 GMT for process instance 345.

```sql
begin
   flow_api_pkg.flow_reset(
        p_process_id => 345
      , p_due_on     => to_timestamp_tz ( '31-DEC-2027 14:30:00 GMT', 'DD-MON-YYYY HH24:MI:SS TZR')
   );
end;
```
**/
   procedure flow_start_step (
      p_process_id in flow_processes.prcs_id%type -- Process ID
,
      p_subflow_id in flow_subflows.sbfl_id%type -- Subflow ID
,
      p_step_key in flow_subflows.sbfl_step_key%type default null -- Step Key
   );
 /**
Procedure flow_start_step
This procedure is an optional command that can be used in applications to signal that a user is about to start working on a task. 
This is only used to differentiate ‘waiting’ time from ‘processing’ time in system logs to aid process management and statistics. 
A ‘good-practice’ app would issue this call when work is about to start on a task, for example, from a page loading process.

Use this in conjunction with `flow_pause_step` to indicate that the work is paused on a task.

flow_start_step requires event logging to be  running at the 'detailed` level or higher to be effective.

EXAMPLE

This example will use this procedure to indicate that the work is started for the task that have the subflow ID 3 in the process ID 1.

```sql
begin
   flow_api_pkg.flow_start_step(
        p_process_id => 1
      , p_subflow_id => 3 
      , p_step_key   => 'NqOiEHUbAF'
   );
end;
```
**/
   procedure flow_start_adhoc_activity (
      p_process_id in flow_processes.prcs_id%type -- Process ID
,
      p_subflow_id in flow_subflows.sbfl_id%type -- Subflow ID
,
      p_activity_bpmn_id in flow_objects.objt_bpmn_id%type -- BPMN ID of the activity to start
,
      p_user_input_parameters in clob default null -- User input parameters as JSON. Will be combined with process variables and static values.
   ); 
   /**
Procedure flow_start_adhoc_activity
This procedure is used to start an ad-hoc activity within an adhoc sub process.

EXAMPLE

This example will start an ad-hoc activity with BPMN ID 'MyAdHocActivity' in process instance 345, passing in 
2 parameters 'param1' and 'param2' with values 'value1' and 'value2' respectively.

```sql
begin
   flow_api_pkg.flow_start_adhoc_activity(
        p_process_id            => 345
      , p_subflow_id            => 3
      , p_activity_bpmn_id      => 'MyAdHocActivity'
      , p_user_input_parameters => '{"param1":"value1","param2":"value2"}'
   );
end;
```
**/
   procedure flow_pause_step (
      p_process_id in flow_processes.prcs_id%type -- Process ID
,
      p_subflow_id in flow_subflows.sbfl_id%type -- Subflow ID
,
      p_step_key in flow_subflows.sbfl_step_key%type default null -- Step Key
   );
 /**
Procedure flow_pause_step
This procedure is an optional command that can be used in conjunction with flow_start_step in applications to signal that a user has paused working on a task. 
This is only used to differentiate ‘waiting’ time from ‘processing’ time in system logs to aid process management and statistics. 
A ‘good-practice’ app would issue this call when work on a task is saved but the workflow task is not completed, for example, from a page save process that did not include a 'flow_complete_step'.

If flow_start_step has not been called, this procedure will have no effect.

'flow_pause_step' requires event logging to be running at the `detailed` level or higher to be effective.

EXAMPLE

This example will use this procedure to indicate that the work has paused on the task that have the subflow ID 3 in the process ID 1.

```sql
begin
   flow_api_pkg.flow_pause_step(
        p_process_id => 1
      , p_subflow_id => 3 
      , p_step_key   => 'NqOiEHUbAF'
   );
end;
```
**/
   procedure flow_reserve_step (
      p_process_id in flow_processes.prcs_id%type -- Process ID
,
      p_subflow_id in flow_subflows.sbfl_id%type -- Subflow ID
,
      p_step_key in flow_subflows.sbfl_step_key%type default null -- Step Key
,
      p_reservation in flow_subflows.sbfl_reservation%type -- Value of the reservation, typically the username
   );
 /**
Procedure flow_reserve_step
This procedure is used to signal to other users that a user is going to handle this task (see the documentation on reservations).

EXAMPLE

This example will reserve the step in process ID 1 and subflow ID 3 for the current user.

```sql
begin
   flow_api_pkg.flow_reserve_step(
        p_process_id  => 1
      , p_subflow_id  => 3 
      , p_step_key    => 'NqOiEHUbAF'
      , p_reservation => :APP_USER
   );
end;
```
**/
   procedure flow_release_step (
      p_process_id in flow_processes.prcs_id%type -- Process ID
,
      p_subflow_id in flow_subflows.sbfl_id%type -- Subflow ID
,
      p_step_key in flow_subflows.sbfl_step_key%type default null -- Step Key
   );
 /**
Procedure flow_release_step
This procedure is used to remove a reservation (see the documentation on reservations).

EXAMPLE

This example will release the reservation for a step in process ID 1 and subflow ID 3 for the current user.

```sql
begin
   flow_api_pkg.flow_release_step(
        p_process_id => 1
      , p_subflow_id => 3 
      , p_step_key   => 'NqOiEHUbAF'
   );
end;
```
**/
   procedure flow_complete_step (
      p_process_id in flow_processes.prcs_id%type -- Process ID
,
      p_subflow_id in flow_subflows.sbfl_id%type -- Subflow ID
,
      p_step_key in flow_subflows.sbfl_step_key%type default null -- Step Key
   );
 /**
Procedure flow_complete_step
This procedure is used to tell the flow engine that the current step is complete, and to move the instance forward to the next step.

EXAMPLE

This example will complete a step in process ID 1 and subflow ID 3 for the current user.

```sql
begin
   flow_api_pkg.flow_complete_step(
        p_process_id  => 1
      , p_subflow_id  => 3 
      , p_step_key    => 'NqOiEHUbAF'
   );
end;
```
**/
   procedure flow_restart_step (
      p_process_id in flow_processes.prcs_id%type -- Process ID
,
      p_subflow_id in flow_subflows.sbfl_id%type -- Subflow ID
,
      p_step_key in flow_subflows.sbfl_step_key%type default null -- Step Key
,
      p_comment in flow_instance_event_log.lgpr_comment%type default null -- Optional comment to be added to the instance event logs
   );
 /** Procedure flow_restart_step
This procedure is designed to be called by an administrator to restart, for example, a scriptTask or serviceTask that has failed due to an error. 
The intended usage is that the administrator can fix the script or edit the process data that caused the task to fail, and then restart the task using this call.
A comment can optionally be provided, which will be added to the task event log entry. It should only be used on a subflow having a status of ‘error’

EXAMPLE

This example will restart a step in process ID 1 and subflow ID 3.

```sql
begin
   flow_api_pkg.flow_restart_step(
        p_process_id  => 1
      , p_subflow_id  => 3
      , p_step_key    => 'NqOiEHUbAF' 
   );
end;
```
**/
   procedure flow_reschedule_timer (
      p_process_id in flow_processes.prcs_id%type -- Process ID
,
      p_subflow_id in flow_subflows.sbfl_id%type -- Subflow ID
,
      p_step_key in flow_subflows.sbfl_step_key%type default null -- Step Key
,
      p_is_immediate in boolean default false -- Causes the step to occur immediately
,
      p_new_timestamp in flow_timers.timr_start_on%type default null -- Causes the step to be rescheduled at the supplied timestamp
,
      p_comment in flow_instance_event_log.lgpr_comment%type default null -- Optional comment to be added to the event logs
   );
 /**
Procedure flow_reschedulule_timer
flow_reschedule_timer can be called to change the next scheduled time of a timer on a running timer. 
It can change the currently scheduled time to a future time, or can instruct the timer to fire immediately. 
If the Timer event is a single event timer (timer types Date or Duration), it will change the time at which the event is scheduled to occur to the new time. 
If the timer is a Cycle Timer, this changes the time that the next firing is scheduled to occur.  If later cycles exist, the following cycle will be scheduled at the new firing time + the repeat interval. 
To fire the timer immediately, set p_is_immediate = true. It should then run on the next timer cycle, usually within a few seconds.
To change the firing time to another future time, supply a new timestamp with time zone containing the new time. 
A comment can be provided, which is passed to the log file for explanation of any rescheduling.

EXAMPLE

This example causes a waiting step in proces ID 1 and subflow ID 3 to occur immediately.

```sql
begin
   flow_api_pkg.flow_reschedule_timer(
        p_process_id   => 1
      , p_subflow_id   => 3 
      , p_step_key     => 'NqOiEHUbAF'
      , p_is_immediate => true
   );
end;
```

This example causes a waiting step in process ID 1 and subflow ID 3 to be rescheduled for a future time (+2 days).

```sql
begin
   flow_api_pkg.flow_reschedule_timer(
        p_process_id    => 1
      , p_subflow_id    => 3 
      , p_step_key      => 'NqOiEHUbAF'
      , p_new_timestamp => systimestamp + 2
   );
end;
```
**/

  function get_current_tasks
  ( p_context    in varchar2 default flow_constants_pkg.gc_task_list_context_my_tasks
  , p_prcs_id    in flow_processes.prcs_id%type default null
  , p_user       in varchar2 default null
  , p_groups     in varchar2 default null
  )
  return t_task_list_items pipelined;
  /**
Function get_current_tasks
This function is a pipelined table function which is used to create the Flows for APEX task list.
Depending upon the value of p_context, the data returned by the function varies.

For p_context = 'MY_TASKS', the task list generated shows the current userTasks for the user.
For p_context = 'SINGLE_PROCESS', the task list generated shows all of current userTasks and Approval tasks for process instance p_prcs_id.   This is used by the Task Monitor of the Flows for APEX application.

  **/
   function get_current_usertask_url (
      p_process_id in flow_processes.prcs_id%type -- Process ID
,
      p_subflow_id in flow_subflows.sbfl_id%type -- Subflow ID
,
      p_step_key in flow_subflows.sbfl_step_key%type default null -- Step Key
,
      p_scope in flow_subflows.sbfl_scope%type default 0 -- Scope
   ) return varchar2;
 /** get_current_usertask_url
This function returns the URL for the current task on the specified subflow.

EXAMPLE

This example show how to get the current task url for process ID 1 and subflow ID 3.

```sql
declare
   l_url varchar2(4000);
begin
   l_url := flow_api_pkg.get_current_usertask_url(
        p_process_id => 1
      , p_subflow_id => 3
      , p_step_key   => 'NqOiEHUbAF'
   );
end;
```
**/
   function message (
      p_message_key in varchar2 -- Key of the message that shoud exists in the flow_messages table
,
      p_lang in varchar2 default 'en' -- Lang code to retrieve the message, default is “en”
,
      p0 in varchar2 default null -- Value for substitution: %0 in the message will be replaced by p0, %1 by p1, etc
,
      p1 in varchar2 default null,
      p2 in varchar2 default null,
      p3 in varchar2 default null,
      p4 in varchar2 default null,
      p5 in varchar2 default null,
      p6 in varchar2 default null,
      p7 in varchar2 default null,
      p8 in varchar2 default null,
      p9 in varchar2 default null
   ) return varchar2;
 /** message function
This function returns a Flows for APEX error message with p0…p9 substitutions in p_lang.

EXAMPLE

This example show how to get the “gateway-no-route” message in french.

```sql
declare
   l_message varchar2(4000);
begin
   l_message := flow_api_pkg.message(
        p_message_key => 'gateway-no-route'
      , p_lang        => 'fr'
      , p0            => 'Variable Name'
   );
end;
```
**/
   procedure return_approval_result (
      p_process_id in flow_processes.prcs_id%type -- Process ID
,
      p_apex_task_id in number -- APEX Task ID
,
      p_result in flow_process_variables.prov_var_vc2%type default null -- Approval Outcome
   );
 /**
return_approval_result Procedure (DEPRACATED - Use procedure return_task_state_outcome
A convenience procedure for returning an APEX Approval result into a Flows for APEX process when the task has ben completed or otherwise changed state.
This procedure checks the Task ID is valid, stores p_result into the return variable (as defined in the process diagram),
then performs a flow_complete_step to move to the next step.

This can be called from an APEX Human Task (Approval Task) Action step.  Note that you can also use the APEX Approval Return Result process plug-in to do this declaratively in your application.

EXAMPLE

This code could be defined in an APEX Approval Task Action definition when a task is `completed` (on approval and on rejection).  
In this example, we have an APEX Approval parameter PROCESS_ID which contains the Flows for APEX process ID.  The values for p_task_id and p_result are 

```sql
flow_api_pkg.return_approval_result ( p_process_id      => :PROCESS_ID,
                                      p_apex_task_id    => :APEX$TASK_ID,
                                      p_result          => :APEX$TASK_OUTCOME);
```
**/
   procedure return_task_state_outcome (
      p_process_id in flow_processes.prcs_id%type -- Process ID
,
      p_subflow_id in flow_subflows.sbfl_id%type -- Subflow ID
,
      p_step_key in flow_subflows.sbfl_step_key%type -- Step Key
,
      p_apex_task_id in number -- APEX Task ID
,
      p_state_code in apex_tasks.state_code%type  -- APEX Human Task State Code
,
      p_outcome in flow_process_variables.prov_var_vc2%type default null -- APEX Approval Task Outcome
   );
 /**
return_task_state_outcome Procedure 

From Flows for APEX 25.1.   Use this in preference to return_approval_result, which is now deprecated.

A convenience procedure for returning an APEX Human Task (Approval or Action Task) result and state into a Flows for APEX process when the task has ben completed or otherwise changed state.
This procedure checks the Task ID is valid, stores p_result into the return variable (as defined in the process diagram),
then performs a flow_complete_step to move to the next step.

This can be called from an APEX Human Task (Approval or Action Task) Action step.  Note that you can also use the APEX Human Task Return State and Outcome process plug-in to do this declaratively in your application.

EXAMPLE

This code could be defined in an APEX Approval Task Action definition when a task is `completed` (on approval and on rejection).  
In this example, we have an APEX Approval parameter PROCESS_ID which contains the Flows for APEX process ID.  The values for p_task_id and p_result are 

```sql
flow_api_pkg.return_task_state_outcome ( p_process_id      => :PROCESS_ID,
                                         p_apex_task_id    => :APEX$TASK_ID,
                                         p_outcome         => :APEX$TASK_OUTCOME,
                                         p_state_code      => :APEX$TASK_STATE);
```
**/

   function get_task_potential_owners 
   ( p_process_id in flow_processes.prcs_id%type -- Process ID
   , p_subflow_id in flow_subflows.sbfl_id%type -- Subflow ID   
   , p_step_key   in flow_subflows.sbfl_step_key%type -- Step Key
   , p_separator  in varchar2 default ',' -- Separator for the list of potential owners
   ) return flow_process_variables.prov_var_vc2%type;

   /**
task_potential_owners Function
This function returns the list of potential owners for a task in a process instance.  The list is returned as a string, with the values separated by the p_separator value (default is comma).  
Intended usage is to allow an APEX Human Task to get the list of potential owners for a task from its Flows for APEX process instance.

Note that APEX Human Tasks require the list to be a comma separated list, so the default value of p_separator is a comma.  If you are using this function in a different context, you can specify a different separator.

EXAMPLE

This code could be defined in the Participants section of an APEX Human Task (Approval Task or Action Task) definition.  Having set Task Parameters for PROCESS_ID, SUBFLOW_ID and STEP_KEY, you can use this function to get the list of potential owners for the task.
Define the Participant to be:  Potential Owners
Define the type to be an:      Expression
Define the Expression to be:  
``` sql
flow_api_pkg.task_potential_owners ( p_process_id => :PROCESS_ID,
                                         p_subflow_id => :SUBFLOW_ID,
                                         p_step_key   => :STEP_KEY)
```
**/

   function get_task_business_admins 
   ( p_process_id         in flow_processes.prcs_id%type -- Process ID
   , p_subflow_id         in flow_subflows.sbfl_id%type -- Subflow ID   
   , p_step_key           in flow_subflows.sbfl_step_key%type -- Step Key
   , p_separator          in varchar2 default ',' -- Separator for the list of potential owners
   , p_add_diagram_admin  in boolean default false
   , p_add_instance_admin in boolean default false
   ) return flow_process_variables.prov_var_vc2%type;
   /**
get_task_business_admins Function
This function returns the list of business admins for a task in a process instance.  The list is returned as a string, with the values separated by the p_separator value (default is comma).   
Intended usage is to allow an APEX Human Task to get the list of business admins for a task from its Flows for APEX process instance.

If `p_add_diagram_admin` is true, the business admin defined in the bpmn:process object on the BPMN diagram will also be added to the list of business admins.

If `p_add_instance_admin` is true, the business admin defined in the system configuration parameter `default_apex_business_admin` will also be added to the list of business admins.

Note that APEX Human Tasks require the list to be a comma separated list, so the default value of p_separator is a comma.  If you are using this function in a different context, you can specify a different separator.   

EXAMPLE
This code could be defined in the Participants section of an APEX Human Task (Approval Task or Action Task) definition.  Having set Task Parameters for PROCESS_ID, SUBFLOW_ID and STEP_KEY, you can use this function to get the list of business admins for the task.
Define the Participant to be:  Business Admins
Define the type to be an:      Expression    
Define the Expression to be:
``` sql
flow_api_pkg.task_business_admins      ( p_process_id => :PROCESS_ID,
                                         p_subflow_id => :SUBFLOW_ID,
                                         p_step_key   => :STEP_KEY)
```
**/


  procedure receive_message
  ( p_message_name  flow_message_subscriptions.msub_message_name%type
  , p_key_name      flow_message_subscriptions.msub_key_name%type
  , p_key_value     flow_message_subscriptions.msub_key_value%type
  , p_payload       clob default null
  );
/**
receive_message Procedure
This procedure is used to deliver a message to a waiting message event in a process instance.  

For more information on message events, see the documentation.

EXAMPLE
```sql
flow_api_pkg.receive_message ( p_message_name  => 'CustomerPOReceived',
                                p_key_name      => 'PONumber',
                                p_key_value     => 'PO12345',
                                p_payload       => '{"PONumber" : "PO12345", 
                                                     "Amount": 1234.56, 
                                                     "Currency": "USD",
                                                     "CustomerID": "CUST001"}' );
```
**/
  function intervalDStoSec (
    p_intervalDS  interval day to second
  ) return number;
/**
intervalDStoSec Function
This function returns the number of seconds in an interval day to second value.

EXAMPLE
```sql
SELECT flow_api_pkg.intervalDStoSec ( INTERVAL '1 12:30:00' DAY TO SECOND ) FROM dual;
```
returns 131,400 seconds (1 day, 12 hours, 30 minutes)

**/

    function intervalDStoHours (
    p_intervalDS  interval day to second
  ) return number;
/**
intervalDStoHours Function
This function returns the number of hours in an interval day to second value.

EXAMPLE
```sql
SELECT flow_api_pkg.intervalDStoHours ( INTERVAL '1 12:30:00' DAY TO SECOND ) FROM dual;
```
returns 36 hours (1 day, 12 hours, 30 minutes)

**/

-- Manually Step Timers forward

  procedure step_timers;
/**
step_timers Procedure
This procedure is used to manually step timers forward in a process instance when debugging, testing or demoing a process  .

EXAMPLE
```sql
flow_api_pkg.step_timers;
```
**/

  procedure flow_adhoc_request_ai_decision 
  (
    p_process_id  in flow_processes.prcs_id%type
  , p_subflow_id  in flow_subflows.sbfl_id%type  
  , p_step_key    in flow_subflows.sbfl_step_key%type
  , p_comment     in varchar2 default 'Manual UI Request'
  );
/**
Procedure flow_adhoc_request_ai_decision

This procedure is used to manually request AI assistance for an adhoc subprocess.
This can be called from the UI when users want to trigger AI decision-making
for manual or hybrid control mode subprocesses.

EXAMPLE
```sql
flow_api_pkg.flow_adhoc_request_ai_decision(
  p_process_id => 123,
  p_subflow_id => 456,
  p_step_key   => 'A1B2C3',
  p_comment    => 'User requested AI review'
);
```
**/

  procedure flow_adhoc_approve_recommendation
  (
    p_process_id       in flow_processes.prcs_id%type
  , p_subflow_id       in flow_subflows.sbfl_id%type
  , p_step_key         in flow_subflows.sbfl_step_key%type
  , p_asad_id          in flow_adhoc_subproc_ai_decisions.asad_id%type
  , p_activity_bpmn_id in flow_objects.objt_bpmn_id%type
  );
/**
Procedure flow_adhoc_approve_recommendation

Approves a single AI-recommended activity in recommendation control mode.
Validates the decision is still pending, extracts pre-filled parameters from
the AI decision, and starts the activity via the standard adhoc activity path.
When all startActivity actions in the recommendation set have been approved the
decision is automatically marked as dispatched.

EXAMPLE
```sql
flow_api_pkg.flow_adhoc_approve_recommendation(
  p_process_id       => 123,
  p_subflow_id       => 456,
  p_step_key         => 'A1B2C3',
  p_asad_id          => 99,
  p_activity_bpmn_id => 'Activity_CheckBag'
);
```
**/

  procedure flow_adhoc_discard_recommendation
  (
    p_process_id  in flow_processes.prcs_id%type
  , p_subflow_id  in flow_subflows.sbfl_id%type
  , p_step_key    in flow_subflows.sbfl_step_key%type
  , p_asad_id     in flow_adhoc_subproc_ai_decisions.asad_id%type
  );
/**
Procedure flow_adhoc_discard_recommendation

Discards a pending AI recommendation in recommendation control mode without
starting any activities.  The decision is stamped as dispatch_completed so it
no longer appears on the Startable Activities cards.

EXAMPLE
```sql
flow_api_pkg.flow_adhoc_discard_recommendation(
  p_process_id => 123,
  p_subflow_id => 456,
  p_step_key   => 'A1B2C3',
  p_asad_id    => 99
);
```
**/

end flow_api_pkg;
/
create or replace package flow_async_tasks_ee
/* 
-- Flows for APEX - flow_async_tasks_ee.pks
-- 
-- (c) Copyright Flowquest Limited and / or its affiliates, 2026.
-- Package Spec released under Flows for APEX Community Edition licence.
--
-- Created  17-Mar-2026  Richard Allen (Flowquest Limited)
--
*/
as

  procedure enqueue_async_step
  ( p_process_id      in flow_processes.prcs_id%type
  , p_subflow_id      in flow_subflows.sbfl_id%type
  , p_step_key        in flow_subflows.sbfl_step_key%type
  , p_enqueue_reason  in varchar2 default flow_constants_pkg.gc_async_before_key
  , p_extension       in clob default null
  );

  procedure dequeue_async_task
  ( context   raw
  , reginfo   sys.aq$_reg_info
  , descr     sys.aq$_descriptor
  , payload   raw
  , payloadl  number
  );

end flow_async_tasks_ee;
/
create or replace package flow_boundary_events

/* -- Flows for APEX - flow_boundary_events.pks
--
-- (c) Copyright Flowquest Ltd and / or its affiliates, 2021-2025
--
-- Created  22-Feb-2021   Richard Allen - Flowquest Consulting Limited
-- Modified 15-Jun-2022   Moritz Klein (MT AG)
-- Modified 02-Apr-2025   Richard Allen (Flowquest)
*/
  authid definer
  accessible by (flow_engine, flow_tasks, flow_timers_pkg, flow_subprocesses 
                , flow_call_activities, flow_rewind, flow_adhoc_subprocesses)
is 

  procedure set_boundary_events 
  ( p_process_id in flow_processes.prcs_id%type
  , p_subflow_id in flow_subflows.sbfl_id%type
  , p_sbfl_info  in flow_subflows%rowtype
  );  

  procedure unset_boundary_events 
  ( p_process_id in flow_processes.prcs_id%type
  , p_subflow_id in flow_subflows.sbfl_id%type
  );  

  procedure lock_child_boundary_timers
  ( p_process_id          in flow_processes.prcs_id%type
  , p_subflow_id          in flow_subflows.sbfl_id%type
  , p_parent_objt_bpmn_id in flow_objects.objt_bpmn_id%type
  ); 

  procedure handle_interrupting_boundary_event
  ( p_process_id in flow_processes.prcs_id%type
  , p_subflow_id in flow_subflows.sbfl_id%type
  , p_event_type in flow_objects.objt_sub_tag_name%type
  , p_boundary_object in flow_objects.objt_bpmn_id%type default null
  );

  procedure process_escalation
  ( pi_sbfl_info        in  flow_subflows%rowtype
  , pi_step_info        in  flow_types_pkg.flow_step_info
  , pi_par_sbfl         in  flow_subflows.sbfl_id%type
  , pi_source_type      in  flow_types_pkg.t_bpmn_id
  , po_step_key         out flow_subflows.sbfl_step_key%type
  , po_is_interrupting  out boolean
  );

  procedure handle_task_error_boundary_event
  (pi_sbfl_info        in  flow_subflows%rowtype
  );

end flow_boundary_events;
/

create or replace package flow_bpmn_parser_pkg
  authid definer
as

  function upload_diagram
  (
    pi_dgrm_name       in flow_diagrams.dgrm_name%type
  , pi_dgrm_version    in flow_diagrams.dgrm_version%type
  , pi_dgrm_category   in flow_diagrams.dgrm_category%type
  , pi_dgrm_content    in flow_diagrams.dgrm_content%type
  , pi_dgrm_status     in flow_diagrams.dgrm_status%type default flow_constants_pkg.gc_dgrm_status_draft
  , pi_force_overwrite in boolean default false
  ) return flow_diagrams.dgrm_id%type;
  pragma deprecate (upload_diagram, 'flow_bpmn_parser_pkg.upload_diagram is deprecated.  Use flow_diagram.upload_diagram instead');

  procedure upload_diagram
  (
    pi_dgrm_name     in flow_diagrams.dgrm_name%type
  , pi_dgrm_version  in flow_diagrams.dgrm_version%type
  , pi_dgrm_category in flow_diagrams.dgrm_category%type
  , pi_dgrm_content  in flow_diagrams.dgrm_content%type
  , pi_dgrm_status   in flow_diagrams.dgrm_status%type default flow_constants_pkg.gc_dgrm_status_draft
  , pi_force_overwrite in boolean default false
  );
  pragma deprecate (upload_diagram, 'flow_bpmn_parser_pkg.upload_diagram is deprecated.  Use flow_diagram.upload_diagram instead');

  procedure upload_and_parse
  (
    pi_dgrm_name     in flow_diagrams.dgrm_name%type
  , pi_dgrm_version  in flow_diagrams.dgrm_version%type
  , pi_dgrm_category in flow_diagrams.dgrm_category%type
  , pi_dgrm_content  in flow_diagrams.dgrm_content%type
  , pi_dgrm_status   in flow_diagrams.dgrm_status%type default flow_constants_pkg.gc_dgrm_status_draft
  , pi_force_overwrite in boolean default false
  );
  pragma deprecate (upload_and_parse, 'flow_bpmn_parser_pkg.upload_and_parse is deprecated.  Use flow_diagram.upload_and_parse instead');

  procedure parse
  (
    pi_dgrm_id in flow_diagrams.dgrm_id%type
  );

  procedure parse
  (
    pi_dgrm_name     in flow_diagrams.dgrm_name%type
  , pi_dgrm_version  in flow_diagrams.dgrm_version%type
  );

  procedure update_diagram
  (
    pi_dgrm_id      in flow_diagrams.dgrm_id%type
  , pi_dgrm_content in flow_diagrams.dgrm_content%type
  );
  pragma deprecate (update_diagram, 'flow_bpmn_parser_pkg.update_diagram is deprecated.  Use flow_diagram.update_diagram instead');

end flow_bpmn_parser_pkg;
/

create or replace package flow_call_activities
  authid definer
  accessible by ( flow_engine )
  
as
/* 
-- Flows for APEX - flow_call_activities.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2020,2022.
--
-- Created 19-Feb-2022   Richard Allen - Create 
--
*/
  procedure process_callActivity
    ( p_process_id    in flow_processes.prcs_id%type
    , p_subflow_id    in flow_subflows.sbfl_id%type
    , p_sbfl_info     in flow_subflows%rowtype
    , p_step_info     in flow_types_pkg.flow_step_info
    );

  function is_called_activity
    ( p_process_id    in flow_processes.prcs_id%type
    , p_subflow_id    in flow_subflows.sbfl_id%type  
    ) return boolean;

end flow_call_activities;
/

create or replace package flow_db_exec
as 
/* 
-- Flows for APEX - flow_db_exec.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022-2023.
-- (c) Copyright Flowquest Limited and / or its affiliates. 2024-2025.
--
-- Created  08-Dec-2022  Richard Allen (Oracle Corporation)
-- Changed  21-FEB-2023  Moritz Klein (MT GmbH)
-- Changed  11-feb-2024  Richard Allen (Flowquest Consulting)
--
*/
  c_wrap_vc2_expr_pre       constant flow_types_pkg.t_expr_type := q'#begin :BIND_OUT_VAR := #';
  c_wrap_vc2_expr_post      constant flow_types_pkg.t_expr_type := q'# ; end;#';
  c_wrap_vc2_func_pre       constant flow_types_pkg.t_expr_type := q'#declare function x return varchar2 is begin #';
  c_wrap_vc2_func_post      constant flow_types_pkg.t_expr_type := q'#return null; end; begin :BIND_OUT_VAR := x; end;#';

  c_wrap_num_expr_pre       constant flow_types_pkg.t_expr_type := q'#begin :BIND_OUT_VAR := #';
  c_wrap_num_expr_post      constant flow_types_pkg.t_expr_type := q'# ; end;#';
  c_wrap_num_raw_expr_pre   constant flow_types_pkg.t_expr_type := q'#begin :BIND_OUT_VAR := to_char( #';
  c_wrap_num_raw_expr_post  constant flow_types_pkg.t_expr_type := q'# ) ; end;#';
  c_wrap_num_func_pre       constant flow_types_pkg.t_expr_type := q'#declare function x return varchar2 is begin #';
  c_wrap_num_func_post      constant flow_types_pkg.t_expr_type := q'#return null; end; begin :BIND_OUT_VAR := x; end;#';
  c_wrap_num_raw_func_pre   constant flow_types_pkg.t_expr_type := q'#declare function x return number is begin #';
  c_wrap_num_raw_func_post  constant flow_types_pkg.t_expr_type := q'#return null; end; begin :BIND_OUT_VAR := cast (x as varchar2); end;#';

  c_wrap_date_expr_pre      constant flow_types_pkg.t_expr_type := q'#begin :BIND_OUT_VAR := #';
  c_wrap_date_expr_post     constant flow_types_pkg.t_expr_type := q'#; end;#';
  c_wrap_date_raw_expr_pre  constant flow_types_pkg.t_expr_type := q'#begin :BIND_OUT_VAR := to_char( #';
  c_wrap_date_raw_expr_post constant flow_types_pkg.t_expr_type := q'# ,'#'||flow_constants_pkg.gc_prov_default_date_format||q'#'); end;#';
  c_wrap_date_func_pre      constant flow_types_pkg.t_expr_type := q'#declare function x return varchar2 is begin #';
  c_wrap_date_func_post     constant flow_types_pkg.t_expr_type := q'#return null; end; begin :BIND_OUT_VAR := x; end;#';
  c_wrap_date_raw_func_pre  constant flow_types_pkg.t_expr_type := q'#declare function x return date is begin #';
  c_wrap_date_raw_func_post constant flow_types_pkg.t_expr_type := q'#return null; end; begin :BIND_OUT_VAR := to_char(x, '#'||flow_constants_pkg.gc_prov_default_date_format||q'#'); end;#';

  c_wrap_tstz_expr_pre      constant flow_types_pkg.t_expr_type := q'#begin :BIND_OUT_VAR := #';
  c_wrap_tstz_expr_post     constant flow_types_pkg.t_expr_type := q'#; end;#';
  c_wrap_tstz_raw_expr_pre  constant flow_types_pkg.t_expr_type := q'#begin :BIND_OUT_VAR := to_char( #';
  c_wrap_tstz_raw_expr_post constant flow_types_pkg.t_expr_type := q'# ,'#'||flow_constants_pkg.gc_prov_default_tstz_format||q'#'); end;#';
  c_wrap_tstz_func_pre      constant flow_types_pkg.t_expr_type := q'#declare function x return varchar2 is begin #';
  c_wrap_tstz_func_post     constant flow_types_pkg.t_expr_type := q'#return null; end; begin :BIND_OUT_VAR := x; end;#';
  c_wrap_tstz_raw_func_pre  constant flow_types_pkg.t_expr_type := q'#declare function x return timestamp with time zone is begin #';
  c_wrap_tstz_raw_func_post constant flow_types_pkg.t_expr_type := q'#return null; end; begin :BIND_OUT_VAR := to_char(x, '#'||flow_constants_pkg.gc_prov_default_tstz_format||q'#'); end;#';

  c_wrap_bool_expr_pre      constant flow_types_pkg.t_expr_type := q'#begin if #';
  c_wrap_bool_expr_post     constant flow_types_pkg.t_expr_type := q'# then :BIND_OUT_VAR := 'true'; else :BIND_OUT_VAR := 'false'; end if; end;#';
  c_wrap_bool_raw_expr_pre  constant flow_types_pkg.t_expr_type := q'#begin if #';
  c_wrap_bool_raw_expr_post constant flow_types_pkg.t_expr_type := q'# then :BIND_OUT_VAR := 'true'; else :BIND_OUT_VAR := 'false'; end if; end;#';
  c_wrap_bool_func_pre      constant flow_types_pkg.t_expr_type := q'#declare function x return varchar2 is begin #';
  c_wrap_bool_func_post     constant flow_types_pkg.t_expr_type := q'#return null; end; begin if x = ''true'' then :BIND_OUT_VAR := ''true''; else :BIND_OUT_VAR := ''false''; end if; end;#';
  c_wrap_bool_raw_func_pre  constant flow_types_pkg.t_expr_type := q'#declare function x return boolean is begin #';
  c_wrap_bool_raw_func_post constant flow_types_pkg.t_expr_type := q'#return null; end; begin if x then :BIND_OUT_VAR := ''true''; else :BIND_OUT_VAR := ''false''; end if; end;#';


  function exec_flows_sql
  ( pi_prcs_id        flow_processes.prcs_id%type  default null
  , pi_sbfl_id        flow_subflows.sbfl_id%type default null
  , pi_sql_text       varchar2
  , pi_result_type    varchar2  
  , pi_scope          flow_subflows.sbfl_scope%type default 0
  , pi_step_key       flow_subflows.sbfl_step_key%type default null
  , pi_expr_type      flow_types_pkg.t_expr_type
  ) return flow_proc_vars_int.t_proc_var_value;

  function exec_flows_plsql
  ( pi_prcs_id        flow_processes.prcs_id%type  default null
  , pi_sbfl_id        flow_subflows.sbfl_id%type default null
  , pi_plsql_text     varchar2
  , pi_result_type    varchar2  
  , pi_scope          flow_subflows.sbfl_scope%type default 0
  , pi_step_key       flow_subflows.sbfl_step_key%type default null
  , pi_expr_type      flow_types_pkg.t_expr_type
  , pi_state_params   apex_exec.t_parameters default apex_exec.c_empty_parameters
  ) return flow_proc_vars_int.t_proc_var_value;

  -- pi_expr_type    = flow_constants_pkg.gc_expr_type_plsql_function_body 
  --                 = flow_constants_pkg.gc_expr_type_plsql_raw_function_body
  --                 = flow_constants_pkg.gc_expr_type_plsql_expression
  --                 = flow_constants_pkg.gc_expr_type_plsql_raw_expression



end flow_db_exec;
/

create or replace package flow_diagram
/* 
-- Flows for APEX - flow_diagram.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022-23.
-- (c) Copyright MT AG, 2021-2022.
--
-- Created  10-Dec-2021  Dennis Amthor - MT AG
-- Modified 22-May-2022  Moritz Klein - MT AG
-- Modified 16-Mar-2023  Richard Allen - Oracle 
--
*/
  authid definer
as

  diagram_exists exception;
  diagram_not_draft exception;
  pragma exception_init(diagram_exists, -20001);
  pragma exception_init(diagram_not_draft, -20002);

  function create_diagram(
    pi_dgrm_name              in flow_diagrams.dgrm_name%type
  , pi_dgrm_short_description in flow_diagrams.dgrm_short_description%type default null
  , pi_dgrm_description       in flow_diagrams.dgrm_description%type default null
  , pi_dgrm_icon              in flow_diagrams.dgrm_icon%type default null
  , pi_dgrm_category          in flow_diagrams.dgrm_category%type
  , pi_dgrm_version           in flow_diagrams.dgrm_version%type)
  return flow_diagrams.dgrm_id%type;

  function upload_diagram
  (
    pi_dgrm_name              in flow_diagrams.dgrm_name%type
  , pi_dgrm_short_description in flow_diagrams.dgrm_short_description%type default null
  , pi_dgrm_description       in flow_diagrams.dgrm_description%type default null
  , pi_dgrm_icon              in flow_diagrams.dgrm_icon%type default null
  , pi_dgrm_version           in flow_diagrams.dgrm_version%type
  , pi_dgrm_category          in flow_diagrams.dgrm_category%type
  , pi_dgrm_content           in flow_diagrams.dgrm_content%type
  , pi_dgrm_status            in flow_diagrams.dgrm_status%type default flow_constants_pkg.gc_dgrm_status_draft
  , pi_log_comment            in flow_flow_event_log.lgfl_comment%type default null
  , pi_force_overwrite        in boolean default false
  ) return flow_diagrams.dgrm_id%type;

  procedure upload_diagram
  (
    pi_dgrm_name              in flow_diagrams.dgrm_name%type
  , pi_dgrm_short_description in flow_diagrams.dgrm_short_description%type default null
  , pi_dgrm_description       in flow_diagrams.dgrm_description%type default null
  , pi_dgrm_icon              in flow_diagrams.dgrm_icon%type default null
  , pi_dgrm_version           in flow_diagrams.dgrm_version%type
  , pi_dgrm_category          in flow_diagrams.dgrm_category%type
  , pi_dgrm_content           in flow_diagrams.dgrm_content%type
  , pi_dgrm_status            in flow_diagrams.dgrm_status%type default flow_constants_pkg.gc_dgrm_status_draft
  , pi_log_comment            in flow_flow_event_log.lgfl_comment%type default null
  , pi_force_overwrite        in boolean default false
  );

  procedure upload_and_parse
  (
    pi_dgrm_name              in flow_diagrams.dgrm_name%type
  , pi_dgrm_short_description in flow_diagrams.dgrm_short_description%type default null
  , pi_dgrm_description       in flow_diagrams.dgrm_description%type default null
  , pi_dgrm_icon              in flow_diagrams.dgrm_icon%type default null
  , pi_dgrm_version           in flow_diagrams.dgrm_version%type
  , pi_dgrm_category          in flow_diagrams.dgrm_category%type
  , pi_dgrm_content           in flow_diagrams.dgrm_content%type
  , pi_dgrm_status            in flow_diagrams.dgrm_status%type default flow_constants_pkg.gc_dgrm_status_draft
  , pi_log_comment            in flow_flow_event_log.lgfl_comment%type default null
  , pi_force_overwrite        in boolean default false
  );

  procedure update_diagram
  (
    pi_dgrm_id      in flow_diagrams.dgrm_id%type
  , pi_dgrm_content in flow_diagrams.dgrm_content%type
  );

  function add_diagram_version(
    pi_dgrm_id      in flow_diagrams.dgrm_id%type,
    pi_dgrm_version in flow_diagrams.dgrm_version%type)
  return flow_diagrams.dgrm_id%type;


  function import_diagram(
    pi_dgrm_name              in flow_diagrams.dgrm_name%type
  , pi_dgrm_short_description in flow_diagrams.dgrm_short_description%type default null
  , pi_dgrm_description       in flow_diagrams.dgrm_description%type default null
  , pi_dgrm_icon              in flow_diagrams.dgrm_icon%type default null
  , pi_dgrm_category          in flow_diagrams.dgrm_category%type
  , pi_dgrm_version           in flow_diagrams.dgrm_version%type
  , pi_dgrm_content           in flow_diagrams.dgrm_content%type
  , pi_force_overwrite        in varchar2 default flow_constants_pkg.gc_false)
  return flow_diagrams.dgrm_id%type;
  
  
  function diagram_is_modifiable(
    pi_dgrm_id in flow_diagrams.dgrm_id%type)
  return boolean;


  procedure delete_diagram(
    pi_dgrm_id in flow_diagrams.dgrm_id%type,
    pi_cascade in varchar2);


  procedure edit_diagram(
    pi_dgrm_id                in flow_diagrams.dgrm_id%type
  , pi_dgrm_name              in flow_diagrams.dgrm_name%type
  , pi_dgrm_short_description in flow_diagrams.dgrm_short_description%type default null
  , pi_dgrm_description       in flow_diagrams.dgrm_description%type default null
  , pi_dgrm_icon              in flow_diagrams.dgrm_icon%type default null
  , pi_dgrm_category          in flow_diagrams.dgrm_category%type
  , pi_dgrm_version           in flow_diagrams.dgrm_version%type);


  procedure release_diagram(
    pi_dgrm_id in flow_diagrams.dgrm_id%type);


  -- Exposed as Public API through flow_admin_api
  procedure release_diagram(
    pi_dgrm_name    in flow_diagrams.dgrm_name%type,
    pi_dgrm_version in flow_diagrams.dgrm_version%type default '0');


  procedure deprecate_diagram(
    pi_dgrm_id in flow_diagrams.dgrm_id%type);


  procedure archive_diagram(
    pi_dgrm_id in flow_diagrams.dgrm_id%type);   

  -- get_start_event
  --
  -- gets the start event for a diagram. returning the object as a flow_objects rowtype
  -- if p_event_starting_object is null (default), this will return the null start event or a timer start event - the main starting object in the diagram
  -- if p_event_starting_object is specified, it will return the row for that object.   You would use this if, for example, you were getting the message start 
  --    event from a model containing multiple start events.
  --
  function get_start_event(
    p_dgrm_id               in flow_diagrams.dgrm_id%type,
    p_process_id            in flow_processes.prcs_id%type,
    p_event_starting_object in flow_objects.objt_bpmn_id%type default null)
  return flow_objects%rowtype;

  -- get_bpmn_process_object
  --
  -- gets the starting bpmn:process object for a diagram. returning the object as a flow_objects rowtype
  -- if p_event_starting_object is null (default), this will return the main starting bpmn:process in the diagram
  -- if p_event_starting_object is specified, it will return the bpmn:process containing that start object.   You would use this if, for example, 
  -- you were getting the bpmn:process started by a bpmn:messageStart event from a model containing multiple start events.
  --

  function get_bpmn_process_object
  ( p_dgrm_id                 in flow_diagrams.dgrm_id%type
  , p_process_id              in flow_processes.prcs_id%type
  , p_event_starting_object   in flow_objects.objt_bpmn_id%type default null
  ) return flow_objects%rowtype;

-- get the current dgrm_id to be used for a diagram name.
-- returns the current 'released' diagram or a 'draft' of version '0' 
  function get_current_diagram
    ( pi_dgrm_name              in flow_diagrams.dgrm_name%type
    , pi_dgrm_calling_method    in flow_types_pkg.t_bpmn_attribute_vc2
    , pi_dgrm_version           in flow_diagrams.dgrm_version%type
    , pi_prcs_id                in flow_processes.prcs_id%type default null
    )
  return flow_diagrams.dgrm_id%type;

  function get_diagram_name
    ( pi_dgrm_id            in flow_diagrams.dgrm_id%type
    )
  return flow_diagramS.dgrm_name%type;

end flow_diagram;
/

create or replace package flow_engine_util
  authid definer
-- accessible by (flow_engine, flow_gateways, flow_boundary_events, flow_timers_pkg, flow_logging, flow_instances, flow_plsql_runner_pkg, flow_admin_api)
as 
/* 
-- Flows for APEX - flow_engine_util.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright MT AG, 2021-2022.
-- (c) Copyright Flowquest Consulting Limited. 2024-2025
--
-- Created  April-2021  Richard Allen (Flowquest) - for  MT AG
-- Modified 2022-07-18  Moritz Klein (MT AG)
-- Modified 09-Jan-2024  Richard Allen, Flowquest Consulting
--
*/

  function get_config_value
  ( 
    p_config_key    in flow_configuration.cfig_key%type,
    p_default_value in flow_configuration.cfig_value%type
  ) return flow_configuration.cfig_value%type;

  procedure set_config_value
  ( p_config_key      in flow_configuration.cfig_key%type,
    p_value           in flow_configuration.cfig_value%type,
    p_update_if_set   in boolean default true
  );

  function get_object_tag
  ( p_objt_bpmn_id in flow_objects.objt_bpmn_id%type
  , p_dgrm_id      in flow_diagrams.dgrm_id%type  
  ) return flow_objects.objt_tag_name%type;

  function get_object_tag
  ( p_sbfl_info   in flow_subflows%rowtype
  ) return flow_objects.objt_tag_name%type;
  
  function get_object_subtag
  (
    p_objt_bpmn_id in flow_objects.objt_bpmn_id%type
  , p_dgrm_id      in flow_diagrams.dgrm_id%type  
  )
  return varchar2;

  function check_subflow_exists
  (
    p_process_id in flow_processes.prcs_id%type
  , p_subflow_id in flow_subflows.sbfl_id%type
  ) return boolean;

  --function is_multi_instance
  --( 
  --  p_objt_attribute   in flow_objects.objt_attributes%type
  --) return boolean;

  function get_subprocess_parent_subflow
  ( p_sbfl_info in flow_subflows%rowtype
  , p_current    in flow_objects.objt_bpmn_id%type -- an object in the subprocess
  ) return flow_types_pkg.t_subflow_context;

  procedure get_number_of_connections
  ( pi_dgrm_id                  in flow_diagrams.dgrm_id%type
  , pi_objt_bpmn_id             in flow_objects.objt_bpmn_id%type
  , pi_conn_type                in flow_connections.conn_tag_name%type 
  , po_num_forward_connections  out number
  , po_num_back_connections     out number
  , po_objt_tag_name            out flow_objects.objt_tag_name%type
  );
  
  function get_subflow_info
  ( p_process_id    in flow_processes.prcs_id%type
  , p_subflow_id    in flow_subflows.sbfl_id%type
  , p_lock_subflow  in boolean default false
  , p_lock_process  in boolean default false
  ) return flow_subflows%rowtype;

  function get_iteration_type
  ( p_step_info     in flow_types_pkg.flow_step_info
  ) return varchar2;

  function get_loop_counter
  ( pi_sbfl_id       in  flow_subflows.sbfl_id%type
  ) return flow_subflows.sbfl_loop_counter%type;

  function step_key
  ( pi_sbfl_id        in flow_subflows.sbfl_id%type default null
  , pi_current        in flow_subflows.sbfl_current%type default null
  , pi_became_current in flow_subflows.sbfl_became_current%type default null
  ) return flow_subflows.sbfl_step_key%type;

  function step_key_valid
  ( pi_prcs_id              in flow_processes.prcs_id%type
  , pi_sbfl_id              in flow_subflows.sbfl_id%type
  , pi_step_key_supplied    in flow_subflows.sbfl_step_key%type
  , pi_step_key_required    in flow_subflows.sbfl_step_key%type default null
  ) return boolean;

  procedure subflow_complete
  ( p_process_id        in flow_processes.prcs_id%type
  , p_subflow_id        in flow_subflows.sbfl_id%type
  );

  procedure terminate_level
  ( p_process_id    in flow_processes.prcs_id%type
  , p_process_level in flow_subflows.sbfl_process_level%type
  );

  function subflow_start
    ( 
      p_process_id                in flow_processes.prcs_id%type
    , p_parent_subflow            in flow_subflows.sbfl_id%type
    , p_starting_object           in flow_objects.objt_bpmn_id%type
    , p_current_object            in flow_objects.objt_bpmn_id%type
    , p_route                     in flow_subflows.sbfl_route%type
    , p_last_completed            in flow_objects.objt_bpmn_id%type
    , p_status                    in flow_subflows.sbfl_status%type default flow_constants_pkg.gc_sbfl_status_running
    , p_parent_sbfl_proc_level    in flow_subflows.sbfl_process_level%type
    , p_new_proc_level            in boolean default false
    , p_new_scope                 in boolean default false
    , p_new_diagram               in boolean default false
    , p_dgrm_id                   in flow_diagrams.dgrm_id%type
    , p_follows_ebg               in boolean default false
    , p_loop_counter              in number default null
    , p_iteration_type            in flow_subflows.sbfl_iteration_type%type default null
    , p_loop_total_instances      in flow_subflows.sbfl_loop_total_instances%type default null
    , p_iteration_var             in flow_process_variables.prov_var_name%type default null
    , p_iteration_var_scope       in flow_subflows.sbfl_scope%type default null
    , p_iter_id                   in flow_iterations.iter_id%type default null
    , p_iterated_object           in flow_iterated_objects.iobj_id%type default null
    , p_is_adhoc                  in boolean default false
    , p_hide_in_task_list         in varchar2 default null
    , p_task_input_parameters     in clob default null
    ) return flow_types_pkg.t_subflow_context
    ;

  procedure lock_all_for_process 
  ( p_process_id    in flow_processes.prcs_id%type
  ); 

  function lock_subflow
  ( p_subflow_id    in flow_subflows.sbfl_id%type
  ) return boolean;

  function get_scope
  (  p_process_id  in flow_processes.prcs_id%type
  ,  p_subflow_id  in flow_subflows.sbfl_id%type
  ) return flow_subflows.sbfl_scope%type;

  function json_array_join
  (
    p_json_array in sys.json_array_t
  ) return clob;

  function json_array_join
  (
    p_json_array in clob
  ) return clob;

  function apex_json_array_join
  ( p_json_array in apex_t_varchar2
  )
  return clob;

  function clob_to_blob
  ( 
    pi_clob in clob
  ) return blob;

end flow_engine_util;
/

create or replace package flow_engine
/* 
-- Flows for APEX - flow_engine.pks
-- 
-- (c) Copyright Flowquest Limited and/or its associates. 2020-25.
--
-- Created  11-Sep-2020  Richard Allen (Flowquest)
-- Modified 09-Jan-2024  Richard Allen, Flowquest Consulting
--
*/
  authid definer
  accessible by ( flow_api_pkg, flow_instances, flow_gateways, flow_tasks
                , flow_boundary_events, flow_timers_pkg, flow_subprocesses
                , flow_call_activities, flow_usertask_pkg
                , flow_message_util, flow_message_util_ee, flow_message_flow
                , flow_iteration, flow_instances_util_ee, flow_rewind
                , flow_async_tasks_ee, flow_adhoc_subprocesses)
as 
  procedure timer_callback
  ( p_process_id    in flow_processes.prcs_id%type
  , p_subflow_id    in flow_subflows.sbfl_id%type
  , p_step_key      in flow_subflows.sbfl_step_key%type
  , p_timr_id       in flow_timers.timr_id%type default null
  , p_run           in flow_timers.timr_run%type default null
  , p_callback      in flow_timers.timr_callback%type default null
  , p_callback_par  in flow_timers.timr_callback_par%type default null
  , p_event_type    in flow_objects.objt_sub_tag_name%type
  ); 
procedure flow_complete_step
  ( p_process_id                   in flow_processes.prcs_id%type
  , p_subflow_id                   in flow_subflows.sbfl_id%type
  , p_step_key                     in flow_subflows.sbfl_step_key%type default null
  , p_forward_route                in flow_connections.conn_bpmn_id%type default null   
  , p_log_as_completed             in boolean default true
  , p_reset_step_key               in boolean default false
  , p_recursive_call               in boolean default true
  , p_force_next_step              in boolean default false
  , p_execute_variable_expressions in boolean default true
  , p_matching_object              in flow_objects.objt_bpmn_id%type default null
  );

procedure start_step
  ( p_process_id          in flow_processes.prcs_id%type
  , p_subflow_id          in flow_subflows.sbfl_id%type
  , p_step_key            in flow_subflows.sbfl_step_key%type default null
  , p_called_internally   in boolean default false
  );

procedure pause_step
  ( p_process_id          in flow_processes.prcs_id%type
  , p_subflow_id          in flow_subflows.sbfl_id%type
  , p_step_key            in flow_subflows.sbfl_step_key%type default null
  , p_called_internally   in boolean default false
  );

procedure restart_step
  ( p_process_id          in flow_processes.prcs_id%type
  , p_subflow_id          in flow_subflows.sbfl_id%type
  , p_step_key            in flow_subflows.sbfl_step_key%type default null
  , p_comment             in flow_instance_event_log.lgpr_comment%type default null
  , p_check_for_error     in boolean default true
  , p_is_adhoc_start      in boolean default false
  );

procedure start_async_step
  ( p_process_id          in flow_processes.prcs_id%type
  , p_subflow_id          in flow_subflows.sbfl_id%type
  , p_step_key            in flow_subflows.sbfl_step_key%type default null
  );

procedure handle_event_gateway_event
  ( p_process_id         in flow_processes.prcs_id%type
  , p_parent_subflow_id  in flow_subflows.sbfl_id%type
  , p_cleared_subflow_id in flow_subflows.sbfl_id%type
  );
  
end flow_engine;
/

create or replace package flow_errors
  authid definer
as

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
  );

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
  );
  procedure set_error_status
  ( pi_prcs_id        in flow_processes.prcs_id%type
  , pi_sbfl_id        in flow_subflows.sbfl_id%type
  );
  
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
  ) return flow_messages.fmsg_message_content%type;

   e_gateway_invalid_route exception;

end flow_errors;
/

create or replace package flow_expressions
/* 
-- Flows for APEX - flow_expressions.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright MT AG, 2021-2022.
-- (c) Copyright Flowquest Limited and / or affiliates. 2024-2025
--
-- Created    13-Mar-2021  Richard Allen (Flowquest, for MT AG)
-- Modified   12-Apr-2022  Richard Allen (Oracle)
-- Modified   11-Feb-2024  Richard Allen (Flowquest Consulting Limited)
--
*/


  authid current_user
  accessible by ( flow_engine, flow_boundary_events, flow_call_activities, 
                  flow_gateways, flow_instances, flow_subprocesses, flow_iteration)
as 
  e_var_exp_date_format_error exception;
  e_var_exp_json_format_error exception;
  e_var_exp_jsonpath_error    exception;

  -- Call using objt_id if you have available
  procedure process_expressions
  ( pi_objt_id      flow_objects.objt_id%type default null
  , pi_set          flow_object_expressions.expr_set%type
  , pi_prcs_id      flow_processes.prcs_id%type
  , pi_sbfl_id      flow_subflows.sbfl_id%type
  , pi_step_key     flow_subflows.sbfl_step_key%type
  , pi_var_scope    flow_subflows.sbfl_scope%type
  , pi_expr_scope   flow_subflows.sbfl_scope%type
  );

  -- oterwise overload provided, usung objt_bpmn_id...
  procedure process_expressions
  ( pi_objt_bpmn_id flow_objects.objt_bpmn_id%type
  , pi_set          flow_object_expressions.expr_set%type
  , pi_prcs_id      flow_processes.prcs_id%type
  , pi_sbfl_id      flow_subflows.sbfl_id%type
  , pi_step_key     flow_subflows.sbfl_step_key%type
  , pi_var_scope    flow_subflows.sbfl_scope%type
  , pi_expr_scope   flow_subflows.sbfl_scope%type
  );

end flow_expressions;
/

create or replace package flow_gateways
/* 
-- Flows for APEX - flow_gateways.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright MT AG, 2021-2022.
-- (c) Copyright Flowquest Limited. 2024-25
--
-- Created    06-May-2021  Richard Allen (Flowquest, for MT AG)
-- Modified   20-Jan-2024  Richard Allen, Flowquest Limited
--
*/
  authid definer
  accessible by (flow_engine, flow_settings, flow_rewind )
as 

procedure process_para_incl_Gateway
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  );
procedure process_exclusiveGateway
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  );

 procedure process_eventBasedGateway
  ( p_sbfl_info  in flow_subflows%rowtype
  , p_step_info  in flow_types_pkg.flow_step_info
  );

procedure get_nearest_previous_gateway
  ( pi_sbfl_rec                 in  flow_subflows%rowtype
  , po_nearest_gateway_bpmn_id out flow_objects.objt_bpmn_id%type
  , po_nearest_gateway_type    out flow_objects.objt_tag_name%type
  , po_nearest_gateway_name    out flow_objects.objt_name%type
  , po_num_steps               out integer
  );

procedure get_nearest_previous_opening_parincl_gateway
  ( pi_sbfl_rec                in  flow_subflows%rowtype
  , po_nearest_gateway_bpmn_id out flow_objects.objt_bpmn_id%type
  , po_nearest_gateway_type    out flow_objects.objt_tag_name%type
  , po_nearest_gateway_name    out flow_objects.objt_name%type
  , po_num_steps               out integer
  );

function get_matching_opening_gateway
  ( pi_sbfl_rec       in flow_subflows%rowtype
  ) return flow_objects.objt_bpmn_id%type;

end flow_gateways;
/

create or replace package flow_globals
/* 
-- Flows for APEX - flow_globals.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright MT AG, 2021-2022.
-- (c) Copyright Flowquest Limited and / or its affiliates. 2021-2026.
--
-- Created    25-Aug-2021  Richard Allen (Flowquest, for MT AG)
-- Modified   12-Apr-2022  Richard Allen (Oracle)
-- Modified   19-May-2025  Richard Allen (Flowquest Limited)
--
*/
  authid definer
as

  process_id       flow_processes.prcs_id%type;
  subflow_id       flow_subflows.sbfl_id%type;
  step_key         flow_subflows.sbfl_step_key%type;
  scope            flow_subflows.sbfl_scope%type;
  rest_call        boolean;
  loop_counter     flow_subflows.sbfl_loop_counter%type;
  input_parameters flow_subflows.sbfl_task_input_parameters%type;
  output_parameters flow_subflows.sbfl_task_output_parameters%type;

  throw_bpmn_error_event exception;
  pragma EXCEPTION_INIT(throw_bpmn_error_event, -20101);
  request_stop_engine exception;
  pragma EXCEPTION_INIT(request_stop_engine, -20003);

  function business_ref
  (pi_scope       flow_subflows.sbfl_scope%type default 0)
  return flow_process_variables.prov_var_vc2%type;

  function business_ref
  (pi_sbfl_id     flow_subflows.sbfl_id%type)
  return flow_process_variables.prov_var_vc2%type;

  function input_parameter
  ( pi_parameter_name in varchar2
  ) return varchar2;

  procedure set_output_parameter
  ( pi_parameter_name in varchar2
  , pi_value          in varchar2
  );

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
  );

  procedure set_output_parameter_object
  ( pi_parameter_name  in varchar2
  , pi_object_json     in clob
  );

  function get_output_parameters
  return flow_subflows.sbfl_task_output_parameters%type;

  procedure set_context
  ( pi_prcs_id         in flow_processes.prcs_id%type
  , pi_sbfl_id         in flow_subflows.sbfl_id%type default null
  , pi_step_key        in flow_subflows.sbfl_step_key%type default null
  , pi_scope           in flow_subflows.sbfl_scope%type default null
  , pi_loop_counter    in flow_subflows.sbfl_loop_counter%type default null
  , pi_input_parameters in flow_subflows.sbfl_task_input_parameters%type default null
  );

  procedure set_context
  ( pi_sbfl_rec     in flow_subflows%rowtype
  );

  procedure set_step_error
  ( p_has_error  in boolean default false
  );

  function get_step_error
  return boolean;

  procedure set_is_recursive_step
  ( p_is_recursive_step  in boolean default false
  );

  function get_is_recursive_step
  return boolean;

  procedure set_is_async_session
  ( p_is_async_session  in boolean default false
  );

  function get_is_async_session
  return boolean;

  procedure set_call_origin
  (
    p_origin in varchar2
  );

  procedure unset_call_origin;
  
end flow_globals;
/

create or replace package flow_instances_util_ee
/* 
-- Flows for APEX - flow_instances_util_ee.pks
-- 
-- (c) Copyright Flowquest Limited and / or its affiliates, 2025.
-- Package Spec released under Flows for APEX Community Edition MIT licence.
--
-- Created  28-jan-2025  Richard Allen (Flowquest Limited)
--
*/
is 
  procedure suspend_process 
  ( p_process_id   in flow_processes.prcs_id%type
  , p_comment      in flow_instance_event_log.lgpr_comment%type default null
  );

  procedure resume_process 
  ( p_process_id   in flow_processes.prcs_id%type
  , p_comment      in flow_instance_event_log.lgpr_comment%type default null
  );


end flow_instances_util_ee;
/

create or replace package flow_instances
/* 
-- Flows for APEX - flow_instances.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022-2023.
-- (c) Copyright MT AG, 2021-2022.
--
-- Created 25-May-2021  Richard Allen (Flowquest) for  MT AG  - refactor from flow_engine
--
*/
  authid definer
  accessible by ( flow_api_pkg, flow_admin_api, flow_engine, flow_proc_vars_int 
                , flow_diagram, flow_message_util_ee, flow_instances_util_ee 
                , flow_rewind
                )
as

  function create_process
    ( p_dgrm_id         in flow_diagrams.dgrm_id%type
    , p_prcs_name       in flow_processes.prcs_name%type default null
    , p_logging_level   in flow_processes.prcs_logging_level%type default null
    , p_starting_object in flow_objects.objt_bpmn_id%type default null
    , p_auto_commit     in boolean default true
    ) return flow_processes.prcs_id%type
    ;

  procedure start_process
    ( p_process_id             in flow_processes.prcs_id%type
    , p_event_starting_object  in flow_objects.objt_bpmn_id%type default null    -- only for messageStart, etc.
    , p_is_recursive_step      in boolean default false
    );

  procedure reset_process
    ( p_process_id  in flow_processes.prcs_id%type
    , p_comment     in flow_instance_event_log.lgpr_comment%type default null
    );

  procedure terminate_process
    ( p_process_id  in flow_processes.prcs_id%type
    , p_comment     in flow_instance_event_log.lgpr_comment%type default null
    );

  procedure delete_process
    (
      p_process_id  in flow_processes.prcs_id%type
    , p_comment     in flow_instance_event_log.lgpr_comment%type default null
    );

  procedure suspend_process
    (
      p_process_id  in flow_processes.prcs_id%type
    , p_comment     in flow_instance_event_log.lgpr_comment%type default null
    );

  procedure resume_process
    (
      p_process_id  in flow_processes.prcs_id%type
    , p_comment     in flow_instance_event_log.lgpr_comment%type default null
    );

  procedure reset_process_to_running
    (
      p_subflow_rec  in flow_subflows%rowtype 
    , p_comment      in flow_instance_event_log.lgpr_comment%type default null
    );

  procedure set_priority
    (
      p_process_id  in flow_processes.prcs_id%type
    , p_priority    in flow_processes.prcs_priority%type
    );

  function priority
    ( p_process_id  in flow_processes.prcs_id%type
    ) return flow_processes.prcs_priority%type
    ;

  procedure set_due_on
    (
      p_process_id  in flow_processes.prcs_id%type
    , p_due_on      in flow_processes.prcs_due_on%type
    );

  function due_on
    ( p_process_id  in flow_processes.prcs_id%type
    ) return flow_processes.prcs_due_on%type
    ;

  function status
    ( p_process_id  in flow_processes.prcs_id%type
    ) return flow_processes.prcs_status%type
    ;

  procedure set_was_altered
    (
      p_process_id  in flow_processes.prcs_id%type
    );

  procedure set_logging_level
    (
      p_process_id     in flow_processes.prcs_id%type
    , p_logging_level  in flow_processes.prcs_logging_level%type
    );

end flow_instances;
/

create or replace package flow_iteration
as
/* 
-- Flows for APEX Enterprise Edition - flow_iteration.pks
-- 
-- (c) Copyright Flowquest Consulting Limited, 2024.
--
-- Created    30-Jan-2024  Richard Allen (Flowquest)
--
*/

  procedure add_iteration_to_step_info
  ( p_step_info             in out NOCOPY flow_types_pkg.flow_step_info
  , p_sbfl_rec              in            flow_subflows%rowtype
  , p_iteration_is_complete in            boolean default false
  );

  function get_iteration_id 
  ( p_prcs_id        in flow_processes.prcs_id%type
  , p_iobj_id        in flow_iterated_objects.iobj_id%type 
  , p_loop_counter   in flow_subflows.sbfl_loop_counter%type 
  ) return flow_iterations.iter_id%type;

  procedure parallel_split
  ( p_subflow_id            in flow_subflows.sbfl_id%type 
  , p_sbfl_info             in flow_subflows%rowtype
  , p_step_info             in flow_types_pkg.flow_step_info
  );

  function parallel_merge
  ( p_sbfl_info             in flow_subflows%rowtype
  , p_step_info             in flow_types_pkg.flow_step_info
  ) return varchar2; -- returns forward status 'wait' or 'proceed'

  function sequential_init
  ( p_sbfl_info             in flow_subflows%rowtype
  , p_step_info             in flow_types_pkg.flow_step_info
  ) return flow_types_pkg.t_iteration_status;

  procedure sequential_start_step
  ( p_sbfl_info             in flow_subflows%rowtype
  );

  function sequential_complete_step
  ( p_sbfl_info             in flow_subflows%rowtype
  ) return flow_types_pkg.t_iteration_status;

  procedure sequential_close_iteration
  ( p_sbfl_info             in flow_subflows%rowtype
  , p_step_info             in flow_types_pkg.flow_step_info
  );

  function loop_init
  ( p_sbfl_info             in flow_subflows%rowtype
  , p_step_info             in flow_types_pkg.flow_step_info
  ) return flow_types_pkg.t_iteration_status;

  procedure loop_start_step
  ( p_sbfl_info            in flow_subflows%rowtype
  );

  function loop_complete_step
  ( p_sbfl_info             in flow_subflows%rowtype
  ) return flow_types_pkg.t_iteration_status;
  
  function get_iteration_array
  ( pi_prcs_id              in flow_processes.prcs_id%type
  , pi_sbfl_id              in flow_subflows.sbfl_id%type
  , pi_scope                in flow_subflows.sbfl_scope%type 
  , pi_prov_var_name        in flow_process_variables.prov_var_name%type 
  ) return sys.json_array_t;  


  procedure set_iteration_status 
  ( pi_prcs_id          in flow_processes.prcs_id%type
  , pi_sbfl_id          in flow_subflows.sbfl_id%type default null
  , pi_step_key         in flow_subflows.sbfl_step_key%type default null
  , pi_scope            in flow_subflows.sbfl_scope%type
  , pi_prov_var_name    in flow_process_variables.prov_var_name%type
  , pi_loop_counter     in flow_subflows.sbfl_loop_counter%type
  , pi_new_status       in varchar2
  , pi_iobj_id          in flow_iterated_objects.iobj_id%type default null -- remove default null later
  );

end flow_iteration;
/

create or replace package flow_log_admin 
  /* 
  -- Flows for APEX - flow_log_admin.pks
  -- 
  -- (c) Copyright Oracle Corporation and / or its affiliates, 2023.

  --
  -- Created    18-Feb-2021  Richard Allen (Oracle)
  --
  -- Package flow_log_admin manaes the Flows for APEX log tables, including
  --    - creation of instance archive summary
  --    - archiving of instance logs
  --    - purging of instance log tables 
  */  
  authid definer
  accessible by ( flow_admin_api, flow_instances , flow_diagram, flow_logging)
  as

  e_archive_destination_null      exception;
  e_archive_bad_destination_json  exception; 
  e_upload_failed_exception       exception;

  function get_instance_json_summary
  ( p_process_id        in flow_processes.prcs_id%type
  ) return clob;

  -- archive_completed_instances is normally called by apex_automations after midnight
  -- each day to prepare archive summaries for all processes that completed or terminated during
  -- the previous day.  This can be done without specifying any parameters.
  --
  -- p_process_id should only be specified when you need to archive a specific process.  
  -- Use Case for this is if a process instance is deleted (flow_api_pkg.flow_delete), archiving is enabled
  -- and the instance has not yet been archived. Call archive_completed_instances specifying the process ID.

  procedure archive_completed_instances
  ( p_completed_before         in date default trunc(sysdate)
  , p_process_id               in flow_processes.prcs_id%type default null  
  );

  procedure purge_instance_logs
  ( p_retention_period_days  in number default null
  );

  procedure purge_message_logs
  ( p_retention_period_days    in number default null
  );

  procedure purge_rest_logs
  ( p_retention_period_days    in number default null
  );

  function archive_bpmn_diagram
  ( p_dgrm_id            flow_diagrams.dgrm_id%type
  , p_dgrm_content       flow_diagrams.dgrm_content%type
  ) return flow_flow_event_log.lgfl_dgrm_archive_location%type;

end flow_log_admin;
/

create or replace package flow_logging
/* 
-- Flows for APEX - flow_logging.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022-2023.
-- (c) Copyright MT AG, 2021-2022.
-- (c) Copyright Flowquest Limited and / or its affiliates, 2025.
--
-- Created 29-Jul-2021  Richard Allen (Flowquest) for  MT AG  
-- Updated 10-Feb-2023  Richard Allen, Oracle
-- Updated 25-Feb-2025  Richard Allen, Flowquest Limited
--
*/
  authid definer
  accessible by ( flow_diagram, flow_engine, flow_instances, flow_proc_vars_int, flow_expressions 
                , flow_boundary_events, flow_gateways, flow_tasks, flow_errors, flow_timers_pkg
                , flow_call_activities, flow_subprocesses , flow_usertask_pkg, flow_settings
                , flow_iteration, flow_instances_util_ee, flow_rewind, flow_reservations 
                , flow_message_util_ee, flow_async_tasks_ee, flow_adhoc_subprocesses
                , flow_adhoc_subprocesses_ai )
as

  procedure log_diagram_event
  ( p_dgrm_id           in flow_diagrams.dgrm_id%type
  , p_dgrm_name         in flow_diagrams.dgrm_name%type default null
  , p_dgrm_version      in flow_diagrams.dgrm_version%type default null
  , p_dgrm_status       in flow_diagrams.dgrm_status%type default null
  , p_dgrm_category     in flow_diagrams.dgrm_category%type default null
  , p_dgrm_content      in flow_diagrams.dgrm_content%type default null
  , p_comment           in flow_flow_event_log.lgfl_comment%type default null
  );


  procedure log_instance_event
  ( p_process_id        in flow_subflow_log.sflg_prcs_id%type
  , p_objt_bpmn_id      in flow_objects.objt_bpmn_id%type default null
  , p_event             in flow_instance_event_log.lgpr_prcs_event%type 
  , p_event_level       in flow_processes.prcs_logging_level%type
  , p_comment           in flow_instance_event_log.lgpr_comment%type default null
  , p_error_info        in flow_instance_event_log.lgpr_error_info%type default null
  );

  procedure log_step_completion
  ( p_process_id          in flow_subflow_log.sflg_prcs_id%type
  , p_subflow_id          in flow_subflow_log.sflg_sbfl_id%type
  , p_completed_object    in flow_subflow_log.sflg_objt_id%type
  , p_iteration_status    in flow_types_pkg.t_iteration_status default null
  , p_matching_object     in flow_objects.objt_bpmn_id%type default null
  , p_notes               in flow_subflow_log.sflg_notes%type default null
  , p_log_to_subflow_log  in boolean default true
  );

  procedure log_step_event
  ( p_sbfl_rec         in flow_subflows%rowtype
  , p_event            in flow_instance_event_log.lgpr_prcs_event%type
  , p_event_level      in flow_processes.prcs_logging_level%type
  , p_comment          in flow_instance_event_log.lgpr_comment%type default null
  , p_error_info       in flow_instance_event_log.lgpr_error_info%type default null
  , p_new_reservation  in flow_subflows.sbfl_reservation%type default null
  , p_new_due_on       in flow_subflows.sbfl_due_on%type default null
  , p_new_priority     in flow_subflows.sbfl_priority%type default null
  );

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
  );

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
  );

end flow_logging;
/

create or replace package flow_message_flow as
/* 
-- Flows for APEX - flow_message_flow.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2023.
-- (c) Copyright Flowquest Limited and / or its affiliates, 2024-2025.
--
-- Created  04-Mar-2023  Richard Allen (Oracle Corporation)
-- Edited      May 2024  Richard Allen (Flowquest)
*/

  type t_subscription_details is record
  ( message_name  flow_message_subscriptions.msub_message_name%type
  , key_name      flow_message_subscriptions.msub_key_name%type
  , key_value     flow_message_subscriptions.msub_key_value%type
  , prcs_id       flow_message_subscriptions.msub_prcs_id%type
  , sbfl_id       flow_message_subscriptions.msub_sbfl_id%type
  , step_key      flow_message_subscriptions.msub_step_key%type
  , dgrm_id       flow_message_subscriptions.msub_dgrm_id%type
  , callback      flow_message_subscriptions.msub_callback%type
  , callback_par  flow_message_subscriptions.msub_callback_par%type
  , payload_var   flow_message_subscriptions.msub_payload_var%type
  );   

  type t_flow_simple_message is record
  ( endpoint        flow_types_pkg.t_vc200
  , message_name    flow_message_subscriptions.msub_message_name%type
  , key_name        flow_message_subscriptions.msub_key_name%type
  , key_value       flow_message_subscriptions.msub_key_value%type
  , payload_is_json boolean
  , payload         clob 
  );  

  e_msgflow_msg_not_correlated exception;
  e_msgflow_correlated_msg_locked exception;
  e_msgflow_mag_already_consumed exception;
  e_msgflow_feature_requires_ee exception;

  function subscribe
  ( p_subscription_details     in t_subscription_details
  ) return flow_message_subscriptions.msub_id%type;

  procedure receive_message
  ( p_message_name  flow_message_subscriptions.msub_message_name%type
  , p_key_name      flow_message_subscriptions.msub_key_name%type
  , p_key_value     flow_message_subscriptions.msub_key_value%type
  , p_payload       clob default null
  );

  procedure send_message
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  );

end flow_message_flow;
/

create or replace package flow_message_util_ee
/* 
-- Flows for APEX - flow_message_util_ee.pks
-- 
-- (c) Copyright Flowqueat Limited and / or its affiliates, 2024-2025.
-- Package Spec released under Flows for APEX Community Edition MIT licence.
--
-- Created  06-May-2024  Richard Allen (Flowquest Limited)
--
*/
as
    procedure enqueue_correlated_message 
    ( p_corr_msg  in flow_t_correlated_message
    );

    procedure dequeue_correlated_message 
    ( context  raw
    , reginfo  sys.aq$_reg_info
    , descr    sys.aq$_descriptor
    , payload  raw
    , payloadl number
    ); 

    procedure dequeue_instance_correlated_messages
    ( p_process_id  in flow_processes.prcs_id%type
    );

    function correlate_start_event
    ( p_msg  flow_message_flow.t_flow_simple_message
    ) return flow_message_subscriptions%rowtype;

    procedure b_event_save_payload_and_callback
    ( p_corr_msg       in flow_t_correlated_message
    , p_current        in flow_objects.objt_bpmn_id%type 
    , p_scope          in flow_subflows.sbfl_scope%type
    );

    procedure start_event_save_payload_and_callback
    ( p_corr_msg       in flow_t_correlated_message
    );

    procedure cancel_diagram_subscriptions
    ( p_dgrm_id        in flow_diagrams.dgrm_id%type
    , p_callback       in flow_message_subscriptions.msub_callback%type
    );

    procedure end_event_send_message
    ( p_sbfl_info     in flow_subflows%rowtype
    , p_step_info     in flow_types_pkg.flow_step_info
    );
    
end flow_message_util_ee;
/

create or replace package flow_message_util
/* 
-- Flows for APEX - flow_message_util
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2023.
-- (c) Copyright Flowquest Limited and / or ts affiliates, 2025.
--
-- Created  04-Mar-2023  Richard Allen (Oracle Corporation)
-- Edited   18-Jan-2025  Richard Allen (Flowquest)
--
-- Contains utility and common routines for messageFlow used by
-- bpmn:sendTask, bpmn:receiveTask, message catch and throw events, message start events, etc.
--
*/
  accessible by ( flow_message_flow, flow_tasks, flow_engine , flow_instances 
                , flow_engine_util , flow_boundary_events , flow_diagram
                , flow_message_util_ee , flow_rewind )
as  

  function get_msg_subscription_details
  ( p_msg_object_bpmn_id        flow_objects.objt_bpmn_id%type
  , p_dgrm_id                   flow_diagrams.dgrm_id%type
  , p_sbfl_info                 flow_subflows%rowtype
  ) return flow_message_flow.t_subscription_details;

  function prepare_message
  ( p_msg_object_bpmn_id        flow_objects.objt_bpmn_id%type
  , p_dgrm_id                   flow_diagrams.dgrm_id%type
  , p_sbfl_info                 flow_subflows%rowtype
  ) return flow_message_flow.t_flow_simple_message;

  procedure lock_subscription
  ( p_process_id                 flow_processes.prcs_id%type
  , p_subflow_id                 flow_subflows.sbfl_id%type
  );
  
  procedure cancel_subscription
  ( p_process_id                 flow_processes.prcs_id%type
  , p_subflow_id                 flow_subflows.sbfl_id%type
  );

  procedure cancel_subscription
  ( p_msub_id                    flow_message_subscriptions.msub_id%type
  );

  procedure lock_instance_subscriptions
  ( p_process_id                 flow_processes.prcs_id%type
  );
  procedure cancel_instance_subscriptions
  ( p_process_id                 flow_processes.prcs_id%type
  );

  procedure save_payload
  ( p_process_id             in  flow_processes.prcs_id%type
  , p_subflow_id             in  flow_subflows.sbfl_id%type default null
  , p_payload_var            in  flow_process_variables.prov_var_name%type
  , p_payload                in  clob
  , p_scope                  in  flow_subflows.sbfl_scope%type default 0
  , p_objt_bpmn_id           in  flow_objects.objt_bpmn_id%type 
  );

  procedure autonomous_write_to_messageflow_log
  ( p_message_name           in  flow_message_received_log.lgrx_message_name%type 
  , p_key_name               in  flow_message_received_log.lgrx_key_name%type   
  , p_key_value              in  flow_message_received_log.lgrx_key_value%type 
  , p_payload                in  flow_message_received_log.lgrx_payload%type 
  , p_was_correlated         in  flow_message_received_log.lgrx_was_correlated%type    
  , p_prcs_id                in  flow_message_received_log.lgrx_prcs_id%type 
  , p_sbfl_id                in  flow_message_received_log.lgrx_sbfl_id%type    
  );

  procedure intermed_save_payload_and_callback
   ( p_corr_msg       in flow_t_correlated_message
   , p_current        in flow_objects.objt_bpmn_id%type 
   , p_scope          in flow_subflows.sbfl_scope%type
   );

  function correlate_received_message  
  ( p_msg     in  flow_message_flow.t_flow_simple_message
  ) return flow_t_correlated_message;

  procedure handle_correlated_message
  ( p_corr_msg             in  flow_t_correlated_message
  );

  procedure log_received_message
  ( p_received_message in flow_message_flow.t_flow_simple_message
  , p_subscription     in flow_message_subscriptions%rowtype
  , p_was_correlated   in boolean
  );
  
end flow_message_util;
/

create or replace package flow_migrate_xml_pkg
  authid definer
as
  procedure migrate_xml(
    p_dgrm_content in out clob
  , p_has_changed out boolean
  );
end flow_migrate_xml_pkg;
/

create or replace package flow_parameters
  authid definer
as 
/* 
-- Flows for APEX - flow_parameters.pks
-- 
-- (c) Copyright Flowquest Limited and / or its affiliates. 2026.
--
-- Created    07-Feb-2026  Richard Allen (Flowquest Limited)
--
-- Package for processing BPMN task input/output parameters
*/

  -- Process input parameters by combining user input with process variables, static values, etc.
  function process_input_parameters
  (
    pi_parameter_definitions  in clob -- JSON array from objt_attributes.inputParameters
  , pi_user_input_data        in clob -- JSON object with user-provided values  
  , pi_process_id             in flow_processes.prcs_id%type
  , pi_subflow_id             in flow_subflows.sbfl_id%type default null
  , pi_scope                  in flow_subflows.sbfl_scope%type default 0
  , pi_allow_user_input       in boolean default true
  ) return clob; -- Complete JSON object with all parameter values

  -- Get JSON schema for user input fields only (for APEX UI generation)
  function get_user_input_schema
  (
    pi_parameter_definitions  in clob -- JSON array from objt_attributes.inputParameters
  ) return clob; -- JSON Schema for user input fields only

  -- Validate parameter values against their definitions
  function validate_parameters
  (
    pi_parameter_definitions  in clob -- JSON array from objt_attributes
  , pi_parameter_values       in clob -- JSON object with parameter values
  ) return boolean;

  -- Get parameter definition from object attributes
  function get_input_parameter_definitions
  (
    pi_objt_id                in flow_objects.objt_id%type
  ) return clob; -- JSON array of input parameter definitions

  function get_output_parameter_definitions  
  (
    pi_objt_id                in flow_objects.objt_id%type
  ) return clob; -- JSON array of output parameter definitions

  -- Convert parameter definitions to JSON Schema
  function parameters_to_json_schema
  (
    pi_parameters      in clob
  , pi_user_data_only  in boolean default false
  ) return clob;

  function parameters_to_json_schema
  (
    pi_parameters        in clob
  , pi_user_data_only_yn in varchar2 default 'N'
  ) return clob;

end flow_parameters;
/
create or replace package flow_parser_util
  authid definer
as
-- Holds all types needed during parsing and utility methods
-- The types are fitted to use natural keys
-- and are converted using the utility methods

-- Types
 type t_objt_rec is
    record
    (
      objt_name           flow_types_pkg.t_vc200
    , objt_tag_name       flow_types_pkg.t_bpmn_id
    , objt_parent_bpmn_id flow_types_pkg.t_bpmn_id
    , objt_sub_tag_name   flow_types_pkg.t_bpmn_id
    , objt_attached_to    flow_types_pkg.t_bpmn_id
    , objt_interrupting   flow_types_pkg.t_boolean_num
    , objt_attributes     sys.json_object_t
    );
  type t_objt_tab is table of t_objt_rec index by flow_types_pkg.t_bpmn_id;

  type t_expr_rec is
    record
    (
      expr_set         flow_object_expressions.expr_set%type
    , expr_order       flow_object_expressions.expr_order%type
    , expr_var_name    flow_object_expressions.expr_var_name%type
    , expr_var_type    flow_object_expressions.expr_var_type%type
    , expr_type        flow_object_expressions.expr_type%type
    , expr_expression  flow_object_expressions.expr_expression%type
    , expr_source_type flow_object_expressions.expr_source_type%type
    , expr_source      flow_object_expressions.expr_source%type
    );
  type t_expr_tab is table of t_expr_rec index by pls_integer;
  type t_objt_expr_tab is table of t_expr_tab index by flow_types_pkg.t_bpmn_id;

  type t_conn_rec is
    record
    (
      conn_name        flow_types_pkg.t_vc200
    , conn_src_bpmn_id flow_types_pkg.t_bpmn_id
    , conn_tgt_bpmn_id flow_types_pkg.t_bpmn_id
    , conn_tag_name    flow_types_pkg.t_bpmn_id
    , conn_origin      flow_types_pkg.t_bpmn_id
    , conn_sequence    number
    , conn_attributes  sys.json_object_t
    );
  type t_conn_tab is table of t_conn_rec index by flow_types_pkg.t_bpmn_id;

  type t_bpmn_ref_tab is table of flow_types_pkg.t_bpmn_id index by flow_types_pkg.t_bpmn_id;
  type t_bpmn_id_tab is table of number index by flow_types_pkg.t_bpmn_id;

  type t_id_lookup_tab is table of number index by flow_types_pkg.t_bpmn_id;

  -- Methods
  procedure split_property_name
  (
    pi_property_name  in        varchar2
  , po_namespace     out nocopy varchar2
  , po_key           out nocopy varchar2
  );

  function get_property_key( pi_property_name in varchar2 )
    return varchar2;

  procedure guarantee_apex_object
  (
    pio_attributes in out nocopy sys.json_object_t
  );

  procedure guarantee_bpmn_object
  (
    pio_attributes in out nocopy sys.json_object_t
  );

  procedure guarantee_named_object
  (
    pio_attributes in out nocopy sys.json_object_t
  , pi_key         in varchar2
  );

  function get_lines_array
  (
    pi_str in clob
  ) return sys.json_array_t;

  procedure property_to_json
  (
    pi_property_name  in varchar2
  , pi_value          in clob
  , po_namespace     out nocopy varchar2
  , po_key           out nocopy varchar2
  , po_json_element  out nocopy sys.json_element_t
  );

  procedure log
  (
    pi_plog_dgrm_id    in flow_parser_log.plog_dgrm_id%type
  , pi_plog_bpmn_id    in flow_parser_log.plog_bpmn_id%type
  , pi_plog_parse_step in flow_parser_log.plog_parse_step%type
  , pi_plog_payload    in flow_parser_log.plog_payload%type
  );

  procedure log
  (
    pi_plog_dgrm_id    in flow_parser_log.plog_dgrm_id%type
  , pi_plog_bpmn_id    in flow_parser_log.plog_bpmn_id%type
  , pi_plog_parse_step in flow_parser_log.plog_parse_step%type
  , pi_plog_payload    in sys.xmltype
  );

  function is_log_enabled
    return boolean
  ;

  procedure clear_log
  (
    pi_plog_dgrm_id in flow_parser_log.plog_dgrm_id%type
  );
  
end flow_parser_util;
/

create or replace package flow_plsql_runner_pkg
  authid current_user
as

  e_plsql_script_requested_stop exception;
  pragma EXCEPTION_INIT(e_plsql_script_requested_stop, -20000);

  e_plsql_script_failed exception;
  pragma EXCEPTION_INIT(e_plsql_script_failed, -20002);

  function get_current_prcs_id
    return flow_processes.prcs_id%type
  ;
  pragma deprecate (get_current_prcs_id, 'flow_plsql_runner_pkg.get_current_prcs_id is deprecated.  Use flow_globals.process_id instead');

  function get_current_sbfl_id
    return flow_subflows.sbfl_id%type
  ;
  pragma deprecate (get_current_sbfl_id, 'flow_plsql_runner_pkg.get_current_sbfl_id is deprecated.  Use flow_globals.subflow_id instead');
  
  procedure run_task_script
  (
    pi_sbfl_rec in flow_subflows%rowtype
  , pi_objt_id  in flow_objects.objt_id%type
  );

end flow_plsql_runner_pkg;
/

create or replace package flow_process_vars
  authid definer
as /* 
-- Flows for APEX - flow_process_vars.pkb
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright MT AG, 2020-2022.
-- (c) Copyright Flowquest Consulting Limited and / or its affiliates.  2020-2024.
-- (c) Copyright Insum Solutions 2020-2024.
--
-- Created 22-SEP-2020  Richard Allen (Flowquest) 
-- Edited  13-APR-2022 - Richard Allen (Oracle)
-- edited  24-May-2024 - Richard Allen (Flowquest)
-- edited  18-Sep-2024 - Louis Moreaux (Insum Solutions)
--
*/
/*
**
**        PROCESS VARIABLE SYSTEM (get / set / etc)
**        Process Variable System API for Application Developers
**
*/ 
 
/**
PROCESS VARIABLE SYSTEM API
===========================

The `flow_process_vars` package give you access to be able to set and get Process Variables making up the Flows for APEX Process Variable System.help

**/

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type                      -- Process ID
, pi_var_name   in flow_process_variables.prov_var_name%type        -- Name of the process variable
, pi_vc2_value  in flow_process_variables.prov_var_vc2%type         -- Value of variable (VARCHAR2)
, pi_scope      in flow_process_variables.prov_scope%type default 0 -- Variable Scope, defaults to 0 
);
/**
SIGNATURE 1a - VARCHAR2 - Using Scope.

This procedure is used to set a VARCHAR2 value of a process variable using a supplied scope (defaulting to 0, the top level scope) 

EXAMPLE

This example will set the value of the process variable "MY_VAR" to "MY_VAR_VALUE" in the process instance ID 1 in scope 0.

```sql
begin
   flow_process_vars.set_var(
        pi_prcs_id   => 1
      , pi_var_name  => 'MY_VAR'
      , pi_scope     => 0
      , pi_vc2_value => 'MY_VAR_VALUE'
   );
end;
```
**/

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type                -- Process ID
, pi_var_name   in flow_process_variables.prov_var_name%type  -- Name of the process variable
, pi_vc2_value  in flow_process_variables.prov_var_vc2%type   -- Value of variable (VARCHAR2)
, pi_sbfl_id    in flow_subflows.sbfl_id%type                 -- Subflow ID, used to set scope
);
/**
SIGNATURE 1b - VARCHAR2 - Using Subflow_id.

This procedure is used to set a VARCHAR2 value of a process variable, using the current `subflow_id` to set the correct scope.   This will look up the current scope for this subflow, before setting the process variable.

EXAMPLE

This example will set the value of the process variable "MY_VAR" to "MY_VAR_VALUE" in the process instance ID 1, with a scope used in subflow 12.

```sql
begin
   flow_process_vars.set_var(
        pi_prcs_id   => 1
      , pi_var_name  => 'MY_VAR'
      , pi_sbfl_id   => 12
      , pi_vc2_value => 'MY_VAR_VALUE'
   );
end;
```

**/
procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type                       -- Process ID
, pi_var_name   in flow_process_variables.prov_var_name%type         -- Name of the process variable
, pi_num_value  in flow_process_variables.prov_var_num%type          -- Value of variable (NUMBER)
, pi_scope      in flow_process_variables.prov_scope%type default 0  -- Variable Scope, defaults to 0
);
/**
SIGNATURE 2a - NUMBER - Using Scope.

This procedure is used to set a NUMBER value of a process variable using a supplied scope (defaulting to 0, the top level scope) 

EXAMPLE

This example will set the value of the process variable "MY_VAR" to 1234 in the process instance ID 1 in scope 0.

```sql
begin
   flow_process_vars.set_var(
        pi_prcs_id   => 1
      , pi_var_name  => 'MY_VAR'
      , pi_scope     => 0
      , pi_num_value => 1234
   );
end;
```
**/

procedure set_var
( pi_prcs_id   in flow_processes.prcs_id%type               -- Process ID
, pi_var_name  in flow_process_variables.prov_var_name%type -- Name of the process variable
, pi_num_value in flow_process_variables.prov_var_num%type  -- Value of the variable (NUMBER)
, pi_sbfl_id   in flow_subflows.sbfl_id%type                -- Subflow ID, used to set scope
);
/**
SIGNATURE 2b - NUMBER - Using Subflow_id.

This procedure is used to set a NUMBER value of a process variable using a supplied using the current `subflow_id` to set the correct scope.   This will look up the current scope for this subflow, before setting the process variable.

EXAMPLE

This example will set the value of the process variable "MY_VAR" to 1234 in the process instance ID 1, with a scope used in subflow 12.

```sql
begin
   flow_process_vars.set_var(
        pi_prcs_id   => 1
      , pi_var_name  => 'MY_VAR'
      , pi_sbfl_id   => 12
      , pi_num_value => 1234
   );
end;
```
**/

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type                      -- Process ID
, pi_var_name   in flow_process_variables.prov_var_name%type        -- Name of the process variable
, pi_date_value in flow_process_variables.prov_var_date%type        -- Value of the variable (DATE)
, pi_scope      in flow_process_variables.prov_scope%type default 0 -- Variable Scope, defaults to 0
);
/**
SIGNATURE 3a - DATE - Using Scope.

This procedure is used to set a DATE value of a process variable using a supplied scope (defaulting to 0, the top level scope) 

EXAMPLE

This example will set the value of the process variable "MY_DATE" to the current date, sysdate, in the process instance ID 1 in scope 0.

```sql
begin
   flow_process_vars.set_var(
        pi_prcs_id    => 1
      , pi_var_name   => 'MY_DATE'
      , pi_scope      => 0
      , pi_date_value => sysdate
   );
end;
```
**/


procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type                -- Process ID
, pi_var_name   in flow_process_variables.prov_var_name%type  -- Name of the process variable
, pi_date_value in flow_process_variables.prov_var_date%type  -- Value of the variable (DATE)
, pi_sbfl_id    in flow_subflows.sbfl_id%type                 -- Subflow ID, used to set scope
);
/**
SIGNATURE 3b - DATE - Using Subflow_id.

This procedure is used to set a DATE value of a process variable using the current `subflow_id` to set the correct scope.   This will look up the current scope for this subflow, before setting the process variable.

EXAMPLE

This example will set the value of the process variable "MY_DATE" to the current date, sysdate, in the process instance ID 1, with a scope used in subflow 12.
```sql
begin
   flow_process_vars.set_var(
        pi_prcs_id    => 1
      , pi_var_name   => 'MY_DATE'
      , pi_sbfl_id    => 1
      , pi_date_value => sysdate
   );
end;
```
**/
  
procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type                      -- Process ID
, pi_var_name   in flow_process_variables.prov_var_name%type        -- Name of the process variable
, pi_clob_value in flow_process_variables.prov_var_clob%type        -- Value of the variable (CLOB)
, pi_scope      in flow_process_variables.prov_scope%type default 0 -- Variable Scope, defaults to 0
);
/**
SIGNATURE 4a - CLOB - Using Scope.

This procedure is used to set a CLOB value of a process variable using a supplied scope (defaulting to 0, the top level scope) 

EXAMPLE

This example will set the value of the process variable "MY_CLOB" to the CLOB provided for the process instance ID 1 in scope 0.

```sql
begin
   flow_process_vars.set_var(
        pi_prcs_id    => 1
      , pi_var_name   => 'MY_CLOB'
      , pi_scope      => 0
      , pi_clob_value => to_clob('This is a long text')
   );
end;
```
**/

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type                -- Process ID
, pi_var_name   in flow_process_variables.prov_var_name%type  -- Name of the process variable
, pi_clob_value in flow_process_variables.prov_var_clob%type  -- Value of the variable (CLOB)
, pi_sbfl_id    in flow_subflows.sbfl_id%type                 -- Subflow ID, used to set scope
);
/**
SIGNATURE 4b - CLOB - Using Subflow_id.

This procedure is used to set a CLOB value of a process variable using the current `subflow_id` to set the correct scope.   This will look up the current scope for this subflow, before setting the process variable.

EXAMPLE

This example will set the value of the process variable "MY_CLOB" to the CLOB provided in the process instance ID 1, with a scope used in subflow 12.
```sql
begin
   flow_process_vars.set_var(
        pi_prcs_id    => 1
      , pi_var_name   => 'MY_CLOB'
      , pi_sbfl_id    => 12
      , pi_clob_value => to_clob('This is a long text')
   );
end;
```
**/

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type                      -- Process ID
, pi_var_name   in flow_process_variables.prov_var_name%type        -- Name of the process variable
, pi_tstz_value in flow_process_variables.prov_var_tstz%type        -- Value of the variable (TIMESTAMP WITH TIME ZONE)
, pi_scope      in flow_process_variables.prov_scope%type default 0 -- Variable Scope, defaults to 0
);
/**
SIGNATURE 5a - TIMESTAMP WITH TIMEZONE - Using Scope.

This procedure is used to set a TIMESTAMP WITH TIME ZONE value of a process variable using a supplied scope (defaulting to 0, the top level scope) 

EXAMPLE

This example will set the value of the process variable "MY_TSTZ" to the current date, systimestamp, in the process instance ID 1 in scope 0.

```sql
begin
   flow_process_vars.set_var(
        pi_prcs_id    => 1
      , pi_var_name   => 'MY_TSTZ'
      , pi_scope      => 0
      , pi_date_value => systimestamp
   );
end;
```
**/


procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type                -- Process ID
, pi_var_name   in flow_process_variables.prov_var_name%type  -- Name of the process variable
, pi_tstz_value in flow_process_variables.prov_var_tstz%type  -- Value of the variable (TIMESTAMP WITH TIME ZONE)
, pi_sbfl_id    in flow_subflows.sbfl_id%type                 -- Subflow ID, used to set scope
);
/**
SIGNATURE 5b - TIMESTAMP WITH TIMEZONE - Using Subflow_id.

This procedure is used to set a TIMESTAMP WITH TIME ZONE value of a process variable using the current `subflow_id` to set the correct scope.   This will look up the current scope for this subflow, before setting the process variable.

EXAMPLE

This example will set the value of the process variable "MY_TSTZ" to the current date, systimestamp, in the process instance ID 1, with a scope used in subflow 12.
```sql
begin
   flow_process_vars.set_var(
        pi_prcs_id    => 1
      , pi_var_name   => 'MY_TSTZ'
      , pi_sbfl_id    => 1
      , pi_date_value => systimestamp
   );
end;
```
**/

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type                      -- Process ID
, pi_var_name   in flow_process_variables.prov_var_name%type        -- Name of the process variable
, pi_json_value in flow_process_variables.prov_var_json%type        -- Value of the variable (JSON)
, pi_scope      in flow_process_variables.prov_scope%type default 0 -- Variable Scope, defaults to 0
);
/**
SIGNATURE 6a - JSON - Using Scope.

This procedure is used to set a JSON value of a process variable using a supplied scope (defaulting to 0, the top level scope) 

EXAMPLE

This example will set the value of the process variable "MY_JSON" to the JSON provided for the process instance ID 1 in scope 0.

```sql
begin
   flow_process_vars.set_var(
        pi_prcs_id    => 1
      , pi_var_name   => 'MY_JSON'
      , pi_scope      => 0
      , pi_json_value => '{"myAttribute":"myValue"}'
   );
end;
```
**/

procedure set_var
( pi_prcs_id    in flow_processes.prcs_id%type                -- Process ID
, pi_var_name   in flow_process_variables.prov_var_name%type  -- Name of the process variable
, pi_json_value in flow_process_variables.prov_var_json%type  -- Value of the variable (JSON)
, pi_sbfl_id    in flow_subflows.sbfl_id%type                 -- Subflow ID, used to set scope
);
/**
SIGNATURE 6b - JSON - Using Subflow_id.

This procedure is used to set a JSON value of a process variable usingthe current `subflow_id` to set the correct scope.   This will look up the current scope for this subflow, before setting the process variable.

EXAMPLE

This example will set the value of the process variable "MY_JSON" to the JSON provided in the process instance ID 1, with a scope used in subflow 12.
```sql
begin
   flow_process_vars.set_var(
        pi_prcs_id    => 1
      , pi_var_name   => 'MY_JSON'
      , pi_sbfl_id    => 12
      , pi_clob_value => '{"myAttribute":"myValue"}'
   );
end;
```
**/
  
-- getters return

-- get_var_vc2:  varchar2 type - SIGNATURE 1

function get_var_vc2
( pi_prcs_id           in flow_processes.prcs_id%type                       -- Process ID 
, pi_var_name          in flow_process_variables.prov_var_name%type         -- Name of the process variable
, pi_scope             in flow_process_variables.prov_scope%type default 0  -- Variable Scope, defaults to 0
, pi_exception_on_null in boolean default false                             -- If true, return an exception if null
) return flow_process_variables.prov_var_vc2%type;
/**
SIGNATURE 1 - Using Scope.

This function is used to get the value of a VARCHAR2 process variable.

EXAMPLE

This example will get the value of the process variable "MY_VAR" in the main diagram scope.

```sql
declare
   l_value flow_process_variables.prov_var_vc2%type;
begin
   l_value := flow_process_vars.get_var_vc2(
                   pi_prcs_id   => 1
                 , pi_scope     => 0
                 , pi_var_name  => 'MY_VAR'
              );
end;
```
**/


function get_var_vc2
( pi_prcs_id           in flow_processes.prcs_id%type                -- Process ID 
, pi_var_name          in flow_process_variables.prov_var_name%type  -- Name of the process variable
, pi_sbfl_id           in flow_subflows.sbfl_id%type                 -- Subflow ID, used to set scope
, pi_exception_on_null in boolean default false                      -- If true, return an exception if null
) return flow_process_variables.prov_var_vc2%type;
/**
SIGNATURE 2 - Using Subflow_id

This function is used to get the value of a VARCHAR2 process variable.

EXAMPLE

This example will get the value of the process variable "MY_VAR", in the scope used in subflow 12.

```sql
declare
   l_value flow_process_variables.prov_var_vc2%type;
begin
   l_value := flow_process_vars.get_var_vc2(
                   pi_prcs_id   => 1
                 , pi_sbfl_id   => 12
                 , pi_var_name  => 'MY_VAR'
              );
end;
```
**/

function get_var_num
( pi_prcs_id           in flow_processes.prcs_id%type                       -- Process ID
, pi_var_name          in flow_process_variables.prov_var_name%type         -- Name of the process variable
, pi_scope             in flow_process_variables.prov_scope%type default 0  -- Variable Scope, defaults to 0
, pi_exception_on_null in boolean default false                             -- If true, return an exception if null
) return flow_process_variables.prov_var_num%type;
/**
SIGNATURE 1 - Using Scope.

This function is used to get the value of a NUMBER process variable.

EXAMPLE

This example will get the value of the process variable "MY_VAR" in the main diagram scope.

```sql
declare
   l_value flow_process_variables.prov_var_num%type;
begin
   l_value := flow_process_vars.get_var_num(
                   pi_prcs_id   => 1
                 , pi_scope     => 0
                 , pi_var_name  => 'MY_VAR'
              );
end;
```
**/

function get_var_num
( pi_prcs_id in flow_processes.prcs_id%type                    -- Process ID
, pi_var_name in flow_process_variables.prov_var_name%type     -- Name of the process variable
, pi_sbfl_id in flow_subflows.sbfl_id%type                     -- Subflow ID, used to set scope
, pi_exception_on_null in boolean default false                -- If true, return an exception if null
) return flow_process_variables.prov_var_num%type;
/**
SIGNATURE 2 - Using Subflow_id.

This function is used to get the value of a NUMBER process variable.

EXAMPLE

This example will get the value of the process variable "MY_VAR", in the scope used in subflow 12.

```sql
declare
   l_value flow_process_variables.prov_var_num%type;
begin
   l_value := flow_process_vars.get_var_num(
                   pi_prcs_id   => 1
                 , pi_sbfl_id   => 12
                 , pi_var_name  => 'MY_VAR'
              );
end;
```
**/


function get_var_date
( pi_prcs_id           in flow_processes.prcs_id%type                       -- Process ID
, pi_var_name          in flow_process_variables.prov_var_name%type         -- Name of the process variable
, pi_scope             in flow_process_variables.prov_scope%type default 0  -- Variable Scope, defaults to 0
, pi_exception_on_null in boolean default false                             -- If true, return an exception if null
) return flow_process_variables.prov_var_date%type;
/**
SIGNATURE 1 - Using Scope.

This function is used to get the value of a DATE process variable.

EXAMPLE

This example will get the value of the process variable "MY_VAR" in the main diagram scope.

```sql
declare
   l_value flow_process_variables.prov_var_date%type;
begin
   l_value := flow_process_vars.get_var_date(
                   pi_prcs_id   => 1
                 , pi_scope     => 0
                 , pi_var_name  => 'MY_VAR'
              );
end;
```
**/

function get_var_date
( pi_prcs_id           in flow_processes.prcs_id%type                 -- Process ID
, pi_var_name          in flow_process_variables.prov_var_name%type   -- Name of the process variable
, pi_sbfl_id           in flow_subflows.sbfl_id%type                  -- Subflow ID, used to set scope
, pi_exception_on_null in boolean default false                       -- If true, return an exception if null
) return flow_process_variables.prov_var_date%type;
/**
SIGNATURE 2 - Using Subflow_id.

This function is used to get the value of a DATE process variable.

EXAMPLE

This example will get the value of the process variable "MY_VAR", in the scope used in subflow 12.


```sql
declare
   l_value flow_process_variables.prov_var_date%type;
begin
   l_value := flow_process_vars.get_var_date(
                   pi_prcs_id   => 1
                 , pi_sbfl_id   => 12
                 , pi_var_name  => 'MY_VAR'
              );
end;
```
**/


function get_var_clob
( pi_prcs_id           in flow_processes.prcs_id%type                       -- Process ID
, pi_var_name          in flow_process_variables.prov_var_name%type         -- Name of the process variable
, pi_scope             in flow_process_variables.prov_scope%type default 0  -- Variable Scope, defaults to 0
, pi_exception_on_null in boolean default false                             -- If true, return an exception if null
) return flow_process_variables.prov_var_clob%type;
/**
SIGNATURE 1 - Using Scope.

This function is used to get the value of a CLOB process variable.

EXAMPLE

This example will get the value of the process variable "MY_VAR" in the main diagram scope.

```sql
declare
   l_value flow_process_variables.prov_var_clob%type;
begin
   l_value := flow_process_vars.get_var_clob(
                   pi_prcs_id   => 1
                 , pi_scope     => 0
                 , pi_var_name  => 'MY_VAR'
              );
end;
```
**/


function get_var_clob
( pi_prcs_id           in flow_processes.prcs_id%type                 -- Process ID
, pi_var_name          in flow_process_variables.prov_var_name%type   -- Name of the process variable
, pi_sbfl_id           in flow_subflows.sbfl_id%type                  -- Subflow ID, used to set scope
, pi_exception_on_null in boolean default false                       -- If true, return an exception if null
) return flow_process_variables.prov_var_clob%type;
/**
SIGNATURE 2 - Using Subflow_id.

This function is used to get the value of a CLOB process variable.

EXAMPLE

This example will get the value of the process variable "MY_VAR", in the scope used in subflow 12.

```sql
declare
   l_value flow_process_variables.prov_var_clob%type;
begin
   l_value := flow_process_vars.get_var_clob(
                   pi_prcs_id   => 1
                 , pi_sbfl_id   => 12
                 , pi_var_name  => 'MY_VAR'
              );
end;
```
**/

function get_var_json
( pi_prcs_id           in flow_processes.prcs_id%type                       -- Process ID
, pi_var_name          in flow_process_variables.prov_var_name%type         -- Name of the process variable
, pi_scope             in flow_process_variables.prov_scope%type default 0  -- Variable Scope, defaults to 0
, pi_exception_on_null in boolean default false                             -- If true, return an exception if null
) return flow_process_variables.prov_var_json%type;
/**
SIGNATURE 1 - Using Scope.

This function is used to get the value of a JSON process variable in string format (CLOB).  To get as a JSON object (json_element_t) see 
get_var_json_element.

EXAMPLE

This example will get the value of the process variable "MY_VAR" in the main diagram scope.

```sql
declare
   l_value flow_process_variables.prov_var_json%type;
begin
   l_value := flow_process_vars.get_var_json(
                   pi_prcs_id   => 1
                 , pi_scope     => 0
                 , pi_var_name  => 'MY_VAR'
              );
end;
```
**/


function get_var_json
( pi_prcs_id           in flow_processes.prcs_id%type                 -- Process ID
, pi_var_name          in flow_process_variables.prov_var_name%type   -- Name of the process variable
, pi_sbfl_id           in flow_subflows.sbfl_id%type                  -- Subflow ID, used to set scope
, pi_exception_on_null in boolean default false                       -- If true, return an exception if null
) return flow_process_variables.prov_var_json%type;
/**
SIGNATURE 2 - Using Subflow_id.

This function is used to get the value of a JSON process variable in string format (CLOB).  To get as a JSON object (json_element_t) see 
get_var_json_element.

EXAMPLE

This example will get the value of the process variable "MY_VAR", in the scope used in subflow 12.

```sql
declare
   l_value flow_process_variables.prov_var_json%type;
begin
   l_value := flow_process_vars.get_var_json(
                   pi_prcs_id   => 1
                 , pi_sbfl_id   => 12
                 , pi_var_name  => 'MY_VAR'
              );
end;
```
**/

function get_var_json_element
( pi_prcs_id           in flow_processes.prcs_id%type                       -- Process ID
, pi_var_name          in flow_process_variables.prov_var_name%type         -- Name of the process variable
, pi_scope             in flow_process_variables.prov_scope%type default 0  -- Variable Scope, defaults to 0
, pi_exception_on_null in boolean default false                             -- If true, return an exception if null
) return sys.json_element_t;
/**
SIGNATURE 1 - Using Scope.

This function is used to get the value of a JSON process variable as a JSON object (json_element_t).  To get in string format (CLOB) see 
get_var_json.

EXAMPLE

This example will get the value of the process variable "MY_VAR" in the main diagram scope.

```sql
declare
   l_value sys.json_element_t;
begin
   l_value := flow_process_vars.get_var_json_element(
                   pi_prcs_id   => 1
                 , pi_scope     => 0
                 , pi_var_name  => 'MY_VAR'
              );
end;
```
**/


function get_var_json_element
( pi_prcs_id           in flow_processes.prcs_id%type                 -- Process ID
, pi_var_name          in flow_process_variables.prov_var_name%type   -- Name of the process variable
, pi_sbfl_id           in flow_subflows.sbfl_id%type                  -- Subflow ID, used to set scope
, pi_exception_on_null in boolean default false                       -- If true, return an exception if null
) return sys.json_element_t;
/**
SIGNATURE 2 - Using Subflow_id.

This function is used to get the value of a JSON process variable as a JSON object (json_element_t).  To get as a string, see 
get_var_json.

EXAMPLE

This example will get the value of the process variable "MY_VAR", in the scope used in subflow 12.

```sql
declare
   l_value sys.json_elent_t;
begin
   l_value := flow_process_vars.get_var_json_element(
                   pi_prcs_id   => 1
                 , pi_sbfl_id   => 12
                 , pi_var_name  => 'MY_VAR'
              );
end;
```
**/


function get_var_tstz
( pi_prcs_id           in flow_processes.prcs_id%type                       -- Process ID
, pi_var_name          in flow_process_variables.prov_var_name%type         -- Name of the process variable
, pi_scope             in flow_process_variables.prov_scope%type default 0  -- Variable Scope, defaults to 0
, pi_exception_on_null in boolean default false                             -- If true, return an exception if null
) return flow_process_variables.prov_var_tstz%type;
/**
SIGNATURE 1 - Using Scope.

This function is used to get the value of a TIMESTAMP process variable.

EXAMPLE

This example will get the value of the process variable "MY_TSTZ" in the main diagram scope.

```sql
declare
   l_value flow_process_variables.prov_var_tstz%type;
begin
   l_value := flow_process_vars.get_var_date(
                   pi_prcs_id   => 1
                 , pi_scope     => 0
                 , pi_var_name  => 'MY_TSTZ'
              );
end;
```
**/

function get_var_tstz
( pi_prcs_id           in flow_processes.prcs_id%type                 -- Process ID
, pi_var_name          in flow_process_variables.prov_var_name%type   -- Name of the process variable
, pi_sbfl_id           in flow_subflows.sbfl_id%type                  -- Subflow ID, used to set scope
, pi_exception_on_null in boolean default false                       -- If true, return an exception if null
) return flow_process_variables.prov_var_tstz%type;
/**
SIGNATURE 2 - Using Subflow_id.

This function is used to get the value of a TIMESTAMP process variable.

EXAMPLE

This example will get the value of the process variable "MY_TSTZ", in the scope used in subflow 12.


```sql
declare
   l_value flow_process_variables.prov_var_tstz%type;
begin
   l_value := flow_process_vars.get_var_date(
                   pi_prcs_id   => 1
                 , pi_sbfl_id   => 12
                 , pi_var_name  => 'MY_TSTZ'
              );
end;
```
**/

function get_var_type
( pi_prcs_id           in flow_processes.prcs_id%type                       -- Process ID
, pi_var_name          in flow_process_variables.prov_var_name%type         -- Name of the process variable
, pi_scope             in flow_process_variables.prov_scope%type default 0  -- Variable Scope, defaults to 0
, pi_exception_on_null in boolean default false                             -- If true, return an exception if null
) return flow_process_variables.prov_var_type%type;
/**
SIGNATURE 1 - Using Scope.

This function is used to get the type of the given process variable, using scope to explicitly identify the variable. If not supplied, the scope defaults to scope 0, the top level for this process instance.

EXAMPLE 

This example will get the type of the process variable "MY_VARIABLE" in process instance ID 1.
```sql
declare
   l_prov_var_type flow_process_variables.prov_var_type%type;
begin
   l_prov_var_type := flow_process_vars.get_var_type( 
        pi_prcs_id   => 1 
      , pi_scope     => 0
      , pi_var_name => 'MY_VARIABLE'
   );
end;
```

**/

function get_var_type
( pi_prcs_id           in flow_processes.prcs_id%type                -- Process ID
, pi_var_name          in flow_process_variables.prov_var_name%type  -- Name of the process variable
, pi_sbfl_id           in flow_subflows.sbfl_id%type                 -- Subflow ID, used to set scope
, pi_exception_on_null in boolean default false                      -- If true, return an exception if null
) return flow_process_variables.prov_var_type%type;
/**
SIGNATURE 2 - Using Subflow_id.

This function is used to get the type of the given process variable, using a `subflow ID` to identify the variable's scope. 

EXAMPLE 

This example will get the type of the process variable "MY_VARIABLE" in process instance ID 1 in the same scope as subflow 12.
```sql
declare
   l_prov_var_type flow_process_variables.prov_var_type%type;
begin
   l_prov_var_type := flow_process_vars.get_var_type( 
        pi_prcs_id   => 1 
      , pi_sbfl_id   => 12
      , pi_var_name => 'MY_VARIABLE'
   );
end;
```

**/

procedure delete_var    
( pi_prcs_id  in flow_processes.prcs_id%type                        -- Process ID
, pi_var_name in flow_process_variables.prov_var_name%type          -- Name of the process variable
, pi_scope    in flow_process_variables.prov_scope%type default 0   -- Variable Scope, defaults to 0
);
/**
SIGNATURE 1 - Using Scope

This procedure is used to delete a process variable, using scope to explicitly identify the variable. If not supplied, the scope defaults to scope 0, the top level for this process instance.

EXAMPLE 

This example will delete the process variable "MY_VAR" in process instance ID 1.
```sql
begin
   flow_process_vars.delete_var(
        pi_prcs_id   => 1
      , pi_scope     => 0
      , pi_var_name  => 'MY_VAR'
   );
end;
```

**/
-- delete_var - SIGNATURE 2 - by subflow_id

procedure delete_var
( pi_prcs_id  in flow_processes.prcs_id%type                 -- Process ID
, pi_var_name in flow_process_variables.prov_var_name%type   -- Name of the process variable
, pi_sbfl_id  in flow_subflows.sbfl_id%type                  -- Subflow ID, used to set scope
);
/**
SIGNATURE 2 - Using Subflow_id.

This procedure is used to delete a process variable, using a `subflow ID` to identify the variable's scope. 

EXAMPLE 

This example will delete the process variable "MY_VAR" in process instance ID 1, in the scope used by subflow 12.
```sql
begin
   flow_process_vars.delete_var(
        pi_prcs_id   => 1
      , pi_sbfl_id   => 12
      , pi_var_name  => 'MY_VAR'
   );
end;
```
 **/


procedure set_business_ref
( pi_prcs_id    in flow_processes.prcs_id%type               -- Process ID
, pi_vc2_value  in flow_process_variables.prov_var_vc2%type  -- Business Reference (underlying PK) (VARCHAR2)
, pi_scope      in flow_subflows.sbfl_scope%type default 0   -- Variable Scope, defaults to 0
);
/**
SIGNATURE 1 - Using Scope.

This function is used to set the value of the built-in BUSINESS_REF process variable in scope 0.

EXAMPLE 

This example will set the value of the process variable "BUSINESS_REFERENCE" in process instance ID 1.
```sql
begin
   flow_process_vars.set_business_ref( 
        pi_prcs_id   => 1 
      , pi_scope     => 0
      , pi_vc2_value => 'NEW_VALUE'
   );
end;
```

**/

procedure set_business_ref
( pi_prcs_id    in flow_processes.prcs_id%type               -- Process ID
, pi_vc2_value  in flow_process_variables.prov_var_vc2%type  -- Business Reference (underlying PK) (VARCHAR2)
, pi_sbfl_id    in flow_subflows.sbfl_id%type                -- Subflow ID, used to set scope
);
/**
SIGNATURE 2 - Using Subflow_id.

This function is used to set the value of the built-in BUSINESS_REF process variable in scope used by the given `subflow_id`.

EXAMPLE 

This example will set the value of the process variable "BUSINESS_REFERENCE" in process instance ID 1.
```sql
begin
   flow_process_vars.set_business_ref( 
        pi_prcs_id   => 1 
      , pi_sbfl_id   => 12
      , pi_vc2_value => 'NEW_VALUE'
   );
end;
```

**/
function get_business_ref
( pi_prcs_id in flow_processes.prcs_id%type                 -- Process ID
, pi_scope   in flow_subflows.sbfl_scope%type default 0     -- Variable Scope, defaults to 0
)
return flow_process_variables.prov_var_vc2%type;
/**
SIGNATURE 1 - Using Scope.

This function is used to get the value of the built-in BUSINESS_REF process variable.

EXAMPLE 

This example will get the value of the process variable "BUSINESS_REFERENCE" in process instance ID 1 in scope 0.
```sql
declare
   l_business_ref flow_process_variables.prov_var_vc2%type;
begin
   l_business_ref := flow_process_vars.get_business_ref( pi_prcs_id => 1, pi_scope => 0);
end;
```

**/
function get_business_ref
( pi_prcs_id    in flow_processes.prcs_id%type  -- Process ID
, pi_sbfl_id    in flow_subflows.sbfl_id%type   -- Subflow ID, used to set scope
)
return flow_process_variables.prov_var_vc2%type;
/**
SIGNATURE 2 - Using Subflow_ID.

This function is used to get the value of the built-in BUSINESS_REF process variable.

EXAMPLE 

This example will get the value of the process variable "BUSINESS_REFERENCE" in process instance ID 1 in scope 0.
```sql
declare
   l_business_ref flow_process_variables.prov_var_vc2%type;
begin
   l_business_ref := flow_process_vars.get_business_ref( pi_prcs_id => 1, pi_sbfl_id => 12);
end;
```

**/


end flow_process_vars;
/

create or replace package flow_reservations
/* 
-- Flows for APEX - flow_reservations.pks
-- 
-- (c) Copyright Flowquest Limited and / or its affiliates, 2021.
--
-- Created 05-May-2021  Richard Allen (Flowquest)
--
*/
  authid definer
  accessible by (flow_api_pkg, flow_engine)
as 

    procedure reserve_step
    ( p_process_id         in flow_processes.prcs_id%type
    , p_subflow_id         in flow_subflows.sbfl_id%type
    , p_step_key           in flow_subflows.sbfl_step_key%type
    , p_reservation        in flow_subflows.sbfl_reservation%type
    , p_called_internally  in boolean default false
    );

    procedure release_step
    ( p_process_id         in flow_processes.prcs_id%type
    , p_subflow_id         in flow_subflows.sbfl_id%type
    , p_step_key           in flow_subflows.sbfl_step_key%type default null
    , p_called_internally  in boolean default false
    );

end flow_reservations;
/

create or replace package flow_rest_api_v1
  authid definer
as

  procedure dispatch( pi_method           varchar2 
                    , pi_endpoint         varchar2
                    , pi_dgrm_id          flow_diagrams.dgrm_id%type default null
                    , pi_prcs_id          flow_processes.prcs_id%type default null
                    , pi_sbfl_id          flow_subflows.sbfl_id%type default null
                    , pi_message_name     flow_message_subscriptions.msub_message_name%type default null
                    , pi_payload          blob 
                    , pi_current_user     varchar2
                    , po_status_code      out number 
                    , po_forward_location out varchar2
                    );



  function get_links_string_http_GET ( pi_object_type  varchar2
                                     , pi_object_id    varchar2)
    return clob;    

  function get_path( pi_path_endpoint  varchar2, pi_object_id  varchar2)
    return varchar2;

end flow_rest_api_v1;
/

create or replace package flow_rest_auth
  authid definer
as
  type flow_rest_role_ot is record
  (
    role_id   number,
    role_name varchar2(255)
  );
  type flow_rest_roles_nt is table of flow_rest_role_ot;

  function get_rest_roles
    return flow_rest_roles_nt
    pipelined;

  function get_client_id( pi_name  user_ords_clients.name%type )
    return user_ords_clients.id%type;

  function get_client_roles( pi_id  user_ords_clients.id%type )
    return apex_application_global.vc_arr2;

  -- check if client has flowsforapex.read privilege (used for GET operations)
  -- return 1 if true or 0 if false
  function has_privilege_read( pi_client_id       varchar2)
    return number;

  -- check if client has flowsforapex.admin privilege (used for GET operations)
  -- return 1 if true or 0 if false
  function has_privilege_admin( pi_client_id      varchar2)
    return number;

  procedure check_privilege( pi_client_id       varchar2 -- client_id is returned by implicit parameter :current_user
                           , pi_privilege_name  varchar2 );

  procedure create_client( pi_name           varchar2
                         , pi_owner          varchar2
                         , pi_description    varchar2
                         , pi_support_email  varchar2
                         , pi_support_uri    varchar2 );

  procedure update_client_roles( pi_id     user_ords_clients.id%type
                               , pi_roles  apex_application_global.vc_arr2); -- array of user_ords_roles.id

end flow_rest_auth;
/

create or replace package flow_rest_constants
  authid definer
as
  c_config_prefix    constant varchar2(50 char)  := 'rest_';
  c_config_key_base  constant varchar2(50 char)  := 'base';
  c_config_origin    constant varchar2(4  char)  := 'REST';

  c_cgi_env_base_path   constant varchar2(50 char)  := 'X-APEX-BASE';

  c_split_sep   constant varchar2(1 char) := ':';

  c_module    constant varchar2(200 char) := 'v1/';      

  -- Path definitions (used for links)
  c_path_diagrams           constant varchar2(200 char) := 'diagrams/:id';
  c_path_diagram_processes  constant varchar2(200 char) := 'diagrams/:id/processes';
  c_path_processes          constant varchar2(200 char) := 'processes/:id';
  c_path_process_vars       constant varchar2(200 char) := 'processes/:id/process_vars';
  c_path_process_start      constant varchar2(200 char) := 'processes/:id/start';
  c_path_process_reset      constant varchar2(200 char) := 'processes/:id/reset';
  c_path_process_terminate  constant varchar2(200 char) := 'processes/:id/terminate';
  c_path_steps              constant varchar2(200 char) := 'steps/:id';
  c_path_steps_start        constant varchar2(200 char) := 'steps/:id/start';
  c_path_steps_reserve      constant varchar2(200 char) := 'steps/:id/reserve';
  c_path_steps_release      constant varchar2(200 char) := 'steps/:id/release';
  c_path_steps_complete     constant varchar2(200 char) := 'steps/:id/complete';
  c_path_steps_restart      constant varchar2(200 char) := 'steps/:id/restart';
  c_path_steps_reschedule_timer  constant varchar2(200 char) := 'steps/:id/reschedule_timer';
  c_path_message_subscriptions   constant varchar2(200 char) := 'processes/:id/message_subscriptions';

  -- Allowed HTTP Action Definition
  c_http_action_get     constant varchar2(3 char)   := 'GET';
  c_http_action_post    constant varchar2(4 char)   := 'POST';
  c_http_action_put     constant varchar2(3 char)   := 'PUT';
  c_http_action_delete  constant varchar2(6 char)   := 'DELETE';

  -- Response Codes
  c_http_code_OK        constant number := 200;
  c_http_code_ERROR     constant number := 500;

  c_object_type_diagram        constant varchar2(100 char) := 'diagram';
  c_object_type_process        constant varchar2(100 char) := 'process';
  c_object_type_process_vars   constant varchar2(100 char) := 'process_vars';
  c_object_type_step           constant varchar2(100 char) := 'step';
  c_object_type_step_usertask  constant varchar2(100 char) := 'usertask_url';

  c_process_status            constant varchar2(20 char) := 'status';
  c_process_status_start      constant varchar2(20 char) := 'start';
  c_process_status_reset      constant varchar2(20 char) := 'reset';
  c_process_status_terminate  constant varchar2(20 char) := 'terminate';
  c_process_status_delete     constant varchar2(20 char) := 'delete';

  
  c_step_status_status            constant varchar2(20 char) := 'status';
  c_step_status_start             constant varchar2(20 char) := 'start';
  c_step_status_reserve           constant varchar2(20 char) := 'reserve';
  c_step_status_release           constant varchar2(20 char) := 'release';
  c_step_status_complete          constant varchar2(20 char) := 'complete';
  c_step_status_restart           constant varchar2(20 char) := 'restart';
  c_step_status_reschedule_timer  constant varchar2(20 char) := 'reschedule_timer';

  c_pvar_type_varchar   constant varchar2(10 char) := 'varchar';
  c_pvar_type_number    constant varchar2(10 char) := 'number';
  c_pvar_type_date      constant varchar2(10 char) := 'date';
  c_pvar_type_clob      constant varchar2(10 char) := 'clob';

  c_json_errors_key   constant varchar2(20 char) := 'errors';
  c_json_error_type   constant varchar2(20 char) := 'type';
  c_json_error_value  constant varchar2(20 char) := 'value';
  c_json_error_type_missing_attr    constant varchar2(20 char) := 'missing attribute';
  c_json_error_type_item_not_found  constant varchar2(20 char) := 'item not found';
  c_json_error_type_processing_error  constant varchar2(20 char) := 'processing error';

  -- JSON attributes key-names Process variables
  c_json_prov_sbfl_id    constant varchar2(20 char) := 'sbfl_id';
  c_json_prov_name       constant varchar2(20 char) := 'name';
  c_json_prov_type       constant varchar2(20 char) := 'type';
  c_json_prov_scope      constant varchar2(20 char) := 'scope';
  c_json_prov_value      constant varchar2(20 char) := 'value';

  -- mandatory JSON attributes to be checked for objects
  c_check_attr_process_create     constant varchar2(20 char) := 'name';
  c_check_attr_process_update     constant varchar2(20 char) := 'status';
  c_check_attr_process_var_update constant varchar2(20 char) := 'name:type:value';
  c_check_attr_process_var_delete constant varchar2(20 char) := 'name';
  c_check_attr_step_update        constant varchar2(20 char) := 'status:step_key';
  c_check_attr_message_update     constant varchar2(20 char) := 'key:value:payload';

  c_check_item_dgrm_version    constant varchar2(20 char) := 'version';
  
  -- Rest Roles and Privileges
  c_rest_grant_type    constant varchar2(50 char) := 'client_credentials';
  c_rest_priv_access   constant varchar2(50 char) := 'flowsforapex.access';
  c_rest_priv_read     constant varchar2(50 char) := 'flowsforapex.read';
  c_rest_priv_write    constant varchar2(50 char) := 'flowsforapex.write';
  c_rest_priv_admin    constant varchar2(50 char) := 'flowsforapex.admin';
  c_rest_priv_messages constant varchar2(50 char) := 'flowsforapex.messages';
  c_rest_role_read     constant varchar2(50 char) := 'Flows for Apex - Read';
  c_rest_role_write    constant varchar2(50 char) := 'Flows for Apex - Write';
  c_rest_role_admin    constant varchar2(50 char) := 'Flows for Apex - Admin';
  c_rest_role_messages constant varchar2(50 char) := 'Flows for Apex - Messages';
  c_rest_role_sep      constant varchar2(50 char) := ':';
  
  c_rest_schema_status_enabled    constant varchar2(50 char) := 'ENABLED';
  c_rest_schema_status_disabled   constant varchar2(50 char) := 'DISABLED';
  c_rest_module_status_published  constant varchar2(50 char) := 'PUBLISHED';
  c_rest_current_version          constant varchar2(50 char) := 'v1';

  e_payload_not_acceptable exception;
  e_multiple_object_error  exception;
  e_attribute_not_found    exception;
  e_item_not_found         exception;
  e_processing_error       exception;
  e_process_unknown_status exception;
  e_step_unknown_operation exception;
  e_privilege_not_granted  exception;
  e_payload_processing     exception;
  e_not_implemented        exception;

  PRAGMA EXCEPTION_INIT (e_payload_not_acceptable , -20101);
  PRAGMA EXCEPTION_INIT (e_multiple_object_error  , -20102);
  PRAGMA EXCEPTION_INIT (e_attribute_not_found    , -20103);
  PRAGMA EXCEPTION_INIT (e_item_not_found         , -20104);
  PRAGMA EXCEPTION_INIT (e_processing_error       , -20105);
  PRAGMA EXCEPTION_INIT (e_process_unknown_status , -20106);
  PRAGMA EXCEPTION_INIT (e_step_unknown_operation , -20107);
  PRAGMA EXCEPTION_INIT (e_privilege_not_granted  , -20108);
  PRAGMA EXCEPTION_INIT (e_payload_processing     , -20109);
  PRAGMA EXCEPTION_INIT (e_not_implemented        , -20200);

end flow_rest_constants;
/

create or replace package flow_rest_errors
  authid definer
as

  procedure handle_error( pi_sqlcode            number 
                        , pi_message            varchar2 
                        , pi_stacktrace         varchar2 
                        , pi_payload            json_element_t default null
                        , pi_payload_attr_name  varchar2 default null
                        , po_status_code        out number );

end flow_rest_errors;
/

create or replace package flow_rest_install
  authid definer
as

  function is_rest_enabled( pi_schema varchar2 default apex_application.g_flow_owner)
    return boolean;
  
  function is_module_published( pi_schema varchar2 default apex_application.g_flow_owner
                              , pi_module_prefix varchar2 default flow_rest_constants.c_rest_current_version )
    return boolean;

  procedure set_base_url( pi_base_url  varchar2 );

end flow_rest_install;
/

create or replace package flow_rest_logging
  authid definer
as

  c_log_info_enter     constant varchar2(10 char) := 'ENTER';
  c_log_info_finished  constant varchar2(10 char) := 'FINISHED';
  c_log_info_error     constant varchar2(10 char) := 'ERROR';

  c_log_rest_incoming              constant varchar2(50 char) := 'logging_rest_incoming_calls';
  c_log_rest_incoming_retain_days  constant varchar2(50 char) := 'logging_rest_incoming_calls_retain_days';

  c_log_rest_incoming_default              constant varchar2(50 char) := 'Y';
  c_log_rest_incoming_retain_days_default  constant varchar2(50 char) := '60';

  procedure initialize;
  procedure cleanup;

  procedure enter( pi_payload            json_element_t
                 );

  procedure finished( pi_payload            json_element_t
                    );

  procedure error( pi_payload            json_element_t
                 , pi_error_code         flow_rest_event_log.lgrt_error_code%type
                 , pi_error_msg          flow_rest_event_log.lgrt_error_msg%type
                 , pi_error_stacktrace   flow_rest_event_log.lgrt_error_stacktrace%type
                 );

  procedure set_logging_config( pi_log_rest_incoming         varchar2
                              , pi_log_rest_incoming_retain  varchar2 );

end flow_rest_logging;
/

create or replace package flow_rest_response
  authid definer
as
/* 
-- Flows for APEX - flow_rest_response.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2023.
--
-- Created  14-MAY-2023  Jörg Doppelreiter (solicon IT GmbH)
--
*/

  procedure send_error( pi_sqlerrm            varchar2 
                      , pi_stacktrace         varchar2 default null
                      , pi_payload            json_element_t default null
                      , pi_payload_attr_name  varchar2 default null
                      , po_status_code        out number );

  procedure send_success( pi_success_message   varchar2
                        , pi_payload           json_element_t default null
                        , pi_payload_attr_name varchar2 default null
                        , po_status_code       out number );                       


end flow_rest_response;
/

create or replace package flow_rest
  authid definer
as
/* 
-- Flows for APEX - flow_rest.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2023.
--
-- Created  19-JAN-2023  Jörg Doppelreiter (solicon IT GmbH)
--
*/
  function get_apex_host
    return varchar2;

  procedure set_apex_host;

  function get_config_value( pi_key  flow_configuration.cfig_key%type )
    return flow_configuration.cfig_value%type;
    
  procedure initialize( pi_client_id varchar2
                      , pi_method    varchar2
                      , pi_endpoint  varchar2 );

  procedure initialize( pi_client_id        varchar2
                      , pi_check_privilege  varchar2 );

  procedure cleanup; 

  function blob_to_json( pi_body  blob)
    return json_element_t;    

  function get_json_array_t( pi_json_object_t  json_object_t)
    return json_array_t;

  procedure verify_and_prepare_payload( pi_payload              json_element_t 
                                      , pi_array_allowed        boolean 
                                      , po_payload_object   out json_object_t
                                      , po_payload_array    out json_array_t );     

  procedure verify_and_prepare_payload( pi_payload              json_element_t 
                                      , pi_array_allowed        boolean 
                                      , po_payload_object   out json_object_t);

  procedure verify_and_prepare_payload( pi_payload              json_element_t 
                                      , pi_array_allowed        boolean 
                                      , po_payload_array    out json_array_t);                                      

  procedure verify_diagram_exists( pi_dgrm_id       flow_diagrams.dgrm_id%type
                                 , pi_dgrm_version  flow_diagrams.dgrm_version%type default null );

  procedure verify_process_exists( pi_prcs_id  flow_processes.prcs_id%type );

  procedure verify_subflow_exists( pi_sbfl_id  flow_subflows.sbfl_id%type );

  function get_process_id( p_sbfl_id  flow_subflows.sbfl_id%type )
    return flow_processes.prcs_id%type;
  
  function get_process_id( pi_message_name   flow_message_subscriptions.msub_message_name%type
                         , pi_msub_key_name  flow_message_subscriptions.msub_key_name%type
                         , pi_msub_key_value flow_message_subscriptions.msub_key_value%type )
    return flow_processes.prcs_id%type;

  function get_step_key( p_sbfl_id  flow_subflows.sbfl_id%type )
    return flow_subflows.sbfl_step_key%type;

  procedure process_status_update( pi_prcs_id   flow_processes.prcs_id%type 
                                 , pi_payload   in out nocopy json_object_t );

  procedure process_vars_update( pi_prcs_id    flow_processes.prcs_id%type 
                               , pio_prov_arr  in out nocopy json_array_t 
                               , pi_add_error_msg   boolean default true );

  procedure process_vars_delete( pi_prcs_id    flow_processes.prcs_id%type 
                               , pio_prov_arr  in out nocopy json_array_t 
                               , pi_add_error_msg   boolean default true );                               

  procedure step_update( pi_sbfl_id  flow_subflows.sbfl_id%type
                       , pi_payload   in out nocopy json_object_t );

  procedure messages_update( pi_message_name   flow_message_subscriptions.msub_message_name%type 
                           , pi_msg_arr        in out nocopy json_array_t );

end flow_rest;
/

create or replace package flow_rewind
/* 
-- Flows for APEX Community Edition - flow_rewind .pks
-- 
-- (c) Copyright Flowquest Limited and / or its affiliates, 2025.
-- Package Spec released under Flows for APEX Community Edition MIT licence.
--
-- Created    03-Feb-2025  Richard Allen (Flowquest)
--
*/
  authid definer
--  accessible by ( flow_admin_api, flow_instances_util_ee)
as


  procedure mark_subflow_for_deletion
  (
    p_process_id  in flow_processes.prcs_id%type
  , p_subflow_id  in flow_subflows.sbfl_id%type
  , p_comment     in flow_instance_event_log.lgpr_comment%type default null
  );

  procedure delete_marked_subflow 
  (
    p_process_id  in flow_processes.prcs_id%type
  , p_subflow_id  in flow_subflows.sbfl_id%type
  );

  procedure return_to_prior_gateway
  (
    p_process_id  in flow_processes.prcs_id%type
  , p_subflow_id  in flow_subflows.sbfl_id%type
  , p_comment     in flow_instance_event_log.lgpr_comment%type default null
  );

  procedure return_to_prior_step
  (
    p_process_id    in flow_processes.prcs_id%type
  , p_subflow_id    in flow_subflows.sbfl_id%type
  , p_new_step      in flow_objects.objt_bpmn_id%type
  , p_is_last_step  in boolean default false
  , p_comment       in flow_instance_event_log.lgpr_comment%type default null
  );

  procedure return_to_last_step
  (
    p_process_id  in flow_processes.prcs_id%type
  , p_subflow_id  in flow_subflows.sbfl_id%type
  , p_comment     in flow_instance_event_log.lgpr_comment%type default null
  );
/*
  function get_prior_exclusive_gateway
  (
    p_process_id  in flow_processes.prcs_id%type
  , p_subflow_id  in flow_subflows.sbfl_id%type
  ) return flow_objects.objt_bpmn_id%type;*/

  procedure rewind_from_subprocess
  (
    p_process_id  in flow_processes.prcs_id%type
  , p_subflow_id  in flow_subflows.sbfl_id%type
  , p_comment     in flow_instance_event_log.lgpr_comment%type default null
  );

  procedure rewind_from_call_activity
  (
    p_process_id  in flow_processes.prcs_id%type
  , p_subflow_id  in flow_subflows.sbfl_id%type
  , p_comment     in flow_instance_event_log.lgpr_comment%type default null
  );

  procedure rewind_to_matched_throwing_link_event
  ( p_process_id  in flow_processes.prcs_id%type
  , p_subflow_id  in flow_subflows.sbfl_id%type
  , p_comment     in flow_instance_event_log.lgpr_comment%type default null
  );

  procedure flow_force_next_step
  ( p_process_id                    in flow_processes.prcs_id%type
  , p_subflow_id                    in flow_subflows.sbfl_id%type
  , p_step_key                      in flow_subflows.sbfl_step_key%type
  , p_execute_variable_expressions  in boolean default true
  , p_comment                       in flow_instance_event_log.lgpr_comment%type default null
  );
  
end flow_rewind;
/

create or replace package flow_services
/* 
-- Flows for APEX - flow_services.pks
-- 
-- (c) Copyright MT AG, 2021-2022.
-- (c) Copyright Flowquest Limited and/or its affiliates. 2025.
--
-- Created 21-Nov-2021  Louis Moreaux (Insum, for MT AG) 
-- Edited  09-Apr-2025  Richard Allen (Flowquest)
--
*/
  authid current_user
  -- accessible by ( flow_tasks )
as
  e_no_default_workspace exception;
  e_wrong_default_workspace exception;
  e_workspace_not_found exception;
  e_email_no_from exception;
  e_email_no_to exception;
  e_email_no_template exception;
  e_email_no_body exception;
  e_email_failed exception;
  e_json_not_valid exception;

  procedure send_email
  ( pi_prcs_id in flow_processes.prcs_id%type
  , pi_sbfl_id in flow_subflows.sbfl_id%type
  , pi_objt_id in flow_objects.objt_id%type
  );

  procedure apex_AI_generation 
  ( p_sbfl_info   in flow_subflows%rowtype  
  , p_step_info   in flow_types_pkg.flow_step_info
  );

end flow_services;
/

create or replace package flow_settings
as 
/* 
-- Flows for APEX - flow_settings.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright Flowquest Consulting Limited. 2024
--
-- Created    21-Nov-2022  Richard Allen (Oracle)
-- Modified   11-Feb-2024  Richard Allen (Flowquest Consulting)
--
*/

  --- Datatype Specific Settings Getters - Use if setting has no special options
  function get_vc2_expression
  ( pi_prcs_id       flow_processes.prcs_id%type default null
  , pi_sbfl_id       flow_subflows.sbfl_id%type default null
  , pi_expr          flow_types_pkg.t_bpmn_attribute_vc2 default null
  , pi_scope         flow_subflows.sbfl_scope%type default 0
  , pi_step_key      flow_subflows.sbfl_step_key%type default null
  ) return   flow_types_pkg.t_bpmn_attribute_vc2;

  function get_clob_expression
  ( pi_prcs_id       flow_processes.prcs_id%type  default null
  , pi_sbfl_id       flow_subflows.sbfl_id%type  default null
  , pi_expr          clob
  , pi_scope         flow_subflows.sbfl_scope%type default 0
  , pi_step_key      flow_subflows.sbfl_step_key%type default null
  ) return   clob;

  -- setting-specific getters - use if the setting is not standard...
  function get_due_on
  ( pi_prcs_id       flow_processes.prcs_id%type
  , pi_sbfl_id       flow_subflows.sbfl_id%type default null
  , pi_expr          flow_objects.objt_attributes%type
  , pi_scope         flow_subflows.sbfl_scope%type default 0
  ) return timestamp with time zone;

  function get_priority
  ( pi_prcs_id       flow_processes.prcs_id%type
  , pi_sbfl_id       flow_subflows.sbfl_id%type default null
  , pi_expr          flow_types_pkg.t_bpmn_attribute_vc2
  , pi_scope         flow_subflows.sbfl_scope%type default 0
  ) return flow_processes.prcs_priority%type;

  function get_endpoint
  ( pi_prcs_id       flow_processes.prcs_id%type
  , pi_sbfl_id       flow_subflows.sbfl_id%type
  , pi_expr          flow_types_pkg.t_bpmn_attribute_vc2
  , pi_scope         flow_subflows.sbfl_scope%type default 0
  ) return   flow_types_pkg.t_bpmn_attribute_vc2;  

  function get_iteration_settings
  ( pi_expr          sys.json_object_t
  ) return   flow_types_pkg.t_iteration_vars;    

  function get_json_setting_multiline
  ( pi_objt_attributes   in clob
  , pi_setting_path      in varchar2
  , pi_default_value     in varchar2 default null
  , pi_line_separator    in varchar2 default chr(10)
  ) return varchar2;

end flow_settings;
/

/* 
-- Flows for APEX - flow_simple_form_template.pks
-- 
-- (c) Copyright Hyand, 2024
--
-- Created  20-Aug-2024  Dennis Amthor - Hyand
--
*/
create or replace package flow_simple_form_template
  authid definer
as
  template_exists exception;
  pragma exception_init(template_exists, -20003);

  function create_template(
    pi_sfte_name      in flow_simple_form_templates.sfte_name%type
  , pi_sfte_static_id in flow_simple_form_templates.sfte_static_id%type
  , pi_sfte_content   in flow_simple_form_templates.sfte_content%type)
  return flow_simple_form_templates.sfte_id%type;

  procedure edit_template(
    pi_sfte_id        in flow_simple_form_templates.sfte_id%type
  , pi_sfte_name      in flow_simple_form_templates.sfte_name%type
  , pi_sfte_static_id in flow_simple_form_templates.sfte_static_id%type
  , pi_sfte_content   in flow_simple_form_templates.sfte_content%type);

  procedure delete_template(
    pi_sfte_id in flow_simple_form_templates.sfte_id%type);

end flow_simple_form_template;
/

create or replace package flow_statistics
--accessible by ( flow_admin_api)
as
/* 
-- Flows for APEX - flow_statistics.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2023.
--
-- Created    11-Jan-2023  Richard Allen (Oracle)
--
*/

  procedure run_daily_stats;

  procedure purge_statistics;


end flow_statistics;
/

/* 
-- Flows for APEX - flow_subprocesses.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2020,2022.
--
-- Created  22-Feb-2022   Richard Allen - Refactor SubProcess code from flow_engine
-- Modified 15-Jun-2022   Moritz Klein (MT AG)
--
*/
create or replace package flow_subprocesses
  authid definer
  accessible by ( flow_engine )
as

  procedure process_process_level_endEvent
    ( p_process_id    in flow_processes.prcs_id%type
    , p_subflow_id    in flow_subflows.sbfl_id%type
    , p_sbfl_info     in flow_subflows%rowtype
    , p_step_info     in flow_types_pkg.flow_step_info
    , p_sbfl_context_par  in flow_types_pkg.t_subflow_context
    );

  procedure process_subProcess
    ( p_process_id    in flow_processes.prcs_id%type
    , p_subflow_id    in flow_subflows.sbfl_id%type
    , p_sbfl_info     in flow_subflows%rowtype
    , p_step_info     in flow_types_pkg.flow_step_info
    );

end flow_subprocesses;
/

create or replace package flow_tasks
  authid definer
--  accessible by (flow_engine, flow_engine_util, flow_api_pkg)
as  

  procedure process_task
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  );

  procedure process_userTask
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  );

  procedure process_scriptTask
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  );

  procedure process_serviceTask
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  );

  procedure process_manualTask
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  );

  procedure process_businessRuleTask
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  );

  procedure process_sendTask
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  );
  
  procedure process_receiveTask
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  );

  procedure receiveTask_callback
  ( p_process_id    flow_processes.prcs_id%type
  , p_subflow_id    flow_subflows.sbfl_id%type
  , p_step_key      flow_subflows.sbfl_step_key%type
  , p_msub_id       flow_message_subscriptions.msub_id%type
  );
  
end flow_tasks;
/

create or replace package flow_timers_pkg
/* 
-- Flows for APEX - flow_timers_pkg.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates. 2022-23.
--
-- Created 2020        Franco Soldaro
-- Edited  2020        Moritz Klein - MT AG  
-- Edited  24-Feb-2023 Richard Allen, Oracle
--
Purpose:
   Provides support to timers in Flows for APEX.

 Grants required:
   CREATE JOB


******************************************************************************/
  authid definer
-- accessible by ( flow_engine, flow_instances, flow_boundary_events, flow_api_pkg
--               , flow_admin_api , flow_instances_util_ee )
as


/******************************************************************************
  CONSTANTS
******************************************************************************/
  c_created    constant varchar2(1) := 'C'; -- Created and waiting for the first action.
  c_active     constant varchar2(1) := 'A'; -- The time has already completed 1 action
                                            -- but will perform more actions.
                                            -- NO LONGER USED
  c_ended      constant varchar2(1) := 'E'; -- The timer has naturally completed his
                                            -- action/s with no external intervention.
  c_expired    constant varchar2(1) := 'X'; -- The timers is stopped by call from the
                                            -- flow when stepping forward, before his
                                            -- natural end.
  c_terminated constant varchar2(1) := 'T'; -- Abnormal termination by manual
                                            -- intervention.
  c_broken     constant varchar2(1) := 'B'; -- Error occured in timer flow.
                                            -- Timer will be ignored until manually
                                            -- reset to created or active.
  c_suspended  constant varchar2(1) := 'S'; -- Timer is suspended as it is part of a
                                            -- process instance which has been suspended.


/******************************************************************************
  step_timers
    check update status of active timers.
******************************************************************************/
  procedure step_timers;


/******************************************************************************
  start_timer
    create a new timer instance.
******************************************************************************/
  procedure start_timer
  (
    pi_prcs_id      in flow_processes.prcs_id%type
  , pi_sbfl_id      in flow_subflows.sbfl_id%type
  , pi_step_key     in flow_subflows.sbfl_step_key%type default null
  , pi_callback     in flow_timers.timr_callback%type
  , pi_callback_par in flow_timers.timr_callback_par%type default null
  , pi_run          in flow_timers.timr_run%type default 1 -- 1 original, 2-> repeats
  , pi_timr_id      in flow_timers.timr_id%type default null -- only set on repeats
  );

/******************************************************************************
  reschedule_timer
    change the time that a timer is scheduled to fire to a new time, or now.
******************************************************************************/

procedure reschedule_timer
(
    p_process_id        in flow_processes.prcs_id%type
  , p_subflow_id        in flow_subflows.sbfl_id%type
  , p_step_key          in flow_subflows.sbfl_step_key%type default null
  , p_is_immediate      in boolean default false
  , p_restart_immediate in boolean default false
  , p_new_timestamp     in flow_timers.timr_start_on%type default null
  , p_comment           in flow_instance_event_log.lgpr_comment%type default null
);


/******************************************************************************
  expire_timer
    increment the progress in a flow pushing it to the next step.
******************************************************************************/

  procedure expire_timer
  (
    pi_prcs_id  in  flow_processes.prcs_id%type
  , pi_sbfl_id  in  flow_subflows.sbfl_id%type
  );

/******************************************************************************
  lock_timer
    locks the specified timer.
******************************************************************************/

  procedure lock_timer
  (
    pi_prcs_id  in  flow_processes.prcs_id%type
  , pi_sbfl_id  in  flow_subflows.sbfl_id%type
  );

/******************************************************************************
  kill_timer
    remove a timer instance before the expiration time.
******************************************************************************/

  procedure terminate_timer 
  (
    pi_prcs_id      in flow_processes.prcs_id%type
  , pi_sbfl_id      in flow_subflows.sbfl_id%type
  , po_return_code out number
  );

/******************************************************************************
  suspend_process_timers
    suspend all timers for a process instance
******************************************************************************/

  procedure suspend_process_timers
  (
    pi_prcs_id  in  flow_processes.prcs_id%type
  );

/******************************************************************************
  resume_process_timers
    resume all timers for a process instance    
******************************************************************************/

  procedure resume_process_timers
  (
    pi_prcs_id  in  flow_processes.prcs_id%type
  );


/******************************************************************************
  lock_process_timers
    locks all the timers of a process.
******************************************************************************/

  procedure lock_process_timers
  (
    pi_prcs_id  in  flow_processes.prcs_id%type
  );

/******************************************************************************
  terminate_process_timers
    terminate all the timers of a process.
******************************************************************************/

  procedure terminate_process_timers
  (
    pi_prcs_id      in flow_processes.prcs_id%type
  , po_return_code out number
  );

/******************************************************************************
  delete_process_timers
    delete all the timers of a process.
******************************************************************************/

  procedure delete_process_timers
  (
    pi_prcs_id      in flow_processes.prcs_id%type
  , po_return_code out number
  );

/******************************************************************************
  terminate_all_timers
    termintate all the timers of all processes.
******************************************************************************/

  procedure terminate_all_timers
  (
    po_return_code  out  number
  );


/******************************************************************************
  get_timer_repeat_interval
    get the repeat interval of the timer scheduler job.
******************************************************************************/
  function get_timer_repeat_interval
  return sys.all_scheduler_jobs.repeat_interval%type
  ;

/******************************************************************************
  set_timer_repeat_interval
    set the repeat interval of the timer scheduler job (uses dbms_scheduler syntax)
******************************************************************************/

  procedure set_timer_repeat_interval 
  ( p_repeat_interval  in  varchar2
  );

/******************************************************************************
  get_timer_status
    disable the scheduled job processing of timers.
******************************************************************************/

  function get_timer_status
  return varchar2;

/******************************************************************************
  timer_job_exists
    Tells if the job for running timers exists.
******************************************************************************/
  function timer_job_exists
    return boolean;

/******************************************************************************
  disable_scheduled_job
    disable the scheduled job processing of timers.
******************************************************************************/

  procedure disable_scheduled_job;

/******************************************************************************
  enable_scheduled_job
    enable the scheduled job processing of timers.
******************************************************************************/

  procedure enable_scheduled_job;

end flow_timers_pkg;
/

create or replace package flow_usertask_pkg
/* 
-- Flows for APEX - flow_usertask_pkg.pks
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright MT AG, 2020-2022.
-- (c) Copyright Flowquest Limited, 2025.
--
-- Created 12-Nov-2020  Moritz Klein ( MT AG) 
-- Edited  13-Apr-2022 - Richard Allen (Oracle)
-- Edited  23-Apr-2025 - Richard Allen (Flowquest)
--
*/
  authid definer
as

  function get_url
  (
    pi_prcs_id in flow_processes.prcs_id%type
  , pi_sbfl_id in flow_subflows.sbfl_id%type
  , pi_objt_id in flow_objects.objt_id%type
  , pi_step_key in flow_subflows.sbfl_step_key%type default null
  , pi_scope    in flow_subflows.sbfl_scope%type default 0
  ) return varchar2;

  procedure process_apex_page_task
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  );
  
  procedure process_apex_approval_task
  ( p_sbfl_info     in flow_subflows%rowtype
  , p_step_info     in flow_types_pkg.flow_step_info
  );

  function get_task_potential_owners
  ( p_process_id    in flow_processes.prcs_id%type
  , p_subflow_id    in flow_subflows.sbfl_id%type
  , p_step_key      in flow_subflows.sbfl_step_key%type
  , p_separator     in varchar2 default ','
  ) return flow_process_variables.prov_var_vc2%type;

  function get_task_business_admins
  ( p_process_id         in flow_processes.prcs_id%type
  , p_subflow_id         in flow_subflows.sbfl_id%type
  , p_step_key           in flow_subflows.sbfl_step_key%type
  , p_separator          in varchar2 default ','
  , p_add_diagram_admin  in boolean default false
  , p_add_instance_admin in boolean default false
  ) return flow_process_variables.prov_var_vc2%type;
  
  procedure cancel_apex_task
  ( p_process_id          in flow_processes.prcs_id%type
  , p_subflow_id          in flow_subflows.sbfl_id%type
  , p_objt_bpmn_id        in flow_objects.objt_bpmn_id%type
  , p_apex_task_id        in number    
  , p_apex_business_admin in flow_subflows.sbfl_apex_business_admin%type default null
  );

  procedure cancel_all_apex_tasks
  ( p_process_id          in flow_processes.prcs_id%type
  );

  procedure cancel_apex_task_from_scheduler
  ( p_process_id          in varchar2
  , p_apex_task_id        in varchar2 
  , p_apex_user           in varchar2
  , p_app_id              in varchar2
  , p_page_id             in varchar2
  , p_objt_bpmn_id        in varchar2 default null
  );

  procedure return_approval_result
  ( p_process_id    in flow_processes.prcs_id%type
  , p_apex_task_id  in number
  , p_result        in flow_process_variables.prov_var_vc2%type default null
  );

  procedure return_task_state_outcome
  ( p_process_id    in flow_processes.prcs_id%type
  , p_subflow_id    in flow_subflows.sbfl_id%type
  , p_step_key      in flow_subflows.sbfl_step_key%type
  , p_apex_task_id  in number
  , p_state_code    in apex_tasks.state_code%type 
  , p_outcome       in flow_process_variables.prov_var_vc2%type default null
  );

end flow_usertask_pkg;
/

/* 
-- Flows for APEX - flow_adhoc_activities_vw.sql
-- 
-- (c) Copyright Flowquest Limited and / or its affiliates, 2025-2026.
--
-- todo - should this be a materialized view?
--
-- Created    15-Nov-2025  Richard Allen,  Flowquest Limited
*/
create or replace view flow_adhoc_activities_vw as
  select par_objt.objt_dgrm_id                      dgrm_id
       , par_objt.objt_bpmn_id                      subprocess_bpmn_id
       , objt.objt_bpmn_id                          activity_bpmn_id
       , objt.objt_name                             activity_name
       , objt.objt_tag_name                         activity_tag_name
         , case objt.objt_attributes."apex"."isRepeatable"
           when 'true' then 'Y' 
           else 'N' 
           end activity_is_repeatable
         , objt.objt_attributes."apex"."description" as activity_description
         , objt.objt_attributes."apex"."grouping" as activity_grouping
         , objt.objt_attributes."apex"."displayOrder" as activity_display_order
         , objt.objt_attributes."apex"."inputParameters" as activity_input_parameters
         , objt.objt_attributes."apex"."outputParameters" as activity_output_parameters
         , objt.objt_attributes."apex"."startCondition" as activity_start_condition
       , nvl(par_objt.objt_attributes."apex"."taskVisibility", 'both')    as task_list_visibility
    from flow_objects objt
    join flow_objects par_objt
      on par_objt.objt_id      = objt.objt_objt_id
     and par_objt.objt_dgrm_id = objt.objt_dgrm_id
   where par_objt.objt_tag_name = 'bpmn:adHocSubProcess'
     and not exists ( select conn.conn_id
                        from flow_connections conn
                       where conn.conn_tgt_objt_id = objt.objt_id)
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_adhoc_activities_vw annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'Ad-hoc activity catalogue with BPMN extension attributes, repeatability flags, and task visibility settings'
  )]';
    execute immediate q'[alter view flow_adhoc_activities_vw modify (activity_is_repeatable annotations (add content 'Y/N flag derived from the isRepeatable APEX extension attribute'))]';
    execute immediate q'[alter view flow_adhoc_activities_vw modify (activity_description annotations (add content 'Descriptive text from the APEX extension attributes'))]';
    execute immediate q'[alter view flow_adhoc_activities_vw modify (activity_grouping annotations (add content 'Grouping category from the APEX extension attributes'))]';
    execute immediate q'[alter view flow_adhoc_activities_vw modify (activity_display_order annotations (add content 'Display sequence from the APEX extension attributes'))]';
    execute immediate q'[alter view flow_adhoc_activities_vw modify (activity_input_parameters annotations (add content 'JSON input parameter definitions from the APEX extension attributes'))]';
    execute immediate q'[alter view flow_adhoc_activities_vw modify (activity_output_parameters annotations (add content 'JSON output parameter definitions from the APEX extension attributes'))]';
    execute immediate q'[alter view flow_adhoc_activities_vw modify (activity_start_condition annotations (add content 'Start condition expression from the APEX extension attributes'))]';
    execute immediate q'[alter view flow_adhoc_activities_vw modify (task_list_visibility annotations (add content 'Task list visibility setting defaulting to both when not configured'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_apex_my_combined_task_list_vw
     ( manager
     , app_id
     , task_id
     , task_def_id
     , task_def_name
     , task_def_static_id
     , subject
     , task_type
     , details_app_id
     , details_app_name
     , details_link_target
     , due_on
     , due_in_hours
     , due_in 
     , due_code
     , priority
     , priority_level
     , initiator
     , initiator_lower
     , initiator_can_complete
     , actual_owner
     , actual_owner_lower
     , state_code
     , state
     , is_completed
     , outcome_code
     , outcome
     , badge_css_classes
     , badge_text
     , created_ago_hours
     , created_ago
     , created_by
     , created_on
     , last_updated_by
     , last_updated_on
     , process_id
     , subflow_id
     , step_key
     , current_obj
     )
as select   
      'APEX' as manager
     , app_id
     , task_id
     , task_def_id
     , task_def_name
     , task_def_static_id
     , subject
     , task_type
     , details_app_id
     , details_app_name
     , details_link_target
     , due_on
     , due_in_hours
     , due_in 
     , due_code
     , priority
     , priority_level
     , initiator
     , initiator_lower
     , initiator_can_complete
     , actual_owner
     , actual_owner_lower
     , state_code
     , state
     , is_completed
     , outcome_code
     , outcome
     , badge_css_classes
     , badge_text
     , created_ago_hours
     , created_ago
     , created_by
     , created_on
     , last_updated_by
     , last_updated_on
     , null
     , null
     , null
     , null
    from table ( apex_human_task.get_tasks ( p_context => 'MY_TASKS' ) )
    UNION ALL
    select  
       manager
     , app_id
     , task_id
     , task_def_id
     , task_def_name
     , task_def_static_id
     , subject
     , task_type
     , details_app_id
     , details_app_name
     , details_link_target
     , due_on
     , due_in_hours
     , due_in 
     , due_code
     , priority
     , priority_level
     , initiator
     , initiator_lower
     , initiator_can_complete
     , actual_owner
     , actual_owner_lower
     , state_code
     , state
     , is_completed
     , outcome_code
     , outcome
     , badge_css_classes
     , badge_text
     , created_ago_hours
     , created_ago
     , created_by
     , created_on
     , last_updated_by
     , last_updated_on
     , process_id
     , subflow_id
     , step_key
     , current_obj
     from table ( flow_api_pkg.get_current_tasks ( p_context => 'MY_TASKS'))
     ;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_apex_my_combined_task_list_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Combined APEX tasks (from Workflows and Human Tasks)and Flows user tasks for the current user with full task metadata'
  )]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_apex_task_inbox_vw 
     ( app_id
     , task_id
     , task_def_id
     , task_def_name
     , task_def_static_id
     , subject
     , details_app_id
     , details_app_name
     , details_link_target
     , due_on
     , due_in_hours
     , due_in 
     , due_code
     , priority
     , priority_level
     , initiator
     , initiator_lower
     , actual_owner
     , actual_owner_lower
     , state_code
     , state
     , is_completed
     , outcome_code
     , outcome
     , badge_css_classes
     , badge_text
     , created_ago_hours
     , created_ago
     , created_by
     , created_on
     , last_updated_by
     , last_updated_on
     , process_id
     , subflow_id
     , step_key
     , lane_name
     , lane_role
     , business_ref
     )
as
select null as app_id
     , null as task_id
     , null as task_def_id
     , coalesce( objt_curr.objt_name, sbfl.sbfl_current ) as task_def_name
     , null as task_def_static_id
  , coalesce
    ( sbfl.sbfl_subject
    , prcs.prcs_name||' ('||bref.prov_var_vc2||') - '||coalesce( objt_curr.objt_name, sbfl.sbfl_current)
    ) as subject
     , null as details_app_id
     , dgrm.dgrm_name as details_app_name
     , case objt_curr.objt_tag_name
            when 'bpmn:userTask' then
              flow_usertask_pkg.get_url
              (
                pi_prcs_id  => sbfl_prcs_id
              , pi_sbfl_id  => sbfl_id
              , pi_objt_id  => objt_curr.objt_id   
              , pi_step_key => sbfl_step_key
              , pi_scope    => sbfl_scope
              )
            else null 
            end as details_link_target
     , sbfl.sbfl_due_on   
     , flow_api_pkg.intervalDStoHours(sbfl.sbfl_due_on - systimestamp) as due_in_hours
     , apex_util.get_since (p_value => sbfl.sbfl_due_on ) as due_in
     , case 
            when flow_api_pkg.intervalDStoHours(sbfl.sbfl_due_on - systimestamp) <= 0 then 
              'OVERDUE'
            when flow_api_pkg.intervalDStoHours(sbfl.sbfl_due_on - systimestamp) < 1 then
              'NEXT_HOUR'
            when flow_api_pkg.intervalDStoHours(sbfl.sbfl_due_on - systimestamp) < 24 then
              'NEXT_24_HOURS'
            when flow_api_pkg.intervalDStoHours(sbfl.sbfl_due_on - systimestamp) < 168 then
              'NEXT_WEEK'
            else null
            end as due_code  
     , sbfl.sbfl_priority as priority
     , case sbfl.sbfl_priority
          when 1 then 'urgent'
          when 2 then 'high'
          when 3 then 'medium'
          when 4 then 'low'
          when 5 then 'lowest'
        end as priority_level
     , prcs.prcs_init_by as initiator
     , lower(prcs.prcs_init_by) as initiator_lower
     , sbfl.sbfl_reservation as actual_owner
     , lower(sbfl.sbfl_reservation) as actual_owner_lower
     , null as state_code
     , sbfl.sbfl_status as state
     , null as is_completed
     , null as outcome_code
     , null as outcome
     , null as badge_css_classes
     , nvl2 (sbfl.sbfl_reservation, null, 'unassigned') as badge_text
     , floor((sysdate - cast(sbfl_became_current as date) )*24) as created_ago_hours
     , apex_util.get_since(p_value => sbfl_became_current)  as created_ago
     , prcs.prcs_init_by as created_by     
     , sbfl.sbfl_became_current as created_on
     , sbfl.sbfl_last_update_by as last_updated_by     
     , sbfl.sbfl_last_update as last_updated_on
     , prcs.prcs_id
     , sbfl.sbfl_id
     , sbfl.sbfl_step_key
     , sbfl.sbfl_lane_name
     , sbfl.sbfl_lane_role
     , bref.prov_var_vc2
     from flow_subflows sbfl
     join flow_processes prcs
       on prcs.prcs_id = sbfl.sbfl_prcs_id
     join flow_diagrams dgrm 
       on dgrm.dgrm_id = prcs.prcs_dgrm_id  
left join flow_objects objt_curr
       on objt_curr.objt_bpmn_id = sbfl.sbfl_current
      and objt_curr.objt_dgrm_id = sbfl.sbfl_dgrm_id
left join flow_process_variables bref
       on bref.prov_prcs_id = sbfl.sbfl_prcs_id
      and bref.prov_var_name = 'BUSINESS_REF'
      and bref.prov_scope = 0
/*left join flow_timers timr
       on timr.timr_prcs_id = sbfl.sbfl_prcs_id
      and timr.timr_sbfl_id = sbfl.sbfl_id
      and timr.timr_status != 'E' */
where objt_curr.objt_tag_name = 'bpmn:userTask' 
  and sbfl.sbfl_status = 'running'
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_apex_task_inbox_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Running Flows user tasks with timing, assignment, priority, and lane information for APEX task inbox display. This view is intended for direct use in APEX applications but can be used elsewhere as well.  Deprecated - use flow_apex_my_combined_task_list_vw instead, which combines with APEX native tasks and provides more metadata.'
  , add deprecation 'This view is deprecated and will be removed in a future release. Use flow_apex_my_combined_task_list_vw instead.'
  )]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_apex_task_inbox_my_tasks_vw 
     ( task_type
     , app_id
     , task_id
     , task_def_id
     , task_def_name
     , task_def_static_id
     , subject
     , details_app_id
     , details_app_name
     , details_link_target
     , due_on
     , due_in_hours
     , due_in 
     , due_code
     , priority
     , priority_level
     , initiator
     , initiator_lower
     , actual_owner
     , actual_owner_lower
     , state_code
     , state
     , is_completed
     , outcome_code
     , outcome
     , badge_css_classes
     , badge_text
     , created_ago_hours
     , created_ago
     , created_by
     , created_on
     , last_updated_by
     , last_updated_on
     , process_id
     , subflow_id
     , step_key
     )
as select   
      'APEX_APPROVAL'
     , app_id
     , task_id
     , task_def_id
     , task_def_name
     , task_def_static_id
     , subject
     , details_app_id
     , details_app_name
     , details_link_target
     , due_on
     , due_in_hours
     , due_in 
     , due_code
     , priority
     , priority_level
     , initiator
     , initiator_lower
     , actual_owner
     , actual_owner_lower
     , state_code
     , state
     , is_completed
     , outcome_code
     , outcome
     , badge_css_classes
     , badge_text
     , created_ago_hours
     , created_ago
     , created_by
     , created_on
     , last_updated_by
     , last_updated_on
     , null
     , null
     , null
    from table ( apex_approval.get_tasks ( p_context => 'MY_TASKS' ) )
    UNION ALL
    select  
       'F4A_USERTASK'
     , fati.app_id
     , fati.task_id
     , fati.task_def_id
     , fati.task_def_name
     , fati.task_def_static_id
     , fati.subject
     , fati.details_app_id
     , fati.details_app_name
     , fati.details_link_target
     , fati.due_on
     , fati.due_in_hours
     , fati.due_in 
     , fati.due_code
     , fati.priority
     , fati.priority_level
     , fati.initiator
     , fati.initiator_lower
     , fati.actual_owner
     , fati.actual_owner_lower
     , fati.state_code
     , fati.state
     , fati.is_completed
     , fati.outcome_code
     , fati.outcome
     , fati.badge_css_classes
     , fati.badge_text
     , fati.created_ago_hours
     , fati.created_ago
     , fati.created_by
     , fati.created_on
     , fati.last_updated_by
     , fati.last_updated_on
     , fati.process_id
     , fati.subflow_id
     , fati.step_key
     from flow_apex_task_inbox_vw fati
    where fati.state = 'running'
      and ( fati.actual_owner = SYS_CONTEXT('APEX$SESSION','APP_USER') 
          OR fati.actual_owner is null )
      and fati.lane_name in ( select roles.role_static_id
                              from   apex_appl_acl_user_roles roles
                              where  roles.user_name = SYS_CONTEXT('APEX$SESSION','APP_USER')
                              and    roles.workspace_id = SYS_CONTEXT('APEX$SESSION','WORKSPACE_ID')
                              )
          --- if lanes not always being used, change this to your situation
     ;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_apex_task_inbox_my_tasks_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'APEX approval tasks and Flows user tasks assigned to the current user for task inbox display (deprecated - use flow_apex_my_combined_task_list_vw instead)'
  , add deprecation 'This view is deprecated and will be removed in a future release. Use flow_apex_my_combined_task_list_vw instead.'
  )]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_diagram_categories_lov
as
  select distinct
         dgrm_category d
       , dgrm_category r
    from flow_diagrams
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_diagram_categories_lov annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'Distinct diagram category values for LOV dropdown selection'
  )]';
    execute immediate q'[alter view flow_diagram_categories_lov modify (d annotations (add content 'Display value: category name'))]';
    execute immediate q'[alter view flow_diagram_categories_lov modify (r annotations (add content 'Return value: category name'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_diagrams_instanciated_lov
as
  select dgrm.dgrm_id
       , dgrm.dgrm_name
       , dgrm.dgrm_version
       , dgrm.dgrm_status
       , dgrm.dgrm_category
    from flow_diagrams dgrm
   where exists 
         ( select null
             from flow_objects objt
            where objt.objt_dgrm_id = dgrm.dgrm_id
         )
    and exists (
      select 1
      from flow_instance_diagrams prdg
      where prdg.prdg_dgrm_id = dgrm.dgrm_id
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
    execute immediate q'[alter view flow_diagrams_instanciated_lov annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'Diagrams with active process instances for instance-filtered LOV selection'
  )]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_diagrams_parsed_lov
as
  select dgrm.dgrm_id
       , dgrm.dgrm_name
       , dgrm.dgrm_version
       , dgrm.dgrm_status
       , dgrm.dgrm_category
       , dgrm.dgrm_icon
    from flow_diagrams dgrm
   where exists 
         ( select null
             from flow_objects objt
            where objt.objt_dgrm_id = dgrm.dgrm_id
         )
    and dgrm_status in ('draft','released')
  with read only
  ;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_diagrams_parsed_lov annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'Draft and released parsed diagrams available for LOV selection'
  )]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_diagrams_vw
as
  select dgrm.dgrm_id
       , dgrm.dgrm_name
       , dgrm.dgrm_short_description
       , dgrm.dgrm_description
       , dgrm.dgrm_icon
       , dgrm.dgrm_version
       , dgrm.dgrm_status
       , case dgrm_status
          when 'draft'      then 'fa fa-wrench'
          when 'released'   then 'fa fa-check'
          when 'deprecated' then 'fa fa-ban'
          when 'archived'   then 'fa fa-archive'
         end as dgrm_status_icon
       , dgrm.dgrm_category
       , dgrm.dgrm_last_update
       , dgrm.dgrm_content
  from flow_diagrams dgrm
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_diagrams_vw annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'Process diagrams with metadata, status icons, and BPMN XML content'
  )]';
    execute immediate q'[alter view flow_diagrams_vw modify (dgrm_status_icon annotations (add content 'Font Awesome icon CSS class for the diagram status'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_instances_vw
as
  select prcs.prcs_id
       , prcs.prcs_name
       , dgrm.dgrm_id
       , dgrm.dgrm_name
       , dgrm.dgrm_short_description
       , dgrm.dgrm_version
       , dgrm.dgrm_status
       , prcs.prcs_priority
       , dgrm.dgrm_category
       , prcs.prcs_status
       , prcs.prcs_logging_level
       , prcs.prcs_was_altered
       , prcs.prcs_init_ts
       , prcs.prcs_init_by
       , prcs.prcs_start_ts
       , prcs.prcs_due_on
       , prcs.prcs_complete_ts
       , prcs.prcs_last_update
       , prcs.prcs_last_update_by
       , prov.prov_var_vc2 as prcs_business_ref
    from flow_processes prcs
    join flow_diagrams dgrm
      on dgrm.dgrm_id = prcs.prcs_dgrm_id
    left join flow_process_variables prov
      on prov.prov_prcs_id = prcs.prcs_id
     and prov.prov_var_name = 'BUSINESS_REF'
     and prov.prov_var_type = 'VARCHAR2' 
     and prov.prov_scope = 0
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_instances_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'All process instances with diagram metadata, status, priority, timestamps, and business reference'
  )]';
    execute immediate q'[alter view flow_instances_vw modify (prcs_business_ref annotations (add content 'Business reference value from the BUSINESS_REF process variable'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_instance_connections_lov
as
  select cn.conn_bpmn_id
       , coalesce(cn.conn_name,conn_bpmn_id) conn_name
       , cn.conn_src_objt_id
       , objt.objt_bpmn_id as src_objt_bpmn_id
       , ins.prcs_id
       , prdg.prdg_id
    from flow_instances_vw ins
    join flow_instance_diagrams prdg
      on prdg.prdg_prcs_id = ins.prcs_id
    join flow_connections cn 
      on cn.conn_dgrm_id = prdg.prdg_dgrm_id
     and cn.conn_tag_name = 'bpmn:sequenceFlow'
    join flow_objects objt
      on objt.objt_id = cn.conn_src_objt_id
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_instance_connections_lov annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Sequence flow connections for active process instances for manual routing LOV selection'
  )]';
    execute immediate q'[alter view flow_instance_connections_lov modify (conn_bpmn_id     annotations (add content 'BPMN identifier of the sequence flow connection'))]';
    execute immediate q'[alter view flow_instance_connections_lov modify (conn_name        annotations (add content 'Display name of the connection'))]';
    execute immediate q'[alter view flow_instance_connections_lov modify (conn_src_objt_id annotations (add content 'Source object system ID (FK: flow_objects)'))]';
    execute immediate q'[alter view flow_instance_connections_lov modify (src_objt_bpmn_id annotations (add content 'BPMN identifier of the source gateway or object'))]';
    execute immediate q'[alter view flow_instance_connections_lov modify (prcs_id          annotations (add content 'Process instance this connection belongs to'))]';
    execute immediate q'[alter view flow_instance_connections_lov modify (prdg_id          annotations (add content 'Instance diagram record for this connection'))]';
  end if;
end;
/

whenever sqlerror exit failure

/* 
-- Flows for APEX - flow_instance_details_vw.sql
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2022.
-- (c) Copyright MT AG, 2021-2022.
--
-- Created    Nov-2020 Moritz Klein,  MT AG
-- Edited  16-Mar-2022 Richard Allen, Oracle Corporation
-- Edited  21-Jun-2024 Dennis Amthor, Hyand Solutions GmbH
--
-- NOTE THAT THIS VIEW HAS AN ENTERPRISE EDITION VERSION WHICH INCLUDES COMPLEX
-- PROCESSING TO GENERATE THE ITERATION_DATA COLUMN.
-- ANY CHANGES TO THIS VIEW SHOULD ALSO UPDATE THE ENTERPRISE EDITION VERSION IN ADDITION.
*/
create or replace view flow_instance_details_vw
as
with completed_objects as (
        select distinct sflg.sflg_prcs_id as prcs_id
                      , sflg.sflg_dgrm_id  as dgrm_id
                      , sflg.sflg_diagram_level as diagram_level
                      , sflg.sflg_objt_id as objt_id
          from flow_subflow_log sflg
         where sflg.sflg_objt_id not in (   
                                          select sbfl.sbfl_current
                                            from flow_subflows sbfl
                                           where sbfl.sbfl_prcs_id = sflg.sflg_prcs_id
                                             and sbfl.sbfl_diagram_level = sflg.sflg_diagram_level
                                             and sbfl.sbfl_current is not null
                                             and sbfl.sbfl_status != 'delete on resume'
                                        )
), all_completed as ( 
    select prcs_id, dgrm_id, diagram_level,
           listagg( objt_id, ':') within group (order by objt_id) as bpmn_ids
    from completed_objects
    group by prcs_id, dgrm_id, diagram_level
), all_current as (
  select sbfl_prcs_id as prcs_id
       , sbfl_dgrm_id as dgrm_id
       , sbfl_diagram_level as diagram_level 
       , listagg(sbfl_current, ':') within group ( order by sbfl_current ) as bpmn_ids
    from flow_subflows
   where sbfl_current is not null 
     and sbfl_status != 'delete on resume' 
group by sbfl_prcs_id, sbfl_dgrm_id, sbfl_diagram_level
), all_errors as (
  select sbfl_prcs_id as prcs_id
       , sbfl_dgrm_id as dgrm_id
       , sbfl_diagram_level as diagram_level
       , listagg(sbfl_current, ':') within group (order by sbfl_current) as bpmn_ids
    from flow_subflows
   where sbfl_current is not null
     and sbfl_status = 'error'
group by sbfl_prcs_id, sbfl_dgrm_id, sbfl_diagram_level
), user_tasks as (
    select process_id as prcs_id
         , json_objectagg
           (
               key current_obj
               value details_link_target
               absent on null
               returning clob
           ) as user_task_urls
      from flow_apex_my_combined_task_list_vw
     group by process_id
)
  select prcs.prcs_id
       , prcs.prcs_name
       , prdg.prdg_id
       , prdg.prdg_prdg_id
       , prdg.prdg_diagram_level as diagram_level
       , prdg.prdg_calling_dgrm as calling_dgrm
       , prdg.prdg_calling_objt as calling_objt
       , dgrm.dgrm_name || case when prdg.prdg_diagram_level is not null then ' ( Level: ' || prdg.prdg_diagram_level || ' )' else '' end as breadcrumb
       , 1 as drilldown_allowed
       , dgrm.dgrm_id
       , dgrm.dgrm_name
       , dgrm.dgrm_version
       , dgrm.dgrm_status
       , dgrm.dgrm_category
       , dgrm.dgrm_content
       , ( select acomp.bpmn_ids
             from all_completed acomp
            where acomp.prcs_id = prcs.prcs_id
              and acomp.dgrm_id = dgrm.dgrm_id
              and acomp.diagram_level =  prdg.prdg_diagram_level
         ) as all_completed
       , null as last_completed     -- remove in v22.1
       , ( select acurr.bpmn_ids
             from all_current acurr
            where acurr.prcs_id = prcs.prcs_id
              and acurr.dgrm_id = dgrm.dgrm_id
              and acurr.diagram_level =  prdg.prdg_diagram_level
         ) as all_current
       , ( select aerr.bpmn_ids
             from all_errors aerr
            where aerr.prcs_id = prcs.prcs_id
              and aerr.dgrm_id = dgrm.dgrm_id
              and aerr.diagram_level =  prdg.prdg_diagram_level
         ) as all_errors
       , usta.user_task_urls
       , to_clob(null) as iteration_data
       , prov.prov_var_vc2 as prcs_business_ref
    from flow_processes prcs
    join flow_instance_diagrams prdg
      on prdg.prdg_prcs_id = prcs.prcs_id
    join flow_diagrams dgrm
      on prdg.prdg_dgrm_id = dgrm.dgrm_id
    left join flow_process_variables prov
      on prov.prov_prcs_id  = prcs.prcs_id
     and prov.prov_var_name = 'BUSINESS_REF'
     and prov.prov_var_type = 'VARCHAR2'
     and prov.prov_scope    = 0
    left join user_tasks usta
      on prcs.prcs_id = usta.prcs_id
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_instance_details_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Per-diagram-level view for each instance showing current, completed, and error objects with user task URLs'
  )]';
    execute immediate q'[alter view flow_instance_details_vw modify (prcs_id           annotations (add content 'Process instance identifier'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (prcs_name         annotations (add content 'Process instance name'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (prdg_id           annotations (add content 'Instance diagram record for this level'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (prdg_prdg_id      annotations (add content 'Parent instance diagram record (FK: flow_instance_diagrams)'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (diagram_level     annotations (add content 'Nesting depth of this diagram within the instance'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (calling_dgrm      annotations (add content 'Name of the diagram that called this sub-diagram'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (calling_objt      annotations (add content 'BPMN ID of the call activity that invoked this sub-diagram'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (breadcrumb        annotations (add content 'Slash-separated path of diagram names from root to this level'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (drilldown_allowed annotations (add content 'Y if the user may drill into this sub-diagram level'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (dgrm_content      annotations (add content 'BPMN XML content for this diagram level'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (all_completed     annotations (add content 'Comma-separated BPMN IDs of all completed objects at this level'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (last_completed    annotations (add content 'BPMN ID of the most recently completed object'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (all_current       annotations (add content 'Comma-separated BPMN IDs of all objects currently active'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (all_errors        annotations (add content 'Comma-separated BPMN IDs of objects currently in error'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (user_task_urls    annotations (add content 'JSON structure of user task step keys and their APEX page URLs'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (iteration_data    annotations (add content 'JSON structure describing loop and multi-instance iteration state'))]';
    execute immediate q'[alter view flow_instance_details_vw modify (prcs_business_ref annotations (add content 'Business reference key value for this instance'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_instance_diagrams_lov
as
  select distinct
    case when callobj.objt_id is null then 'Main Diagram' else callobj.objt_name end as calling_diagram,
    prdg.prdg_id,
    prdg.prdg_prcs_id
  from flow_instance_diagrams prdg
  join flow_objects obj
        on obj.objt_dgrm_id = prdg.prdg_dgrm_id
  left join flow_objects callobj 
    on callobj.objt_dgrm_id = prdg.prdg_calling_dgrm
        and callobj.objt_bpmn_id = prdg.prdg_calling_objt
  where obj.objt_tag_name in ('bpmn:exclusiveGateway', 'bpmn:inclusiveGateway')
  and ( select count(*) from flow_connections conn where conn.conn_src_objt_id = obj.objt_id ) > 1
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_instance_diagrams_lov annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Diagrams active within a process instance for LOV selection'
  )]';
    execute immediate q'[alter view flow_instance_diagrams_lov modify (calling_diagram annotations (add content 'Name of the calling diagram, or Main Diagram for the root level'))]';
  end if;
end;
/

whenever sqlerror exit failure

/* 
-- Flows for APEX - flow_instance_events_vw.sql
-- 
--
-- Created    09-Jul-2025  Louis Moreaux, Talan
--
-- This view shows logged events for a process
--
--
*/
create or replace view flow_instance_events_vw as
with events as (
     select lgpr_prcs_event as operation
     , lgpr_prcs_event description
     , coalesce (objt.objt_name, lgpr_objt_id) as objt
     , coalesce (objt.objt_tag_name, 'bpmn:process') as object_type
     , objt.objt_sub_tag_name as object_sub_type
     , nvl( objt.objt_interrupting, 2) as object_interrupting
     , lgpr_sbfl_id as subflow
     , lgpr_step_key as step_key
     , lgpr_severity as severity
     , lgpr_process_level as process_level
     , null as proc_var
     , null as value
     , lgpr_comment as event_comment
     , lgpr_timestamp as performed_on
     , lgpr_user as performed_by
     , lgpr_prcs_id as prcs_id 
  from flow_instance_event_log   
  left outer join flow_objects objt
    on lgpr_objt_id = objt.objt_bpmn_id
   and lgpr_dgrm_id = objt.objt_dgrm_id
)
select events.operation
     , events.description
     , events.objt
     , events.object_type
     , events.object_sub_type
     , bpmn.bpmn_icon
     , bpmn.bpmn_super_type as bpmn_super_type
     , events.proc_var
     , events.value
     , events.subflow
     , events.step_key
     , events.severity
     , events.process_level
     , events.event_comment
     , events.performed_on
     , events.performed_by
     , events.prcs_id
  from events
  join flow_bpmn_types bpmn
    on bpmn.bpmn_tag_name               = events.object_type
   and nvl(bpmn.bpmn_sub_tag_name, 'X') = nvl(events.object_sub_type, 'X')
   and nvl(bpmn.bpmn_interrupting, 2)   = events.object_interrupting
order by events.performed_on
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_instance_events_vw annotations
  ( add app     'Flows for APEX'
  , add type    'logging'
  , add content 'Process event log with object types, severity levels, and performer information'
  )]';
    execute immediate q'[alter view flow_instance_events_vw modify (operation       annotations (add content 'Event operation type, e.g. complete, start, error, set-variable'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (description     annotations (add content 'Human-readable description of the event'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (objt            annotations (add content 'BPMN ID of the object involved in this event'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (object_type     annotations (add content 'BPMN element type of the object, e.g. bpmn:userTask'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (object_sub_type annotations (add content 'BPMN element sub-type, e.g. bpmn:messageEventDefinition'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (bpmn_icon       annotations (add content 'CSS icon class for the BPMN object type'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (bpmn_super_type annotations (add content 'High-level BPMN category: event, gateway, activity, etc.'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (proc_var        annotations (add content 'Process variable name involved in this event, if applicable'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (value           annotations (add content 'Variable value or event payload at the time of the event'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (subflow         annotations (add content 'Subflow ID on which the event occurred'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (step_key        annotations (add content 'Step key identifying the step within the process where the event occurred'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (severity        annotations (add content 'Event severity label: 1 to 8, with 1 being the most severe'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (process_level   annotations (add content 'Nesting level of the sub-diagram where the event occurred'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (event_comment   annotations (add content 'Optional descriptive comment attached to the event'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (performed_on    annotations (add content 'Timestamp when this event was recorded'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (performed_by    annotations (add content 'User or system that triggered this event'))]';
    execute immediate q'[alter view flow_instance_events_vw modify (prcs_id         annotations (add content 'Process instance this event belongs to'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_instance_gateways_lov
as
  select obj.objt_id
       , obj.objt_bpmn_id
       , case when callobj.objt_id is null then 'Main Diagram' else callobj.objt_name end calling_object
       , case when obj.objt_name is null then obj.objt_bpmn_id else obj.objt_name || ' (' || obj.objt_bpmn_id ||')' end objt_name
       , case obj.objt_tag_name
           when 'bpmn:exclusiveGateway' then 'single'
           when 'bpmn:inclusiveGateway' then 'multi'
           else null
         end as select_option
       , ins.prcs_id
       , prdg.prdg_diagram_level
       , prdg.prdg_dgrm_id
       , prdg.prdg_prdg_id
       , prdg.prdg_id
    from flow_instances_vw ins
    join flow_instance_diagrams prdg
      on prdg.prdg_prcs_id = ins.prcs_id
     and prdg.prdg_diagram_level is not null
    join flow_objects obj
      on obj.objt_dgrm_id = prdg.prdg_dgrm_id
    left join flow_objects callobj
      on callobj.objt_dgrm_id = prdg.prdg_calling_dgrm
      and callobj.objt_bpmn_id = prdg.prdg_calling_objt
   where obj.objt_tag_name in ('bpmn:exclusiveGateway', 'bpmn:inclusiveGateway')
     and ( select count(*) 
           from flow_connections conn 
           where conn.conn_src_objt_id = obj.objt_id 
           and conn.conn_tag_name = 'bpmn:sequenceFlow') > 1
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_instance_gateways_lov annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Exclusive and inclusive gateways with multiple outgoing flows for manual conditional routing selection'
  )]';
    execute immediate q'[alter view flow_instance_gateways_lov modify (objt_id            annotations (add content 'System ID of the gateway object'))]';
    execute immediate q'[alter view flow_instance_gateways_lov modify (objt_bpmn_id       annotations (add content 'BPMN identifier of the gateway'))]';
    execute immediate q'[alter view flow_instance_gateways_lov modify (calling_object     annotations (add content 'BPMN ID of the subflow object calling this gateway selection'))]';
    execute immediate q'[alter view flow_instance_gateways_lov modify (objt_name          annotations (add content 'Display name of the gateway'))]';
    execute immediate q'[alter view flow_instance_gateways_lov modify (select_option      annotations (add content 'Outgoing connection option available for manual routing selection'))]';
    execute immediate q'[alter view flow_instance_gateways_lov modify (prcs_id            annotations (add content 'Process instance identifier'))]';
    execute immediate q'[alter view flow_instance_gateways_lov modify (prdg_diagram_level annotations (add content 'Diagram level of the subflow executing this gateway'))]';
    execute immediate q'[alter view flow_instance_gateways_lov modify (prdg_dgrm_id       annotations (add content 'Diagram ID of the sub-diagram'))]';
    execute immediate q'[alter view flow_instance_gateways_lov modify (prdg_prdg_id       annotations (add content 'Parent instance diagram record'))]';
    execute immediate q'[alter view flow_instance_gateways_lov modify (prdg_id            annotations (add content 'Instance diagram record for this gateway'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_instance_scopes_vw
as
  select prdg_prcs_id         iscp_prcs_id
       , prdg_diagram_level   iscp_valid_scope
    from flow_instance_diagrams
   where prdg_diagram_level is not null
  union
  select distinct iter_prcs_id iscp_prcs_id
       , iter_scope            iscp_valid_scope
    from flow_iterations
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_instance_scopes_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Valid process variable scopes derived from sub-diagram levels and multi-instance iterations'
  )]';
    execute immediate q'[alter view flow_instance_scopes_vw modify (iscp_prcs_id     annotations (add content 'Process instance identifier'))]';
    execute immediate q'[alter view flow_instance_scopes_vw modify (iscp_valid_scope annotations (add content 'Valid scope number for process variable lookup within this instance'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_instance_summary_json_vw as 
 with s as
                    (select distinct sc.lgvr_scope scope, sc.lgvr_prcs_id
                    from   flow_variable_event_log sc
                    )
select prcs_id, prcs_status, systimestamp as json_created_date, 
        json_object (
    'processID'        : p.prcs_id,
    'mainDiagram'      : p.prcs_dgrm_id,
    'processName'      : p.prcs_name,
    'businessID'       : prov.prov.prov_var_vc2,
    'priority'         : p.prcs_priority,
    'prcs_status'      : p.prcs_status,
    'prcs_was_altered' : p.prcs_was_altered,
    'json_created'     : systimestamp,
    'prcs_init_ts'     : p.prcs_init_ts,
    'prcs_init_by'     : p.prcs_init_by,
    'prcs_due_on'      : p.prcs_due_on,
    'diagramsUsed'     :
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
                        ) ORDER BY prdg_diagram_level asc 
                    )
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
                        'object'                     value lgpr_OBJT_ID,
                        'diagram'                    value lgpr_DGRM_ID,
                        'timestamp'                  value lgpr_timestamp,
                        'user'                       value lgpr_USER,
                        'error-info'                 value lgpr_ERROR_INFO,
                        'comment'                    value lgpr_COMMENT absent on null
                        ) ORDER BY lgpr_timestamp 
                   returning clob )
           from flow_instance_event_log lgpr
          where lgpr.lgpr_prcs_id = p.prcs_id
        ),       
    'steps' :
        (select json_arrayagg
                    (json_object 
                        (
                        'object'                     VALUE LGSF_OBJT_ID,
                        'subflowID'                  VALUE LGSF_SBFL_ID,
                        'processLevel'               VALUE LGSF_SBFL_PROCESS_LEVEL,
                        'priority'                   VALUE lgsf_priority,
                        'lastCompleted'              VALUE LGSF_LAST_COMPLETED,
                        'wasCurrent'                 VALUE LGSF_WAS_CURRENT,
                        'wasStarted'                 VALUE LGSF_STARTED,
                        'wasCompleted'               VALUE LGSF_COMPLETED,
                        'statusWhenComplete'         VALUE LGSF_STATUS_WHEN_COMPLETE,
                        'subflowDiagram'             VALUE LGSF_SBFL_DGRM_ID,
                        'reservation'                VALUE LGSF_RESERVATION,
                        'user'                       VALUE LGSF_USER,
                        'comment'                    VALUE LGSF_COMMENT absent on null
                        ) ORDER BY lgsf_was_current
                    returning clob)
          from flow_step_event_log lgsf
         where lgsf.lgsf_prcs_id = p.prcs_id
        ),
    'processVariablesSet' :
            (  select json_arrayagg (
                    json_object (
                        'scope'         : s.scope,
                        'variables'     :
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
                                            'newValue'        value case lgvr.lgvr_var_type
                                                                    when 'VARCHAR2'                   then lgvr.lgvr_var_vc2
                                                                    when 'NUMBER'                     then to_char(lgvr.lgvr_var_num)
                                                                    when 'DATE'                       then to_char(lgvr.lgvr_var_date,'YYYY-MM-DD"T"HH24:MI:SS"Z"')
                                                                    when 'TIMESTAMP WITH TIME ZONE'   then to_char(lgvr.lgvr_var_tstz,'YYYY-MM-DD"T"HH24:MI:SSTZR')
                                                                    when 'CLOB'                       then 'CLOB Value'
                                                                    end 
                                            )
                                        order by lgvr.lgvr_timestamp 
                                        )
                                from flow_variable_event_log lgvr
                               where lgvr.lgvr_prcs_id = p.prcs_id
                                 and lgvr.lgvr_scope   = s.scope
                            )
                        )
                    returning clob )
                from s
               where s.lgvr_prcs_id = p.prcs_id
            )
        returning clob)  summary_json
  from flow_processes p
  left join flow_process_variables prov
    on prov.prov_prcs_id    = p.prcs_id
 where prov.prov_var_name   = 'BUSINESS_REF'
   and prov.prov_scope      = 0
;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_instance_summary_json_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Complete process instance state as nested JSON including diagrams, events, steps, and variable history. If process instance is not yet completed,  this JSON contains state as at creation date.'
  , add note    'This view is intended for archiving the full state of a process instance as a single JSON document, which can then be parsed and used to display instance details, timelines, variable histories, etc.  Note that the summary_json column can be quite large and may require CLOB handling on the application side.  It can also be used for problem diagnosis and debugging to understand the full state of a process instance at a given point in time.'
  )]';
    execute immediate q'[alter view flow_instance_summary_json_vw modify (prcs_id           annotations (add content 'Process instance identifier'))]';
    execute immediate q'[alter view flow_instance_summary_json_vw modify (prcs_status       annotations (add content 'Current execution status of the process instance'))]';
    execute immediate q'[alter view flow_instance_summary_json_vw modify (json_created_date annotations (add content 'Timestamp when this JSON summary was generated'))]';
    execute immediate q'[alter view flow_instance_summary_json_vw modify (summary_json      annotations (add content 'Full instance state as a nested JSON document (CLOB)'))]';
  end if;
end;
/

whenever sqlerror exit failure

/* 
-- Flows for APEX - flow_instance_timeline_vw.sql
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2023.
--
-- Created    01-Feb-2023  Richard Allen (Oracle)
-- Edited     05-Jun-2023  Louis Moreaux, Insum
--
-- This view shows timeline of all logged events for a process
--
--
*/
create or replace view flow_instance_timeline_vw as
select 'created' operation
     , 'Instance Created' description
     , null as objt
     , null as subflow
     , 0 as process_level
     , null as proc_var
     , prcs.prcs_name as value
     , null as event_comment
     , prcs_init_ts performed_on
     , prcs_init_by performed_by
     , prcs_id 
  from flow_processes prcs
union
select 'started' operation
     , 'Instance Started' description
     , null as objt
     , null as subflow
     , 0 as process_level
     , null as proc_var 
     , prcs.prcs_name as value
     , null as event_comment
     , prcs_start_ts performed_on
     , null
     , prcs_id 
  from flow_processes prcs
union
select 'completed' operation
     , 'Instance completed' description
     , null as objt
     , null as subflow
     , 0 as process_level
     , null as proc_var
     , null as value
     , null as event_comment
     , prcs_start_ts performed_on
     , null
     , prcs_id 
  from flow_processes prcs
 where prcs.prcs_complete_ts is not null
union
select lgpr_prcs_event operation
     , lgpr_prcs_event 
     , lgpr_objt_id
     , null as subflow
     , null as process_level
     , null as proc_var
     , null as value
     , lgpr_comment as event_comment
     , lgpr_timestamp performed_on
     , lgpr_user
     , lgpr_prcs_id as prcs_id
  from    flow_instance_event_log lgpr
union 
select 'step current' as operation
     , 'Became Current after' as description
     , lgsf_objt_id as objt
     , lgsf_sbfl_id as subflow
     , lgsf_sbfl_process_level as process_level
     , null as proc_var
     , lgsf_last_completed as value
     , lgsf_comment as event_comment
     , lgsf_was_current as performed_on
     , null as performed_by
     , lgsf_prcs_id as prcs_id 
  from flow_step_event_log
union
select 'step started' as operation
     , 'Work Started on Step' description
     , lgsf_objt_id as objt
     , lgsf_sbfl_id as subflow
     , lgsf_sbfl_process_level as process_level
     , null as proc_var
     , null as value
     , lgsf_comment as event_comment
     , lgsf_started as performed_on
     , null as performed_by
     , lgsf_prcs_id as prcs_id 
  from flow_step_event_log
 where lgsf_started is not null
union 
select 'step completed' as operation
     , 'Step completed' description
     , lgsf_objt_id as objt
     , lgsf_sbfl_id as subflow
     , lgsf_sbfl_process_level as process_level
     , null as proc_var
     , null as value
     , lgsf_comment as event_comment
     , lgsf_completed as performed_on
     , lgsf_user as performed_by
     , lgsf_prcs_id as prcs_id 
  from flow_step_event_log   
union 
select 'variable set' as operation
     , 'Variable set' as description
     , lgvr_objt_id as objt
     , lgvr_sbfl_id as subflow
     , null as process_level
     , lgvr_var_name as proc_var
     , case lgvr_var_type 
          when 'VARCHAR2' then lgvr_var_vc2
          when 'NUMBER' then to_char(lgvr_var_num)
          when 'DATE' then to_char (lgvr_var_date, 'DD-MON-YY HH24:MI:SS')
          when 'TIMESTAMP WITH TIME ZONE' then to_char (lgvr_var_tstz, 'DD-MON-YY HH24:MI:SS TZR')
          when 'CLOB' then 'CLOB Value'
          end as value
     , lgvr_expr_set as event_comment
     , lgvr_timestamp as performed_on
     , null as performed_by
     , lgvr_prcs_id as prcs_id 
  from    flow_variable_event_log
order by performed_on
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_instance_timeline_vw annotations
  ( add app     'Flows for APEX'
  , add type    'logging'
  , add content 'Unified timeline of all process events including creation, start, step transitions, and variable assignments'
  )]';
    execute immediate q'[alter view flow_instance_timeline_vw modify (operation     annotations (add content 'Event operation type'))]';
    execute immediate q'[alter view flow_instance_timeline_vw modify (description   annotations (add content 'Human-readable description of the event'))]';
    execute immediate q'[alter view flow_instance_timeline_vw modify (objt          annotations (add content 'BPMN ID of the object involved'))]';
    execute immediate q'[alter view flow_instance_timeline_vw modify (subflow       annotations (add content 'Subflow ID on which the event occurred'))]';
    execute immediate q'[alter view flow_instance_timeline_vw modify (process_level annotations (add content 'Nesting level where the event occurred'))]';
    execute immediate q'[alter view flow_instance_timeline_vw modify (proc_var      annotations (add content 'Process variable name, for variable assignment events'))]';
    execute immediate q'[alter view flow_instance_timeline_vw modify (value         annotations (add content 'Variable value at the time of assignment'))]';
    execute immediate q'[alter view flow_instance_timeline_vw modify (event_comment annotations (add content 'Optional descriptive comment'))]';
    execute immediate q'[alter view flow_instance_timeline_vw modify (performed_on  annotations (add content 'Timestamp when this event occurred'))]';
    execute immediate q'[alter view flow_instance_timeline_vw modify (performed_by  annotations (add content 'User or system that triggered this event'))]';
    execute immediate q'[alter view flow_instance_timeline_vw modify (prcs_id       annotations (add content 'Process instance this timeline entry belongs to'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_instance_variables_vw
as
  select prov.prov_prcs_id
       , prov.prov_var_name
       , prov.prov_var_name_uc
       , prov.prov_scope
       , prov.prov_var_type
       , prov.prov_var_vc2
       , prov.prov_var_num
       , prov.prov_var_date
       , prov.prov_var_tstz
       , prov.prov_var_clob
       , prov.prov_var_json
       , prcs.prcs_name
       , prcs.prcs_status
    from flow_process_variables prov
    join flow_processes prcs
      on prcs.prcs_id = prov.prov_prcs_id
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_instance_variables_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Current process variables for a process instance with names, types, scopes, and typed values'
  )]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_message_subscriptions_vw
as
   select mes.msub_id,
          mes.msub_message_name,
          mes.msub_key_name,
          mes.msub_key_value,
          mes.msub_prcs_id,
          mes.msub_sbfl_id,
          mes.msub_step_key,
          mes.msub_dgrm_id,
          mes.msub_callback,
          mes.msub_callback_par,
          mes.msub_payload_var,
          mes.msub_created
     from flow_message_subscriptions mes
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_message_subscriptions_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Active message subscriptions waiting to receive events for process continuation'
  )]';
  end if;
end;
/

whenever sqlerror exit failure


create or replace view flow_my_originated_instances_vw
as 
select   prcs_id
       , prcs_name
       , dgrm_id
       , dgrm_name
       , dgrm_version
       , dgrm_status
       , dgrm_category
       , prcs_status
       , case prcs_status
          when 'created' then
            'u-color-37'
          when 'running' then
            'u-success'
          when 'error' then
            'u-danger'
          when 'terminated' then
            'u-color-38'
          when 'completed' then
            'u-color-30'
          else null
          end as prcs_status_css
       , prcs_priority
       , prcs_due_on
       , prcs_init_ts
       , 'Initiated '||apex_util.get_since (p_value => prcs_init_ts) as prcs_init_since
       , prcs_init_by
       , prcs_last_update
       , 'last updated '||apex_util.get_since (p_value => prcs_last_update) as prcs_last_update_since
       , prcs_last_update_by
       , prcs_business_ref
       , prcs_was_altered
from flow_instances_vw
where prcs_init_by =  sys_context('apex$session','app_user') 
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_my_originated_instances_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Process instances initiated by the current user with status styling and relative timestamps'
  )]';
    execute immediate q'[alter view flow_my_originated_instances_vw modify (prcs_status_css annotations (add content 'APEX CSS class for status-based colour styling'))]';
    execute immediate q'[alter view flow_my_originated_instances_vw modify (prcs_init_since annotations (add content 'Human-readable relative time since the instance was initiated'))]';
    execute immediate q'[alter view flow_my_originated_instances_vw modify (prcs_last_update_since annotations (add content 'Human-readable relative time since the last update'))]';
  end if;
end;
/

whenever sqlerror exit failure

/* 
-- Flows for APEX - flow_object_input_schema_vw.sql
-- 
-- (c) Copyright Flowquest Limited and / or its affiliates, 2026.
--
-- Created    05-Feb-2026  Richard Allen (Flowquest)
--
-- This view returns a json input schema for any Flow Object which has input parameters
-- defined in APEX extension properties. This is used to drive the dynamic input forms for ad-hoc activities
-- using the APEX JSON region plugin
-- This is intended to be used for a single object at a time, so we don't worry about performance of the view 
-- as it will be filtered by object name in the calling query.
*/
create or replace view flow_object_input_schema_vw as

select  objt.objt_dgrm_id,
        objt.objt_bpmn_id,
        objt.objt_name,
        objt.objt_tag_name,
        flow_parameters.parameters_to_json_schema ( pi_parameters => objt.objt_attributes."apex"."inputParameters"
                                                  , pi_user_data_only_yn => 'Y')  
        as  input_parameters_schema
  from  flow_objects objt
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_object_input_schema_vw annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'JSON schema definitions for input parameters of APEX-configured flow objects'
  )]';
    execute immediate q'[alter view flow_object_input_schema_vw modify (objt_dgrm_id            annotations (add content 'Diagram containing this object (FK: flow_diagrams)'))]';
    execute immediate q'[alter view flow_object_input_schema_vw modify (objt_bpmn_id            annotations (add content 'BPMN identifier of the object from the diagram XML'))]';
    execute immediate q'[alter view flow_object_input_schema_vw modify (objt_name               annotations (add content 'Display name of the BPMN object'))]';
    execute immediate q'[alter view flow_object_input_schema_vw modify (objt_tag_name           annotations (add content 'BPMN element type, e.g. bpmn:userTask'))]';
    execute immediate q'[alter view flow_object_input_schema_vw modify (input_parameters_schema annotations (add content 'JSON schema for input parameters defined via APEX custom extension properties'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_rest_diagrams_vw
      (
          dgrm_id
        , name 
        , version
        , status 
        , category 
        , content
        , links
      )
  as
  select  d.dgrm_id
        , d.dgrm_name     as name
        , d.dgrm_version  as version
        , d.dgrm_status   as status
        , d.dgrm_category as category
        , d.dgrm_content  as content
        , json_array(
            flow_rest_api_v1.get_links_string_http_GET('diagram',d.dgrm_id) format json
          ) links
    from flow_diagrams d;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_rest_diagrams_vw annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'Process diagrams formatted for REST API responses with HATEOAS links'
  )]';
    execute immediate q'[alter view flow_rest_diagrams_vw modify (dgrm_id  annotations (add content 'Unique numeric ID for the diagram'))]';
    execute immediate q'[alter view flow_rest_diagrams_vw modify (name     annotations (add content 'Business process name'))]';
    execute immediate q'[alter view flow_rest_diagrams_vw modify (version  annotations (add content 'Version string for this diagram'))]';
    execute immediate q'[alter view flow_rest_diagrams_vw modify (status   annotations (add content 'Lifecycle status: draft, released, deprecated, archived'))]';
    execute immediate q'[alter view flow_rest_diagrams_vw modify (category annotations (add content 'Optional category for grouping diagrams'))]';
    execute immediate q'[alter view flow_rest_diagrams_vw modify (content  annotations (add content 'BPMN XML content of the process diagram'))]';
    execute immediate q'[alter view flow_rest_diagrams_vw modify (links    annotations (add content 'HATEOAS links JSON for this diagram resource'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_rest_message_subscriptions_vw
      (
         msub_id
       , name
       , key
       , value
       , prcs_id
       , sbfl_id
       , step_key    
      )
  as
  select ms.msub_id
       , ms.msub_message_name as name
       , ms.msub_key_name     as key
       , ms.msub_key_value    as value
       , ms.msub_prcs_id      as prcs_id
       , ms.msub_sbfl_id      as sbfl_id
       , ms.msub_step_key     as step_key
  from flow_message_subscriptions ms;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_rest_message_subscriptions_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Active message subscriptions with simplified column names for REST API client consumption'
  )]';
    execute immediate q'[alter view flow_rest_message_subscriptions_vw modify (msub_id  annotations (add content 'Unique message subscription identifier'))]';
    execute immediate q'[alter view flow_rest_message_subscriptions_vw modify (name     annotations (add content 'Message name this subscription is listening for'))]';
    execute immediate q'[alter view flow_rest_message_subscriptions_vw modify (key      annotations (add content 'Correlation key name for message routing'))]';
    execute immediate q'[alter view flow_rest_message_subscriptions_vw modify (value    annotations (add content 'Correlation key value for message routing'))]';
    execute immediate q'[alter view flow_rest_message_subscriptions_vw modify (prcs_id  annotations (add content 'Process instance waiting for this message'))]';
    execute immediate q'[alter view flow_rest_message_subscriptions_vw modify (sbfl_id  annotations (add content 'Subflow waiting for this message'))]';
    execute immediate q'[alter view flow_rest_message_subscriptions_vw modify (step_key annotations (add content 'Step key of the receiving message event'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_rest_process_vars_vw
      (
          prcs_id
        , scope 
        , name 
        , type 
        , value
      )
  as
  select  pv.prov_prcs_id  as prcs_id
        , pv.prov_scope    as scope
        , pv.prov_var_name as name
        , pv.prov_var_type as type
        , decode( lower(pv.prov_var_type) 
              , 'varchar2', pv.prov_var_vc2
              , 'number',   pv.prov_var_num
              , 'date',     pv.prov_var_date
              , 'clob',     pv.prov_var_clob
              , 'timestamp with time zone', pv.prov_var_tstz
              , 'json', pv.prov_var_json
              , null ) as value
  from flow_process_variables pv;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_rest_process_vars_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Process variables with type-aware value conversion for REST API responses'
  )]';
    execute immediate q'[alter view flow_rest_process_vars_vw modify (prcs_id annotations (add content 'Process instance this variable belongs to'))]';
    execute immediate q'[alter view flow_rest_process_vars_vw modify (scope   annotations (add content 'Variable scope number'))]';
    execute immediate q'[alter view flow_rest_process_vars_vw modify (name    annotations (add content 'Variable name'))]';
    execute immediate q'[alter view flow_rest_process_vars_vw modify (type    annotations (add content 'Variable data type: VARCHAR2, NUMBER, DATE, TIMESTAMP, CLOB, JSON'))]';
    execute immediate q'[alter view flow_rest_process_vars_vw modify (value   annotations (add content 'Variable value cast to VARCHAR2 for REST response'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_rest_processes_vw
      (
          dgrm_id
        , prcs_id
        , name
        , status
        , init_ts
        , init_by
        , process_vars
        , links
      )
  as
  SELECT  
          d.dgrm_id
        , p.prcs_id
        , p.prcs_name     as name
        , p.prcs_status   as status
        , p.prcs_init_ts  as init_ts
        , p.prcs_init_by  as init_by
        , json_array( 
            listagg( 
                json_object (
                  'scope' value pv.prov_scope
                 , 'name' value pv.prov_var_name
                 , 'type' value pv.prov_var_type
                 , 'value' value decode( lower(pv.prov_var_type) 
                                      , 'varchar2', pv.prov_var_vc2
                                      , 'number',   pv.prov_var_num
                                      , 'date',     pv.prov_var_num
                                      , 'clob',     pv.prov_var_num
                                      , null )
                )     
            ,',') format json
          ) process_vars
        , json_array(
            flow_rest_api_v1.get_links_string_http_GET('process',p.prcs_id) format json
          ) links
  from flow_diagrams d
  join flow_processes p on d.dgrm_id = p.prcs_dgrm_id
  left join flow_process_variables pv on p.prcs_id = pv.prov_prcs_id
  group by  d.dgrm_id
          , p.prcs_id
          , p.prcs_name
          , p.prcs_status
          , p.prcs_init_ts
          , p.prcs_init_by;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_rest_processes_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Process instances with aggregated variables and HATEOAS links formatted for REST API'
  )]';
    execute immediate q'[alter view flow_rest_processes_vw modify (dgrm_id      annotations (add content 'Diagram this instance was created from'))]';
    execute immediate q'[alter view flow_rest_processes_vw modify (prcs_id      annotations (add content 'Unique process instance identifier'))]';
    execute immediate q'[alter view flow_rest_processes_vw modify (name         annotations (add content 'Process instance name'))]';
    execute immediate q'[alter view flow_rest_processes_vw modify (status       annotations (add content 'Current execution status'))]';
    execute immediate q'[alter view flow_rest_processes_vw modify (init_ts      annotations (add content 'Timestamp when the instance was initialised'))]';
    execute immediate q'[alter view flow_rest_processes_vw modify (init_by      annotations (add content 'User who initialised the instance'))]';
    execute immediate q'[alter view flow_rest_processes_vw modify (process_vars annotations (add content 'JSON array of current process variables'))]';
    execute immediate q'[alter view flow_rest_processes_vw modify (links        annotations (add content 'HATEOAS links JSON for this process instance resource'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_rest_step_event_log_vw
      (
          lgsf_prcs_id
        , lgsf_objt_id 
      )
  as
  select  lgsf_prcs_id
        , lgsf_objt_id 
    from flow_step_event_log d;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_rest_step_event_log_vw annotations
  ( add app     'Flows for APEX'
  , add type    'logging'
  , add content 'Step event log entries formatted for REST API responses'
  )]';
    execute immediate q'[alter view flow_rest_step_event_log_vw modify (lgsf_prcs_id annotations (add content 'Process instance this log entry belongs to'))]';
    execute immediate q'[alter view flow_rest_step_event_log_vw modify (lgsf_objt_id annotations (add content 'Object ID involved in this step event'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_rest_subflows_vw
      (
         prcs_id
       , sbfl_id
       , sbfl_sbfl_id
       , process_level
       , diagram_level
       , calling_sbfl
       , scope
       , "current"
       , step_key
       , status
       , became_current
       , reservation
       , links
      )
  as
  select p.prcs_id
       , s.sbfl_id
       , s.sbfl_sbfl_id
       , s.sbfl_process_level   as process_level
       , s.sbfl_diagram_level   as diagram_level
       , s.sbfl_calling_sbfl    as calling_sbfl
       , s.sbfl_scope           as scope
       , s.sbfl_current         as "current"
       , s.sbfl_step_key        as step_key
       , s.sbfl_status          as status
       , s.sbfl_became_current  as became_current
       , s.sbfl_reservation     as reservation
       , json_array(
           flow_rest_api_v1.get_links_string_http_GET('step',s.sbfl_id) format json
         ) links
  from flow_processes p
  join flow_subflows s on p.prcs_id = s.sbfl_prcs_id;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_rest_subflows_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Subflow instances with execution status and reservation data formatted for REST API with HATEOAS links'
  )]';
    execute immediate q'[alter view flow_rest_subflows_vw modify (prcs_id        annotations (add content 'Parent process instance identifier'))]';
    execute immediate q'[alter view flow_rest_subflows_vw modify (sbfl_id        annotations (add content 'Subflow instance identifier'))]';
    execute immediate q'[alter view flow_rest_subflows_vw modify (sbfl_sbfl_id   annotations (add content 'Parent subflow identifier (FK: flow_subflows)'))]';
    execute immediate q'[alter view flow_rest_subflows_vw modify (process_level  annotations (add content 'Process nesting level'))]';
    execute immediate q'[alter view flow_rest_subflows_vw modify (diagram_level  annotations (add content 'Diagram nesting level'))]';
    execute immediate q'[alter view flow_rest_subflows_vw modify (calling_sbfl   annotations (add content 'Subflow that created this one via a call activity'))]';
    execute immediate q'[alter view flow_rest_subflows_vw modify (scope          annotations (add content 'Variable scope number for this subflow'))]';
    execute immediate q'[alter view flow_rest_subflows_vw modify ("current"      annotations (add content 'BPMN ID of the current object on this subflow'))]';
    execute immediate q'[alter view flow_rest_subflows_vw modify (step_key       annotations (add content 'Step key identifying the current execution position'))]';
    execute immediate q'[alter view flow_rest_subflows_vw modify (status         annotations (add content 'Current execution status of this subflow'))]';
    execute immediate q'[alter view flow_rest_subflows_vw modify (became_current annotations (add content 'Timestamp when the current object was reached'))]';
    execute immediate q'[alter view flow_rest_subflows_vw modify (reservation    annotations (add content 'User who has reserved this user task'))]';
    execute immediate q'[alter view flow_rest_subflows_vw modify (links          annotations (add content 'HATEOAS links JSON for this subflow resource'))]';
  end if;
end;
/

whenever sqlerror exit failure

/* 
-- Flows for APEX - flow_startable_adhoc_activities_vw.sql
-- 
-- (c) Copyright Flowquest Limited and / or its affiliates, 2025-2026.
--
-- todo - should this be a materialized view?
--
-- Created    22-Nov-2025  Richard Allen,  Flowquest Limited
*/
create or replace view flow_startable_adhoc_activities_vw as
  select ahat.dgrm_id                   as  dgrm_id
       , sbfl.sbfl_id                   as  subproc_sbfl_id
       , sbfl.sbfl_prcs_id              as  prcs_id  
       , sbfl.sbfl_step_key             as  subproc_step_key
       , ahat.subprocess_bpmn_id        as  subproc_bpmn_id
       , sbfl.sbfl_ahsp_id              as  ahsp_id
       , ahat.activity_bpmn_id          as  activity_bpmn_id
       , ahat.activity_name             as  activity_name 
       , ahat.activity_description      as  activity_description
       , ahat.activity_grouping         as  activity_grouping
       , ahat.activity_display_order    as  activity_display_order
       , ahat.activity_tag_name         as  activity_tag_name
       , ahat.activity_is_repeatable    as  activity_is_repeatable 
       , ahat.activity_input_parameters  as  activity_input_parameters
       , ahat.activity_output_parameters as  activity_output_parameters
    from flow_adhoc_activities_vw ahat
    join flow_subflows sbfl
      on sbfl.sbfl_dgrm_id  = ahat.dgrm_id
     and sbfl.sbfl_current  = ahat.subprocess_bpmn_id
   where ( ahat.activity_is_repeatable = 'Y'
            or not exists ( select 1
                              from flow_adhoc_subflows ahsf
                             where ahsf.ahsf_starting_object = ahat.activity_bpmn_id
                               and ahsf.ahsf_ahsp_id         = sbfl.sbfl_ahsp_id)
         )
     -- Add start condition filtering - if condition exists, it must be met  
     and (ahat.activity_start_condition is null 
          or flow_adhoc_subprocesses.activity_start_condition_met_YN 
              ( p_process_id =>sbfl.sbfl_prcs_id
              , p_activity_start_condition => ahat.activity_start_condition 
              , p_scope => sbfl.sbfl_scope
              ) = 'Y')
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_startable_adhoc_activities_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Ad-hoc activities eligible to start for the current subflow, filtered by repeatability and start conditions'
  )]';
  end if;
end;
/

whenever sqlerror exit failure

/* 
-- Flows for APEX - flow_startable_diagrams_vw.sql
-- 
-- (c) Copyright Oracle Corporation and / or its affiliates, 2023.
--
-- Created    05-Apr-2023  Richard Allen (Oracle)
-- Edited     05-Jun-2023  Louis Moreaux, Insum
-- Edited     07-Oct-2024  Dennis Amthor, Hyand Solutions GmbH
-- Edited     11-Jun-2025  Dennis Amthor, Hyand Solutions GmbH
--
-- This view shows any process diagrams that are marked as startable, along with users and groups that can start them
-- and excluded uses who cannot start them (takes precedence over positive grants in potentialStartingGroups).
--
--  -- Note this View can only be queried inside an APEX session
--
*/
create or replace view flow_startable_diagrams_vw
as 
select dgrm.dgrm_id
     , dgrm.dgrm_name
     , dgrm.dgrm_short_description
     , dgrm.dgrm_description
     , dgrm.dgrm_icon
     , dgrm.dgrm_category
     , dgrm.dgrm_version
     , dgrm.dgrm_status
     , objt.objt_name process_name
     , objt.objt_bpmn_id process_bpmn_id
     , nvl2(objt.objt_attributes."apex"."potentialStartingUsers", flow_settings.get_vc2_expression(pi_expr=> objt.objt_attributes."apex"."potentialStartingUsers"),null) potential_starting_users
     , nvl2(objt.objt_attributes."apex"."potentialStartingGroups", flow_settings.get_vc2_expression(pi_expr=> objt.objt_attributes."apex"."potentialStartingGroups"),null) potential_starting_groups
     , nvl2(objt.objt_attributes."apex"."excludedStartingUsers", flow_settings.get_vc2_expression(pi_expr=> objt.objt_attributes."apex"."excludedStartingUsers"),null) excluded_starting_users
  from flow_diagrams_vw dgrm
  join flow_objects objt
    on dgrm.dgrm_id = objt.objt_dgrm_id
   and objt.objt_attributes."apex"."isStartable" = 'true'
  with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_startable_diagrams_vw annotations
  ( add app     'Flows for APEX'
  , add type    'definition'
  , add content 'Diagrams marked as startable with user and group permissions for initiating process instances'
  )]';
    execute immediate q'[alter view flow_startable_diagrams_vw modify (process_name annotations (add content 'Display name of the startable process start event'))]';
    execute immediate q'[alter view flow_startable_diagrams_vw modify (process_bpmn_id annotations (add content 'BPMN ID of the startable process object'))]';
    execute immediate q'[alter view flow_startable_diagrams_vw modify (potential_starting_users annotations (add content 'Evaluated list of users permitted to start this process'))]';
    execute immediate q'[alter view flow_startable_diagrams_vw modify (potential_starting_groups annotations (add content 'Evaluated list of groups permitted to start this process'))]';
    execute immediate q'[alter view flow_startable_diagrams_vw modify (excluded_starting_users annotations (add content 'Evaluated list of users excluded from starting this process'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_subflows_vw
as
   select sbfl.sbfl_id
        , sbfl.sbfl_sbfl_id
        , sbfl.sbfl_prcs_id
        , coalesce( prcs.prcs_name, to_char(sbfl.sbfl_prcs_id)) as sbfl_process_name  -- flow instance ref
        , prcs.prcs_dgrm_id as sbfl_dgrm_id
        , sbfl.sbfl_dgrm_id as sbfl_sbfl_dgrm_id -- sbfl level dgrm id
        , dgrm.dgrm_name as sbfl_dgrm_name  -- flow name
        , dgrm.dgrm_version as sbfl_dgrm_version
        , dgrm.dgrm_status as sbfl_dgrm_status
        , dgrm.dgrm_category as sbfl_dgrm_category
        , sbfl.sbfl_starting_object
        , coalesce( objt_start.objt_name, sbfl.sbfl_starting_object ) as sbfl_starting_object_name
        , sbfl.sbfl_route
        , coalesce( conn.conn_name, sbfl.sbfl_route ) as sbfl_route_name
        , sbfl.sbfl_last_completed
        , coalesce( objt_last.objt_name, sbfl.sbfl_last_completed ) as sbfl_last_completed_name
        , sbfl.sbfl_current
        , coalesce( objt_curr.objt_name ||case 
                                          when sbfl_loop_counter is null then ''
                                          else '['||sbfl_loop_counter||']'
                                          end
                  , sbfl.sbfl_current 
                  ) as sbfl_current_name
        , iter.iter_display_name as sbfl_iteration_path
        , sbfl.sbfl_iter_id    -- remove from prod
        , sbfl.sbfl_iobj_id    -- remove from prod
        , sbfl.sbfl_iteration_type -- remove from prod
        , sbfl.sbfl_step_key
        , objt_curr.objt_tag_name as sbfl_current_tag_name
        , sbfl.sbfl_became_current
        , sbfl.sbfl_due_on
        , sbfl.sbfl_last_update
        , sbfl.sbfl_last_update_by
        , sbfl.sbfl_priority
        , sbfl.sbfl_status
        , sbfl.sbfl_lane as sbfl_current_lane
        , sbfl.sbfl_lane_name as sbfl_current_lane_name
        , sbfl.sbfl_lane_isrole
        , sbfl.sbfl_lane_role
        , sbfl.sbfl_apex_task_id
        , sbfl.sbfl_process_level
        , sbfl.sbfl_diagram_level
        , sbfl.sbfl_loop_counter
        , sbfl.sbfl_loop_total_instances
        , sbfl.sbfl_scope
        , sbfl.sbfl_calling_sbfl
        , sbfl.sbfl_reservation
        , sbfl.sbfl_potential_users
        , sbfl.sbfl_potential_groups
        , sbfl.sbfl_excluded_users
        , objt_curr.objt_id as sbfl_current_objt_id
        , prcs.prcs_init_ts as sbfl_prcs_init_ts
        , case sbfl.sbfl_status 
          when 'waiting for timer' then timr.timr_start_on
          else null
          end as timr_start_on
     from flow_subflows sbfl
     join flow_processes prcs
       on prcs.prcs_id = sbfl.sbfl_prcs_id
left join flow_objects objt_start
       on objt_start.objt_bpmn_id = sbfl.sbfl_starting_object
      and objt_start.objt_dgrm_id = sbfl.sbfl_dgrm_id
left join flow_objects objt_curr
       on objt_curr.objt_bpmn_id = sbfl.sbfl_current
      and objt_curr.objt_dgrm_id = sbfl.sbfl_dgrm_id
left join flow_objects objt_last
       on objt_last.objt_bpmn_id = sbfl.sbfl_last_completed
      and objt_last.objt_dgrm_id = sbfl.sbfl_dgrm_id
left join flow_connections conn
       on conn.conn_bpmn_id = sbfl.sbfl_route
      and conn.conn_dgrm_id = sbfl.sbfl_dgrm_id
     join flow_diagrams dgrm 
       on dgrm.dgrm_id = prcs.prcs_dgrm_id
left join flow_timers timr
       on timr.timr_prcs_id = sbfl.sbfl_prcs_id
      and timr.timr_sbfl_id = sbfl.sbfl_id
      and timr.timr_status in ('C', 'A', 'B')
left join flow_iterations iter
       on iter.iter_id = sbfl.sbfl_iter_id
with read only
;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_subflows_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'All subflow execution instances with current and completed objects, assignments, lane data, and timer information'
  )]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_process_name annotations (add content 'Process instance name resolved from the process record'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_dgrm_id annotations (add content 'Diagram ID of the top-level process diagram'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_sbfl_dgrm_id annotations (add content 'Diagram ID at the subflow level for called diagrams'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_dgrm_name annotations (add content 'Name of the diagram this subflow is executing'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_dgrm_version annotations (add content 'Version of the diagram this subflow is executing'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_dgrm_status annotations (add content 'Status of the diagram this subflow is executing'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_dgrm_category annotations (add content 'Category of the diagram this subflow is executing'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_starting_object_name annotations (add content 'Display name of the subflow starting BPMN object'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_route_name annotations (add content 'Display name of the sequence flow route taken'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_last_completed_name annotations (add content 'Display name of the last completed BPMN object'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_current_name annotations (add content 'Display name of the current BPMN object, including loop counter'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_iteration_path annotations (add content 'Human-readable path of the current iteration for looping subflows'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_current_tag_name annotations (add content 'BPMN element type of the current object'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_current_lane annotations (add content 'Lane BPMN ID where the current step is executing'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_current_lane_name annotations (add content 'Display name of the lane where the current step is executing'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_current_objt_id annotations (add content 'Internal object ID of the current BPMN object'))]';
    execute immediate q'[alter view flow_subflows_vw modify (sbfl_prcs_init_ts annotations (add content 'Timestamp when the parent process instance was created'))]';
    execute immediate q'[alter view flow_subflows_vw modify (timr_start_on annotations (add content 'Scheduled start time for subflows waiting for a timer'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_task_inbox_vw
as 
   select sbfl_id
        , sbfl_sbfl_id
        , sbfl_prcs_id
        , sbfl_process_name
        , sbfl_prcs_init_ts
        , sbfl_dgrm_id
        , sbfl_dgrm_name
        , sbfl_dgrm_version
        , sbfl_dgrm_status
        , sbfl_dgrm_category
        , sbfl_starting_object
        , sbfl_starting_object_name
        , sbfl_route
        , sbfl_route_name
        , sbfl_last_completed
        , sbfl_last_completed_name
        , sbfl_current
        , sbfl_current_name
        , sbfl_step_key
        , sbfl_scope
        , case sbfl_current_tag_name
            when 'bpmn:userTask' then
              flow_usertask_pkg.get_url
              (
                pi_prcs_id  => sbfl_prcs_id
              , pi_sbfl_id  => sbfl_id
              , pi_objt_id  => sbfl_current_objt_id
              , pi_step_key => sbfl_step_key
              , pi_scope    => sbfl_scope
              )
            else null
          end link_text
        , sbfl_current_tag_name
        , sbfl_became_current
        , sbfl_last_update
        , sbfl_last_update_by
        , sbfl_status
        , sbfl_current_lane
        , sbfl_current_lane_name
        , sbfl_potential_users
        , sbfl_potential_groups
        , sbfl_excluded_users        
        , sbfl_reservation
        , sbfl.sbfl_priority
        , sbfl.sbfl_due_on
        , prov.prov_var_vc2 as sbfl_business_ref
     from flow_subflows_vw sbfl
     left join flow_process_variables prov
        on prov.prov_prcs_id = sbfl.sbfl_prcs_id
       and prov.prov_var_name = 'BUSINESS_REF'
       and prov.prov_var_type = 'VARCHAR2' 
       and prov.prov_scope = 0
    where sbfl_status = 'running'
with read only
;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_task_inbox_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'Subflows currently at user tasks with assignment, priority, business reference, and rendered task link'
  )]';
    execute immediate q'[alter view flow_task_inbox_vw modify (link_text annotations (add content 'Rendered HTML anchor linking to the current task APEX page'))]';
    execute immediate q'[alter view flow_task_inbox_vw modify (sbfl_business_ref annotations (add content 'Business reference value from the BUSINESS_REF process variable'))]';
  end if;
end;
/

whenever sqlerror exit failure

create or replace view flow_variable_event_timeline_vw as
with instance_dgrms as (
  select distinct prdg_prcs_id prcs_id, prdg_dgrm_id dgrm_id
  from flow_instance_diagrams
)
select lgvr_prcs_id
     , lgvr_var_name
     , upper(lgvr_var_name) as lgvr_var_name_uc
     , lgvr_scope
     , lgvr_var_type
     , case
           when lgvr_var_vc2  is not null then lgvr_var_vc2
           when lgvr_var_num  is not null then cast(lgvr_var_num as varchar2(4000))
           when lgvr_var_date is not null then to_char(lgvr_var_date, v('APP_DATE_TIME_FORMAT'))
           when lgvr_var_clob is not null then cast(dbms_lob.substr(lgvr_var_clob, 1000) as varchar2(4000))
           when lgvr_var_tstz is not null then to_char(lgvr_var_tstz, v('NLS_TIMESTAMP_TZ_FORMAT'))
           when lgvr_var_json is not null then cast(dbms_lob.substr(lgvr_var_json, 1000) as varchar2(4000))
         end as  lgvr_var_value 
     , lgvr_objt_id
     , (select coalesce(objt_name, objt_bpmn_id) 
          from flow_objects objt
         where objt.objt_bpmn_id = lgvr_objt_id
           and objt.objt_dgrm_id in (select dgrm_id 
                                      from instance_dgrms 
                                     where prcs_id = lgvr_prcs_id)
       ) as lgvr_objt_name
     , lgvr_sbfl_id
     , lgvr_expr_set
     , lgvr_timestamp
     , lgvr_user
  from flow_variable_event_log
  order by lgvr_timestamp
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_variable_event_timeline_vw annotations
  ( add app     'Flows for APEX'
  , add type    'logging'
  , add content 'Timeline of variable assignments with object and scope context for audit and debugging'
  )]';
    execute immediate q'[alter view flow_variable_event_timeline_vw modify (lgvr_var_name_uc annotations (add content 'Upper-case variable name for case-insensitive filtering'))]';
    execute immediate q'[alter view flow_variable_event_timeline_vw modify (lgvr_var_value annotations (add content 'Current value of the variable retrieved as VARCHAR2'))]';
    execute immediate q'[alter view flow_variable_event_timeline_vw modify (lgvr_objt_name annotations (add content 'Display name of the BPMN object that set the variable'))]';
  end if;
end;
/

whenever sqlerror exit failure

/* 
-- Flows for APEX - flow_viewer_vw.sql
-- 
-- (c) Copyright Hyand Solutions GmbH, 2025.
--
-- Created    Apr-2025 Dennis Amthor, Hyand Solutions GmbH
--
-- NOTE THAT THIS VIEW HAS AN ENTERPRISE EDITION VERSION WHICH INCLUDES COMPLEX
-- PROCESSING TO GENERATE THE ITERATION_DATA COLUMN.
-- ANY CHANGES TO THIS VIEW SHOULD ALSO UPDATE THE ENTERPRISE EDITION VERSION IN ADDITION.
*/
create or replace view flow_viewer_vw
as
with all_completed as ( 
    select sflg.sflg_prcs_id as prcs_id
         , sflg.sflg_dgrm_id as dgrm_id
         , sflg.sflg_diagram_level as diagram_level
         , json_arrayagg(sflg.sflg_objt_id) as bpmn_ids
      from flow_subflow_log sflg
     where sflg.sflg_objt_id not in (   
             select sbfl.sbfl_current
               from flow_subflows sbfl
              where sbfl.sbfl_prcs_id = sflg.sflg_prcs_id
                and sbfl.sbfl_diagram_level = sflg.sflg_diagram_level
                and sbfl.sbfl_current is not null
           )
     group by sflg.sflg_prcs_id
            , sflg.sflg_dgrm_id
            , sflg.sflg_diagram_level
), all_current as (
  select sbfl_prcs_id as prcs_id
       , sbfl_dgrm_id as dgrm_id
       , sbfl_diagram_level as diagram_level 
       , json_arrayagg(sbfl_current) as bpmn_ids
    from flow_subflows
   where sbfl_current is not null
   group by sbfl_prcs_id
          , sbfl_dgrm_id
          , sbfl_diagram_level
), all_errors as (
  select sbfl_prcs_id as prcs_id
       , sbfl_dgrm_id as dgrm_id
       , sbfl_diagram_level as diagram_level
       , json_arrayagg(sbfl_current) as bpmn_ids
    from flow_subflows
   where sbfl_current is not null
     and sbfl_status = 'error'
   group by sbfl_prcs_id
          , sbfl_dgrm_id
          , sbfl_diagram_level
), user_tasks as (
    select process_id as prcs_id
         , json_objectagg
           (
               key current_obj
               value details_link_target
               absent on null
               returning clob
           ) as user_task_urls
      from flow_apex_my_combined_task_list_vw
     group by process_id
)
  select prcs.prcs_id
       , prdg.prdg_id
       , dgrm.dgrm_content
       , json_object
         (
           key 'current'   value acurr.bpmn_ids
         , key 'completed' value acomp.bpmn_ids
         , key 'error'     value aerr.bpmn_ids
         ) as highlighting_data
       , json_object
         (
           key 'callingDiagramIdentifier' value prdg.prdg_prdg_id
         , key 'callingObjectId'          value prdg.prdg_calling_objt
         , key 'breadcrumb'               value dgrm.dgrm_name || case when prdg.prdg_diagram_level is not null then ' (' || prdg.prdg_diagram_level || ')' else '' end
         , key 'insight'                  value 1
         ) as call_activity_data
       , to_clob(null)       as iteration_data
       , usta.user_task_urls as user_task_data
       , to_clob(null)       as badges_data
    from flow_processes prcs
    join flow_instance_diagrams prdg
      on prdg.prdg_prcs_id = prcs.prcs_id
    join flow_diagrams dgrm
      on prdg.prdg_dgrm_id = dgrm.dgrm_id
    left join all_completed acomp
      on acomp.prcs_id = prcs.prcs_id
     and acomp.dgrm_id = dgrm.dgrm_id
     and acomp.diagram_level =  prdg.prdg_diagram_level
    left join all_current acurr
      on acurr.prcs_id = prcs.prcs_id
     and acurr.dgrm_id = dgrm.dgrm_id
     and acurr.diagram_level =  prdg.prdg_diagram_level
    left join all_errors aerr
      on aerr.prcs_id = prcs.prcs_id
     and aerr.dgrm_id = dgrm.dgrm_id
     and aerr.diagram_level =  prdg.prdg_diagram_level
    left join user_tasks usta
      on prcs.prcs_id = usta.prcs_id
with read only;

-- ---------------------------------------------------------------------------
-- Schema annotations (Oracle 23+ only; skipped on 19c/21c; idempotent - safe to re-run)
-- ---------------------------------------------------------------------------
declare
  l_major pls_integer := dbms_db_version.version;
begin
  if l_major >= 23 then
    execute immediate q'[alter view flow_viewer_vw annotations
  ( add app     'Flows for APEX'
  , add type    'runtime'
  , add content 'BPMN viewer data with highlighting states, call activity relationships, and user task URLs for diagram visualisation'
  , add note    'This view is intended for querying the data needed to render a single process diagram in a viewer. It is not intended for general querying across multiple instances or for other purposes. For more general querying of instance states, use the flow_instance_variables_vw, flow_instance_events_vw, and flow_instance_gateways_lov views instead.'
  )]';
    execute immediate q'[alter view flow_viewer_vw modify (prcs_id            annotations (add content 'Process instance identifier'))]';
    execute immediate q'[alter view flow_viewer_vw modify (prdg_id            annotations (add content 'Instance diagram record being visualised'))]';
    execute immediate q'[alter view flow_viewer_vw modify (dgrm_content       annotations (add content 'BPMN XML content for rendering in the viewer'))]';
    execute immediate q'[alter view flow_viewer_vw modify (highlighting_data  annotations (add content 'JSON structure defining current, completed, and error element highlighting'))]';
    execute immediate q'[alter view flow_viewer_vw modify (call_activity_data annotations (add content 'JSON structure describing call activity sub-process relationships'))]';
    execute immediate q'[alter view flow_viewer_vw modify (iteration_data     annotations (add content 'JSON structure describing loop and multi-instance iteration state'))]';
    execute immediate q'[alter view flow_viewer_vw modify (user_task_data     annotations (add content 'JSON structure with user task step keys and APEX page display data'))]';
    execute immediate q'[alter view flow_viewer_vw modify (badges_data        annotations (add content 'JSON structure for count badge overlays on diagram elements'))]';
  end if;
end;
/

whenever sqlerror exit failure

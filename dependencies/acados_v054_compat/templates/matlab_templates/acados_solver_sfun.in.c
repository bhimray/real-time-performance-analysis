{% if not simulink_opts.inputs.reset_solver %}
#error "Project solver requires reset_solver input. Enable it in ecu.control.simulink_options."
{% endif %}

/*
 * Copyright (c) The acados authors.
 *
 * This file is part of acados.
 *
 * The 2-Clause BSD License
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions are met:
 *
 * 1. Redistributions of source code must retain the above copyright notice,
 * this list of conditions and the following disclaimer.
 *
 * 2. Redistributions in binary form must reproduce the above copyright notice,
 * this list of conditions and the following disclaimer in the documentation
 * and/or other materials provided with the distribution.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
 * AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
 * IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
 * ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
 * LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
 * CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
 * SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
 * INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
 * CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
 * ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
 * POSSIBILITY OF SUCH DAMAGE.;
 */

#define S_FUNCTION_NAME acados_solver_sfunction_{{ name }}
#define S_FUNCTION_LEVEL 2

#define MDL_START

// acados
// #include "acados/utils/print.h"
#include "acados_c/sim_interface.h"
#include "acados_c/external_function_interface.h"

// example specific
#include "acados_solver_{{ name }}.h"

// external project specific
#include <math.h>


{%- if not solver_options.custom_update_filename %}
    {%- set custom_update_filename = "" %}
{% else %}
    {%- set custom_update_filename = solver_options.custom_update_filename %}
{%- endif %}

{%- if not solver_options.custom_update_header_filename %}
    {%- set custom_update_header_filename = "" %}
{% else %}
    {%- set custom_update_header_filename = solver_options.custom_update_header_filename %}
{%- endif %}
{%- if custom_update_header_filename != "" %}
#include "{{ custom_update_header_filename }}"
{%- endif %}

#include "simstruc.h"

{% if simulink_opts.samplingtime == "t0" -%}
#define SAMPLINGTIME {{ solver_options.time_steps[0] }}
{%- elif simulink_opts.samplingtime == "-1" -%}
#define SAMPLINGTIME -1
{%- else -%}
  {{ throw(message = "simulink_opts.samplingtime must be '-1' or 't0', got val") }}
{%- endif %}

{% if problem_class == "OCP" %}
  {% set dims_e = dims %}
  {% set dims_0 = dims %}

  {%- set ns_total = dims.ns_0 + dims.ns_e + (solver_options.N_horizon - 1) * dims.ns %}
  {% set_global nx_total = dims.nx * (solver_options.N_horizon+1) %}
  {% set nbx_total = dims.nbx * (solver_options.N_horizon-1) %}{# Note: without initial and terminal node #}
  {% set nh_total = dims.nh * (solver_options.N_horizon-1) %}{# Note: without initial and terminal node #}
  {% set_global nu_total = dims.nu * (solver_options.N_horizon) %}
  {% set_global nbu_total = dims.nbu * (solver_options.N_horizon) %}
  {% set nz_total = dims.nz * solver_options.N_horizon %}
  {% set np_total = dims.np * (solver_options.N_horizon+1) %}
  {% set npi_total = dims.nx * (solver_options.N_horizon) %}
  {% set np_max = dims.np %}
  {% set nx_max = dims.nx %}
  {% set nu_max = dims.nu %}
  {% set ns_values = [dims.ns_0, dims.ns, dims.ns_e] %}
  {%- set ns_max = ns_values | sort | last %}
{% else %}
  {% set dims_0 = phases_dims | first %}
  {% set cost_0 = cost | first %}
  {% set constraints_0 = constraints | first %}
  {% set model_0 = model | first %}

  {% set cost_e = cost | last %}
  {% set constraints_e = constraints | last %}
  {% set dims_e = phases_dims | last %}
  {% set model_e = model | last %}

  {% set ns_total = dims_0.ns_0 %}
  {% set nx_total = 0 %}
  {% set nbx_total = 0 %}{# Note: without initial and terminal node #}
  {% set nh_total = 0 %}{# Note: without initial and terminal node #}
  {% set nu_total = 0 %}
  {% set nbu_total = 0 %}
  {% set nz_total = 0 %}
  {% set np_total = 0 %}
  {% set npi_total = 0 %}
  {% for jj in range(end=n_phases) %}{# phases loop !#}
    {% set_global ns_total = ns_total + (end_idx[jj] - cost_start_idx[jj]) * phases_dims[jj].ns %}
    {% set_global nx_total = nx_total + (end_idx[jj] - start_idx[jj]) * phases_dims[jj].nx %}
    {% set_global nbx_total = nbx_total + (end_idx[jj] - cost_start_idx[jj]) * phases_dims[jj].nbx %}
    {% set_global nh_total = nh_total + (end_idx[jj] - cost_start_idx[jj]) * phases_dims[jj].nh %}
    {% set_global nu_total = nu_total + (end_idx[jj] - start_idx[jj]) * phases_dims[jj].nu %}
    {% set_global nbu_total = nbu_total + (end_idx[jj] - start_idx[jj]) * phases_dims[jj].nbu %}
    {% set_global nz_total = nz_total + (end_idx[jj] - start_idx[jj]) * phases_dims[jj].nz %}
    {% set_global np_total = np_total + (end_idx[jj] - start_idx[jj]) * phases_dims[jj].np %}
    {% set_global npi_total = npi_total + (end_idx[jj] - start_idx[jj]) * phases_dims[jj].nx_next %}
  {% endfor %}{# phases loop !#}

  {% set_global nx_total = nx_total + dims_e.nx %}
  {% set_global np_total = np_total + dims_e.np %}
  {% set_global ns_total = ns_total + dims_e.ns_e %}

  {%- set nx_values = [] -%}
  {%- for jj in range(end=n_phases) %}
      {%- set_global nx_values = nx_values | concat(with=(phases_dims[jj].nx)) %}
  {%- endfor %}
  {%- set nx_max = nx_values | sort | last %}

  {%- set nu_values = [] -%}
  {%- for jj in range(end=n_phases) %}
      {%- set_global nu_values = nu_values | concat(with=(phases_dims[jj].nu)) %}
  {%- endfor %}
  {%- set nu_max = nu_values | sort | last %}

  {%- set np_values = [] -%}
  {%- for jj in range(end=n_phases) %}
      {%- set_global np_values = np_values | concat(with=(phases_dims[jj].np)) %}
  {%- endfor %}
  {%- set np_max = np_values | sort | last %}

  {%- set ns_values = [] -%}
  {%- for jj in range(end=n_phases) %}
      {%- set_global ns_values = ns_values | concat(with=(phases_dims[jj].ns)) %}
      {%- set_global ns_values = ns_values | concat(with=(phases_dims[jj].ns_0)) %}
      {%- set_global ns_values = ns_values | concat(with=(phases_dims[jj].ns_e)) %}
  {%- endfor %}
  {%- set ns_max = ns_values | sort | last %}
{%- endif %}


/*
 * Project extension.
 *
 * Allocate history ports for the maximum iteration count configured
 * when the solver is generated. Runtime caps must not exceed it.
 */
#define ECU_MAX_SQP_ITER {{ solver_options.nlp_solver_max_iter }}
#define ECU_HISTORY_ROWS (ECU_MAX_SQP_ITER + 1)

#define ECU_LAM_STAGE0_SIZE \
    (2 * ({{ dims_0.nbu }} + {{ dims_0.nbx_0 }} + \
          {{ dims_0.ng }} + {{ dims_0.nh_0 }} + \
          {{ dims_0.nphi_0 }} + {{ dims_0.ns_0 }}))

/* Stage-major dimensions for NLP initialization and telemetry. */
#define ECU_PI_SNAPSHOT_SIZE {{ npi_total }}
#define ECU_SLACK_SNAPSHOT_SIZE {{ ns_total }}
{% if problem_class == "OCP" %}
#define ECU_LAM_SNAPSHOT_SIZE (2 * ({{ dims.nbu + dims.nbx_0 + dims.ng + dims.nh_0 + dims.nphi_0 + dims.ns_0 }} + \
    {{ solver_options.N_horizon - 1 }} * {{ dims.nbu + dims.nbx + dims.ng + dims.nh + dims.nphi + dims.ns }} + \
    {{ dims.nbx_e + dims.ng_e + dims.nh_e + dims.nphi_e + dims.ns_e }}))
{% else %}
{{ throw(message="Project initialization snapshot ports currently require a single OCP.") }}
{% endif %}
{% if solver_options.store_iterates %}
{% if solver_options.nlp_solver_type != "SQP" %}
{{ throw(message="Full project iterate telemetry requires SQP.") }}
{% endif %}
#define ECU_ITERATE_OUTPUTS 7
{% else %}
#define ECU_ITERATE_OUTPUTS 0
{% endif %}
#define ECU_EXTRA_OUTPUTS (14 + ECU_ITERATE_OUTPUTS)

static void mdlInitializeSizes (SimStruct *S)
{
    // specify the number of continuous and discrete states
    ssSetNumContStates(S, 0);
    ssSetNumDiscStates(S, 0);

    int N = {{ solver_options.N_horizon }};

  {%- for key, val in simulink_opts.inputs -%}
    {%- if val != 0 and val != 1 -%}
      {{ throw(message = "simulink_opts.inputs must be 0 or 1, got val") }}
    {%- endif -%}
  {%- endfor -%}

  {#- compute number of input ports #}
  {%- set n_inputs = 0 -%}
  {%- if dims_0.nbx_0 > 0 and simulink_opts.inputs.lbx_0 -%}  {#- lbx_0 #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if dims_0.nbx_0 > 0 and simulink_opts.inputs.ubx_0 -%}  {#- ubx_0 #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if np_total > 0 and simulink_opts.inputs.parameter_traj -%}  {#- parameter_traj #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if dims_0.np_global > 0 and simulink_opts.inputs.p_global -%}  {#- p_global #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if dims_0.ny_0 > 0 and simulink_opts.inputs.y_ref_0 -%}  {#- y_ref_0 -#}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  // Additional input for payload (only when enabled)
  {%- if custom_update_filename != "" and simulink_opts.inputs.zoRO_payload == 1 -%}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}

{% if problem_class == "OCP" %}
  {%- if dims.ny > 0 and solver_options.N_horizon > 1 and simulink_opts.inputs.y_ref -%}  {#- y_ref -#}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
{%- endif -%}
  {%- if dims_e.ny_e > 0 and solver_options.N_horizon > 0 and simulink_opts.inputs.y_ref_e -%}  {#- y_ref_e #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if nbx_total > 0 and simulink_opts.inputs.lbx -%}  {#- lbx #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if nbx_total > 0 and simulink_opts.inputs.ubx -%}  {#- ubx #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if dims_e.nbx_e > 0 and solver_options.N_horizon > 0 and simulink_opts.inputs.lbx_e -%}  {#- lbx_e #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if dims_e.nbx_e > 0 and solver_options.N_horizon > 0 and simulink_opts.inputs.ubx_e -%}  {#- ubx_e #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if nbu_total > 0 and simulink_opts.inputs.lbu -%}  {#- lbu #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if nbu_total > 0 and simulink_opts.inputs.ubu -%}  {#- ubu #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
{% if problem_class == "OCP" %}
  {%- if dims.ng > 0 and simulink_opts.inputs.lg -%}  {#- lg #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if dims.ng > 0 and simulink_opts.inputs.ug -%}  {#- ug #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
{%- endif -%}
  {%- if nh_total > 0 and simulink_opts.inputs.lh -%}  {#- lh #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if nh_total > 0 and simulink_opts.inputs.uh -%}  {#- uh #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if dims_0.nh_0 > 0 and simulink_opts.inputs.lh_0 -%}  {#- lh_0 #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if dims_0.nh_0 > 0 and simulink_opts.inputs.uh_0 -%}  {#- uh_0 #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if dims_e.nh_e > 0 and simulink_opts.inputs.lh_e -%}  {#- lh_e #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if dims_e.nh_e > 0 and simulink_opts.inputs.uh_e -%}  {#- uh_e #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
{% if problem_class == "OCP" %}
  {%- if dims_0.ny_0 > 0 and simulink_opts.inputs.cost_W_0 %}  {#- cost_W_0 #}
    {%- set n_inputs = n_inputs + 1 %}
  {%- endif -%}
  {%- if dims.ny > 0 and simulink_opts.inputs.cost_W %}  {#- cost_W #}
    {%- set n_inputs = n_inputs + 1 %}
  {%- endif -%}
  {%- if dims_e.ny_e > 0 and simulink_opts.inputs.cost_W_e %}  {#- cost_W_e #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
{%- endif -%}

  {%- if ns_total > 0 and simulink_opts.inputs.cost_zl %}  {#- cost_zl #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if ns_total > 0 and simulink_opts.inputs.cost_zu %}  {#- cost_zu #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if ns_total > 0 and simulink_opts.inputs.cost_Zl %}  {#- cost_Zl #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}
  {%- if ns_total > 0 and simulink_opts.inputs.cost_Zu %}  {#- cost_Zu #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}

  {%- if simulink_opts.inputs.reset_solver -%}  {#- reset_solver #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}

  {%- if simulink_opts.inputs.ignore_inits -%}  {#- ignore_inits #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}

  {%- if simulink_opts.inputs.x_init -%}  {#- x_init #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}

  {%- if simulink_opts.inputs.u_init -%}  {#- u_init #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}

  {%- if simulink_opts.inputs.pi_init -%}  {#- pi_init #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}

  {%- if simulink_opts.inputs.slacks_init -%}  {#- slacks_init #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}

  {%- if simulink_opts.inputs.rti_phase -%}  {#- rti_phase #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}

  {%- if simulink_opts.inputs.levenberg_marquardt -%}  {#- levenberg_marquardt #}
    {%- set n_inputs = n_inputs + 1 -%}
  {%- endif -%}

{%- if simulink_opts.customizable_inputs %}
  {#- customizable inputs #}
  {%- for input_name, input_spec in simulink_opts.customizable_inputs -%}
    {%- if input_name is starting_with("sparse_parameter") -%}
      {%- set_global n_inputs = n_inputs + 1 -%}
    {%- else %}
      {{ throw(message = "only kind of supported customizable input are sparse_parameter, sparse_parameter_stagewise") }}
    {%- endif -%}
  {%- endfor -%}
{%- endif -%}

  {#- compute number of output ports #}
  {%- set n_outputs = 0 -%}

  {%- if dims_0.nu > 0 and simulink_opts.outputs.u0 == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif %}

  {%- if simulink_opts.outputs.utraj == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif %}

  {% if simulink_opts.outputs.xtraj == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif %}

  {% if simulink_opts.outputs.ztraj == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif %}

  {% if simulink_opts.outputs.pi_all == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif %}

  {% if simulink_opts.outputs.slack_values == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif %}

  {%- if simulink_opts.outputs.solver_status == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif %}

  {%- if simulink_opts.outputs.cost_value == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif %}

  {%- if simulink_opts.outputs.KKT_residual == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif %}

  {%- if simulink_opts.outputs.KKT_residuals == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif %}

  {%- if solver_options.N_horizon > 0 and simulink_opts.outputs.x1 == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif %}

  {%- if simulink_opts.outputs.CPU_time == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif -%}

  {%- if simulink_opts.outputs.CPU_time_sim == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif -%}

  {%- if simulink_opts.outputs.CPU_time_qp == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif -%}

  {%- if simulink_opts.outputs.CPU_time_lin == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif -%}

  {%- if simulink_opts.outputs.sqp_iter == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif %}

  {% if simulink_opts.outputs.parameter_traj == 1 %}
    {%- set n_outputs = n_outputs + 1 %}
  {%- endif %}

  {% if simulink_opts.outputs.zoRO_Pk_matrices == 1%}
    {%- set n_outputs = n_outputs + 1 %}
  {% endif %}

  {% if simulink_opts.outputs.zoRO_K_matrices == 1%}
    {%- set n_outputs = n_outputs + 1 %}
  {% endif %}

   {# Project extension: append ports after all standard ports. #}
   {% set n_inputs = n_inputs + 5 %}
   {% set n_outputs = n_outputs + 14 %}
   {% if solver_options.store_iterates %}
   {% set n_outputs = n_outputs + 7 %}
   {% endif %}

    // specify the number of input ports
    if ( !ssSetNumInputPorts(S, {{ n_inputs }}) )
        return;

    // specify the number of output ports
    {%- for key, val in simulink_opts.outputs %}
      {%- if val != 0 and val != 1 %}
        {{ throw(message = "simulink_opts.outputs must be 0 or 1, got val") }}
      {%- endif %}
    {%- endfor %}
    if ( !ssSetNumOutputPorts(S, {{ n_outputs }}) )
        return;

    // specify dimension information for the input ports
    {%- set i_input = -1 %}{# note here i_input is 0-based #}
  {%- if dims_0.nbx_0 > 0 and simulink_opts.inputs.lbx_0 -%}  {#- lbx_0 #}
    {%- set i_input = i_input + 1 %}
    // lbx_0
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ dims_0.nbx_0 }});
  {%- endif %}
  {%- if dims_0.nbx_0 > 0 and simulink_opts.inputs.ubx_0 -%}  {#- ubx_0 #}
    {%- set i_input = i_input + 1 %}
    // ubx_0
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ dims_0.nbx_0 }});
  {%- endif %}

  {%- if np_total > 0 and simulink_opts.inputs.parameter_traj -%}  {#- parameter_traj #}
    {%- set i_input = i_input + 1 %}
    // parameter_traj
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ np_total }});
  {%- endif %}

  {%- if dims_0.np_global > 0 and simulink_opts.inputs.p_global -%}  {#- p_global #}
    {%- set i_input = i_input + 1 %}
    // p_global
    ssSetInputPortVectorDimension(S, {{ i_input }}, 1 + {{ dims_0.np_global }});
  {%- endif %}

  {%- if dims_0.ny_0 > 0 and simulink_opts.inputs.y_ref_0 %}
    {%- set i_input = i_input + 1 %}
    // y_ref_0
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ dims_0.ny_0 }});
  {%- endif %}

{% if problem_class == "OCP" %}
  {%- if dims.ny > 0 and solver_options.N_horizon > 1 and simulink_opts.inputs.y_ref %}
    {%- set i_input = i_input + 1 %}
    // y_ref
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ (solver_options.N_horizon-1) * dims.ny }});
  {%- endif %}
{%- endif %}

  {%- if dims_e.ny_e > 0 and solver_options.N_horizon > 0 and simulink_opts.inputs.y_ref_e %}
    {%- set i_input = i_input + 1 %}
    // y_ref_e
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ dims_e.ny_e }});
  {%- endif %}

  {%- if nbx_total > 0 and simulink_opts.inputs.lbx -%}  {#- lbx #}
    {%- set i_input = i_input + 1 %}
    // lbx
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ nbx_total }});
  {%- endif %}
  {%- if nbx_total > 0 and simulink_opts.inputs.ubx -%}  {#- ubx #}
    {%- set i_input = i_input + 1 %}
    // ubx
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ nbx_total }});
  {%- endif %}

  {%- if dims_e.nbx_e > 0 and solver_options.N_horizon > 0 and simulink_opts.inputs.lbx_e -%}  {#- lbx_e #}
    {%- set i_input = i_input + 1 %}
    // lbx_e
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ dims_e.nbx_e }});
  {%- endif %}
  {%- if dims_e.nbx_e > 0 and solver_options.N_horizon > 0 and simulink_opts.inputs.ubx_e -%}  {#- ubx_e #}
    {%- set i_input = i_input + 1 %}
    // ubx_e
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ dims_e.nbx_e }});
  {%- endif %}

  {%- if nbu_total > 0 and simulink_opts.inputs.lbu -%}  {#- lbu #}
    {%- set i_input = i_input + 1 %}
    // lbu
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ nbu_total }});
  {%- endif -%}
  {%- if nbu_total > 0 and simulink_opts.inputs.ubu -%}  {#- ubu #}
    {%- set i_input = i_input + 1 %}
    // ubu
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ nbu_total }});
  {%- endif -%}

{% if problem_class == "OCP" %}
  {%- if dims.ng > 0 and simulink_opts.inputs.lg -%}  {#- lg #}
    {%- set i_input = i_input + 1 %}
    // lg
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ solver_options.N_horizon*dims.ng }});
  {%- endif -%}
  {%- if dims.ng > 0 and simulink_opts.inputs.ug -%}  {#- ug #}
    {%- set i_input = i_input + 1 %}
    // ug
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ solver_options.N_horizon*dims.ng }});
  {%- endif -%}
{%- endif -%}

  {%- if nh_total > 0 and simulink_opts.inputs.lh -%}  {#- lh #}
    {%- set i_input = i_input + 1 %}
    // lh
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ nh_total }});
  {%- endif -%}
  {%- if nh_total > 0 and simulink_opts.inputs.uh -%}  {#- uh #}
    {%- set i_input = i_input + 1 %}
    // uh
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ nh_total }});
  {%- endif -%}

  {%- if dims_0.nh_0 > 0 and simulink_opts.inputs.lh_0 -%}  {#- lh_0 #}
    {%- set i_input = i_input + 1 %}
    // lh_0
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ dims_0.nh_0 }});
  {%- endif -%}
  {%- if dims_0.nh_0 > 0 and simulink_opts.inputs.uh_0 -%}  {#- uh_0 #}
    {%- set i_input = i_input + 1 %}
    // uh_0
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ dims_0.nh_0 }});
  {%- endif -%}

  {%- if dims_e.nh_e > 0 and simulink_opts.inputs.lh_e -%}  {#- lh_e #}
    {%- set i_input = i_input + 1 %}
    // lh_e
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ dims_e.nh_e }});
  {%- endif -%}
  {%- if dims_e.nh_e > 0 and simulink_opts.inputs.uh_e -%}  {#- uh_e #}
    {%- set i_input = i_input + 1 %}
    // uh_e
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ dims_e.nh_e }});
  {%- endif -%}

{% if problem_class == "OCP" %}
  {%- if dims_0.ny_0 > 0 and simulink_opts.inputs.cost_W_0 %}  {#- cost_W_0 #}
    {%- set i_input = i_input + 1 %}
    // cost_W_0
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ dims_0.ny_0 * dims_0.ny_0 }});
  {%- endif %}

  {%- if dims.ny > 0 and simulink_opts.inputs.cost_W %}  {#- cost_W #}
    {%- set i_input = i_input + 1 %}
    // cost_W
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ dims.ny * dims.ny }});
  {%- endif %}

  {%- if dims_e.ny_e > 0 and simulink_opts.inputs.cost_W_e %}  {#- cost_W_e #}
    {%- set i_input = i_input + 1 %}
    // cost_W_e
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ dims_e.ny_e * dims_e.ny_e }});
  {%- endif %}
{%- endif %}

  {%- if ns_total > 0 and simulink_opts.inputs.cost_zl %}  {#- cost_zl #}
    {%- set i_input = i_input + 1 %}
    // cost_zl
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ ns_total }});
  {%- endif %}
  {%- if ns_total > 0 and simulink_opts.inputs.cost_zu %}  {#- cost_zu #}
    {%- set i_input = i_input + 1 %}
    // cost_zu
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ ns_total }});
  {%- endif %}
  {%- if ns_total > 0 and simulink_opts.inputs.cost_Zl %}  {#- cost_Zl #}
    {%- set i_input = i_input + 1 %}
    // cost_Zl
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ ns_total }});
  {%- endif %}
  {%- if ns_total > 0 and simulink_opts.inputs.cost_Zu %}  {#- cost_Zu #}
    {%- set i_input = i_input + 1 %}
    // cost_Zu
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ ns_total }});
  {%- endif %}

  {%- if simulink_opts.inputs.reset_solver -%}  {#- reset_solver #}
    {%- set i_input = i_input + 1 %}
    {% set_global ecu_reset_input = i_input %}
    // reset_solver
    ssSetInputPortVectorDimension(S, {{ i_input }}, 1);
  {%- endif -%}

  {%- if simulink_opts.inputs.ignore_inits -%}  {#- ignore_inits #}
    {%- set i_input = i_input + 1 %}
    // ignore_inits
    ssSetInputPortVectorDimension(S, {{ i_input }}, 1);
  {%- endif -%}

  {%- if simulink_opts.inputs.x_init -%}  {#- x_init #}
    {%- set i_input = i_input + 1 %}
    // x_init
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ nx_total }});
  {%- endif -%}

  {%- if simulink_opts.inputs.u_init -%}  {#- u_init #}
    {%- set i_input = i_input + 1 %}
    // u_init
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ nu_total }});
  {%- endif -%}

  {%- if simulink_opts.inputs.pi_init -%}  {#- pi_init #}
    {%- set i_input = i_input + 1 %}
    // pi_init
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ npi_total }});
  {%- endif -%}

  {%- if simulink_opts.inputs.slacks_init -%}  {#- slacks_init #}
    {%- set i_input = i_input + 1 %}
    // slacks_init
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ 2* ns_total }});
  {%- endif -%}


  {%- if simulink_opts.inputs.rti_phase -%}  {#- rti_phase #}
    {%- set i_input = i_input + 1 %}
    // rti_phase
    ssSetInputPortVectorDimension(S, {{ i_input }}, 1);
  {%- endif -%}

  {%- if simulink_opts.inputs.levenberg_marquardt -%}  {#- levenberg_marquardt #}
    {%- set i_input = i_input + 1 %}
    // levenberg_marquardt
    ssSetInputPortVectorDimension(S, {{ i_input }}, 1);
  {%- endif -%}

{%- if simulink_opts.customizable_inputs %}
  {#- customizable inputs #}
  {%- for input_name, input_spec in simulink_opts.customizable_inputs -%}
    {%- if input_name is starting_with("sparse_parameter") -%}
      {% set param_length = input_spec.parameter_indices | length %}
      {% set port_name = input_name | replace(from="sparse_parameter_", to="") %}
      {% set stage_idx_0 = input_spec.stage_idx_0 %}
      {% set stage_idx_e = input_spec.stage_idx_e %}
      {%- set_global i_input = i_input + 1 %}
    // {{ port_name }}
    ssSetInputPortVectorDimension(S, {{ i_input }}, {{ 1 + (stage_idx_e - stage_idx_0 + 1) * param_length }});
    {%- else %}
      {{ throw(message = "only kind of supported customizable input are sparse_parameter.") }}
    {%- endif -%}
  {%- endfor -%}
{%- endif -%}

{%- if custom_update_filename != "" and simulink_opts.inputs.zoRO_payload == 1 -%}
  {%- set i_input = i_input + 1 -%}
  // Extra inport for custom_update payload
  ssSetInputPortVectorDimension(S, {{ i_input }}, {{ zoro_description.data_size }});
  ssSetInputPortRequiredContiguous(S, {{ i_input }}, 1);
  {%- set zoro_port_index = i_input -%}
{%- endif -%}

    /* specify dimension information for the OUTPUT ports */
    {%- set i_output = -1 %}{# note here i_output is 0-based #}
  {%- if dims_0.nu > 0 and simulink_opts.outputs.u0 == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, {{ dims_0.nu }} );
  {%- endif %}

  {%- if simulink_opts.outputs.utraj == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, {{ nu_total }} );
  {%- endif %}

  {%- if simulink_opts.outputs.xtraj == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, {{ nx_total }} );
  {%- endif %}

  {%- if simulink_opts.outputs.ztraj == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, {{ nz_total }} );
  {%- endif %}

  {%- if simulink_opts.outputs.pi_all == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, {{ npi_total }} );
  {%- endif %}

  {%- if simulink_opts.outputs.slack_values == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, 2*{{ ns_total }} );
  {%- endif %}

  {%- if simulink_opts.outputs.solver_status == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, 1 );
  {%- endif %}

  {%- if simulink_opts.outputs.cost_value == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, 1 );
  {%- endif %}

  {%- if simulink_opts.outputs.KKT_residual == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, 1 );
  {%- endif %}

  {%- if simulink_opts.outputs.KKT_residuals == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, 4 );
  {%- endif %}

  {%- if solver_options.N_horizon > 0 and simulink_opts.outputs.x1 == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, {{ dims_0.nx }} ); // state at shooting node 1
  {%- endif %}

  {%- if simulink_opts.outputs.CPU_time == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, 1);
  {%- endif %}

  {%- if simulink_opts.outputs.CPU_time_sim == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, 1);
  {%- endif %}

  {%- if simulink_opts.outputs.CPU_time_qp == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, 1);
  {%- endif %}

  {%- if simulink_opts.outputs.CPU_time_lin == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, 1);
  {%- endif %}

  {%- if simulink_opts.outputs.sqp_iter == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, 1 );
  {%- endif %}
  {%- if simulink_opts.outputs.parameter_traj -%}  {#- parameter_traj #}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, {{ np_total }});
  {%- endif -%}

  {%- if simulink_opts.outputs.zoRO_Pk_matrices == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, {{ dims_0.nx * (solver_options.N_horizon+1) * dims_0.nx }} );
  {%- endif %}

  {%- if simulink_opts.outputs.zoRO_K_matrices == 1 %}
    {%- set i_output = i_output + 1 %}
    ssSetOutputPortVectorDimension(S, {{ i_output }}, {{ dims_0.nu * solver_options.N_horizon * dims_0.nx }} );
  {%- endif %}

    /* Append the project multiplier initialization and iteration-cap inputs. */
    ssSetInputPortVectorDimension(S, {{ n_inputs - 5 }}, ECU_LAM_SNAPSHOT_SIZE);
    ssSetInputPortDataType(S, {{ n_inputs - 5 }}, SS_DOUBLE);
    ssSetInputPortVectorDimension(S, {{ n_inputs - 4 }}, 1);
    ssSetInputPortDataType(S, {{ n_inputs - 4 }}, SS_DOUBLE);

    /* Run control inputs: solve_enable, run_id, job_tick. */
    for (int port = ssGetNumInputPorts(S) - 3; port < ssGetNumInputPorts(S); ++port)
    {
        ssSetInputPortVectorDimension(S, port, 1);
        ssSetInputPortDataType(S, port, SS_DOUBLE);
        ssSetInputPortDirectFeedThrough(S, port, 1);
    }

    /* Append the project diagnostic outputs. */
    const int ecu_first_output = ssGetNumOutputPorts(S) - ECU_EXTRA_OUTPUTS;

    ssSetOutputPortVectorDimension(
        S, ecu_first_output, ECU_HISTORY_ROWS);

    ssSetOutputPortMatrixDimensions(
        S, ecu_first_output + 1, 4, ECU_HISTORY_ROWS);

    ssSetOutputPortVectorDimension(
        S, ecu_first_output + 2, 1);

    ssSetOutputPortVectorDimension(
        S, ecu_first_output + 3, ECU_LAM_STAGE0_SIZE);

    /* Append new ports AFTER the four existing project diagnostic ports. */
    ssSetOutputPortVectorDimension(S, ecu_first_output + 4, ECU_PI_SNAPSHOT_SIZE);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 5, ECU_LAM_SNAPSHOT_SIZE);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 6, ECU_SLACK_SNAPSHOT_SIZE);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 7, ECU_SLACK_SNAPSHOT_SIZE);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 8, ECU_PI_SNAPSHOT_SIZE);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 9, ECU_LAM_SNAPSHOT_SIZE);
    /* Completed reset, completed solve, run identifier and solve tick. */
    for (int port = ecu_first_output + 10; port < ecu_first_output + 14; ++port)
        ssSetOutputPortVectorDimension(S, port, 1);

{% if solver_options.store_iterates %}
    /* Append full SQP histories; old ports retain their original indices. */
    ssSetOutputPortVectorDimension(S, ecu_first_output + 14, {{ nx_total }} * ECU_HISTORY_ROWS);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 15, {{ nu_total }} * ECU_HISTORY_ROWS);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 16, ECU_PI_SNAPSHOT_SIZE * ECU_HISTORY_ROWS);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 17, ECU_LAM_SNAPSHOT_SIZE * ECU_HISTORY_ROWS);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 18, ECU_SLACK_SNAPSHOT_SIZE * ECU_HISTORY_ROWS);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 19, ECU_SLACK_SNAPSHOT_SIZE * ECU_HISTORY_ROWS);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 20, 1);
{% endif %}

    for (int port = ecu_first_output;
         port < ecu_first_output + ECU_EXTRA_OUTPUTS;
         ++port)
    {
        ssSetOutputPortDataType(S, port, SS_DOUBLE);
    }

    // specify the direct feedthrough status
    // should be set to 1 for all inputs used in mdlOutputs
    {%- for i in range(end=n_inputs) %}
    ssSetInputPortDirectFeedThrough(S, {{ i }}, 1);
    {%- endfor %}


    // one sample time
    ssSetNumSampleTimes(S, 1);
}


#if defined(MATLAB_MEX_FILE)

#define MDL_SET_INPUT_PORT_DIMENSION_INFO
#define MDL_SET_OUTPUT_PORT_DIMENSION_INFO

static void mdlSetInputPortDimensionInfo(SimStruct *S, int_T port, const DimsInfo_T *dimsInfo)
{
    if ( !ssSetInputPortDimensionInfo(S, port, dimsInfo) )
         return;
}

static void mdlSetOutputPortDimensionInfo(SimStruct *S, int_T port, const DimsInfo_T *dimsInfo)
{
    if ( !ssSetOutputPortDimensionInfo(S, port, dimsInfo) )
         return;
}

#endif /* MATLAB_MEX_FILE */


static void mdlInitializeSampleTimes(SimStruct *S)
{
    ssSetSampleTime(S, 0, SAMPLINGTIME);
    ssSetOffsetTime(S, 0, 0.0);
}


static void mdlStart(SimStruct *S)
{
    {{ name }}_solver_capsule *capsule = {{ name }}_acados_create_capsule();
    {{ name }}_acados_create(capsule);

    ssSetUserData(S, (void*)capsule);
}


static void mdlOutputs(SimStruct *S, int_T tid)
{
    {{ name }}_solver_capsule *capsule = ssGetUserData(S);
    ocp_nlp_config *nlp_config = {{ name }}_acados_get_nlp_config(capsule);
    ocp_nlp_dims *nlp_dims = {{ name }}_acados_get_nlp_dims(capsule);
    ocp_nlp_in *nlp_in = {{ name }}_acados_get_nlp_in(capsule);
    ocp_nlp_out *nlp_out = {{ name }}_acados_get_nlp_out(capsule);
    ocp_nlp_solver *nlp_solver = {{ name }}_acados_get_nlp_solver(capsule);

    InputRealPtrsType in_sign;

    int N = {{ solver_options.N_horizon }};

    {%- set buffer_sizes = [nx_total, nu_total, dims_0.nbx_0, np_total, dims_0.nbx, dims_e.nbx_e, dims_0.nbu, dims_0.ng, dims_0.nh, dims_0.nh_0, dims_e.ng_e, dims_e.nh_e, ns_total] -%}

  {%- if dims_0.ny_0 > 0 and simulink_opts.inputs.y_ref_0 %}  {# y_ref_0 #}
    {%- set buffer_sizes = buffer_sizes | concat(with=(dims_0.ny_0)) %}
  {%- endif %}

{% if problem_class == "OCP" %}
  {%- if dims.ny > 0 and solver_options.N_horizon > 1 and simulink_opts.inputs.y_ref %}  {# y_ref #}
    {%- set buffer_sizes = buffer_sizes | concat(with=(dims.ny)) %}
  {%- endif %}
  {%- if dims_e.ny_e > 0 and solver_options.N_horizon > 0 and simulink_opts.inputs.y_ref_e %}  {# y_ref_e #}
    {%- set buffer_sizes = buffer_sizes | concat(with=(dims_e.ny_e)) %}
  {%- endif %}

  {%- if dims_0.ny_0 > 0 and simulink_opts.inputs.cost_W_0 %}  {#- cost_W_0 #}
    {%- set buffer_sizes = buffer_sizes | concat(with=(dims_0.ny_0 * dims_0.ny_0)) %}
  {%- endif %}
  {%- if dims.ny > 0 and simulink_opts.inputs.cost_W %}  {#- cost_W #}
    {%- set buffer_sizes = buffer_sizes | concat(with=(dims.ny * dims.ny)) %}
  {%- endif %}
  {%- if dims_e.ny_e > 0 and simulink_opts.inputs.cost_W_e %}  {#- cost_W_e #}
    {%- set buffer_sizes = buffer_sizes | concat(with=(dims_e.ny_e * dims_e.ny_e)) %}
  {%- endif %}
{%- endif %}

  {%- if dims_0.np_global > 0 and simulink_opts.inputs.p_global %}  {#- p_global #}
    {%- set buffer_sizes = buffer_sizes | concat(with=(dims_0.np_global)) %}
  {%- endif %}

    // local buffer
    {%- set buffer_size = buffer_sizes | sort | last %}
    double buffer[{{ buffer_size }}];
    double tmp_double;
    int tmp_offset, tmp_int;
    {#- NOTE: buffer is necessary as ssGetInputPortRealSignalPtrs does not return double pointer #}

    /* Reset/ready never calls the NLP solver and never publishes a candidate.
     * Clear all outputs so telemetry cannot retain a previous run's values. */
    const int run_output = ssGetNumOutputPorts(S) - ECU_EXTRA_OUTPUTS + 10;
    const int run_input = ssGetNumInputPorts(S) - 3;
    const double run_enable = *ssGetInputPortRealSignalPtrs(S, run_input)[0];
    const double run_id = *ssGetInputPortRealSignalPtrs(S, run_input + 1)[0];
    const double job_tick = *ssGetInputPortRealSignalPtrs(S, run_input + 2)[0];
    for (int port = 0; port < ssGetNumOutputPorts(S); ++port)
    {
        real_T *out = ssGetOutputPortRealSignal(S, port);
        const int history_first = ssGetNumOutputPorts(S) - ECU_EXTRA_OUTPUTS + 14;
        const double cleared = ECU_ITERATE_OUTPUTS && port >= history_first &&
            port < history_first + 6 ? NAN : 0.0;
        for (int i = 0; i < ssGetOutputPortWidth(S, port); ++i) out[i] = cleared;
    }
    *ssGetOutputPortRealSignal(S, run_output + 2) = run_id;
    *ssGetOutputPortRealSignal(S, run_output + 3) = job_tick;
    if (!isfinite(run_enable) || !isfinite(run_id) || run_id < 1.0 ||
        run_id != floor(run_id) || !isfinite(job_tick) || job_tick < 0.0 ||
        job_tick != floor(job_tick))
    {
        ssSetErrorStatus(S, "Invalid run control metadata.");
        return;
    }
    /* This project enables the stock reset_solver port. */
    const double run_reset = *ssGetInputPortRealSignalPtrs(S, {{ ecu_reset_input }})[0];
    if (!isfinite(run_reset))
    {
        ssSetErrorStatus(S, "Invalid reset command.");
        return;
    }
    if (run_reset != 0.0 || run_enable == 0.0)
    {
        if ({{ name }}_acados_reset(capsule, 1) != 0)
        {
            ssSetErrorStatus(S, "Controller solver reset failed.");
            return;
        }
        *ssGetOutputPortRealSignal(S, run_output) = 1.0;
        {% if simulink_opts.outputs.solver_status == 1 %}
        *ssGetOutputPortRealSignal(S, {% if dims_0.nu > 0 %}{{ simulink_opts.outputs.u0 }}{% else %}0{% endif %} + {{ simulink_opts.outputs.utraj }} + {{ simulink_opts.outputs.xtraj }} + {{ simulink_opts.outputs.ztraj }} + {{ simulink_opts.outputs.pi_all }} + {{ simulink_opts.outputs.slack_values }}) = -999.0; /* no solve: use generated status position */
        {% endif %}
        return;
    }

    /* go through inputs */
    {%- set i_input = -1 %}
  {%- if dims_0.nbx_0 > 0 and simulink_opts.inputs.lbx_0 -%}  {#- lbx_0 #}
    // lbx_0
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    for (int i = 0; i < {{ dims_0.nbx_0 }}; i++)
        buffer[i] = (double)(*in_sign[i]);

    ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, 0, "lbx", buffer);
  {%- endif %}

  {%- if dims_0.nbx_0 > 0 and simulink_opts.inputs.ubx_0 -%}  {#- ubx_0 #}
    // ubx_0
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    for (int i = 0; i < {{ dims_0.nbx_0 }}; i++)
        buffer[i] = (double)(*in_sign[i]);
    ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, 0, "ubx", buffer);
  {%- endif %}

  {%- if np_total > 0 and simulink_opts.inputs.parameter_traj -%}  {#- parameter_traj #}
    // parameter_traj
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    // update value of parameters
    tmp_offset = 0;
    for (int stage = 0; stage <= N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "p");
        for (int jj = 0; jj < tmp_int; jj++)
        {
            buffer[jj] = (double)(*in_sign[tmp_offset+jj]);
        }
        {{ name }}_acados_update_params(capsule, stage, buffer, tmp_int);
        tmp_offset += tmp_int;
    }
  {%- endif %}

  {%- if dims_0.np_global > 0 and simulink_opts.inputs.p_global -%}  {#- p_global #}
    // p_global
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    buffer[0] = (double)(*in_sign[0]);
    if (buffer[0] != 0)
    {
        for (int i = 0; i < {{ dims_0.np_global }}; i++)
            buffer[i] = (double)(*in_sign[i+1]);
        {{ name }}_acados_set_p_global_and_precompute_dependencies(capsule, buffer, {{ dims_0.np_global }});
    }
  {%- endif %}

  {% if dims_0.ny_0 > 0 and simulink_opts.inputs.y_ref_0 %}
    // y_ref_0
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});

    for (int i = 0; i < {{ dims_0.ny_0 }}; i++)
        buffer[i] = (double)(*in_sign[i]);

    ocp_nlp_cost_model_set(nlp_config, nlp_dims, nlp_in, 0, "yref", (void *) buffer);
  {%- endif %}

{% if problem_class == "OCP" %}
  {% if dims.ny > 0 and solver_options.N_horizon > 1 and simulink_opts.inputs.y_ref %}
    // y_ref - for stages 1 to N-1
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});

    for (int stage = 1; stage < N; stage++)
    {
        for (int jj = 0; jj < {{ dims.ny }}; jj++)
            buffer[jj] = (double)(*in_sign[(stage-1)*{{ dims.ny }}+jj]);
        ocp_nlp_cost_model_set(nlp_config, nlp_dims, nlp_in, stage, "yref", (void *) buffer);
    }
  {%- endif %}
{%- endif %}

  {% if dims_e.ny_e > 0 and solver_options.N_horizon > 0 and simulink_opts.inputs.y_ref_e %}
    // y_ref_e
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});

    for (int i = 0; i < {{ dims_e.ny_e }}; i++)
        buffer[i] = (double)(*in_sign[i]);

    ocp_nlp_cost_model_set(nlp_config, nlp_dims, nlp_in, N, "yref", (void *) buffer);
  {%- endif %}

  {%- if nbx_total > 0 and simulink_opts.inputs.lbx -%}  {#- lbx #}
    // lbx
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    tmp_offset = 0;
    for (int stage = 1; stage < N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "lbx");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[tmp_offset+jj]);
        ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, stage, "lbx", (void *) buffer);
        tmp_offset += tmp_int;
    }
  {%- endif %}
  {%- if nbx_total > 0 and simulink_opts.inputs.ubx -%}  {#- ubx #}
    // ubx
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    tmp_offset = 0;
    for (int stage = 1; stage < N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "ubx");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[tmp_offset+jj]);
        ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, stage, "ubx", (void *) buffer);
        tmp_offset += tmp_int;
    }
  {%- endif %}


  {%- if dims_e.nbx_e > 0 and solver_options.N_horizon > 0 and simulink_opts.inputs.lbx_e -%}  {#- lbx_e #}
    // lbx_e
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});

    for (int i = 0; i < {{ dims_e.nbx_e }}; i++)
        buffer[i] = (double)(*in_sign[i]);
    ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, N, "lbx", buffer);
  {%- endif %}
  {%- if dims_e.nbx_e > 0 and solver_options.N_horizon > 0 and simulink_opts.inputs.ubx_e -%}  {#- ubx_e #}
    // ubx_e
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});

    for (int i = 0; i < {{ dims_e.nbx_e }}; i++)
        buffer[i] = (double)(*in_sign[i]);
    ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, N, "ubx", buffer);
  {%- endif %}


  {%- if nbu_total > 0 and simulink_opts.inputs.lbu -%}  {#- lbu #}
    // lbu
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    tmp_offset = 0;
    for (int stage = 0; stage < N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "lbu");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[tmp_offset+jj]);
        ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, stage, "lbu", (void *) buffer);
        tmp_offset += tmp_int;
    }
  {%- endif -%}
  {%- if nbu_total > 0 and simulink_opts.inputs.ubu -%}  {#- ubu #}
    // ubu
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    tmp_offset = 0;
    for (int stage = 0; stage < N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "ubu");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[tmp_offset+jj]);
        ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, stage, "ubu", (void *) buffer);
        tmp_offset += tmp_int;
    }
  {%- endif -%}

{% if problem_class == "OCP" %}
  {%- if dims.ng > 0 and simulink_opts.inputs.lg -%}  {#- lg #}
    // lg
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});

    for (int stage = 0; stage < N; stage++)
    {
        for (int jj = 0; jj < {{ dims.ng }}; jj++)
            buffer[jj] = (double)(*in_sign[stage*{{ dims.ng }}+jj]);
        ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, stage, "lg", (void *) buffer);
    }
  {%- endif -%}
  {%- if dims.ng > 0 and simulink_opts.inputs.ug -%}  {#- ug #}
    // ug
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});

    for (int stage = 0; stage < N; stage++)
    {
        for (int jj = 0; jj < {{ dims.ng }}; jj++)
            buffer[jj] = (double)(*in_sign[stage*{{ dims.ng }}+jj]);
        ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, stage, "ug", (void *) buffer);
    }
  {%- endif -%}
{%- endif -%}

  {%- if nh_total > 0 and simulink_opts.inputs.lh -%}  {#- lh #}
    // lh
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    tmp_offset = 0;
    for (int stage = 1; stage < N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "lh");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[tmp_offset+jj]);
        ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, stage, "lh", (void *) buffer);
        tmp_offset += tmp_int;
    }
  {%- endif -%}
  {%- if nh_total > 0 and simulink_opts.inputs.uh -%}  {#- uh #}
    // uh
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    tmp_offset = 0;
    for (int stage = 1; stage < N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "uh");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[tmp_offset+jj]);
        ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, stage, "uh", (void *) buffer);
        tmp_offset += tmp_int;
    }
  {%- endif -%}

  {%- if dims_0.nh_0 > 0 and simulink_opts.inputs.lh_0 -%}  {#- lh_0 #}
    // lh_0
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    for (int i = 0; i < {{ dims_0.nh_0 }}; i++)
        buffer[i] = (double)(*in_sign[i]);
    ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, 0, "lh", buffer);
  {%- endif -%}
  {%- if dims_0.nh_0 > 0 and simulink_opts.inputs.uh_0 -%}  {#- uh_0 #}
    // uh_0
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    for (int i = 0; i < {{ dims_0.nh_0 }}; i++)
        buffer[i] = (double)(*in_sign[i]);
    ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, 0, "uh", buffer);
  {%- endif -%}

  {%- if dims_e.nh_e > 0 and simulink_opts.inputs.lh_e -%}  {#- lh_e #}
    // lh_e
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    for (int i = 0; i < {{ dims_e.nh_e }}; i++)
        buffer[i] = (double)(*in_sign[i]);
    ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, N, "lh", buffer);
  {%- endif -%}
  {%- if dims_e.nh_e > 0 and simulink_opts.inputs.uh_e -%}  {#- uh_e #}
    // uh_e
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    for (int i = 0; i < {{ dims_e.nh_e }}; i++)
        buffer[i] = (double)(*in_sign[i]);
    ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, N, "uh", buffer);
  {%- endif -%}

{% if problem_class == "OCP" %}
  {%- if dims_0.ny_0 > 0 and simulink_opts.inputs.cost_W_0 %}  {#- cost_W_0 #}
    // cost_W_0
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    for (int i = 0; i < {{ dims_0.ny_0 * dims_0.ny_0 }}; i++)
        buffer[i] = (double)(*in_sign[i]);

    ocp_nlp_cost_model_set(nlp_config, nlp_dims, nlp_in, 0, "W", buffer);
  {%- endif %}

  {%- if dims.ny > 0 and simulink_opts.inputs.cost_W %}  {#- cost_W #}
    // cost_W
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    for (int i = 0; i < {{ dims.ny * dims.ny }}; i++)
        buffer[i] = (double)(*in_sign[i]);

    for (int stage = 1; stage < N; stage++)
        ocp_nlp_cost_model_set(nlp_config, nlp_dims, nlp_in, stage, "W", buffer);
  {%- endif %}

  {%- if dims_e.ny_e > 0 and simulink_opts.inputs.cost_W_e %}  {#- cost_W_e #}
    // cost_W_e
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    for (int i = 0; i < {{ dims_e.ny_e * dims_e.ny_e }}; i++)
        buffer[i] = (double)(*in_sign[i]);

    ocp_nlp_cost_model_set(nlp_config, nlp_dims, nlp_in, N, "W", buffer);
  {%- endif %}
{%- endif -%}

  {%- if ns_total > 0 and simulink_opts.inputs.cost_zl %}  {#- cost_zl #}
    // cost_zl
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    tmp_offset = 0;
    for (int stage = 0; stage <= N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "zl");
        for (int i = 0; i < tmp_int; i++)
            buffer[i] = (double)(*in_sign[tmp_offset+i]);
        tmp_offset += tmp_int;
        ocp_nlp_cost_model_set(nlp_config, nlp_dims, nlp_in, stage, "zl", buffer);
    }
  {%- endif %}
  {%- if ns_total > 0 and simulink_opts.inputs.cost_zl %}  {#- cost_zu #}
    // cost_zu
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    tmp_offset = 0;
    for (int stage = 0; stage <= N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "zu");
        for (int i = 0; i < tmp_int; i++)
            buffer[i] = (double)(*in_sign[tmp_offset+i]);
        tmp_offset += tmp_int;
        ocp_nlp_cost_model_set(nlp_config, nlp_dims, nlp_in, stage, "zu", buffer);
    }
  {%- endif %}

  {%- if ns_total > 0 and simulink_opts.inputs.cost_Zl %}  {#- cost_Zl #}
    // cost_Zl
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    tmp_offset = 0;
    for (int stage = 0; stage <= N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "Zl");
        for (int i = 0; i < tmp_int; i++)
            buffer[i] = (double)(*in_sign[tmp_offset+i]);
        tmp_offset += tmp_int;
        ocp_nlp_cost_model_set(nlp_config, nlp_dims, nlp_in, stage, "Zl", buffer);
    }
  {%- endif %}
  {%- if ns_total > 0 and simulink_opts.inputs.cost_Zl %}  {#- cost_Zu #}
    // cost_Zu
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    tmp_offset = 0;
    for (int stage = 0; stage <= N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "Zu");
        for (int i = 0; i < tmp_int; i++)
            buffer[i] = (double)(*in_sign[tmp_offset+i]);
        tmp_offset += tmp_int;
        ocp_nlp_cost_model_set(nlp_config, nlp_dims, nlp_in, stage, "Zu", buffer);
    }
  {%- endif %}

  {%- if simulink_opts.inputs.reset_solver %}  {#- reset_solver #}
    // reset_solver
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    double reset = (double)(*in_sign[0]);
    if (reset)
    {
        {{ name }}_acados_reset(capsule, 1);
    }
  {%- endif %}

    int ignore_inits = 0;
  {%- if simulink_opts.inputs.ignore_inits %}  {#- ignore_inits #}
    // ignore_inits
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    ignore_inits = (int)(*in_sign[0]);
  {%- endif %}
    // ssPrintf("ignore_inits = %d\n", ignore_inits);

    if (ignore_inits == 0)
    {
      {%- if simulink_opts.inputs.x_init %}  {#- x_init #}
        // x_init
        {%- set i_input = i_input + 1 %}
        in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
        tmp_int = ocp_nlp_dims_get_total_from_attr(nlp_config, nlp_dims, nlp_out, "x");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[jj]);
        ocp_nlp_set_all(nlp_solver, nlp_in, nlp_out, "x", (void *) buffer);
      {%- endif %}

      {%- if simulink_opts.inputs.u_init %}  {#- u_init #}
        // u_init
        {%- set i_input = i_input + 1 %}
        in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
        tmp_int = ocp_nlp_dims_get_total_from_attr(nlp_config, nlp_dims, nlp_out, "u");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[jj]);
        ocp_nlp_set_all(nlp_solver, nlp_in, nlp_out, "u", (void *) buffer);
      {%- endif %}

      {%- if simulink_opts.inputs.pi_init %}  {#- pi_init #}
        // pi_init
        {%- set i_input = i_input + 1 %}
        in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
        tmp_int = ocp_nlp_dims_get_total_from_attr(nlp_config, nlp_dims, nlp_out, "pi");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[jj]);
        ocp_nlp_set_all(nlp_solver, nlp_in, nlp_out, "pi", (void *) buffer);
      {%- endif %}

      {%- if simulink_opts.inputs.slacks_init %}  {#- slacks_init #}
        // slacks_init
        {%- set i_input = i_input + 1 %}
        // NOTE: input is [sl_0, su_0, ..., sl_N, su_N]
        in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
        // set sl
        int tmp_offset_buffer = 0;
        int stage;
        tmp_offset = 0;
        for (stage = 0; stage <= N; stage++)
        {
            tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "sl");
            for (int jj = 0; jj < tmp_int; jj++)
                buffer[tmp_offset_buffer + jj] = (double)(*in_sign[tmp_offset+jj]);
            tmp_offset += 2*tmp_int;
            tmp_offset_buffer += tmp_int;
        }
        ocp_nlp_set_all(nlp_solver, nlp_in, nlp_out, "sl", (void *) buffer);

        // set su
        tmp_offset = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, 0, "sl");
        tmp_offset_buffer = 0;
        for (stage = 0; stage <= N; stage++)
        {
            tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "sl");
            for (int jj = 0; jj < tmp_int; jj++)
                buffer[tmp_offset_buffer + jj] = (double)(*in_sign[tmp_offset+jj]);
            tmp_offset += 2*tmp_int;
            tmp_offset_buffer += tmp_int;
        }
        ocp_nlp_set_all(nlp_solver, nlp_in, nlp_out, "su", (void *) buffer);

      {%- endif %}

        /* lam_init is the port immediately before iteration_cap. Each node
         * has its own multiplier width, so restore one node at a time. */
        if (ocp_nlp_dims_get_total_from_attr(nlp_config, nlp_dims, nlp_out, "lam")
            != ECU_LAM_SNAPSHOT_SIZE)
        {
            ssSetErrorStatus(S, "lam_init dimension mismatch.");
            return;
        }
        InputRealPtrsType lam_init =
            ssGetInputPortRealSignalPtrs(S, ssGetNumInputPorts(S) - 5);
        int lam_offset = 0;
        for (int stage = 0; stage <= N; ++stage)
        {
            const int width =
                ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "lam");
            if (width == 0)
                continue;
            if (width > (int) (sizeof(buffer) / sizeof(buffer[0])))
            {
                ssSetErrorStatus(S, "lam_init stage width exceeds the solver buffer.");
                return;
            }
            for (int j = 0; j < width; ++j)
                buffer[j] = *lam_init[lam_offset + j];
            ocp_nlp_out_set(nlp_config, nlp_dims, nlp_out, nlp_in, stage, "lam", buffer);
            lam_offset += width;
        }
    }

  {%- if simulink_opts.inputs.rti_phase %}  {#- rti_phase #}
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    double rti_phase_double = (double)(*in_sign[0]);
    int rti_phase = (int) rti_phase_double;

    ocp_nlp_solver_opts_set(nlp_config, capsule->nlp_opts, "rti_phase", &rti_phase);
  {%- endif %}

  {%- if simulink_opts.inputs.levenberg_marquardt %}  {#- levenberg_marquardt #}
    {%- set i_input = i_input + 1 %}
    in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});
    double levenberg_marquardt = (double)(*in_sign[0]);
    ocp_nlp_solver_opts_set(nlp_config, capsule->nlp_opts, "levenberg_marquardt", &levenberg_marquardt);
  {%- endif %}

{%- if simulink_opts.customizable_inputs %}
  {#- customizable inputs #}
  {%- for input_name, input_spec in simulink_opts.customizable_inputs -%}
    {%- if input_name is starting_with("sparse_parameter") %}
    // length of parameter_indices {{ input_spec.parameter_indices | length }}
    {%- set_global i_input = i_input + 1 %}
    {% set param_length = input_spec.parameter_indices | length %}
    {% set port_name = input_name | replace(from="sparse_parameter_", to="") %}
    {% set stage_idx_0 = input_spec.stage_idx_0 %}
    {% set stage_idx_e = input_spec.stage_idx_e %}
    // {{ port_name }}

        in_sign = ssGetInputPortRealSignalPtrs(S, {{ i_input }});

        tmp_double = (double)(*in_sign[0]); // decides if update is done.
        if (tmp_double)
        {
            int idx[{{ param_length }}];
            {% for item in input_spec.parameter_indices %}
            idx[{{ loop.index0 }}] = {{ item }};
            {%- endfor %}

            // update for stages
            for (int stage = {{ stage_idx_0 }}; stage < {{ stage_idx_e }}+1; stage++)
            {
                tmp_offset = 1 + (stage - {{ stage_idx_0 }}) * {{ param_length }};
                // copy new parameter values to buffer
                for (int jj = 0; jj < {{ param_length }}; jj++)
                {
                    buffer[jj] = (double)(*in_sign[jj + tmp_offset]);
                }
                {{ name }}_acados_update_params_sparse(capsule, stage, idx, buffer, {{ param_length }});
            }
        }
    {%- endif -%}
  {%- endfor -%}
{%- endif -%}

     /*
     * Read the appended iteration-cap input.
     * Validate before converting the double signal to an integer.
     */
    InputRealPtrsType ecu_cap_input =
        ssGetInputPortRealSignalPtrs(S, ssGetNumInputPorts(S) - 4);

    const double ecu_requested_cap = *ecu_cap_input[0];

    if (!isfinite(ecu_requested_cap) ||
        ecu_requested_cap < 1.0 ||
        ecu_requested_cap > ECU_MAX_SQP_ITER ||
        floor(ecu_requested_cap) != ecu_requested_cap)
    {
        ssSetErrorStatus(
            S,
            "iteration_cap must be an integer between 1 and "
            "the generated maximum SQP iteration count.");
        return;
    }

    int ecu_iteration_cap = (int) ecu_requested_cap;

    ocp_nlp_solver_opts_set(
        nlp_config,
        capsule->nlp_opts,
        "max_iter",
        &ecu_iteration_cap);

    /*
     * Snapshot the ACTUAL incoming NLP values AFTER every initialization,
     * parameter/custom-input update and cap setting, immediately BEFORE solve.
     * Write to separate output buffers: getters do not initialize/reset/shift
     * solver memory. These ports are never overwritten by post-solve exports.
     */
    const int ecu_snapshot_first = ssGetNumOutputPorts(S) - ECU_EXTRA_OUTPUTS;
    if (ocp_nlp_dims_get_total_from_attr(nlp_config, nlp_dims, nlp_out, "pi") != ECU_PI_SNAPSHOT_SIZE ||
        ocp_nlp_dims_get_total_from_attr(nlp_config, nlp_dims, nlp_out, "lam") != ECU_LAM_SNAPSHOT_SIZE ||
        ocp_nlp_dims_get_total_from_attr(nlp_config, nlp_dims, nlp_out, "sl") != ECU_SLACK_SNAPSHOT_SIZE ||
        ocp_nlp_dims_get_total_from_attr(nlp_config, nlp_dims, nlp_out, "su") != ECU_SLACK_SNAPSHOT_SIZE)
    {
        ssSetErrorStatus(S, "Incoming NLP telemetry dimension mismatch.");
        return;
    }
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "pi",
        ssGetOutputPortRealSignal(S, ecu_snapshot_first + 4));
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "lam",
        ssGetOutputPortRealSignal(S, ecu_snapshot_first + 5));
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "sl",
        ssGetOutputPortRealSignal(S, ecu_snapshot_first + 6));
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "su",
        ssGetOutputPortRealSignal(S, ecu_snapshot_first + 7));

    /* call solver */
  {%- if custom_update_filename == "" and not simulink_opts.inputs.rti_phase %}
    int acados_status = {{ name }}_acados_solve(capsule);
    // get time
    ocp_nlp_get(nlp_solver, "time_tot", (void *) buffer);
    tmp_double = buffer[0];

  {%- elif simulink_opts.inputs.rti_phase %}{# SPLIT RTI PHASE#}
    {% if solver_options.nlp_solver_type != "SQP_RTI" %}
    rti_phase input only supported for nlp_solver_type == "SQP_RTI"!
    {% elif custom_update_filename != "" %}
    rti_phase input only supported for custom_update_filename == ""!
    {% else %}
    ocp_nlp_solver_opts_set(nlp_config, capsule->nlp_opts, "rti_phase", &rti_phase);
    int acados_status = {{ name }}_acados_solve(capsule);
    // get time
    ocp_nlp_get(nlp_solver, "time_tot", (void *) buffer);
    tmp_double = buffer[0];
    {%- endif %}
  {%- elif solver_options.nlp_solver_type == "SQP_RTI" %}{# if custom_update_filename != "" #}

    tmp_double = 0.0;
    int rti_phase;
    int acados_status;
    int data_len = 0;
    double* c_data = NULL;

    {% if simulink_opts.inputs.zoRO_payload == 1 %}
    // Only compiled if the extra port was created at build time
    if (ssGetInputPortConnected(S, {{ zoro_port_index }}))
    {
        data_len = ssGetInputPortWidth(S, {{ zoro_port_index }});
        if (data_len > 0)
        {
            // Simulink guarantees this pointer is contiguous
            c_data = (double *) ssGetInputPortRealSignal(S, {{ zoro_port_index }});
        }
    }
    {% endif %}

    for (int zoro_i = 0; zoro_i < {{ simulink_opts.zoro_iterations }}; zoro_i++)
    {
      // preparation
      rti_phase = 1;
      ocp_nlp_solver_opts_set(nlp_config, capsule->nlp_opts, "rti_phase", &rti_phase);
      acados_status = {{ name }}_acados_solve(capsule);

      // preparation time
      ocp_nlp_get(nlp_solver, "time_tot", (void *) buffer);
      tmp_double += buffer[0];

      // After RTI prep (rti_phase=1): ERK produced per-stage A,B and (if enabled) S_p.
      // custom_update will fetch S_p via ocp_nlp_get_at_stage and add S_p Sigma_p S_p^T.
      acados_status = {{ name }}_acados_custom_update(capsule, c_data, data_len);
      if (acados_status) {
        ssSetErrorStatus(S, "acados custom_update failed (invalid zoRO payload size)");
        return;
      }

      // feedback
      rti_phase = 2;
      ocp_nlp_solver_opts_set(nlp_config, capsule->nlp_opts, "rti_phase", &rti_phase);
      acados_status = {{ name }}_acados_solve(capsule);
      // feedback time
      ocp_nlp_get(nlp_solver, "time_tot", (void *) buffer);
      tmp_double += buffer[0];
  }
  {%- else -%}
    Simulink block with custom solver template only works with SQP_RTI!
  {%- endif %}

    /* Returned multipliers, distinct from the pre-solve snapshots. */
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "pi",
        ssGetOutputPortRealSignal(S, ecu_snapshot_first + 8));
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "lam",
        ssGetOutputPortRealSignal(S, ecu_snapshot_first + 9));

    /* set outputs */
    double *out_ptr;
    {%- set i_output = -1 -%}{# note here i_output is 0-based #}
  {%- if dims_0.nu > 0 and simulink_opts.outputs.u0 == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    ocp_nlp_out_get(nlp_config, nlp_dims, nlp_out, 0, "u", (void *) out_ptr);
  {%- endif %}

  {%- if simulink_opts.outputs.utraj == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "u", out_ptr);
  {%- endif %}

  {% if simulink_opts.outputs.xtraj == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "x", out_ptr);
  {%- endif %}

  {% if simulink_opts.outputs.ztraj == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "z", out_ptr);
  {%- endif %}

  {% if simulink_opts.outputs.pi_all == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "pi", out_ptr);
  {%- endif %}

  {% if simulink_opts.outputs.slack_values == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "s", out_ptr);
  {%- endif %}

  {%- if simulink_opts.outputs.solver_status == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    *out_ptr = (double) acados_status;
  {%- endif %}

  {%- if simulink_opts.outputs.cost_value == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    ocp_nlp_eval_cost(nlp_solver, nlp_in, nlp_out);
    ocp_nlp_get(nlp_solver, "cost_value", (void *) out_ptr);
  {%- endif %}

  {%- if simulink_opts.outputs.KKT_residual == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    *out_ptr = (double) nlp_out->inf_norm_res;
  {%- endif %}

  {%- if simulink_opts.outputs.KKT_residuals == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});

    {%- if solver_options.nlp_solver_type == "SQP_RTI" %}
    ocp_nlp_eval_residuals(nlp_solver, nlp_in, nlp_out);
    {%- endif %}
    ocp_nlp_get(nlp_solver, "res_stat", (void *) &out_ptr[0]);
    ocp_nlp_get(nlp_solver, "res_eq", (void *) &out_ptr[1]);
    ocp_nlp_get(nlp_solver, "res_ineq", (void *) &out_ptr[2]);
    ocp_nlp_get(nlp_solver, "res_comp", (void *) &out_ptr[3]);
  {%- endif %}

  {%- if solver_options.N_horizon > 0 and simulink_opts.outputs.x1 == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    ocp_nlp_out_get(nlp_config, nlp_dims, nlp_out, 1, "x", (void *) out_ptr);
  {%- endif %}

  {%- if simulink_opts.outputs.CPU_time == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    out_ptr[0] = tmp_double;
  {%- endif -%}

  {%- if simulink_opts.outputs.CPU_time_sim == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    ocp_nlp_get(nlp_solver, "time_sim", (void *) out_ptr);
  {%- endif -%}

  {%- if simulink_opts.outputs.CPU_time_qp == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    ocp_nlp_get(nlp_solver, "time_qp", (void *) out_ptr);
  {%- endif -%}

  {%- if simulink_opts.outputs.CPU_time_lin == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    ocp_nlp_get(nlp_solver, "time_lin", (void *) out_ptr);
  {%- endif -%}

  {%- if simulink_opts.outputs.sqp_iter == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    // get sqp iter
    ocp_nlp_get(nlp_solver, "sqp_iter", (void *) &tmp_int);
    *out_ptr = (double) tmp_int;
  {%- endif %}

  {% if simulink_opts.outputs.parameter_traj == 1 %}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "p", (void *) out_ptr);
  {%- endif %}

  {% if simulink_opts.outputs.zoRO_Pk_matrices == 1%}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    /* Flatten all P_k (k=0..N) from custom zoRO memory into this port. */
    if ({{ name }}_acados_get_zoRO_Pk_matrices(capsule, out_ptr, {{ dims_0.nx * (solver_options.N_horizon+1) * dims_0.nx }}) != 0)
    {
        ssSetErrorStatus(S, "acados: failed to export zoRO P matrices.");
        return;
    }
  {% endif %}

  {% if simulink_opts.outputs.zoRO_K_matrices == 1%}
    {%- set i_output = i_output + 1 %}
    out_ptr = ssGetOutputPortRealSignal(S, {{ i_output }});
    if ({{ name }}_acados_get_zoRO_K_matrices(capsule, out_ptr, {{ dims_0.nu * solver_options.N_horizon * dims_0.nx }}) != 0)
    {
        ssSetErrorStatus(S, "acados: failed to export zoRO K matrices.");
        return;
    }
  {% endif %}

     /*
     * Export project diagnostics.
     *
     * Native SQP statistics are stored row by row:
     *   columns 0..3: NLP residuals
     *   column 4:    QP status
     *   column 5:    QP iteration count
     */
    const int ecu_first_output =
        ssGetNumOutputPorts(S) - ECU_EXTRA_OUTPUTS;

    real_T *ecu_qp_history =
        ssGetOutputPortRealSignal(S, ecu_first_output);

    real_T *ecu_residual_history =
        ssGetOutputPortRealSignal(S, ecu_first_output + 1);

    real_T *ecu_history_length =
        ssGetOutputPortRealSignal(S, ecu_first_output + 2);

    real_T *ecu_lam_stage0 =
        ssGetOutputPortRealSignal(S, ecu_first_output + 3);

    /* Clear unused entries so old samples cannot appear as new data. */
    for (int row = 0; row < ECU_HISTORY_ROWS; ++row)
    {
        ecu_qp_history[row] = 0.0;

        for (int residual = 0; residual < 4; ++residual)
        {
            ecu_residual_history[residual + 4 * row] = 0.0;
        }
    }

    int ecu_sqp_iterations = 0;
    int ecu_stat_rows = 0;
    int ecu_stat_columns = 0;
    double *ecu_statistics = NULL;

    ocp_nlp_get(
        nlp_solver, "sqp_iter", &ecu_sqp_iterations);

    ocp_nlp_get(
        nlp_solver, "stat_m", &ecu_stat_rows);

    ocp_nlp_get(
        nlp_solver, "stat_n", &ecu_stat_columns);

    ocp_nlp_get(
        nlp_solver, "stat", &ecu_statistics);

    int ecu_valid_rows = ecu_sqp_iterations + 1;

    if (ecu_valid_rows > ecu_stat_rows)
    {
        ecu_valid_rows = ecu_stat_rows;
    }

    if (ecu_valid_rows > ECU_HISTORY_ROWS)
    {
        ecu_valid_rows = ECU_HISTORY_ROWS;
    }

    if (ecu_statistics == NULL || ecu_stat_columns < 6 ||
        ecu_valid_rows < 1)
    {
        ssSetErrorStatus(S, "Unexpected acados SQP statistics layout.");
        return;
    }

    for (int row = 0; row < ecu_valid_rows; ++row)
    {
        for (int residual = 0; residual < 4; ++residual)
        {
            ecu_residual_history[residual + 4 * row] =
                ecu_statistics[row * ecu_stat_columns + residual];
        }

        /*
         * Row zero is the initial iterate: no QP has been solved yet.
         * Subsequent rows contain QP counts for the preceding SQP step.
         */
        if (row > 0)
        {
            ecu_qp_history[row] =
                ecu_statistics[row * ecu_stat_columns + 5];
        }
    }

    *ecu_history_length = (double) ecu_valid_rows;

{% if solver_options.store_iterates %}
    /* Layout: stage-major components within each iteration; iteration-major
     * columns. Never read a non-produced final iterate after QP failure. */
    int iterate_rows = ecu_sqp_iterations + 1;
    if (acados_status == 4 && iterate_rows > 1) --iterate_rows;
    if (iterate_rows > ECU_HISTORY_ROWS) iterate_rows = ECU_HISTORY_ROWS;
    if (iterate_rows < 1)
    {
        ssSetErrorStatus(S, "Invalid stored SQP iterate count.");
        return;
    }
    const char *iterate_fields[6] = {"x", "u", "pi", "lam", "sl", "su"};
    const int iterate_widths[6] = { {{ nx_total }}, {{ nu_total }},
        ECU_PI_SNAPSHOT_SIZE, ECU_LAM_SNAPSHOT_SIZE,
        ECU_SLACK_SNAPSHOT_SIZE, ECU_SLACK_SNAPSHOT_SIZE };
    for (int field = 0; field < 6; ++field)
    {
        real_T *history = ssGetOutputPortRealSignal(S, ecu_first_output + 14 + field);
        int stage_offset = 0;
        const int last_stage = (field == 1 || field == 2) ? N - 1 : N;
        for (int stage = 0; stage <= last_stage; ++stage)
        {
            const int width = ocp_nlp_dims_get_from_attr(
                nlp_config, nlp_dims, nlp_out, stage, iterate_fields[field]);
            if (width < 0 || stage_offset + width > iterate_widths[field])
            {
                ssSetErrorStatus(S, "Stored iterate stage dimension mismatch.");
                return;
            }
            if (width > 0)
            {
                for (int iteration = 0; iteration < iterate_rows; ++iteration)
                {
                    ocp_nlp_get_from_iterate(nlp_solver, iteration, stage,
                        iterate_fields[field],
                        history + iteration * iterate_widths[field] + stage_offset);
                }
            }
            stage_offset += width;
        }
        if (stage_offset != iterate_widths[field])
        {
            ssSetErrorStatus(S, "Stored iterate total dimension mismatch.");
            return;
        }
    }
    *ssGetOutputPortRealSignal(S, ecu_first_output + 20) = (double) iterate_rows;
{% endif %}

    /* Verify the generated port matches the solver's multiplier vector. */
    const int ecu_actual_lam_size =
        ocp_nlp_dims_get_from_attr(
            nlp_config, nlp_dims, nlp_out, 0, "lam");

    if (ecu_actual_lam_size != ECU_LAM_STAGE0_SIZE)
    {
        ssSetErrorStatus(S, "Stage-zero multiplier dimension mismatch.");
        return;
    }

    ocp_nlp_out_get(
        nlp_config, nlp_dims, nlp_out, 0, "lam", ecu_lam_stage0);

    *ssGetOutputPortRealSignal(S, run_output + 1) = 1.0;
}

static void mdlTerminate(SimStruct *S)
{
    {{ name }}_solver_capsule *capsule = ssGetUserData(S);

    {{ name }}_acados_free(capsule);
    {{ name }}_acados_free_capsule(capsule);
}


#ifdef  MATLAB_MEX_FILE
#include "simulink.c"
#else
#include "cg_sfun.h"
#endif
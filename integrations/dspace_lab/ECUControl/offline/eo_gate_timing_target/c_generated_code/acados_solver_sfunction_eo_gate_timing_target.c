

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

#define S_FUNCTION_NAME acados_solver_sfunction_eo_gate_timing_target
#define S_FUNCTION_LEVEL 2

#define MDL_START

// acados
// #include "acados/utils/print.h"
#include "acados_c/sim_interface.h"
#include "acados_c/external_function_interface.h"

// example specific
#include "acados_solver_eo_gate_timing_target.h"

// external project specific
#include <math.h>



#include "simstruc.h"

#define SAMPLINGTIME 0.05


  
  
  
  
  
  
  
  
  
  
  
  
  
  



/*
 * Project extension.
 *
 * Allocate history ports for the maximum iteration count configured
 * when the solver is generated. Runtime caps must not exceed it.
 */
#define ECU_MAX_SQP_ITER 200
#define ECU_HISTORY_ROWS (ECU_MAX_SQP_ITER + 1)

#define ECU_LAM_STAGE0_SIZE \
    (2 * (3 + 5 + \
          0 + 5 + \
          0 + 5))

/* Stage-major dimensions for NLP initialization and telemetry. */
#define ECU_PI_SNAPSHOT_SIZE 200
#define ECU_SLACK_SNAPSHOT_SIZE 200

#define ECU_LAM_SNAPSHOT_SIZE (2 * (18 + \
    39 * 13 + \
    0))



#define ECU_ITERATE_OUTPUTS 7

#define ECU_EXTRA_OUTPUTS (14 + ECU_ITERATE_OUTPUTS)

static void mdlInitializeSizes (SimStruct *S)
{
    // specify the number of continuous and discrete states
    ssSetNumContStates(S, 0);
    ssSetNumDiscStates(S, 0);

    int N = 40;// Additional input for payload (only when enabled)

  

  

  

  

  

  

  

   
   
   
   
   
   

    // specify the number of input ports
    if ( !ssSetNumInputPorts(S, 17) )
        return;

    // specify the number of output ports
    if ( !ssSetNumOutputPorts(S, 34) )
        return;

    // specify dimension information for the input ports
    // lbx_0
    ssSetInputPortVectorDimension(S, 0, 5);
    // ubx_0
    ssSetInputPortVectorDimension(S, 1, 5);
    // parameter_traj
    ssSetInputPortVectorDimension(S, 2, 779);


    // lh
    ssSetInputPortVectorDimension(S, 3, 195);
    // uh
    ssSetInputPortVectorDimension(S, 4, 195);
    // lh_0
    ssSetInputPortVectorDimension(S, 5, 5);
    // uh_0
    ssSetInputPortVectorDimension(S, 6, 5);
    
    // reset_solver
    ssSetInputPortVectorDimension(S, 7, 1);
    // x_init
    ssSetInputPortVectorDimension(S, 8, 205);
    // u_init
    ssSetInputPortVectorDimension(S, 9, 120);
    // pi_init
    ssSetInputPortVectorDimension(S, 10, 200);
    // slacks_init
    ssSetInputPortVectorDimension(S, 11, 400);/* specify dimension information for the OUTPUT ports */
    ssSetOutputPortVectorDimension(S, 0, 3 );
    ssSetOutputPortVectorDimension(S, 1, 120 );
    ssSetOutputPortVectorDimension(S, 2, 205 );
    ssSetOutputPortVectorDimension(S, 3, 200 );
    ssSetOutputPortVectorDimension(S, 4, 2*200 );
    ssSetOutputPortVectorDimension(S, 5, 1 );
    ssSetOutputPortVectorDimension(S, 6, 1 );
    ssSetOutputPortVectorDimension(S, 7, 4 );
    ssSetOutputPortVectorDimension(S, 8, 5 ); // state at shooting node 1
    ssSetOutputPortVectorDimension(S, 9, 1);
    ssSetOutputPortVectorDimension(S, 10, 1);
    ssSetOutputPortVectorDimension(S, 11, 1);
    ssSetOutputPortVectorDimension(S, 12, 1 );

    /* Append the project multiplier initialization and iteration-cap inputs. */
    ssSetInputPortVectorDimension(S, 12, ECU_LAM_SNAPSHOT_SIZE);
    ssSetInputPortDataType(S, 12, SS_DOUBLE);
    ssSetInputPortVectorDimension(S, 13, 1);
    ssSetInputPortDataType(S, 13, SS_DOUBLE);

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


    /* Append full SQP histories; old ports retain their original indices. */
    ssSetOutputPortVectorDimension(S, ecu_first_output + 14, 205 * ECU_HISTORY_ROWS);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 15, 120 * ECU_HISTORY_ROWS);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 16, ECU_PI_SNAPSHOT_SIZE * ECU_HISTORY_ROWS);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 17, ECU_LAM_SNAPSHOT_SIZE * ECU_HISTORY_ROWS);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 18, ECU_SLACK_SNAPSHOT_SIZE * ECU_HISTORY_ROWS);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 19, ECU_SLACK_SNAPSHOT_SIZE * ECU_HISTORY_ROWS);
    ssSetOutputPortVectorDimension(S, ecu_first_output + 20, 1);


    for (int port = ecu_first_output;
         port < ecu_first_output + ECU_EXTRA_OUTPUTS;
         ++port)
    {
        ssSetOutputPortDataType(S, port, SS_DOUBLE);
    }

    // specify the direct feedthrough status
    // should be set to 1 for all inputs used in mdlOutputs
    ssSetInputPortDirectFeedThrough(S, 0, 1);
    ssSetInputPortDirectFeedThrough(S, 1, 1);
    ssSetInputPortDirectFeedThrough(S, 2, 1);
    ssSetInputPortDirectFeedThrough(S, 3, 1);
    ssSetInputPortDirectFeedThrough(S, 4, 1);
    ssSetInputPortDirectFeedThrough(S, 5, 1);
    ssSetInputPortDirectFeedThrough(S, 6, 1);
    ssSetInputPortDirectFeedThrough(S, 7, 1);
    ssSetInputPortDirectFeedThrough(S, 8, 1);
    ssSetInputPortDirectFeedThrough(S, 9, 1);
    ssSetInputPortDirectFeedThrough(S, 10, 1);
    ssSetInputPortDirectFeedThrough(S, 11, 1);
    ssSetInputPortDirectFeedThrough(S, 12, 1);
    ssSetInputPortDirectFeedThrough(S, 13, 1);
    ssSetInputPortDirectFeedThrough(S, 14, 1);
    ssSetInputPortDirectFeedThrough(S, 15, 1);
    ssSetInputPortDirectFeedThrough(S, 16, 1);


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
    eo_gate_timing_target_solver_capsule *capsule = eo_gate_timing_target_acados_create_capsule();
    eo_gate_timing_target_acados_create(capsule);

    ssSetUserData(S, (void*)capsule);
}


static void mdlOutputs(SimStruct *S, int_T tid)
{
    eo_gate_timing_target_solver_capsule *capsule = ssGetUserData(S);
    ocp_nlp_config *nlp_config = eo_gate_timing_target_acados_get_nlp_config(capsule);
    ocp_nlp_dims *nlp_dims = eo_gate_timing_target_acados_get_nlp_dims(capsule);
    ocp_nlp_in *nlp_in = eo_gate_timing_target_acados_get_nlp_in(capsule);
    ocp_nlp_out *nlp_out = eo_gate_timing_target_acados_get_nlp_out(capsule);
    ocp_nlp_solver *nlp_solver = eo_gate_timing_target_acados_get_nlp_solver(capsule);

    InputRealPtrsType in_sign;

    int N = 40;



    // local buffer
    double buffer[779];
    double tmp_double;
    int tmp_offset, tmp_int;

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
    const double run_reset = *ssGetInputPortRealSignalPtrs(S, 7)[0];
    if (!isfinite(run_reset))
    {
        ssSetErrorStatus(S, "Invalid reset command.");
        return;
    }
    if (run_reset != 0.0 || run_enable == 0.0)
    {
        if (eo_gate_timing_target_acados_reset(capsule, 1) != 0)
        {
            ssSetErrorStatus(S, "Controller solver reset failed.");
            return;
        }
        *ssGetOutputPortRealSignal(S, run_output) = 1.0;
        *ssGetOutputPortRealSignal(S, 5) = -999.0; /* no solve */
        return;
    }

    /* go through inputs */
    // lbx_0
    in_sign = ssGetInputPortRealSignalPtrs(S, 0);
    for (int i = 0; i < 5; i++)
        buffer[i] = (double)(*in_sign[i]);

    ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, 0, "lbx", buffer);
    // ubx_0
    in_sign = ssGetInputPortRealSignalPtrs(S, 1);
    for (int i = 0; i < 5; i++)
        buffer[i] = (double)(*in_sign[i]);
    ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, 0, "ubx", buffer);
    // parameter_traj
    in_sign = ssGetInputPortRealSignalPtrs(S, 2);
    // update value of parameters
    tmp_offset = 0;
    for (int stage = 0; stage <= N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "p");
        for (int jj = 0; jj < tmp_int; jj++)
        {
            buffer[jj] = (double)(*in_sign[tmp_offset+jj]);
        }
        eo_gate_timing_target_acados_update_params(capsule, stage, buffer, tmp_int);
        tmp_offset += tmp_int;
    }

  


  

  
    // lh
    in_sign = ssGetInputPortRealSignalPtrs(S, 3);
    tmp_offset = 0;
    for (int stage = 1; stage < N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "lh");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[tmp_offset+jj]);
        ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, stage, "lh", (void *) buffer);
        tmp_offset += tmp_int;
    }
    // uh
    in_sign = ssGetInputPortRealSignalPtrs(S, 4);
    tmp_offset = 0;
    for (int stage = 1; stage < N; stage++)
    {
        tmp_int = ocp_nlp_dims_get_from_attr(nlp_config, nlp_dims, nlp_out, stage, "uh");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[tmp_offset+jj]);
        ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, stage, "uh", (void *) buffer);
        tmp_offset += tmp_int;
    }
    // lh_0
    in_sign = ssGetInputPortRealSignalPtrs(S, 5);
    for (int i = 0; i < 5; i++)
        buffer[i] = (double)(*in_sign[i]);
    ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, 0, "lh", buffer);
    // uh_0
    in_sign = ssGetInputPortRealSignalPtrs(S, 6);
    for (int i = 0; i < 5; i++)
        buffer[i] = (double)(*in_sign[i]);
    ocp_nlp_constraints_model_set(nlp_config, nlp_dims, nlp_in, nlp_out, 0, "uh", buffer);
    // reset_solver
    in_sign = ssGetInputPortRealSignalPtrs(S, 7);
    double reset = (double)(*in_sign[0]);
    if (reset)
    {
        eo_gate_timing_target_acados_reset(capsule, 1);
    }

    int ignore_inits = 0;
    // ssPrintf("ignore_inits = %d\n", ignore_inits);

    if (ignore_inits == 0)
    {
        // x_init
        in_sign = ssGetInputPortRealSignalPtrs(S, 8);
        tmp_int = ocp_nlp_dims_get_total_from_attr(nlp_config, nlp_dims, nlp_out, "x");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[jj]);
        ocp_nlp_set_all(nlp_solver, nlp_in, nlp_out, "x", (void *) buffer);
        // u_init
        in_sign = ssGetInputPortRealSignalPtrs(S, 9);
        tmp_int = ocp_nlp_dims_get_total_from_attr(nlp_config, nlp_dims, nlp_out, "u");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[jj]);
        ocp_nlp_set_all(nlp_solver, nlp_in, nlp_out, "u", (void *) buffer);
        // pi_init
        in_sign = ssGetInputPortRealSignalPtrs(S, 10);
        tmp_int = ocp_nlp_dims_get_total_from_attr(nlp_config, nlp_dims, nlp_out, "pi");
        for (int jj = 0; jj < tmp_int; jj++)
            buffer[jj] = (double)(*in_sign[jj]);
        ocp_nlp_set_all(nlp_solver, nlp_in, nlp_out, "pi", (void *) buffer);
        // slacks_init
        // NOTE: input is [sl_0, su_0, ..., sl_N, su_N]
        in_sign = ssGetInputPortRealSignalPtrs(S, 11);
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
    }/*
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
    int acados_status = eo_gate_timing_target_acados_solve(capsule);
    // get time
    ocp_nlp_get(nlp_solver, "time_tot", (void *) buffer);
    tmp_double = buffer[0];

    /* Returned multipliers, distinct from the pre-solve snapshots. */
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "pi",
        ssGetOutputPortRealSignal(S, ecu_snapshot_first + 8));
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "lam",
        ssGetOutputPortRealSignal(S, ecu_snapshot_first + 9));

    /* set outputs */
    double *out_ptr;
    out_ptr = ssGetOutputPortRealSignal(S, 0);
    ocp_nlp_out_get(nlp_config, nlp_dims, nlp_out, 0, "u", (void *) out_ptr);
    out_ptr = ssGetOutputPortRealSignal(S, 1);
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "u", out_ptr);

  
    out_ptr = ssGetOutputPortRealSignal(S, 2);
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "x", out_ptr);

  

  
    out_ptr = ssGetOutputPortRealSignal(S, 3);
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "pi", out_ptr);

  
    out_ptr = ssGetOutputPortRealSignal(S, 4);
    ocp_nlp_get_all(nlp_solver, nlp_in, nlp_out, "s", out_ptr);
    out_ptr = ssGetOutputPortRealSignal(S, 5);
    *out_ptr = (double) acados_status;
    out_ptr = ssGetOutputPortRealSignal(S, 6);
    ocp_nlp_eval_cost(nlp_solver, nlp_in, nlp_out);
    ocp_nlp_get(nlp_solver, "cost_value", (void *) out_ptr);
    out_ptr = ssGetOutputPortRealSignal(S, 7);
    ocp_nlp_get(nlp_solver, "res_stat", (void *) &out_ptr[0]);
    ocp_nlp_get(nlp_solver, "res_eq", (void *) &out_ptr[1]);
    ocp_nlp_get(nlp_solver, "res_ineq", (void *) &out_ptr[2]);
    ocp_nlp_get(nlp_solver, "res_comp", (void *) &out_ptr[3]);
    out_ptr = ssGetOutputPortRealSignal(S, 8);
    ocp_nlp_out_get(nlp_config, nlp_dims, nlp_out, 1, "x", (void *) out_ptr);
    out_ptr = ssGetOutputPortRealSignal(S, 9);
    out_ptr[0] = tmp_double;
    out_ptr = ssGetOutputPortRealSignal(S, 10);
    ocp_nlp_get(nlp_solver, "time_qp", (void *) out_ptr);
    out_ptr = ssGetOutputPortRealSignal(S, 11);
    ocp_nlp_get(nlp_solver, "time_lin", (void *) out_ptr);
    out_ptr = ssGetOutputPortRealSignal(S, 12);
    // get sqp iter
    ocp_nlp_get(nlp_solver, "sqp_iter", (void *) &tmp_int);
    *out_ptr = (double) tmp_int;

  

  

  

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
    const int iterate_widths[6] = { 205, 120,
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
    eo_gate_timing_target_solver_capsule *capsule = ssGetUserData(S);

    eo_gate_timing_target_acados_free(capsule);
    eo_gate_timing_target_acados_free_capsule(capsule);
}


#ifdef  MATLAB_MEX_FILE
#include "simulink.c"
#else
#include "cg_sfun.h"
#endif
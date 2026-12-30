#define S_FUNCTION_NAME gate_memory_load_sfun
#define S_FUNCTION_LEVEL 2
#include "simstruc.h"
#include "gate_memory_load.h"
#include <math.h>
#include <stdint.h>

static void mdlInitializeSizes(SimStruct *S)
{
    ssSetNumSFcnParams(S, 0);
    ssSetNumContStates(S, 0);
    ssSetNumDiscStates(S, 0);
    if (!ssSetNumInputPorts(S, 1)) return;
    ssSetInputPortVectorDimension(S, 0, 1);
    ssSetInputPortDataType(S, 0, SS_DOUBLE);
    ssSetInputPortDirectFeedThrough(S, 0, 1);
    if (!ssSetNumOutputPorts(S, 4)) return;
    for (int port = 0; port < 4; ++port) {
        ssSetOutputPortVectorDimension(S, port, 1);
        ssSetOutputPortDataType(S, port, SS_DOUBLE);
    }
    ssSetNumSampleTimes(S, 1);
    ssSetNumRWork(S, 1);
    ssSetNumIWork(S, 0);
    ssSetNumPWork(S, 0);
    ssSetNumModes(S, 0);
    ssSetNumNonsampledZCs(S, 0);
    ssSetOptions(S, SS_OPTION_EXCEPTION_FREE_CODE);
}

static void mdlInitializeSampleTimes(SimStruct *S)
{
    ssSetSampleTime(S, 0, 0.001);
    ssSetOffsetTime(S, 0, 0.0);
}

#define MDL_START
static void mdlStart(SimStruct *S)
{
    int status = gate_memory_init();
    ssGetRWork(S)[0] = (double) status;
    if (status != 0) {
        ssSetErrorStatus(S, "Gate load allocation/init failed; only one instance is supported.");
    }
}

static void mdlOutputs(SimStruct *S, int_T tid)
{
    (void) tid;
    const double requested = *ssGetInputPortRealSignalPtrs(S, 0)[0];
    *ssGetOutputPortRealSignal(S, 0) = 0.0;
    *ssGetOutputPortRealSignal(S, 1) = ssGetRWork(S)[0];
    *ssGetOutputPortRealSignal(S, 2) = 0.0;
    *ssGetOutputPortRealSignal(S, 3) = 67108864.0;
    if (!isfinite(requested) || requested < 0.0 || requested > 4294967295.0 ||
        requested != floor(requested)) {
        *ssGetOutputPortRealSignal(S, 2) = -3.0;
        ssSetErrorStatus(S, "Gate load K must be a finite uint32-range nonnegative integer.");
        return;
    }
    const int status = gate_memory_step((uint32_t) requested);
    *ssGetOutputPortRealSignal(S, 2) = (double) status;
    if (status != 0) {
        ssSetErrorStatus(S, "Gate load step failed.");
        return;
    }
    *ssGetOutputPortRealSignal(S, 0) = requested;
}

static void mdlTerminate(SimStruct *S)
{
    /* A failed second instance must not free another instance's allocation. */
    if (ssGetRWork(S)[0] == 0.0) gate_memory_free();
}

#ifdef MATLAB_MEX_FILE
#include "simulink.c"
#else
#include "cg_sfun.h"
#endif

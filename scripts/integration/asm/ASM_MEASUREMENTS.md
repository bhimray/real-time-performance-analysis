# Direct ASM measurements

Keep the existing MeasurementBus with x, vx and s. Paste the wrapper from
`adapters/asm_adapter.m` into `state_conversion/ASM_adapter` and ensure the
adapter directory is on the MATLAB path. Keep the output typed as
`Bus: MeasurementBus`.

| Input | Contents |
|---|---|
| kinematicsSI (4x1) | CoG vx, CoG vy, vehicle earth yaw, CoG yaw rate |
| vehicleXY (2x1) | Vehicle earth X and Y |
| referenceSI (7x1) | Road reference earth X and Y, station s, road heading, curvature, psi_pvr, reference speed |

Keep the existing Gains of 1/3.6 for vx and vy and pi/180 for vehicle yaw
and yaw rate. Apply pi/180 to the road heading if it is in degrees.

In the ASM measurement interface, inspect `Road.Road_ASMVeh` for
`s_Total_Veh_Road`, `Angle_Yaw_Veh_Road` and
`Curv_Veh_Road`. Verify origin, sign, and reference line before using
them. The controller uses the fixed right lane center for Family 1.
Check e = 0 at that center and e = +3.75 m at the left lane center for
the same road station. Select the current projected point on the fixed
right-lane center for road XY. An active-lane reference can change
the error baseline during the lane change. Use the same station coordinate for ego,
road preview and traffic. Check the ASM road projection's vehicle
reference point against the state convention used by the controller.

For the straight Family 1 road, psi_pvr = 0. Use the ASM maneuver
reference speed in m/s. The exported XML contains
`Maneuver.ManeuverScheduler.RefSignals.v_Vehicle_Ref_Maneuver[m|s]`.
Use the scheduled target speed.

Keep the vehicle XY and road XY signals. Remove the old path, rotation
and station-history connections
from the adapter block. The road preview feeds horizon_prep separately.
The adapter returns x = [e; psi; v; vy; r], measured vx, and station s.

The adapter computes e = -sin(road heading)*(vehicle X - road X)
+ cos(road heading)*(vehicle Y - road Y).
With theta = vehicle yaw minus road heading, the adapter evaluates
psi = wrap(theta - psi_pvr) and
v = vx*cos(theta) - vy*sin(theta) - reference_speed, as required by A3 for ASM.
It assumes the reference inputs describe the current ego sample in a
usable Frenet frame. Run `test_asm_measurement_adapter` for a MATLAB
check of the conversion.


## Speed-error definition correction (2026-12-08)

The source adapter now calls ecu.model.asm_speed_error for the A3 ASM definition.
There is no division by 1-curvature*e, even on curved roads. Other adapter states,
heading wrapping, units and interface dimensions are unchanged. Updating the source
does not modify old recordings, loaded/embedded model code or existing SCALEXIO
binaries. This task performs no model edit, build, deployment or data regeneration.
Old recordings can therefore disagree with the corrected formula; report the error
rather than changing their stored measurement.x[2].

Check 11's ASM mode compares the definition with logged adapter outputs on their
common native clock. It is labelled asm_speed_error_conversion, separate from the
nominal A3 invariant. No low-speed flag is needed to evaluate this algebraic identity.
The explicit conversion tolerance is a check setting; it is not a newly asserted
assignment tolerance for ASM dynamics.

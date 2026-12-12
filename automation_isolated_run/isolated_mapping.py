"""Family 1 JSON -> ModelDesk adapter. Imports never contact applications."""
import copy
import json
import math
from pathlib import Path

ROAD_ORIGIN_M = 25.0


def load_job(filename, family=1, instance=1, start="warm", repetition=1):
    if family != 1 or instance < 1 or repetition < 1 or start not in ("warm", "cold"):
        raise ValueError("Select a positive instance/repetition and warm/cold mode in Family 1.")
    expected_name = f"F{family}_{instance:04d}_{start}_run{repetition:02d}"
    document = json.loads(Path(filename).read_text(encoding="utf-8-sig"))
    if "jobs" in document:
        jobs = document["jobs"]
        jobs = jobs if isinstance(jobs, list) else [jobs]
        matches = [j for j in jobs if j["instance"]["family_id"] == family
                   and j["instance"]["instance_id"] == instance
                   and j["acquisition_start"] == start and j["run_number"] == repetition]
        if len(matches) != 1:
            raise ValueError("Select exactly one existing family/instance/start/repetition in the campaign.")
        if matches[0]["recording"] != expected_name:
            raise ValueError("Recording name does not match the selected instance identity.")
        return copy.deepcopy(matches[0])
    if document.get("family_id") != family or document.get("instance_id") != instance:
        raise ValueError("Instance JSON identity does not match the requested selection.")
    return {"instance": copy.deepcopy(document), "acquisition_start": start,
            "run_number": repetition,
            "recording": f"F{family}_{instance:04d}_{start}_run{repetition:02d}"}


def plan_instance(job, origin=ROAD_ORIGIN_M):
    x = job["instance"]
    if x["family_id"] != 1 or x["road"]["curvature_per_m"] != 0:
        raise ValueError("This verified adapter supports the existing straight Family1 template only.")
    if not math.isfinite(origin) or origin < 0:
        raise ValueError("Require a finite nonnegative road origin.")
    if len(x["obstacles"]) != 2 or len(x["ego"]["initial_state"]) != 5:
        raise ValueError("Expected two fellows and the retained five-state initialization.")
    state = x["ego"]["initial_state"]
    if any(value != 0 for value in state[2:]):
        raise ValueError("This template does not map nonzero initial speed error, lateral speed or yaw rate.")
    lead, target = x["obstacles"]
    width = x["road"]["lane_width_m"]
    if width <= 0 or lead["acceleration_mps2"] >= 0 or target["acceleration_mps2"] != 0:
        raise ValueError("Require a positive lane width, a braking lead and constant-speed target.")
    if not 0 < lead["braking_start_s"] < x["timing"]["duration_s"]:
        raise ValueError("Lead braking must start strictly inside the maneuver interval.")
    if not math.isclose(lead["lateral_position_m"], 0) or not math.isclose(target["lateral_position_m"], width):
        raise ValueError("The verified template expects lead lane 0 and target lane 1.")
    result = {
        "recording": job["recording"], "family": 1, "instance": x["instance_id"],
        "station_origin_m": origin, "json_is_unchanged": True,
        "ego": {"station_m": origin + x["ego"]["initial_station_m"],
                "speed_kmh": 3.6 * x["ego"]["initial_longitudinal_speed_mps"],
                "lateral_offset_m": state[0], "orientation_deg": math.degrees(state[1])},
        "lead": {"station_m": origin + lead["initial_station_m"],
                 "speed_kmh": 3.6 * lead["initial_speed_mps"], "lane": 0,
                 "braking_start_s": lead["braking_start_s"],
                 "deceleration_mps2": -lead["acceleration_mps2"], "final_speed_kmh": 0.0},
        "target": {"station_m": origin + target["initial_station_m"],
                   "speed_kmh": 3.6 * target["initial_speed_mps"], "lane": 1},
        "lane_width_m": width, "friction": x["friction_coefficient"],
        "duration_s": x["timing"]["duration_s"],
        "controller_reference_speed_mps": x["reference"]["speed_mps"],
        "controller_road_bounds_m": list(x["road"]["bounds_m"]),
    }
    def finite(value):
        if isinstance(value, dict): return all(finite(v) for v in value.values())
        if isinstance(value, list): return all(finite(v) for v in value)
        return not isinstance(value, (int, float)) or math.isfinite(value)
    if not finite(result): raise ValueError("Nonfinite instance setting.")
    if min(result[k]["speed_kmh"] for k in ["ego", "lead", "target"]) < 0:
        raise ValueError("Forward initial speeds must be nonnegative.")
    result["lead"]["braking_duration_s"] = lead["initial_speed_mps"] / -lead["acceleration_mps2"]
    if result["lead"]["braking_duration_s"] <= 0:
        raise ValueError("The braking lead must initially be moving.")
    return result


def attach_modeldesk(profile):
    from win32com.client import Dispatch
    app = Dispatch("ModelDesk.Application")
    project = app.ActiveProject
    if project is None or Path(project.FullName).resolve() != Path(profile["modeldesk_project"]).resolve():
        raise RuntimeError("Open the configured ModelDesk project first; this tool does not switch projects.")
    experiment = project.ActiveExperiment
    if experiment.Name != profile["experiment_name"]:
        raise RuntimeError("The configured experiment is not active.")
    if experiment.Road.Name != profile["road_name"] or experiment.TrafficScenario.Name != profile["scenario_name"]:
        raise RuntimeError("The configured road/scenario is not active; no scene was activated.")
    require_waiting(experiment)
    return app, experiment


def require_waiting(experiment):
    if int(experiment.ManeuverControl.ManeuverState) != 5:
        raise RuntimeError("ModelDesk maneuver must be Waiting (5); no changes were made.")


def _select(manager, name):
    if name not in manager.AvailableElements:
        raise RuntimeError(f"ModelDesk profile is unavailable: {name}")
    if manager.ActiveElement.Name != name:
        if manager.Activate(name) is False:
            raise RuntimeError(f"Cannot activate {name}")
    active = manager.ActiveElement
    if active.Name != name: raise RuntimeError(f"Profile read-back mismatch: {name}")
    return active


def _source(segment, axis, profile, source):
    active = _select(getattr(segment.Activity, axis), profile)
    return active, _select(active.SourceType, source)


def _condition(transition, kind, duration=None):
    # Installed API: 0=Duration, 1=Immediate, 2=Endless. Eliminate conflicting conditions.
    conditions = transition.Conditions
    for index in range(conditions.Count - 1, -1, -1): conditions.Remove(index)
    conditions.Add(kind)
    condition = conditions.Item(0)
    if duration is not None: condition.Duration = duration
    if conditions.Count != 1 or int(conditions.Item(0).Type) != kind:
        raise RuntimeError("Transition condition read-back mismatch.")
    if duration is not None and float(conditions.Item(0).Duration) != float(duration):
        raise RuntimeError("Transition duration read-back mismatch.")


def apply_modeldesk(experiment, plan):
    """Edit the open Family1 template in memory; never Save/Download/Start."""
    require_waiting(experiment)
    s = experiment.TrafficScenario
    if s.Maneuver.Count != 1 or s.Fellows.Count != 2:
        raise RuntimeError("Expected one ego maneuver and two fellows in the dedicated template.")
    ego = s.Maneuver.Item(0).Sequences.Item(0)
    lead = s.Fellows.Item(0).Sequences.Item(0)
    target = s.Fellows.Item(1).Sequences.Item(0)
    if s.Fellows.Item(0).Name != "Fellow1" or s.Fellows.Item(1).Name != "Fellow2":
        raise RuntimeError("Expected lead Fellow1 and adjacent Fellow2; inspect actor identities first.")
    if ego.Segments.Count != 1 or lead.Segments.Count not in (3, 4) or target.Segments.Count != 2:
        raise RuntimeError("Unexpected template segment counts; no changes were made.")
    roads = experiment.Road.Roads
    if roads.Count != 1: raise RuntimeError("Expected one straight road.")
    road = roads.Item(0)
    for i in range(road.LaneSections.Count):
        if road.LaneSections.Item(i).Lanes.Count != 1:
            raise RuntimeError("Expected the ego center lane and one adjacent lane.")
    writes = []
    def put(obj, name, value, label):
        setattr(obj, name, value)
        actual = getattr(obj, name)
        if actual != value: raise RuntimeError(f"Read-back mismatch: {label}")
        writes.append({"property": label, "requested": value, "actual": actual})
    # All coordinates are transformed at this adapter boundary, exactly once.
    for prop, key in [("StartPosition", "station_m"), ("InitialLongitudinalVelocity", "speed_kmh"),
                      ("AdditionalLateralOffset", "lateral_offset_m"), ("VehicleOrientation", "orientation_deg")]:
        put(ego, prop, plan["ego"][key], "ego." + prop)
    put(ego, "InitialLaneIndex", 0, "ego.InitialLaneIndex")
    _, ego_reference = _source(ego.Segments.Item(0), "LongitudinalType", "Velocity", "Constant")
    put(ego_reference, "HoldCurrentValue", False, "ego.reference_hold")
    put(ego_reference, "Constant", 3.6 * plan["controller_reference_speed_mps"], "ego.reference_speed_kmh")
    _condition(ego.Segments.Item(0).Transition, 0, plan["duration_s"])
    for label, sequence in [("lead", lead), ("target", target)]:
        values = plan[label]
        for index in range(sequence.Segments.Count):
            segment = sequence.Segments.Item(index)
            _, lateral = _source(segment, "LateralType", "LaneSelection", "Constant")
            put(lateral, "Constant", float(values["lane"]), f"{label}.segment{index}.lane")
        _, position = _source(sequence.Segments.Item(0), "LongitudinalType", "Position", "YawAngleConstant")
        put(position, "Constant", values["station_m"], label + ".station_m")
        put(position, "YawAngle", 0.0, label + ".position_yaw")
        put(position, "HoldCurrentValue", False, label + ".position_hold")
        _condition(sequence.Segments.Item(0).Transition, 1)
        velocity, constant = _source(sequence.Segments.Item(1), "LongitudinalType", "Velocity", "Constant")
        put(velocity, "FellowDynamics", False, label + ".prescribed_velocity")
        put(constant, "Constant", values["speed_kmh"], label + ".speed_kmh")
        put(constant, "HoldCurrentValue", False, label + ".velocity_hold")
    _condition(lead.Segments.Item(1).Transition, 0, plan["lead"]["braking_start_s"])
    # Match ecu.scenario.obstacle_states: constant signed acceleration until zero,
    # then remain stopped. Do not substitute a distance-controlled stopping driver.
    acceleration, braking = _source(lead.Segments.Item(2), "LongitudinalType", "Acceleration", "SimpleConstant")
    put(acceleration, "FellowDynamics", False, "lead.prescribed_braking")
    put(braking, "Constant", -plan["lead"]["deceleration_mps2"], "lead.acceleration_mps2")
    _condition(lead.Segments.Item(2).Transition, 0, plan["lead"]["braking_duration_s"])
    if lead.Segments.Count == 3:
        lead.Segments.Append()
    stopped = lead.Segments.Item(3)
    _, lane = _source(stopped, "LateralType", "LaneSelection", "Constant")
    put(lane, "Constant", 0.0, "lead.stopped_lane")
    velocity, zero = _source(stopped, "LongitudinalType", "Velocity", "Constant")
    put(velocity, "FellowDynamics", False, "lead.stopped_velocity")
    put(zero, "Constant", 0.0, "lead.final_speed_kmh")
    put(zero, "HoldCurrentValue", False, "lead.stopped_hold")
    _condition(stopped.Transition, 2)
    for i in range(3):
        successor = lead.Segments.Item(i).Successor
        if successor is None or successor.Name != lead.Segments.Item(i + 1).Name:
            raise RuntimeError("Lead sequence successor chain differs; inspect the template before running.")
    _condition(target.Segments.Item(1).Transition, 2)
    put(road.RoadSurface, "Friction", plan["friction"], "road.friction")
    for i in range(road.LaneSections.Count):
        section = road.LaneSections.Item(i)
        put(section.CenterLane, "Width", plan["lane_width_m"], f"road.section{i}.ego_width_m")
        put(section.Lanes.Item(0), "Width", plan["lane_width_m"], f"road.section{i}.adjacent_width_m")
    return {"plan": copy.deepcopy(plan), "readbacks": writes,
            "note": "UI parameter readback, not measured plant initialization; no save/download/start performed."}


def controller_road_values(current, job):
    """Preserve the other family column and the retained safety geometry."""
    values = [list(row) for row in current]
    if len(values) != 6 or any(len(row) != 2 for row in values):
        raise RuntimeError("roadFamilyData must be a 6x2 matrix; no guessed reshape is allowed.")
    x = job["instance"]
    axes = x.get("obstacle_geometry", {}).get("safety_semi_axes_m")
    if axes is None or [values[4][0], values[5][0]] != list(axes):
        raise RuntimeError("Target safety geometry differs from the JSON instance; no silent geometry change.")
    values[0][0] = x["road"]["curvature_per_m"]
    values[1][0] = x["reference"]["speed_mps"]
    values[2][0], values[3][0] = x["road"]["bounds_m"]
    return values

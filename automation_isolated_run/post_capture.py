"""Reset only after raw recording is finalized; always stop measurement."""


def reset_and_stop_measurement(control, experiment):
    errors = []
    try:
        control.write('enable', 0)
        control.reset_controller()
        if experiment.ManeuverControl.Reset() is False:
            raise RuntimeError('ASM maneuver reset was rejected.')
        control.verify_plant_reset()
        control.release_reset()
        control.verify_plant_reset()
        if control.read('enable') != 0:
            raise RuntimeError('Controller enable did not remain disabled after reset.')
    except Exception as error:
        errors.append('Post-capture reset: ' + str(error))
    try:
        control.stop_measurement()
    except Exception as error:
        errors.append('Stop measurement: ' + str(error))
    if errors:
        raise RuntimeError('; '.join(errors))
    return dict(controller_disabled=True, controller_reset_verified=True,
                asm_reset_verified=True, measurement_stopped=True)

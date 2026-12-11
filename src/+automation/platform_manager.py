import os
import time
import win32com.client


# ============================================================
# Configuration
# ============================================================

PLATFORM_NAME = "SCALEXIO"

APP_PATH = (
    r"C:\Users\zxw240006\Documents\bxr240009"
    r"\Project_003\Application_001\Build Results"
    r"\Application_001.sdf"
)

APPLICATION_STATES = {
    0: "Undefined",
    1: "Running",
    2: "Stopped",
    3: "Terminated",
    4: "RunningFromFlash",
    5: "Paused",
    6: "Unknown",
    7: "StoppedFromFlash",
    8: "Initialized"
}


# ============================================================
# Platform connection
# ============================================================

def get_platform():

    pm = win32com.client.Dispatch(
        "DSPlatformManagementAPI3"
    )

    pm._FlagAsMethod("RefreshPlatformConfiguration")
    pm.RefreshPlatformConfiguration()

    for platform in pm.Platforms:

        if platform.UniqueName == PLATFORM_NAME:

            platform._FlagAsMethod(
                "LoadRealtimeApplication"
            )

            return pm, platform

    raise RuntimeError("SCALEXIO platform not found")


# ============================================================
# Application connection
# ============================================================

def get_application():

    pm, platform = get_platform()

    if platform.RealTimeApplications.Count != 1:
        raise RuntimeError(
            "Expected exactly one loaded application"
        )

    for app in platform.RealTimeApplications:

        app._FlagAsMethod(
            "Stop",
            "Start",
            "Unload"
        )

        return pm, platform, app

    raise RuntimeError("Application not found")


# ============================================================
# Application status
# ============================================================

def show_status():

    pm, platform = get_platform()

    count = platform.RealTimeApplications.Count

    print("\nPlatform:", platform.UniqueName)
    print("Application count:", count)

    for app in platform.RealTimeApplications:

        state = app.State

        print(
            "Application state:",
            APPLICATION_STATES.get(state, "Unknown"),
            f"({state})"
        )


# ============================================================
# Stop application
# ============================================================

def stop_application():

    pm, platform, app = get_application()

    if app.State == 2:
        print("Application already stopped")
        return

    if app.State != 1:
        raise RuntimeError(
            f"Unexpected application state: {app.State}"
        )

    app.Stop()

    pm, platform, app = get_application()

    if app.State != 2:
        raise RuntimeError("Application failed to stop")

    print("Application stopped")


# ============================================================
# Start application
# ============================================================

def start_application():

    pm, platform, app = get_application()

    if app.State == 1:
        print("Application already running")
        return

    if app.State != 2:
        raise RuntimeError(
            f"Unexpected application state: {app.State}"
        )

    app.Start()

    pm, platform, app = get_application()

    if app.State != 1:
        raise RuntimeError("Application failed to start")

    print("Application running")


# ============================================================
# Unload application
# ============================================================

def unload_application():

    pm, platform = get_platform()

    if platform.RealTimeApplications.Count == 0:
        print("No application loaded")
        return

    stop_application()

    pm, platform, app = get_application()

    app.Unload()

    pm, platform = get_platform()

    if platform.RealTimeApplications.Count != 0:
        raise RuntimeError("Application failed to unload")

    print("Application unloaded")


# ============================================================
# Load application
# ============================================================

def load_application():

    if not os.path.isfile(APP_PATH):
        raise FileNotFoundError(APP_PATH)

    pm, platform = get_platform()

    if platform.RealTimeApplications.Count != 0:
        raise RuntimeError(
            "An application is already loaded"
        )

    t0 = time.perf_counter()

    platform.LoadRealtimeApplication(APP_PATH)

    duration = time.perf_counter() - t0

    pm, platform, app = get_application()

    print("Application loaded")
    print(f"Loading duration: {duration:.3f} s")

    if app.State == 2:
        start_application()

    elif app.State != 1:
        raise RuntimeError(
            f"Unexpected application state: {app.State}"
        )

    print("Application running")


# ============================================================
# Stop and start
# ============================================================

def restart_application():

    t0 = time.perf_counter()

    stop_application()
    start_application()

    duration = time.perf_counter() - t0

    print(f"Restart duration: {duration:.3f} s")


# ============================================================
# Complete application reload
# ============================================================

def reload_application():

    if not os.path.isfile(APP_PATH):
        raise FileNotFoundError(APP_PATH)

    t0 = time.perf_counter()

    unload_application()
    load_application()

    duration = time.perf_counter() - t0

    print(f"Total reload duration: {duration:.3f} s")


# ============================================================
# First experiment validation
# ============================================================

def run_experiment():

    pm, platform, app = get_application()

    if app.State != 1:
        raise RuntimeError("Application is not running")

    print("\nApplication is running")
    print("Ready for experiment")

    input(
        "\nStart measurement and recording in ControlDesk."
        "\nPress ENTER when ready..."
    )

    input(
        "\nStart the ASM maneuver in ControlDesk."
        "\nPress ENTER once the maneuver starts..."
    )

    t0 = time.perf_counter()

    input(
        "\nWait for the maneuver to complete."
        "\nPress ENTER when completed..."
    )

    duration = time.perf_counter() - t0

    input(
        "\nStop recording and save the MAT file."
        "\nPress ENTER when saved..."
    )

    print("\nExperiment procedure completed")
    print(f"Operator-measured duration: {duration:.3f} s")

    show_status()


# ============================================================
# Main menu
# ============================================================

def main():

    while True:

        print("\n" + "=" * 50)
        print("SCALEXIO APPLICATION MANAGER")
        print("=" * 50)

        print("1. Show application status")
        print("2. Stop application")
        print("3. Start application")
        print("4. Restart application")
        print("5. Unload application")
        print("6. Load application")
        print("7. Complete application reload")
        print("8. Run experiment")
        print("0. Exit")

        choice = input("\nSelect operation: ").strip()

        try:

            if choice in ("2", "3", "4", "5", "6", "7"):

                confirm = input(
                    "Confirm bench is safe and no recording "
                    "or experiment is active (y/n): "
                )

                if confirm.lower() != "y":
                    print("Operation cancelled")
                    continue

            if choice == "1":
                show_status()

            elif choice == "2":
                stop_application()

            elif choice == "3":
                start_application()

            elif choice == "4":
                restart_application()

            elif choice == "5":
                unload_application()

            elif choice == "6":
                load_application()

            elif choice == "7":
                reload_application()

            elif choice == "8":
                run_experiment()

            elif choice == "0":
                break

            else:
                print("Invalid selection")

        except Exception as error:

            print("\nERROR:", error)
            print("Operation aborted")


def cli():
    import argparse

    global APP_PATH

    parser = argparse.ArgumentParser()

    parser.add_argument(
        "command",
        choices=[
            "status", "stop", "start",
            "restart", "unload", "load", "reload"
        ]
    )

    parser.add_argument("--app", default=APP_PATH)

    parser.add_argument(
        "--confirm-bench-safe",
        action="store_true"
    )

    args = parser.parse_args()

    APP_PATH = args.app

    if args.command != "status":
        if not args.confirm_bench_safe:
            parser.error("Bench safety confirmation required.")

    operations = {
        "status": show_status,
        "stop": stop_application,
        "start": start_application,
        "restart": restart_application,
        "unload": unload_application,
        "load": load_application,
        "reload": reload_application
    }

    print(f"Executing: {args.command}", flush=True)

    operations[args.command]()

    print("Operation completed successfully.", flush=True)


if __name__ == "__main__":
    import sys

    if len(sys.argv) > 1:
        cli()
    else:
        main()
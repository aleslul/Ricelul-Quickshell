#!/usr/bin/env python3
import argparse
import json
import os
import signal
import subprocess
import sys
import time
from pathlib import Path

STATE_FILE = Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local/state")) / "powerbank_mode.json"


def run_cmd(args: list[str], check: bool = False) -> subprocess.CompletedProcess:
    return subprocess.run(args, capture_output=True, text=True, check=check)


def get_brightness() -> tuple[int, int]:
    """Devuelve (valor_actual, valor_maximo) usando brightnessctl."""
    cur = run_cmd(["brightnessctl", "get"], check=True)
    mx = run_cmd(["brightnessctl", "max"], check=True)
    return int(cur.stdout.strip()), int(mx.stdout.strip())


def set_brightness_raw(value: int) -> None:
    run_cmd(["brightnessctl", "set", str(max(1, value))], check=False)


def start_lid_inhibitor() -> int:
    """Lanza systemd-inhibit desacoplado de la terminal y devuelve su PID."""
    proc = subprocess.Popen(
        [
            "systemd-inhibit",
            "--what=handle-lid-switch:idle",
            "--who=powerbank_mode.py",
            "--why=Modo bateria externa activo",
            "sleep",
            "infinity",
        ],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )
    time.sleep(0.15)
    if proc.poll() is not None:
        raise RuntimeError("No se pudo iniciar systemd-inhibit.")
    return proc.pid


def stop_lid_inhibitor(pid: int | None) -> None:
    if not pid:
        return
    try:
        os.kill(pid, signal.SIGTERM)
        os.waitpid(pid, os.WNOHANG)
    except ProcessLookupError:
        pass
    except ChildProcessError:
        pass


def set_airplane_mode(enabled: bool) -> None:
    action = "block" if enabled else "unblock"
    run_cmd(["rfkill", action, "all"], check=False)


def power_off_niri_monitors() -> None:
    run_cmd(["niri", "msg", "action", "power-off-monitors"], check=False)


def is_pid_running(pid: int | None) -> bool:
    if not pid or pid <= 0:
        return False
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False


def load_state() -> dict:
    if not STATE_FILE.exists():
        return {"active": False, "inhibitor_pid": None, "prev_brightness": None}
    try:
        data = json.loads(STATE_FILE.read_text(encoding="utf-8"))
        # Si el proceso inhibidor murió externamente, sincroniza el estado
        if data.get("active") and not is_pid_running(data.get("inhibitor_pid")):
            data["active"] = False
            data["inhibitor_pid"] = None
        return data
    except (json.JSONDecodeError, OSError):
        return {"active": False, "inhibitor_pid": None, "prev_brightness": None}


def save_state(state: dict) -> None:
    STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
    STATE_FILE.write_text(json.dumps(state, indent=2), encoding="utf-8")


def enable_mode(state: dict) -> dict:
    cur_brightness, _ = get_brightness()
    pid = start_lid_inhibitor()
    set_airplane_mode(True)
    # Deja el brillo en 1 (o 0% si tu backlight lo soporta sin apagarse del todo) antes de cortar salida
    set_brightness_raw(1)
    power_off_niri_monitors()

    new_state = {
        "active": True,
        "inhibitor_pid": pid,
        "prev_brightness": cur_brightness,
    }
    save_state(new_state)
    return new_state


def disable_mode(state: dict) -> dict:
    stop_lid_inhibitor(state.get("inhibitor_pid"))
    set_airplane_mode(False)
    # Despierta monitores antes de restaurar brillo para evitar que queden negros
    power_off_niri_monitors()
    time.sleep(0.2)
    # Un segundo llamado o input suele despertar; si usas brightnessctl, restauramos valor
    prev = state.get("prev_brightness")
    if isinstance(prev, int) and prev > 0:
        set_brightness_raw(prev)

    new_state = {
        "active": False,
        "inhibitor_pid": None,
        "prev_brightness": None,
    }
    save_state(new_state)
    return new_state


def main() -> int:
    parser = argparse.ArgumentParser(description="Toggle modo bateria externa en Arch + Niri.")
    parser.add_argument("--status", action="store_true", help="Muestra estado sin alternar.")
    parser.add_argument("--json", action="store_true", help="Salida en JSON para Quickshell.")
    args = parser.parse_args()

    state = load_state()

    if not args.status:
        try:
            if state.get("active"):
                state = disable_mode(state)
            else:
                state = enable_mode(state)
        except Exception as exc:
            if args.json:
                print(json.dumps({"active": state.get("active", False), "error": str(exc)}))
            else:
                print(f"Error: {exc}", file=sys.stderr)
            return 1

    active = bool(state.get("active"))
    if args.json:
        print(json.dumps({"active": active, "pid": state.get("inhibitor_pid")}))
    else:
        print("Modo batería externa: ACTIVADO" if active else "Modo batería externa: DESACTIVADO")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
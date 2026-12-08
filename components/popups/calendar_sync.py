#!/usr/bin/env python3
import sys
import json
import subprocess
from datetime import datetime

def main():
    target_date = sys.argv[1] if len(sys.argv) > 1 else datetime.now().strftime('%Y-%m-%d')
    
    # Manejo para agregar un evento a Google Calendar
    if len(sys.argv) >= 4 and sys.argv[1] == "--add":
        title = sys.argv[2]
        when = sys.argv[3]
        try:
            subprocess.run(["gcalcli", "add", "--title", title, "--when", when], check=True)
            print(json.dumps([{"status": "success"}]))
        except Exception as e:
            print(json.dumps([{"status": "error", "message": str(e)}]))
        return

    # Consulta de agenda (sin --conky para evitar que salgan textos como ${color})
    try:
        cmd = ["gcalcli", "agenda", target_date, target_date]
        result = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        
        events = []
        if result.returncode == 0 and result.stdout.strip():
            for line in result.stdout.splitlines():
                line = line.strip()
                if not line or "No events found" in line or "No appointments found" in line:
                    continue
                
                # gcalcli agenda normal devuelve líneas ordenadas por hora y título
                parts = line.split(maxsplit=1)
                if len(parts) >= 1:
                    time_str = parts[0]
                    title_str = parts[1] if len(parts) > 1 else "Evento"
                    events.append({"title": title_str.strip(), "time": time_str.strip()})
        
        if not events:
            events = [{"title": "No hay eventos programados", "time": "Libre"}]
            
        print(json.dumps(events))
    except Exception:
        print(json.dumps([{"title": "Error al conectar con Google", "time": "--:--"}]))

if __name__ == "__main__":
    main()
from pathlib import Path
import re

ROOT = Path("scripts")

def get_methods(path):
    text = path.read_text(encoding="utf-8")
    return set(re.findall(r"^func\s+(\w+)\s*\(", text, re.M))

def get_signals(path):
    text = path.read_text(encoding="utf-8")
    return set(re.findall(r"^signal\s+(\w+)", text, re.M))

fighter = ROOT / "fighter.gd"
controls = ROOT / "mobile_controls.gd"
main = ROOT / "main.gd"

fighter_methods = get_methods(fighter)
controls_methods = get_methods(controls)

known_control_methods = {
    "set_anchors_and_offsets_preset"
}

targets = {
    "player": fighter_methods,
    "rival": fighter_methods,
    "controls": controls_methods | known_control_methods
}

errors = []

text = main.read_text(encoding="utf-8")

for line_number, line in enumerate(text.splitlines(), 1):
    for obj, methods in targets.items():
        calls = re.findall(r"\b" + obj + r"\.(\w+)\s*\(", line)
        for method in calls:
            if method not in methods:
                errors.append(
                    f"main.gd:{line_number}: "
                    f"{obj}.{method}() não encontrado."
                )

    connections = re.findall(
        r"\b(player|rival|controls)\.(\w+)\.connect\s*\(", line
    )

    for obj, signal in connections:
        if obj in ("player", "rival"):
            valid_signals = get_signals(fighter)
        else:
            valid_signals = get_signals(controls)

        if signal not in valid_signals:
            errors.append(
                f"main.gd:{line_number}: "
                f"sinal {obj}.{signal} não encontrado."
            )

print("=== ARENA ZERO: VERIFICADOR ===")
print("Verificando referências entre scripts...\n")

if errors:
    for error in errors:
        print("ERRO:", error)
else:
    print("Todas as referências verificadas estão corretas!")

print(f"\nProblemas encontrados: {len(errors)}")

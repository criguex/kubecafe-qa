"""Tarea propia de la semana 05 (Operación, Límites y Seguridad) que no existe en la capa
Screenplay compartida: el arnés bash usa bin/mutate_line_at.py (por NÚMERO de línea, no por
texto) porque varias líneas objetivo de esta semana se repiten palabra por palabra (p. ej.
"memory: \"32Mi\"" en requests Y limits) y mutate_line.py/mutate_service_selector.py no
alcanzan a distinguirlas sin ambigüedad. bin/mutate_line_at.py no está en este repo (vivía
solo en la máquina donde corrió el arnés), así que se reimplementa aquí en Python, mismo
contrato: coincidencia EXACTA (tras strip()) de la línea en esa posición, o falla fuerte."""
from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path

from .tasks import TaskFailed


@dataclass
class MutateLineAt:
    """Reintroduce un defecto mutando la línea NÚMERO <linea_1> (1-indexada, igual que un
    editor) de una copia del manifiesto; falla fuerte si esa línea no es exactamente 'before'
    (tras strip()), para no mutar en silencio el lugar equivocado."""

    path: Path
    linea_1: int
    before: str
    after: str

    def perform_as(self, actor) -> None:
        lineas = self.path.read_text(encoding="utf-8").split("\n")
        idx = self.linea_1 - 1
        if not (0 <= idx < len(lineas)) or lineas[idx].strip() != self.before:
            raise TaskFailed(f"la línea {self.linea_1} de {self.path.name} no es {self.before!r}")
        original = lineas[idx]
        sangria = original[: len(original) - len(original.lstrip())]
        lineas[idx] = self.after if self.after[:1].isspace() else sangria + self.after
        self.path.write_text("\n".join(lineas), encoding="utf-8")

    @property
    def command(self) -> str:
        return f"mutate_line_at (reimplementado) {self.path.name} linea {self.linea_1}: {self.before!r} -> {self.after!r}"

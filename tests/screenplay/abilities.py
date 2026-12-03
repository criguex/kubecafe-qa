"""Habilidades del actor: ejecutar docker y curl en la máquina, dejando bitácora de todo."""
from __future__ import annotations

import shlex
import subprocess
import time
from dataclasses import dataclass, field


@dataclass
class Command:
    """Un comando ejecutado, con su salida y su código de salida."""

    argv: list[str]
    returncode: int
    stdout: str
    stderr: str
    seconds: float

    @property
    def text(self) -> str:
        return shlex.join(self.argv)


@dataclass
class UseDocker:
    """Ejecuta comandos de docker y curl con subprocess y los anota en la bitácora."""

    timeout: int = 300
    log: list[str] = field(default_factory=list)

    def run(self, *argv: str, hide_stdout: bool = False) -> Command:
        start = time.monotonic()
        try:
            proc = subprocess.run(list(argv), capture_output=True, text=True, timeout=self.timeout)
            cmd = Command(list(argv), proc.returncode, proc.stdout, proc.stderr, time.monotonic() - start)
        except subprocess.TimeoutExpired as exc:
            cmd = Command(list(argv), 124, _text(exc.stdout), _text(exc.stderr) + f"\n[timeout {self.timeout}s]",
                          time.monotonic() - start)
        shown = f"[salida omitida en la evidencia: {len(cmd.stdout.encode())} bytes]\n" if hide_stdout else cmd.stdout
        self.log.append(f"$ {cmd.text}\n{shown}{cmd.stderr}[exit {cmd.returncode} · {cmd.seconds:.2f} s]\n")
        return cmd

    def note(self, line: str) -> None:
        self.log.append(f"$ {line}\n")


def _text(value: bytes | str | None) -> str:
    if value is None:
        return ""
    return value.decode(errors="replace") if isinstance(value, bytes) else value

"""Habilidades para hablar con el clúster: kubectl y helm por subprocess, con bitácora."""
from __future__ import annotations

import os
import shlex
import subprocess
import time
from dataclasses import dataclass, field

from .abilities import Command


def _text(value: bytes | str | None) -> str:
    if value is None:
        return ""
    return value.decode(errors="replace") if isinstance(value, bytes) else value


def _run_logged(argv: list[str], timeout: int, log: list[str], hide_stdout: bool) -> Command:
    start = time.monotonic()
    try:
        proc = subprocess.run(argv, capture_output=True, text=True, timeout=timeout)
        cmd = Command(argv, proc.returncode, proc.stdout, proc.stderr, time.monotonic() - start)
    except subprocess.TimeoutExpired as exc:
        cmd = Command(argv, 124, _text(exc.stdout), _text(exc.stderr) + f"\n[timeout {timeout}s]",
                      time.monotonic() - start)
    shown = f"[salida omitida en la evidencia: {len(cmd.stdout.encode())} bytes]\n" if hide_stdout else cmd.stdout
    log.append(f"$ {shlex.join(cmd.argv)}\n{shown}{cmd.stderr}[exit {cmd.returncode} · {cmd.seconds:.2f} s]\n")
    return cmd


@dataclass
class UseKubectl:
    """kubectl por subprocess (KUBECONFIG del entorno); KCQA_CONTEXT fija --context en toda llamada, nunca el current-context global."""

    timeout: int = 180
    log: list[str] = field(default_factory=list)
    context: str | None = field(default_factory=lambda: os.environ.get("KCQA_CONTEXT") or None)

    def run(self, *args: str, hide_stdout: bool = False) -> Command:
        argv = ["kubectl", *(["--context", self.context] if self.context else []), *args]
        return _run_logged(argv, self.timeout, self.log, hide_stdout)

    def run_raw(self, *argv: str, hide_stdout: bool = False) -> Command:
        """Comando auxiliar (p. ej. yamllint) ejecutado tal cual, en la misma bitácora que kubectl."""
        return _run_logged(list(argv), self.timeout, self.log, hide_stdout)

    def note(self, line: str) -> None:
        self.log.append(f"$ {line}\n")


@dataclass
class UseHelm:
    """helm por subprocess (KUBECONFIG del entorno); KCQA_CONTEXT fija --kube-context en toda llamada."""

    timeout: int = 180
    log: list[str] = field(default_factory=list)
    context: str | None = field(default_factory=lambda: os.environ.get("KCQA_CONTEXT") or None)

    def run(self, *args: str, hide_stdout: bool = False) -> Command:
        argv = ["helm", *(["--kube-context", self.context] if self.context else []), *args]
        return _run_logged(argv, self.timeout, self.log, hide_stdout)

    def run_raw(self, *argv: str, hide_stdout: bool = False) -> Command:
        return _run_logged(list(argv), self.timeout, self.log, hide_stdout)

    def note(self, line: str) -> None:
        self.log.append(f"$ {line}\n")

"""El actor de Screenplay: tiene habilidades, ejecuta tareas y responde preguntas."""
from __future__ import annotations

from typing import Any, Protocol, TypeVar

A = TypeVar("A")


class Task(Protocol):
    def perform_as(self, actor: "Actor") -> None: ...


class Question(Protocol):
    def answered_by(self, actor: "Actor") -> Any: ...


class Actor:
    """Alguien que hace cosas con sus habilidades y pregunta por el resultado."""

    def __init__(self, name: str) -> None:
        self.name = name
        self._abilities: dict[type, object] = {}

    def who_can(self, *abilities: object) -> "Actor":
        for ability in abilities:
            self._abilities[type(ability)] = ability
        return self

    def ability_to(self, kind: type[A]) -> A:
        try:
            return self._abilities[kind]  # type: ignore[return-value]
        except KeyError:
            raise LookupError(f"{self.name} no tiene la habilidad {kind.__name__}") from None

    def attempts_to(self, *tasks: Task) -> None:
        for task in tasks:
            task.perform_as(self)

    def asks_for(self, question: Question) -> Any:
        return question.answered_by(self)

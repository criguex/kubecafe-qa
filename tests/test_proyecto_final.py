"""Proyecto Final (KubeCafé Express): los escenarios de la característica, cableados a sus pasos."""
from pytest_bdd import scenarios

from steps.proyecto_final import *  # noqa: F403  los pasos de pytest-bdd son fixtures y deben vivir en este módulo

scenarios("proyecto_final.feature")

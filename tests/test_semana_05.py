"""Semana 05 (Operación, Límites y Seguridad): los escenarios de la característica, cableados a sus pasos."""
from pytest_bdd import scenarios

from steps.semana_05 import *  # noqa: F403  los pasos de pytest-bdd son fixtures y deben vivir en este módulo

scenarios("semana_05_operacion_seguridad.feature")

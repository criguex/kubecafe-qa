"""Semana 04 (ConfigMaps, Secrets y Storage): los escenarios de la característica, cableados a sus pasos."""
from pytest_bdd import scenarios

from steps.semana_04 import *  # noqa: F403  los pasos de pytest-bdd son fixtures y deben vivir en este módulo

scenarios("semana_04_configuracion_almacenamiento.feature")

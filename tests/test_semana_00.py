"""Semana 00 (Docker): los 15 escenarios de la característica, cableados a sus pasos."""
from pytest_bdd import scenarios

from steps.semana_00 import *  # noqa: F403  los pasos de pytest-bdd son fixtures y deben vivir en este módulo

scenarios("semana_00_docker.feature")

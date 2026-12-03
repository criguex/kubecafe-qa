"""Semana 06 (Helm: Charts, Values, Templates, Releases): los escenarios de la característica,
cableados a sus pasos."""
from pytest_bdd import scenarios

from steps.semana_06 import *  # noqa: F403  los pasos de pytest-bdd son fixtures y deben vivir en este módulo

scenarios("semana_06_helm.feature")

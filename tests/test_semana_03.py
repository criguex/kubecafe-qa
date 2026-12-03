"""Semana 03 (Services, CoreDNS y Gateway API): los escenarios de la característica, cableados a sus pasos."""
from pytest_bdd import scenarios

from steps.semana_03 import *  # noqa: F403  los pasos de pytest-bdd son fixtures y deben vivir en este módulo

scenarios("semana_03_services_gateway.feature")

"""Bonus Producción del Proyecto Final: HPA, ServiceMonitor y Gateway API, con su mutante cada uno."""
from pytest_bdd import scenarios

from steps.proyecto_final_produccion import *  # noqa: F403  los pasos de pytest-bdd son fixtures y deben vivir en este módulo

scenarios("proyecto_final_produccion.feature")

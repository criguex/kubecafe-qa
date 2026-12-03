"""Semana 02 (Deployments, Réplicas y Autorreparación): los escenarios de la característica, cableados a sus pasos."""
from pytest_bdd import scenarios

from steps.semana_02 import *  # noqa: F403  los pasos de pytest-bdd son fixtures y deben vivir en este módulo

scenarios("semana_02_deployments.feature")

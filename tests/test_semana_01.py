"""Semana 01 (Arquitectura de Kubernetes y Pods): los escenarios de la característica, cableados a sus pasos."""
from pytest_bdd import scenarios

from steps.semana_01 import *  # noqa: F403  los pasos de pytest-bdd son fixtures y deben vivir en este módulo

scenarios("semana_01_pods.feature")

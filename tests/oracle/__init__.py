"""
Oráculos para kubecafe-qa.

Los oráculos consultan la verdad del sistema (Docker, Kubernetes, HTTP).
"""
from .docker_oracle import DockerOracle, emit_oracle_event
from .k8s_oracle import KubernetesOracle, emit_k8s_oracle_event

__all__ = [
    "DockerOracle",
    "KubernetesOracle",
    "emit_oracle_event",
    "emit_k8s_oracle_event",
]

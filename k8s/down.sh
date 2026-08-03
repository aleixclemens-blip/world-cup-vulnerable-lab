#!/usr/bin/env bash

# Get the directory of this script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

# Prevent sourcing
if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then
    echo "ERROR: This script should not be sourced (using 'source' or '.')."
    echo "Please execute it directly: ./kubernetes/down.sh"
    return 1 2>/dev/null || exit 1
fi

echo "=== Tearing Down World Cup Tracker Deployment (Keeping Data) ==="

# Delete resources in order
echo "Deleting ingress, frontend, and backend..."
microk8s kubectl delete -f "${SCRIPT_DIR}/ingress.yaml" --ignore-not-found
microk8s kubectl delete -f "${SCRIPT_DIR}/front.yaml" --ignore-not-found
microk8s kubectl delete -f "${SCRIPT_DIR}/backend.yaml" --ignore-not-found

echo "Deleting database deployment and service (Data in PVC is kept)..."
microk8s kubectl delete -f "${SCRIPT_DIR}/db.yaml" --ignore-not-found

echo "Deleting prior jobs..."
microk8s kubectl delete job backend-seed backend-migration -n world-cup --ignore-not-found

echo "=== Teardown Completed ==="
echo "Note: The Namespace, ConfigMaps, Secrets, RBAC resources, and PersistentVolumeClaims have been kept so your data is preserved."

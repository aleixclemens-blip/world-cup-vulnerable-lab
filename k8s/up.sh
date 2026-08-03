#!/usr/bin/env bash

# Exit immediately if a command exits with a non-zero status
set -e

# Get the directory of this script
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"

# Prevent sourcing which causes the terminal to close on exit/error
if [[ "${BASH_SOURCE[0]}" != "${0}" ]]; then
    echo "ERROR: This script should not be sourced (using 'source' or '.')."
    echo "Please execute it directly: ./kubernetes/up.sh"
    return 1 2>/dev/null || exit 1
fi

# Parse arguments
RUN_SEED=false
RUN_MIGRATION=false

while [[ "$#" -gt 0 ]]; do
    case $1 in
        --seed) RUN_SEED=true ;;
        --migrate) RUN_MIGRATION=true ;;
        -h|--help)
            echo "Usage: $0 [options]"
            echo "Options:"
            echo "  --migrate    Run the database migration job (default: false)"
            echo "  --seed       Run the database seeding job (default: false)"
            echo "  -h, --help   Show this help message"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            echo "Use -h or --help for usage."
            exit 1
            ;;
    esac
    shift
done

echo "=== Starting World Cup Tracker Deployment ==="

# 1. Apply Namespace and RBAC
echo "Creating namespace and applying RBAC (if not exists)..."
microk8s kubectl apply -f "${SCRIPT_DIR}/namespace.yaml"
microk8s kubectl apply -f "${SCRIPT_DIR}/rbac.yaml"

# 2. Apply ConfigMap, Secrets, and Volumes
echo "Applying secrets, configurations, and volumes..."
microk8s kubectl apply -f "${SCRIPT_DIR}/secrets.yaml"
microk8s kubectl apply -f "${SCRIPT_DIR}/configmap.yaml"
microk8s kubectl apply -f "${SCRIPT_DIR}/db-volume.yaml"

# 3. Apply Database Deployment & Service
echo "Deploying database..."
microk8s kubectl apply -f "${SCRIPT_DIR}/db.yaml"

# 4. Wait for DB Deployment to be ready
echo "Waiting for database to be ready (rollout status)..."
microk8s kubectl rollout status deployment/db -n world-cup --timeout=90s

# 5. Database Migrations (Run if --migrate or --seed is specified)
if [ "$RUN_MIGRATION" = true ] || [ "$RUN_SEED" = true ]; then
    echo "Checking for existing migration job..."
    microk8s kubectl delete job backend-migration -n world-cup --ignore-not-found

    echo "Running database migration job..."
    microk8s kubectl apply -f "${SCRIPT_DIR}/backend-migration-job.yaml"

    echo "Waiting for database migration job to finish..."
    if microk8s kubectl wait --for=condition=complete --timeout=120s job/backend-migration -n world-cup; then
        echo "Database migrations applied successfully."
    else
        echo "ERROR: Migration job failed or timed out. Check logs using:"
        echo "  microk8s kubectl logs -n world-cup -l app=backend-migration"
        exit 1
    fi
else
    echo "Skipping database migrations (run with --migrate or --seed to run migrations)."
fi

# 6. Optional: Database Seeding
if [ "$RUN_SEED" = true ]; then
    echo "Checking for existing seeding job..."
    microk8s kubectl delete job backend-seed -n world-cup --ignore-not-found

    echo "Running database seeding job..."
    microk8s kubectl apply -f "${SCRIPT_DIR}/backend-seed-job.yaml"

    echo "Waiting for database seeding job to finish..."
    if microk8s kubectl wait --for=condition=complete --timeout=120s job/backend-seed -n world-cup; then
        echo "Database seeded successfully."
    else
        echo "WARNING: Seeding job did not complete successfully in time. Check logs using:"
        echo "  microk8s kubectl logs -n world-cup -l app=backend-seed"
    fi
else
    echo "Skipping database seeding (run with --seed flag to seed database)."
fi

# 7. Apply Backend, Frontend, and Ingress
echo "Deploying backend, frontend, and ingress..."
microk8s kubectl apply -f "${SCRIPT_DIR}/backend.yaml"
microk8s kubectl apply -f "${SCRIPT_DIR}/front.yaml"
microk8s kubectl apply -f "${SCRIPT_DIR}/ingress.yaml"

echo "=== Deployment Completed Successfully ==="
echo "Pods running in 'world-cup' namespace:"
microk8s kubectl get pods -n world-cup

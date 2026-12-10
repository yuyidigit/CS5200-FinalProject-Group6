#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
project=db-group6-513623
secret=group6-phase5-web
gc() { gcloud "$@" --project="$project"; }
sa=$(gc app describe --format='value(serviceAccount)')
sa=${sa:-$project@appspot.gserviceaccount.com}
sa=${sa##*/}
echo "Target: $project / default. Runtime identity: $sa"
gc services enable secretmanager.googleapis.com sqladmin.googleapis.com
if ! gc secrets describe "$secret" >/dev/null 2>&1; then
  python3 -m venv .venv
  .venv/bin/pip install -q 'PyMySQL[rsa]>=1.1.2,<2' 'Werkzeug>=3.1,<4'
  cloud-sql-proxy --address 127.0.0.1 --port 9475 "$project:us-west1:group6-db" &
  proxy=$!
  trap 'kill "$proxy" 2>/dev/null || true' EXIT
  for i in {1..30}; do
    kill -0 "$proxy"
    if (echo >/dev/tcp/127.0.0.1/9475) 2>/dev/null; then break; fi
    sleep 1
  done
  sleep 1
  kill -0 "$proxy"
  .venv/bin/python setup_db.py
  kill "$proxy" || true
  trap - EXIT
else
  echo "Reusing existing Phase 5 credentials."
fi
gc secrets add-iam-policy-binding "$secret" --member="serviceAccount:$sa" --role=roles/secretmanager.secretAccessor --condition=None >/dev/null
version=p5-$(date -u +%Y%m%d%H%M%S)
gc app deploy app.yaml --version="$version" --service-account="$sa" --no-promote --no-stop-previous-version
echo "Test this version only:"
gc app versions browse "$version" --service=default --no-launch-browser

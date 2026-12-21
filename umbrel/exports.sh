# Sourced by umbrelOS before the app starts; derived values are stable across
# restarts and updates, so the database keeps its roles and secrets.
export POSTGRES_PASSWORD="$(derive_entropy "${app_entropy_identifier}-postgres-password")"
export CULVA_API_DB_PASSWORD="$(derive_entropy "${app_entropy_identifier}-api-db-password")"
export CULVA_WORKER_DB_PASSWORD="$(derive_entropy "${app_entropy_identifier}-worker-db-password")"
export CULVA_CONTROL_DB_PASSWORD="$(derive_entropy "${app_entropy_identifier}-control-db-password")"
export CULVA_SAAS_JWS_KID="local-$(derive_entropy "${app_entropy_identifier}-jws-kid" | head -c8)"
export CULVA_SAAS_JWS_SECRET="$(derive_entropy "${app_entropy_identifier}-jws-secret")"
export CULVA_EVIDENCE_JWS_SECRET="$(derive_entropy "${app_entropy_identifier}-evidence-jws-secret")"
export CULVA_EVIDENCE_ED25519_PRIVATE_KEY="$(derive_entropy "${app_entropy_identifier}-evidence-ed25519-key" | head -c64)"
export CULVA_CONTROL_SYNC_SECRET="$(derive_entropy "${app_entropy_identifier}-control-sync-secret")"
export CULVA_GATEWAY_DATA_PLANE_SECRET="$(derive_entropy "${app_entropy_identifier}-gateway-data-plane-secret")"

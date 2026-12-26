#!/usr/bin/env bash
set -euo pipefail

cd -- "$(git rev-parse --show-toplevel)"
engine=$(command -v terraform)
expected=$(awk '$1 == "terraform" { print $2 }' .tool-versions)
[[ $("$engine" version -json | jq -er .terraform_version) == "$expected" ]]
image=floci/floci-az@sha256:8e1a114d6c322691e48880dfb8f52b42b62808d86366b962621f948b0aa637f3 # 0.20.0
scratch=$(mktemp -d)
container=
proxy_pid=
cleanup() {
  if [[ -n "$proxy_pid" ]]; then
    kill "$proxy_pid" 2>/dev/null || true
    wait "$proxy_pid" 2>/dev/null || true
  fi
  if [[ -n "$container" ]]; then
    docker rm -f "$container" >/dev/null 2>&1 || true
  fi
  rm -rf -- "$scratch"
}
trap cleanup EXIT

mkdir -p "$scratch/tree" "$scratch/home"
git ls-files --deduplicate -z | tar --no-recursion --null -T - -cf "$scratch/source.tar"
tar -xf "$scratch/source.tar" -C "$scratch/tree"
cp tests/emulator/provider.tf "$scratch/tree/example.d/emulator_override.tf"
cp tests/emulator/variables.tf "$scratch/tree/example.d/emulator_variables.tf"
container=$(docker run --rm -d -p 127.0.0.1::4577 \
  -e FLOCI_AZ_TLS_ENABLED=true \
  -e FLOCI_AZ_SERVICES_FUNCTIONS_ENABLED=false "$image")
port=$(docker port "$container" 4577/tcp)
[[ "$port" =~ ^127\.0\.0\.1:[0-9]+$ ]]
host="localhost:${port##*:}"
base="https://$host"

# Wait for both the certificate and HTTPS metadata, then verify every cloud endpoint.
for attempt in {1..60}; do
  if curl --noproxy '*' -fsS "http://$host/_floci/tls-cert" -o "$scratch/ca.pem" 2>/dev/null &&
    curl --noproxy '*' --cacert "$scratch/ca.pem" -fsS \
      "$base/metadata/endpoints?api-version=2022-09-01" -o "$scratch/metadata.json" 2>/dev/null; then
    break
  fi
  sleep 1
done
jq -e --arg base "$base" '
  .resourceManager == $base and .authentication.loginEndpoint == ($base + "/") and
  .microsoftGraphResourceId == ($base + "/")
' "$scratch/metadata.json" >/dev/null

# The provider probes a real-shaped vault hostname on port 443. Relay only that
# synthetic hostname to the emulator; no system DNS or trust changes are needed.
python3 "$scratch/tree/tests/emulator/vault_proxy.py" "${port##*:}" \
  example-catalog-kv.vault.azure.net "$scratch/proxy-port" &
proxy_pid=$!
for attempt in {1..20}; do
  [[ -s "$scratch/proxy-port" ]] && break
  sleep 1
done
proxy_port=$(cat "$scratch/proxy-port")
[[ "$proxy_port" =~ ^[0-9]+$ ]]

cd -- "$scratch/tree/example.d"
owner=example-team
run() {
  env -i PATH="$(dirname "$engine"):/usr/bin:/bin" HOME="$scratch/home" \
    TF_IN_AUTOMATION=1 TF_INPUT=0 SSL_CERT_FILE="$scratch/ca.pem" \
    HTTPS_PROXY="http://127.0.0.1:$proxy_port" NO_PROXY="localhost,127.0.0.1" \
    TF_VAR_emulator_metadata_host="$host" \
    TF_VAR_subscription_id=00000000-0000-0000-0000-000000000001 \
    TF_VAR_owner="$owner" \
    TF_VAR_tenant_id=00000000-0000-0000-0000-000000000002 \
    TF_VAR_vault_name=example-catalog-kv "$engine" "$@"
}

# Provider installation needs the system CA; emulator API calls use temporary trust.
env -i PATH="$(dirname "$engine"):/usr/bin:/bin" HOME="$scratch/home" \
  TF_IN_AUTOMATION=1 TF_INPUT=0 "$engine" init -backend=false -lockfile=readonly -no-color
run apply -auto-approve -no-color
run plan -detailed-exitcode -no-color

owner=updated-example-team
run apply -auto-approve -no-color
run show -json | jq -e --arg owner "$owner" '
  [.values.root_module.child_modules[].resources[] |
    select(.type == "azurerm_key_vault") | .values.tags.owner] == [$owner]
' >/dev/null
run plan -detailed-exitcode -no-color
run destroy -auto-approve -no-color
[[ -z $(run state list) ]]

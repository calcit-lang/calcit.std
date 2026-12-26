#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

mkdir -p components

sha256_file() {
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  else
    sha256sum "$1" | awk '{print $1}'
  fi
}

build_component() {
  local manifest="$1"
  local core_wasm="$2"
  local out_wasm="$3"

  cargo build \
    --manifest-path "$manifest" \
    --locked \
    --target wasm32-unknown-unknown \
    --release

  wasm-tools component new "$core_wasm" -o "$out_wasm"
  wasm-tools validate --features all "$out_wasm"

  local sha
  sha="$(sha256_file "$out_wasm")"
  echo "Built $out_wasm ($(wc -c < "$out_wasm" | tr -d ' ') bytes)"
  echo "sha256: $sha"
}

build_component \
  wasi-component/Cargo.toml \
  wasi-component/target/wasm32-unknown-unknown/release/calcit_std_hash_wasi_component.wasm \
  components/calcit-std-hash.wasm

build_component \
  wasi-date-component/Cargo.toml \
  wasi-date-component/target/wasm32-unknown-unknown/release/calcit_std_date_wasi_component.wasm \
  components/calcit-std-date.wasm

build_component \
  wasi-compress-component/Cargo.toml \
  wasi-compress-component/target/wasm32-unknown-unknown/release/calcit_std_compress_wasi_component.wasm \
  components/calcit-std-compress.wasm

build_component \
  wasi-crypto-component/Cargo.toml \
  wasi-crypto-component/target/wasm32-unknown-unknown/release/calcit_std_crypto_wasi_component.wasm \
  components/calcit-std-crypto.wasm

#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

COMPONENT="$ROOT_DIR/components/calcit-std-hash.wasm"
if [[ ! -f "$COMPONENT" ]]; then
  echo "error: missing prebuilt component at $COMPONENT" >&2
  exit 1
fi

echo "==> 1. Verify caps manifest and component SHA-256"
caps verify

EXPECTED_SHA="$(awk '/:sha256 / { gsub(/^\|/, "", $2); print $2; exit }' deps.cirru)"
if command -v shasum >/dev/null 2>&1; then
  ACTUAL_SHA="$(shasum -a 256 "$COMPONENT" | awk '{print $1}')"
else
  ACTUAL_SHA="$(sha256sum "$COMPONENT" | awk '{print $1}')"
fi
if [[ -z "$EXPECTED_SHA" || "$ACTUAL_SHA" != "$EXPECTED_SHA" ]]; then
  echo "error: component SHA-256 mismatch (expected=$EXPECTED_SHA, actual=$ACTUAL_SHA)" >&2
  exit 1
fi
echo "SHA-256 verified: $ACTUAL_SHA"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cat <<EOF > "$TMP_DIR/calcit.cirru"
{} (:about "|wasi dual-backend regression") (:package |std-hash-wit-smoke)
  :entries $ {}
    :default $ {} (:init-fn |std-hash-wit-smoke.main/main!) (:reload-fn |std-hash-wit-smoke.main/reload!) (:version |0.1.0) (:mode :native)
      :modules $ [] |$ROOT_DIR/calcit.cirru
  :files $ {}
    |std-hash-wit-smoke.main $ %{} :FileEntry
      :defs $ {}
        |main! $ %{} :CodeEntry (:doc |) (:examples $ [])
          :code $ quote
            defn main! ()
              assert= |d41d8cd98f00b204e9800998ecf8427e (md5 |)
              assert= |5d41402abc4b2a76b9719d911017c592 (md5 |hello)
              assert= |7eca689f0d3389d9dea66ae112e5cfd7 (md5 |你好)
              assert= |d41d8cd98f00b204e9800998ecf8427e (md5-bytes (&buffer))
              assert= |5d41402abc4b2a76b9719d911017c592 (md5-bytes (&buffer 104 101 108 108 111))
              assert= |7eca689f0d3389d9dea66ae112e5cfd7 (md5-bytes (&buffer 228 189 160 229 165 189))
              assert= |35913419231430075897c28e5e159b65 (md5-bytes (&buffer 0 255 128 127))
              assert= |e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 (sha256 |)
              assert= |2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824 (sha256 |hello)
              assert= |670d9743542cae3ea7ebe36af56bd53648b0a1126162e78d81a32934a711302e (sha256 |你好)
              assert= |e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 (sha256-bytes (&buffer))
              assert= |2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824 (sha256-bytes (&buffer 104 101 108 108 111))
              assert= |670d9743542cae3ea7ebe36af56bd53648b0a1126162e78d81a32934a711302e (sha256-bytes (&buffer 228 189 160 229 165 189))
              assert= |049426b578cc61154a0dffb6e0fe305e12ac496d6e36e0d833d55fffc363fa51 (sha256-bytes (&buffer 0 255 128 127))
              println |wasi-wit-regression-passed!
          :schema $ quote $ Fn (-> Unit) (:features :io)
        |reload! $ %{} :CodeEntry (:doc |) (:examples $ [])
          :code $ quote
            defn reload! () &unit
          :schema $ quote $ Fn (-> Unit)
      :ns $ %{} :NsEntry (:doc |)
        :code $ quote
          ns std-hash-wit-smoke.main
            :require
              calcit.std.hash.wit :refer $ md5 md5-bytes sha256 sha256-bytes
EOF

echo "==> 2. Compose WASI 0.3 component via calcit wasi"
calcit "$TMP_DIR/calcit.cirru" wasi \
  -o "$TMP_DIR/program.wasm" \
  --compose "calcit:std-hash/ops@0.1.0=$COMPONENT"

if command -v wasmtime >/dev/null 2>&1; then
  echo "==> 3. Execute composed WASI 0.3 component in wasmtime"
  wasmtime run \
    -S p3 \
    -W component-model-more-async-builtins=y \
    -W component-model-async-stackful=y \
    "$TMP_DIR/program.wasm"
else
  echo "==> 3. Skip wasmtime execution (wasmtime not installed)"
fi

HOST_DYLIB="${CALCIT_WASI_HOST_DYLIB:-}"
if [[ -z "$HOST_DYLIB" ]]; then
  for candidate in \
    "$ROOT_DIR/.calcit/modules/calcit_wasmtime/dylibs/libcalcit_wasmtime.dylib" \
    "$ROOT_DIR/.calcit/modules/calcit_wasmtime/dylibs/libcalcit_wasmtime.so" \
    "$HOME/.config/calcit/modules/calcit_wasmtime/dylibs/libcalcit_wasmtime.dylib" \
    "$HOME/.config/calcit/modules/calcit_wasmtime/dylibs/libcalcit_wasmtime.so"; do
    if [[ -f "$candidate" ]]; then
      HOST_DYLIB="$candidate"
      break
    fi
  done
fi

if [[ -n "$HOST_DYLIB" && -f "$HOST_DYLIB" ]]; then
  echo "==> 4. Execute Native calcit_wasmtime auto-bridge regression ($HOST_DYLIB)"
  CALCIT_WASI_HOST_DYLIB="$HOST_DYLIB" calcit eval --dep "$ROOT_DIR/calcit.cirru" '
ns eval.wit-regression
  :require
    calcit.std.hash.wit :refer $ md5 md5-bytes sha256 sha256-bytes
do
  assert= |d41d8cd98f00b204e9800998ecf8427e (md5 |)
  assert= |5d41402abc4b2a76b9719d911017c592 (md5 |hello)
  assert= |7eca689f0d3389d9dea66ae112e5cfd7 (md5 |你好)
  assert= |d41d8cd98f00b204e9800998ecf8427e (md5-bytes (&buffer))
  assert= |5d41402abc4b2a76b9719d911017c592 (md5-bytes (&buffer 104 101 108 108 111))
  assert= |7eca689f0d3389d9dea66ae112e5cfd7 (md5-bytes (&buffer 228 189 160 229 165 189))
  assert= |35913419231430075897c28e5e159b65 (md5-bytes (&buffer 0 255 128 127))
  assert= |e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 (sha256 |)
  assert= |2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824 (sha256 |hello)
  assert= |670d9743542cae3ea7ebe36af56bd53648b0a1126162e78d81a32934a711302e (sha256 |你好)
  assert= |e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 (sha256-bytes (&buffer))
  assert= |2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824 (sha256-bytes (&buffer 104 101 108 108 111))
  assert= |670d9743542cae3ea7ebe36af56bd53648b0a1126162e78d81a32934a711302e (sha256-bytes (&buffer 228 189 160 229 165 189))
  assert= |049426b578cc61154a0dffb6e0fe305e12ac496d6e36e0d833d55fffc363fa51 (sha256-bytes (&buffer 0 255 128 127))
  println |native-wit-regression-passed!
'
else
  echo "==> 4. Skip Native calcit_wasmtime bridge (set CALCIT_WASI_HOST_DYLIB=/path/to/libcalcit_wasmtime.{dylib,so} to enable)"
fi

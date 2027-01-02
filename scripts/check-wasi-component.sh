#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

CALCIT_BIN="${CALCIT_BIN:-calcit}"
CALCIT_RAW_VERSION="$("$CALCIT_BIN" -v | head -n 1 | tr -d '[:space:]')"
CALCIT_BASE_VERSION="${CALCIT_RAW_VERSION#v}"
CALCIT_BASE_VERSION="${CALCIT_BASE_VERSION%%-*}"

version_at_least() {
  local actual="$1"
  local required="$2"
  awk -v a="$actual" -v r="$required" '
    BEGIN {
      na = split(a, pa, ".")
      nr = split(r, pr, ".")
      max_n = (na > nr) ? na : nr
      for (i = 1; i <= max_n; i++) {
        va = (i <= na) ? pa[i] + 0 : 0
        vr = (i <= nr) ? pr[i] + 0 : 0
        if (va > vr) exit 0
        if (va < vr) exit 1
      }
      exit 0
    }
  '
}

HASH_COMPONENT="$ROOT_DIR/components/calcit-std-hash.wasm"
DATE_COMPONENT="$ROOT_DIR/components/calcit-std-date.wasm"
COMPRESS_COMPONENT="$ROOT_DIR/components/calcit-std-compress.wasm"
CRYPTO_COMPONENT="$ROOT_DIR/components/calcit-std-crypto.wasm"

for comp in "$HASH_COMPONENT" "$DATE_COMPONENT" "$COMPRESS_COMPONENT" "$CRYPTO_COMPONENT"; do
  if [[ ! -f "$comp" ]]; then
    echo "error: missing prebuilt component at $comp" >&2
    exit 1
  fi
done

sha256_file() {
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  else
    sha256sum "$1" | awk '{print $1}'
  fi
}

verify_component_sha() {
  local rel_path="$1"
  local full_path="$2"
  local expected_sha
  expected_sha="$(
    awk -v target="|$rel_path" '
      index($0, "(:component " target ")") > 0 || ($1 == ":component" && $2 == target) { found = 1; next }
      found && $1 == ":sha256" { gsub(/^\|/, "", $2); print $2; exit }
    ' deps.cirru
  )"
  local actual_sha
  actual_sha="$(sha256_file "$full_path")"
  if [[ -z "$expected_sha" || "$actual_sha" != "$expected_sha" ]]; then
    echo "error: component SHA-256 mismatch for $rel_path (expected=$expected_sha, actual=$actual_sha)" >&2
    exit 1
  fi
  echo "SHA-256 verified ($rel_path): $actual_sha"
}

echo "==> 1. Verify caps manifest and component SHA-256 digests (calcit $CALCIT_RAW_VERSION)"
caps verify
verify_component_sha "components/calcit-std-hash.wasm" "$HASH_COMPONENT"
verify_component_sha "components/calcit-std-date.wasm" "$DATE_COMPONENT"
verify_component_sha "components/calcit-std-compress.wasm" "$COMPRESS_COMPONENT"
verify_component_sha "components/calcit-std-crypto.wasm" "$CRYPTO_COMPONENT"

if command -v wasm-tools >/dev/null 2>&1; then
  CRYPTO_WIT_SUMMARY="$(wasm-tools component wit "$CRYPTO_COMPONENT")"
  if [[ "$CRYPTO_WIT_SUMMARY" == *"import "* ]]; then
    echo "error: calcit-std-crypto.wasm must be zero-import, found imports:" >&2
    echo "$CRYPTO_WIT_SUMMARY" >&2
    exit 1
  fi
  if [[ "$CRYPTO_WIT_SUMMARY" != *"export calcit:std-crypto/ops@0.1.0;"* ]]; then
    echo "error: calcit-std-crypto.wasm missing expected export calcit:std-crypto/ops@0.1.0" >&2
    echo "$CRYPTO_WIT_SUMMARY" >&2
    exit 1
  fi
  echo "Zero-import WIT boundary verified for components/calcit-std-crypto.wasm"
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cat <<EOF > "$TMP_DIR/calcit.cirru"
{} (:about "|wasi dual-backend regression") (:package |std-wit-smoke)
  :entries $ {}
    :default $ {} (:init-fn |std-wit-smoke.main/main!) (:reload-fn |std-wit-smoke.main/reload!) (:version |0.1.0) (:mode :native)
      :modules $ [] |$ROOT_DIR/calcit.cirru
  :files $ {}
    |std-wit-smoke.main $ %{} :FileEntry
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
              let
                  ts $ assert-type 1700000000123 Int64
                  neg-ts $ assert-type -500 Int64
                  plus8 $ assert-type 480 Int32
                  minus5 $ assert-type -300 Int32
                  bad-offset $ assert-type 1440 Int32
                  bad-neg-offset $ assert-type -1440 Int32
                assert= (Result :ok |2023-11-14T22:13:20.123Z) (to-rfc3339-utc ts)
                assert= (Result :ok "|2023-11-14 22:13:20.123 +0000") (format-utc ts "|%Y-%m-%d %H:%M:%S%.3f %z")
                assert= (Result :ok "|2023-11-15 06:13:20.123 +08:00") (format-offset ts plus8 "|%Y-%m-%d %H:%M:%S%.3f %:z")
                assert= (Result :ok "|2023-11-14 17:13:20 -05:00") (format-offset ts minus5 "|%Y-%m-%d %H:%M:%S %:z")
                assert= (Result :ok |1969-12-31T23:59:59.500Z) (to-rfc3339-utc neg-ts)
                match (number->int64 1700000000123)
                  (:ok converted-ts) (assert= (Result :ok |2023-11-14T22:13:20.123Z) (to-rfc3339-utc converted-ts))
                  (:err err) (raise $ str "|unexpected number->int64 error: " err)
                match (parse-rfc3339-ms |2023-11-14T22:13:20.123Z)
                  (:ok parsed-utc)
                    do
                      assert= ts parsed-utc
                      assert= (Result :ok |2023-11-14T22:13:20.123Z) (to-rfc3339-utc parsed-utc)
                  (:err err) (raise $ str "|unexpected parse-rfc3339-ms UTC error: " err)
                match (parse-rfc3339-ms |2023-11-15T06:13:20.123+08:00)
                  (:ok parsed-plus8) (assert= ts parsed-plus8)
                  (:err err) (raise $ str "|unexpected parse-rfc3339-ms +08:00 error: " err)
                match (utc-parts ts)
                  (:ok parts)
                    do
                      assert= (DateParts :year (assert-type 2023 Int32) :month (assert-type 11 UInt32) :day (assert-type 14 UInt32) :hour (assert-type 22 UInt32) :minute (assert-type 13 UInt32) :second (assert-type 20 UInt32) :millisecond (assert-type 123 UInt32) :weekday-mon0 (assert-type 1 UInt32)) parts
                      assert= (assert-type 2023 Int32) (:year parts)
                      assert= (assert-type 11 UInt32) (:month parts)
                      assert= (assert-type 14 UInt32) (:day parts)
                      assert= (assert-type 22 UInt32) (:hour parts)
                      assert= (assert-type 13 UInt32) (:minute parts)
                      assert= (assert-type 20 UInt32) (:second parts)
                      assert= (assert-type 123 UInt32) (:millisecond parts)
                      assert= (assert-type 1 UInt32) (:weekday-mon0 parts)
                  (:err err) (raise $ str "|unexpected utc-parts error: " err)
                match (offset-parts ts plus8)
                  (:ok parts8)
                    do
                      assert= (assert-type 2023 Int32) (:year parts8)
                      assert= (assert-type 11 UInt32) (:month parts8)
                      assert= (assert-type 15 UInt32) (:day parts8)
                      assert= (assert-type 6 UInt32) (:hour parts8)
                      assert= (assert-type 13 UInt32) (:minute parts8)
                      assert= (assert-type 20 UInt32) (:second parts8)
                      assert= (assert-type 123 UInt32) (:millisecond parts8)
                      assert= (assert-type 2 UInt32) (:weekday-mon0 parts8)
                  (:err err) (raise $ str "|unexpected offset-parts error: " err)
                match (parse-rfc3339-ms |not-an-rfc3339-date)
                  (:ok v) (raise $ str "|expected invalid RFC 3339 to return :err, got: " v)
                  (:err err) (assert= true (> (count err) 0))
                match (format-offset ts bad-offset |%Y-%m-%d)
                  (:ok v) (raise $ str "|expected offset 1440 to return :err, got: " v)
                  (:err err) (assert= true (> (count err) 0))
                match (offset-parts ts bad-neg-offset)
                  (:ok v) (raise $ str "|expected offset -1440 to return :err, got: " v)
                  (:err err) (assert= true (> (count err) 0))
                match (format-utc ts |%Q)
                  (:ok v) (raise $ str "|expected invalid strftime %Q to return :err, got: " v)
                  (:err err) (assert= true (> (count err) 0))
              let
                  raw-buf $ &buffer 0 255 128 127 1 2 3 104 101 108 108 111
                  empty-buf $ &buffer
                  utf8-hello-bytes $ &buffer 104 101 108 108 111 32 228 189 160 229 165 189
                  zero-limit $ assert-type 0 UInt32
                  small-limit $ assert-type 8 UInt32
                  ok-limit $ assert-type 64 UInt32
                  gz-bin $ gzip-compress raw-buf
                  gz-empty $ gzip-compress empty-buf
                  deflate-bin $ deflate-compress raw-buf
                  deflate-empty $ deflate-compress empty-buf
                  gz-text $ gzip-compress-text "|hello 你好"
                  bomb-gz $ gzip-compress-text "|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"
                  bomb-deflate $ deflate-compress (&buffer 65 65 65 65 65 65 65 65 65 65 65 65 65 65 65 65)
                  bad-utf8-gz $ gzip-compress (&buffer 255 254 253)
                assert= (Result :ok raw-buf) (gzip-decompress gz-bin ok-limit)
                assert= (Result :ok empty-buf) (gzip-decompress gz-empty zero-limit)
                assert= (Result :ok raw-buf) (deflate-decompress deflate-bin ok-limit)
                assert= (Result :ok empty-buf) (deflate-decompress deflate-empty zero-limit)
                assert= (Result :ok "|hello 你好") (gzip-decompress-text gz-text ok-limit)
                assert= (Result :ok utf8-hello-bytes) (gzip-decompress gz-text ok-limit)
                match (gzip-decompress (&buffer 31 139 8 0 255) ok-limit)
                  (:ok v) (raise $ str "|expected corrupt gzip to return :err, got: " v)
                  (:err err) (assert= true (> (count err) 0))
                match (deflate-decompress (&buffer 255 255 255) ok-limit)
                  (:ok v) (raise $ str "|expected corrupt deflate to return :err, got: " v)
                  (:err err) (assert= true (> (count err) 0))
                match (gzip-decompress-text bad-utf8-gz ok-limit)
                  (:ok v) (raise $ str "|expected invalid UTF-8 gzip payload to return :err, got: " v)
                  (:err err) (assert= true (.includes? err |UTF-8))
                match (gzip-decompress bomb-gz small-limit)
                  (:ok v) (raise $ str "|expected gzip max-bytes overflow to return :err, got: " v)
                  (:err err) (assert= true (.includes? err "|exceeds max-bytes limit"))
                match (deflate-decompress bomb-deflate small-limit)
                  (:ok v) (raise $ str "|expected deflate max-bytes overflow to return :err, got: " v)
                  (:err err) (assert= true (.includes? err "|exceeds max-bytes limit"))
                match (gzip-decompress-text bomb-gz small-limit)
                  (:ok v) (raise $ str "|expected gzip-decompress-text max-bytes overflow to return :err, got: " v)
                  (:err err) (assert= true (.includes? err "|exceeds max-bytes limit"))
              let
                  salt16 $ .to-utf8-bytes |0123456789abcdef
                  short-salt $ .to-utf8-bytes |short7!
                  pbkdf2-expected $ &buffer 174 77 12 149 175 107 70 211 45 10 223 249 40 240 109 208 42 48 63 142 243 194 81 223 214 226 216 90 149 71 76 67
                  hmac-expected $ &buffer 91 220 193 70 191 96 117 78 106 4 36 38 8 149 117 199 90 0 63 8 157 39 57 131 157 236 88 185 100 236 56 67
                  hmac-bad $ &buffer 91 220 193 70 191 96 117 78 106 4 36 38 8 149 117 199 90 0 63 8 157 39 57 131 157 236 88 185 100 236 56 66
                  ed-seed $ &buffer 157 97 177 157 239 253 90 96 186 132 74 244 146 236 44 196 68 73 197 105 123 50 105 25 112 59 172 3 28 174 127 96
                  ed-expected-pk $ &buffer 215 90 152 1 130 177 10 183 213 75 254 211 201 100 7 58 14 225 114 243 218 166 35 37 175 2 26 104 247 7 81 26
                  ed-msg $ .to-utf8-bytes "|calcit signed payload"
                  ed-tampered-msg $ .to-utf8-bytes "|tampered payload"
                  aead-key $ .to-utf8-bytes |0123456789abcdef0123456789abcdef
                  aead-nonce $ .to-utf8-bytes |unique-nonce
                  aead-aad $ .to-utf8-bytes |tenant:calcit
                  aead-wrong-aad $ .to-utf8-bytes |tenant:other
                  aead-plain $ .to-utf8-bytes "|confidential message 你好"
                match (argon2id-hash-text "|correct horse battery staple" salt16)
                  (:ok phc)
                    do
                      assert= true (.starts-with? phc "|\$argon2id\$v=19\$m=19456,t=2,p=1\$")
                      assert= (Result :ok true) (argon2id-verify-text "|correct horse battery staple" phc)
                      assert= (Result :ok false) (argon2id-verify-text "|wrong password" phc)
                      assert= (Result :ok true) (argon2id-verify (.to-utf8-bytes "|correct horse battery staple") phc)
                      assert= (Result :ok false) (argon2id-verify (.to-utf8-bytes "|wrong password") phc)
                  (:err err) (raise $ str "|unexpected argon2id-hash-text error: " err)
                match (argon2id-hash (.to-utf8-bytes |pw) short-salt)
                  (:ok v) (raise $ str "|expected short argon2id salt to return :err, got: " v)
                  (:err err) (assert= true (> (count err) 0))
                match (argon2id-verify-text |pw |not-a-phc-string)
                  (:ok v) (raise $ str "|expected malformed PHC string to return :err, got: " v)
                  (:err err) (assert= true (> (count err) 0))
                assert= (Result :ok pbkdf2-expected) (pbkdf2-hmac-sha256 (.to-utf8-bytes |password) (.to-utf8-bytes |salt) (assert-type 2 UInt32) (assert-type 32 UInt32))
                match (pbkdf2-hmac-sha256 (.to-utf8-bytes |password) (.to-utf8-bytes |salt) (assert-type 0 UInt32) (assert-type 32 UInt32))
                  (:ok _) (raise "|expected pbkdf2 iterations=0 to return :err")
                  (:err err) (assert= true (> (count err) 0))
                assert= hmac-expected (hmac-sha256 (.to-utf8-bytes |Jefe) (.to-utf8-bytes "|what do ya want for nothing?"))
                assert= hmac-expected (hmac-sha256-text |Jefe "|what do ya want for nothing?")
                assert= true (hmac-sha256-verify (.to-utf8-bytes |Jefe) (.to-utf8-bytes "|what do ya want for nothing?") hmac-expected)
                assert= false (hmac-sha256-verify (.to-utf8-bytes |Jefe) (.to-utf8-bytes "|what do ya want for nothing?") hmac-bad)
                assert= true (hmac-sha256-verify-text |Jefe "|what do ya want for nothing?" hmac-expected)
                assert= false (hmac-sha256-verify-text |Jefe "|what do ya want for nothing?" hmac-bad)
                assert= true (constant-time-eq (&buffer 1 2 3 4) (&buffer 1 2 3 4))
                assert= false (constant-time-eq (&buffer 1 2 3 4) (&buffer 1 2 3 5))
                assert= false (constant-time-eq (&buffer 1 2 3 4) (&buffer 1 2 3))
                assert= true (constant-time-eq-text |secret-token |secret-token)
                assert= false (constant-time-eq-text |secret-token |secret-tokeN)
                assert= false (constant-time-eq-text |secret-token |secret)
                assert= (Result :ok ed-expected-pk) (ed25519-public-key ed-seed)
                match (ed25519-sign ed-seed ed-msg)
                  (:ok sig)
                    do
                      assert= (Result :ok true) (ed25519-verify ed-expected-pk ed-msg sig)
                      assert= (Result :ok false) (ed25519-verify ed-expected-pk ed-tampered-msg sig)
                  (:err err) (raise $ str "|unexpected ed25519-sign error: " err)
                match (ed25519-public-key (&buffer 1 2 3))
                  (:ok _) (raise "|expected invalid ed25519 seed length to return :err")
                  (:err err) (assert= true (> (count err) 0))
                match (chacha20-poly1305-seal aead-key aead-nonce aead-aad aead-plain)
                  (:ok sealed)
                    do
                      assert= (Result :ok aead-plain) (chacha20-poly1305-open aead-key aead-nonce aead-aad sealed)
                      match (chacha20-poly1305-open aead-key aead-nonce aead-wrong-aad sealed)
                        (:ok _) (raise "|expected tampered AAD to return :err")
                        (:err err) (assert= true (> (count err) 0))
                      match (chacha20-poly1305-open aead-key aead-nonce aead-aad aead-key)
                        (:ok _) (raise "|expected tampered ciphertext to return :err")
                        (:err err) (assert= true (> (count err) 0))
                  (:err err) (raise $ str "|unexpected chacha20-poly1305-seal error: " err)
              println |wasi-wit-regression-passed!
          :schema $ quote $ Fn (-> Unit) (:features :io)
        |reload! $ %{} :CodeEntry (:doc |) (:examples $ [])
          :code $ quote
            defn reload! () &unit
          :schema $ quote $ Fn (-> Unit)
      :ns $ %{} :NsEntry (:doc |)
        :code $ quote
          ns std-wit-smoke.main
            :require
              calcit.std.hash.wit :refer $ md5 md5-bytes sha256 sha256-bytes
              calcit.std.date.wit :refer $ DateParts format-utc format-offset to-rfc3339-utc parse-rfc3339-ms utc-parts offset-parts
              calcit.std.compress.wit :refer $ gzip-compress gzip-decompress deflate-compress deflate-decompress gzip-compress-text gzip-decompress-text
              calcit.std.crypto.wit :refer $ argon2id-hash argon2id-hash-text argon2id-verify argon2id-verify-text pbkdf2-hmac-sha256 hmac-sha256 hmac-sha256-text hmac-sha256-verify hmac-sha256-verify-text constant-time-eq constant-time-eq-text ed25519-public-key ed25519-sign ed25519-verify chacha20-poly1305-seal chacha20-poly1305-open
EOF

echo "==> 2. Compose WASI 0.3 component via calcit wasi (hash + date + compress + crypto WIT components)"
"$CALCIT_BIN" "$TMP_DIR/calcit.cirru" wasi \
  -o "$TMP_DIR/program.wasm" \
  --compose "calcit:std-hash/ops@0.1.0=$HASH_COMPONENT" \
  --compose "calcit:std-date/ops@0.1.0=$DATE_COMPONENT" \
  --compose "calcit:std-compress/ops@0.1.0=$COMPRESS_COMPONENT" \
  --compose "calcit:std-crypto/ops@0.1.0=$CRYPTO_COMPONENT"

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

cat <<EOF > "$TMP_DIR/http-smoke.cirru"
{} (:about "|wasi http 0.2 crypto composition regression") (:package |std-http-smoke)
  :entries $ {}
    :default $ {} (:init-fn |std-http-smoke.main/handle-request) (:reload-fn |std-http-smoke.main/reload!) (:version |0.1.0) (:mode :native)
      :modules $ [] |$ROOT_DIR/calcit.cirru
  :files $ {}
    |std-http-smoke.main $ %{} :FileEntry
      :defs $ {}
        |handle-request $ %{} :CodeEntry (:doc |) (:examples $ [])
          :code $ quote
            defn handle-request (req)
              let
                  mac $ hmac-sha256-text |http-secret (:path req)
                  verified? $ and (hmac-sha256-verify-text |http-secret (:path req) mac) (constant-time-eq-text (:path req) (:path req))
                if verified?
                  Result :ok $ HttpResponse :status 200 :headers ([]) :body (HttpBody :bytes mac)
                  Result :ok $ HttpResponse :status 401 :headers ([]) :body (HttpBody :text |unauthorized)
          :schema $ quote $ Fn HttpRequest (-> (Result HttpResponse String))
        |reload! $ %{} :CodeEntry (:doc |) (:examples $ [])
          :code $ quote
            defn reload! () &unit
          :schema $ quote $ Fn (-> Unit)
      :ns $ %{} :NsEntry (:doc |)
        :code $ quote
          ns std-http-smoke.main
            :require
              calcit.std.crypto.wit :refer $ hmac-sha256-text hmac-sha256-verify-text constant-time-eq-text
EOF

echo "==> 4. Compose WASI 0.2 HTTP component via calcit wasi --world http (calcit.std.crypto.wit)"
"$CALCIT_BIN" "$TMP_DIR/http-smoke.cirru" wasi \
  --world http \
  -o "$TMP_DIR/http-program.wasm" \
  --compose "calcit:std-crypto/ops@0.1.0=$CRYPTO_COMPONENT"

if command -v wasm-tools >/dev/null 2>&1; then
  wasm-tools validate --features all "$TMP_DIR/http-program.wasm"
  HTTP_WIT_SUMMARY="$(wasm-tools component wit "$TMP_DIR/http-program.wasm")"
  if [[ "$HTTP_WIT_SUMMARY" != *"export wasi:http/incoming-handler@0.2.12;"* ]]; then
    echo "error: composed WASI HTTP component missing export wasi:http/incoming-handler@0.2.12" >&2
    echo "$HTTP_WIT_SUMMARY" >&2
    exit 1
  fi
  if [[ "$HTTP_WIT_SUMMARY" == *"import calcit:std-crypto/ops@0.1.0;"* ]]; then
    echo "error: composed WASI HTTP component left calcit:std-crypto/ops@0.1.0 unsatisfied" >&2
    echo "$HTTP_WIT_SUMMARY" >&2
    exit 1
  fi
  echo "Validated composed WASI 0.2 HTTP component (wasi:http/incoming-handler@0.2.12)"
fi

HOST_DYLIB="${CALCIT_WASI_HOST_DYLIB:-}"
if [[ -z "$HOST_DYLIB" ]]; then
  for candidate in \
    "$ROOT_DIR/.calcit/modules/calcit_wasmtime/dylibs/libcalcit_wasmtime.dylib" \
    "$ROOT_DIR/.calcit/modules/calcit_wasmtime/dylibs/libcalcit_wasmtime.so" \
    "$ROOT_DIR/../calcit_wasmtime/dylibs/libcalcit_wasmtime.dylib" \
    "$ROOT_DIR/../calcit_wasmtime/dylibs/libcalcit_wasmtime.so" \
    "$HOME/.config/calcit/modules/calcit_wasmtime/dylibs/libcalcit_wasmtime.dylib" \
    "$HOME/.config/calcit/modules/calcit_wasmtime/dylibs/libcalcit_wasmtime.so"; do
    if [[ -f "$candidate" ]]; then
      HOST_DYLIB="$candidate"
      break
    fi
  done
fi

if [[ -n "$HOST_DYLIB" && -f "$HOST_DYLIB" ]]; then
  RUN_STRICT_NOMINAL_DATE_PARTS=0
  if version_at_least "$CALCIT_BASE_VERSION" "0.80.5"; then
    RUN_STRICT_NOMINAL_DATE_PARTS=1
  elif [[ "${CALCIT_FORCE_NOMINAL_WIT:-0}" == "1" ]]; then
    RUN_STRICT_NOMINAL_DATE_PARTS=1
  else
    # Local pre-0.80.5 builds of calcit/main (#3820) may still report 0.80.4 in `calcit -v`;
    # probe once so #3820 builds run strict nominal DateParts checks immediately while released 0.80.4 stays green.
    PROBE_OUT="$(
      CALCIT_WASI_HOST_DYLIB="$HOST_DYLIB" "$CALCIT_BIN" eval --dep "$ROOT_DIR/calcit.cirru" '
ns eval.wit-nominal-probe
  :require
    calcit.std.date.wit :refer $ utc-parts
match (utc-parts (assert-type 1700000000123 Int64))
  (:ok parts) (println $ str parts)
  (:err err) (raise err)
' 2>/dev/null || true
    )"
    if [[ "$PROBE_OUT" == *"(%{} 'DateParts"* ]]; then
      RUN_STRICT_NOMINAL_DATE_PARTS=1
    fi
  fi

  if [[ "$RUN_STRICT_NOMINAL_DATE_PARTS" == "1" ]]; then
    echo "==> 5. Execute Native calcit_wasmtime auto-bridge regression with strict nominal DateParts check ($HOST_DYLIB)"
    DATE_PARTS_IMPORT="calcit.std.date.wit :refer \$ DateParts format-utc format-offset to-rfc3339-utc parse-rfc3339-ms utc-parts offset-parts"
    DATE_PARTS_ASSERTIONS='    match (utc-parts ts)
      (:ok parts)
        do
          assert= (DateParts :year (assert-type 2023 Int32) :month (assert-type 11 UInt32) :day (assert-type 14 UInt32) :hour (assert-type 22 UInt32) :minute (assert-type 13 UInt32) :second (assert-type 20 UInt32) :millisecond (assert-type 123 UInt32) :weekday-mon0 (assert-type 1 UInt32)) parts
          assert= (assert-type 2023 Int32) (:year parts)
          assert= (assert-type 11 UInt32) (:month parts)
          assert= (assert-type 14 UInt32) (:day parts)
          assert= (assert-type 22 UInt32) (:hour parts)
          assert= (assert-type 13 UInt32) (:minute parts)
          assert= (assert-type 20 UInt32) (:second parts)
          assert= (assert-type 123 UInt32) (:millisecond parts)
          assert= (assert-type 1 UInt32) (:weekday-mon0 parts)
      (:err err) (raise $ str "|unexpected utc-parts error: " err)
    match (offset-parts ts plus8)
      (:ok parts8)
        do
          assert= (DateParts :year (assert-type 2023 Int32) :month (assert-type 11 UInt32) :day (assert-type 15 UInt32) :hour (assert-type 6 UInt32) :minute (assert-type 13 UInt32) :second (assert-type 20 UInt32) :millisecond (assert-type 123 UInt32) :weekday-mon0 (assert-type 2 UInt32)) parts8
          assert= (assert-type 2023 Int32) (:year parts8)
          assert= (assert-type 11 UInt32) (:month parts8)
          assert= (assert-type 15 UInt32) (:day parts8)
          assert= (assert-type 6 UInt32) (:hour parts8)
          assert= (assert-type 13 UInt32) (:minute parts8)
          assert= (assert-type 20 UInt32) (:second parts8)
          assert= (assert-type 123 UInt32) (:millisecond parts8)
          assert= (assert-type 2 UInt32) (:weekday-mon0 parts8)
      (:err err) (raise $ str "|unexpected offset-parts error: " err)'
  else
    echo "==> 5. Execute Native calcit_wasmtime auto-bridge regression in 0.80.4 compat mode ($HOST_DYLIB; strict nominal DateParts enforces on >= 0.80.5)"
    DATE_PARTS_IMPORT="calcit.std.date.wit :refer \$ format-utc format-offset to-rfc3339-utc parse-rfc3339-ms utc-parts offset-parts"
    DATE_PARTS_ASSERTIONS='    match (utc-parts ts)
      (:ok parts)
        let
            rendered $ str parts
          assert= true (.includes? rendered "|(:year 2023)")
          assert= true (.includes? rendered "|(:month 11)")
          assert= true (.includes? rendered "|(:day 14)")
          assert= true (.includes? rendered "|(:hour 22)")
          assert= true (.includes? rendered "|(:minute 13)")
          assert= true (.includes? rendered "|(:second 20)")
          assert= true (.includes? rendered "|(:millisecond 123)")
          assert= true (.includes? rendered "|(:weekday-mon0 1)")
      (:err err) (raise $ str "|unexpected utc-parts error: " err)
    match (offset-parts ts plus8)
      (:ok parts8)
        let
            rendered8 $ str parts8
          assert= true (.includes? rendered8 "|(:year 2023)")
          assert= true (.includes? rendered8 "|(:month 11)")
          assert= true (.includes? rendered8 "|(:day 15)")
          assert= true (.includes? rendered8 "|(:hour 6)")
          assert= true (.includes? rendered8 "|(:minute 13)")
          assert= true (.includes? rendered8 "|(:second 20)")
          assert= true (.includes? rendered8 "|(:millisecond 123)")
          assert= true (.includes? rendered8 "|(:weekday-mon0 2)")
      (:err err) (raise $ str "|unexpected offset-parts error: " err)'
  fi

  CALCIT_WASI_HOST_DYLIB="$HOST_DYLIB" "$CALCIT_BIN" eval --dep "$ROOT_DIR/calcit.cirru" "
ns eval.wit-regression
  :require
    calcit.std.hash.wit :refer \$ md5 md5-bytes sha256 sha256-bytes
    $DATE_PARTS_IMPORT
    calcit.std.compress.wit :refer \$ gzip-compress gzip-decompress deflate-compress deflate-decompress gzip-compress-text gzip-decompress-text
    calcit.std.crypto.wit :refer \$ argon2id-hash argon2id-hash-text argon2id-verify argon2id-verify-text pbkdf2-hmac-sha256 hmac-sha256 hmac-sha256-text hmac-sha256-verify hmac-sha256-verify-text constant-time-eq constant-time-eq-text ed25519-public-key ed25519-sign ed25519-verify chacha20-poly1305-seal chacha20-poly1305-open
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
  let
      ts \$ assert-type 1700000000123 Int64
      neg-ts \$ assert-type -500 Int64
      plus8 \$ assert-type 480 Int32
      minus5 \$ assert-type -300 Int32
      bad-offset \$ assert-type 1440 Int32
      bad-neg-offset \$ assert-type -1440 Int32
    assert= (Result :ok |2023-11-14T22:13:20.123Z) (to-rfc3339-utc ts)
    assert= (Result :ok \"|2023-11-14 22:13:20.123 +0000\") (format-utc ts \"|%Y-%m-%d %H:%M:%S%.3f %z\")
    assert= (Result :ok \"|2023-11-15 06:13:20.123 +08:00\") (format-offset ts plus8 \"|%Y-%m-%d %H:%M:%S%.3f %:z\")
    assert= (Result :ok \"|2023-11-14 17:13:20 -05:00\") (format-offset ts minus5 \"|%Y-%m-%d %H:%M:%S %:z\")
    assert= (Result :ok |1969-12-31T23:59:59.500Z) (to-rfc3339-utc neg-ts)
    match (number->int64 1700000000123)
      (:ok converted-ts) (assert= (Result :ok |2023-11-14T22:13:20.123Z) (to-rfc3339-utc converted-ts))
      (:err err) (raise \$ str \"|unexpected number->int64 error: \" err)
    match (parse-rfc3339-ms |2023-11-14T22:13:20.123Z)
      (:ok parsed-utc)
        do
          assert= ts parsed-utc
          assert= (Result :ok |2023-11-14T22:13:20.123Z) (to-rfc3339-utc parsed-utc)
      (:err err) (raise \$ str \"|unexpected parse-rfc3339-ms UTC error: \" err)
    match (parse-rfc3339-ms |2023-11-15T06:13:20.123+08:00)
      (:ok parsed-plus8) (assert= ts parsed-plus8)
      (:err err) (raise \$ str \"|unexpected parse-rfc3339-ms +08:00 error: \" err)
$DATE_PARTS_ASSERTIONS
    match (parse-rfc3339-ms |not-an-rfc3339-date)
      (:ok v) (raise \$ str \"|expected invalid RFC 3339 to return :err, got: \" v)
      (:err err) (assert= true (> (count err) 0))
    match (format-offset ts bad-offset |%Y-%m-%d)
      (:ok v) (raise \$ str \"|expected offset 1440 to return :err, got: \" v)
      (:err err) (assert= true (> (count err) 0))
    match (offset-parts ts bad-neg-offset)
      (:ok v) (raise \$ str \"|expected offset -1440 to return :err, got: \" v)
      (:err err) (assert= true (> (count err) 0))
    match (format-utc ts |%Q)
      (:ok v) (raise \$ str \"|expected invalid strftime %Q to return :err, got: \" v)
      (:err err) (assert= true (> (count err) 0))
  let
      raw-buf \$ &buffer 0 255 128 127 1 2 3 104 101 108 108 111
      empty-buf \$ &buffer
      utf8-hello-bytes \$ &buffer 104 101 108 108 111 32 228 189 160 229 165 189
      zero-limit \$ assert-type 0 UInt32
      small-limit \$ assert-type 8 UInt32
      ok-limit \$ assert-type 64 UInt32
      gz-bin \$ gzip-compress raw-buf
      gz-empty \$ gzip-compress empty-buf
      deflate-bin \$ deflate-compress raw-buf
      deflate-empty \$ deflate-compress empty-buf
      gz-text \$ gzip-compress-text \"|hello 你好\"
      bomb-gz \$ gzip-compress-text \"|AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA\"
      bomb-deflate \$ deflate-compress (&buffer 65 65 65 65 65 65 65 65 65 65 65 65 65 65 65 65)
      bad-utf8-gz \$ gzip-compress (&buffer 255 254 253)
    assert= (Result :ok raw-buf) (gzip-decompress gz-bin ok-limit)
    assert= (Result :ok empty-buf) (gzip-decompress gz-empty zero-limit)
    assert= (Result :ok raw-buf) (deflate-decompress deflate-bin ok-limit)
    assert= (Result :ok empty-buf) (deflate-decompress deflate-empty zero-limit)
    assert= (Result :ok \"|hello 你好\") (gzip-decompress-text gz-text ok-limit)
    assert= (Result :ok utf8-hello-bytes) (gzip-decompress gz-text ok-limit)
    match (gzip-decompress (&buffer 31 139 8 0 255) ok-limit)
      (:ok v) (raise \$ str \"|expected corrupt gzip to return :err, got: \" v)
      (:err err) (assert= true (> (count err) 0))
    match (deflate-decompress (&buffer 255 255 255) ok-limit)
      (:ok v) (raise \$ str \"|expected corrupt deflate to return :err, got: \" v)
      (:err err) (assert= true (> (count err) 0))
    match (gzip-decompress-text bad-utf8-gz ok-limit)
      (:ok v) (raise \$ str \"|expected invalid UTF-8 gzip payload to return :err, got: \" v)
      (:err err) (assert= true (.includes? err |UTF-8))
    match (gzip-decompress bomb-gz small-limit)
      (:ok v) (raise \$ str \"|expected gzip max-bytes overflow to return :err, got: \" v)
      (:err err) (assert= true (.includes? err \"|exceeds max-bytes limit\"))
    match (deflate-decompress bomb-deflate small-limit)
      (:ok v) (raise \$ str \"|expected deflate max-bytes overflow to return :err, got: \" v)
      (:err err) (assert= true (.includes? err \"|exceeds max-bytes limit\"))
    match (gzip-decompress-text bomb-gz small-limit)
      (:ok v) (raise \$ str \"|expected gzip-decompress-text max-bytes overflow to return :err, got: \" v)
      (:err err) (assert= true (.includes? err \"|exceeds max-bytes limit\"))
  let
      salt16 \$ .to-utf8-bytes |0123456789abcdef
      short-salt \$ .to-utf8-bytes |short7!
      pbkdf2-expected \$ &buffer 174 77 12 149 175 107 70 211 45 10 223 249 40 240 109 208 42 48 63 142 243 194 81 223 214 226 216 90 149 71 76 67
      hmac-expected \$ &buffer 91 220 193 70 191 96 117 78 106 4 36 38 8 149 117 199 90 0 63 8 157 39 57 131 157 236 88 185 100 236 56 67
      hmac-bad \$ &buffer 91 220 193 70 191 96 117 78 106 4 36 38 8 149 117 199 90 0 63 8 157 39 57 131 157 236 88 185 100 236 56 66
      ed-seed \$ &buffer 157 97 177 157 239 253 90 96 186 132 74 244 146 236 44 196 68 73 197 105 123 50 105 25 112 59 172 3 28 174 127 96
      ed-expected-pk \$ &buffer 215 90 152 1 130 177 10 183 213 75 254 211 201 100 7 58 14 225 114 243 218 166 35 37 175 2 26 104 247 7 81 26
      ed-msg \$ .to-utf8-bytes \"|calcit signed payload\"
      ed-tampered-msg \$ .to-utf8-bytes \"|tampered payload\"
      aead-key \$ .to-utf8-bytes |0123456789abcdef0123456789abcdef
      aead-nonce \$ .to-utf8-bytes |unique-nonce
      aead-aad \$ .to-utf8-bytes |tenant:calcit
      aead-wrong-aad \$ .to-utf8-bytes |tenant:other
      aead-plain \$ .to-utf8-bytes \"|confidential message 你好\"
    match (argon2id-hash-text \"|correct horse battery staple\" salt16)
      (:ok phc)
        do
          assert= true (.starts-with? phc \"|\$argon2id\$v=19\$m=19456,t=2,p=1\$\")
          assert= (Result :ok true) (argon2id-verify-text \"|correct horse battery staple\" phc)
          assert= (Result :ok false) (argon2id-verify-text \"|wrong password\" phc)
          assert= (Result :ok true) (argon2id-verify (.to-utf8-bytes \"|correct horse battery staple\") phc)
          assert= (Result :ok false) (argon2id-verify (.to-utf8-bytes \"|wrong password\") phc)
      (:err err) (raise \$ str \"|unexpected argon2id-hash-text error: \" err)
    match (argon2id-hash (.to-utf8-bytes |pw) short-salt)
      (:ok v) (raise \$ str \"|expected short argon2id salt to return :err, got: \" v)
      (:err err) (assert= true (> (count err) 0))
    match (argon2id-verify-text |pw |not-a-phc-string)
      (:ok v) (raise \$ str \"|expected malformed PHC string to return :err, got: \" v)
      (:err err) (assert= true (> (count err) 0))
    assert= (Result :ok pbkdf2-expected) (pbkdf2-hmac-sha256 (.to-utf8-bytes |password) (.to-utf8-bytes |salt) (assert-type 2 UInt32) (assert-type 32 UInt32))
    match (pbkdf2-hmac-sha256 (.to-utf8-bytes |password) (.to-utf8-bytes |salt) (assert-type 0 UInt32) (assert-type 32 UInt32))
      (:ok _) (raise \"|expected pbkdf2 iterations=0 to return :err\")
      (:err err) (assert= true (> (count err) 0))
    assert= hmac-expected (hmac-sha256 (.to-utf8-bytes |Jefe) (.to-utf8-bytes \"|what do ya want for nothing?\"))
    assert= hmac-expected (hmac-sha256-text |Jefe \"|what do ya want for nothing?\")
    assert= true (hmac-sha256-verify (.to-utf8-bytes |Jefe) (.to-utf8-bytes \"|what do ya want for nothing?\") hmac-expected)
    assert= false (hmac-sha256-verify (.to-utf8-bytes |Jefe) (.to-utf8-bytes \"|what do ya want for nothing?\") hmac-bad)
    assert= true (hmac-sha256-verify-text |Jefe \"|what do ya want for nothing?\" hmac-expected)
    assert= false (hmac-sha256-verify-text |Jefe \"|what do ya want for nothing?\" hmac-bad)
    assert= true (constant-time-eq (&buffer 1 2 3 4) (&buffer 1 2 3 4))
    assert= false (constant-time-eq (&buffer 1 2 3 4) (&buffer 1 2 3 5))
    assert= false (constant-time-eq (&buffer 1 2 3 4) (&buffer 1 2 3))
    assert= true (constant-time-eq-text |secret-token |secret-token)
    assert= false (constant-time-eq-text |secret-token |secret-tokeN)
    assert= false (constant-time-eq-text |secret-token |secret)
    assert= (Result :ok ed-expected-pk) (ed25519-public-key ed-seed)
    match (ed25519-sign ed-seed ed-msg)
      (:ok sig)
        do
          assert= (Result :ok true) (ed25519-verify ed-expected-pk ed-msg sig)
          assert= (Result :ok false) (ed25519-verify ed-expected-pk ed-tampered-msg sig)
      (:err err) (raise \$ str \"|unexpected ed25519-sign error: \" err)
    match (ed25519-public-key (&buffer 1 2 3))
      (:ok _) (raise \"|expected invalid ed25519 seed length to return :err\")
      (:err err) (assert= true (> (count err) 0))
    match (chacha20-poly1305-seal aead-key aead-nonce aead-aad aead-plain)
      (:ok sealed)
        do
          assert= (Result :ok aead-plain) (chacha20-poly1305-open aead-key aead-nonce aead-aad sealed)
          match (chacha20-poly1305-open aead-key aead-nonce aead-wrong-aad sealed)
            (:ok _) (raise \"|expected tampered AAD to return :err\")
            (:err err) (assert= true (> (count err) 0))
          match (chacha20-poly1305-open aead-key aead-nonce aead-aad aead-key)
            (:ok _) (raise \"|expected tampered ciphertext to return :err\")
            (:err err) (assert= true (> (count err) 0))
      (:err err) (raise \$ str \"|unexpected chacha20-poly1305-seal error: \" err)
  println |native-wit-regression-passed!
"
else
  echo "==> 5. Skip Native calcit_wasmtime bridge (set CALCIT_WASI_HOST_DYLIB=/path/to/libcalcit_wasmtime.{dylib,so} to enable)"
fi

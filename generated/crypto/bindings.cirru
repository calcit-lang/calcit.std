{}
  :about "|Machine-generated Snapshot by calcit-bindgen import-wit for calcit:std-crypto/ops@0.1.0. Do not edit directly."
  :package |calcit
  :entries $ {} $ :default
    {} (:description "|Typed Calcit Snapshot bindings for calcit:std-crypto/ops@0.1.0.")
      :init-fn 'calcit.std.crypto.wit/main!
      :mode :native
      :reload-fn 'calcit.std.crypto.wit/reload!
      :feature-policy $ {}
      :modules $ []
      :type-slots $ {}
  :files $ {} $ 'calcit.std.crypto.wit
    %{} 'FileEntry
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.crypto.wit
      :defs $ {}
        'argon2id-hash $ %{} 'CodeEntry (:doc "|Hash a password with Argon2id (m=19456 KiB, t=2, p=1) and caller-supplied salt (>= 8 bytes), returning a PHC string.")
          :code $ quote $ defwasm-import argon2id-hash (password salt) |calcit:std-crypto/ops@0.1.0 |argon2id-hash
          :examples $ []
          :schema $ quote $ Fn Buffer Buffer (-> (Result String String))
        'argon2id-verify $ %{} 'CodeEntry (:doc "|Verify a password against an Argon2id PHC string in constant time.")
          :code $ quote $ defwasm-import argon2id-verify (password phc-hash) |calcit:std-crypto/ops@0.1.0 |argon2id-verify
          :examples $ []
          :schema $ quote $ Fn Buffer String (-> (Result Bool String))
        'chacha20-poly1305-open $ %{} 'CodeEntry (:doc "|Decrypt ChaCha20-Poly1305 `ciphertext` (32-byte key, 12-byte nonce, AAD), returning plaintext on authentic tag.")
          :code $ quote $ defwasm-import chacha20-poly1305-open (key32 nonce12 aad ciphertext) |calcit:std-crypto/ops@0.1.0 |chacha20-poly1305-open
          :examples $ []
          :schema $ quote $ Fn Buffer Buffer Buffer Buffer (-> (Result Buffer String))
        'chacha20-poly1305-seal $ %{} 'CodeEntry (:doc "|Encrypt `plaintext` with ChaCha20-Poly1305 (32-byte key, 12-byte nonce, AAD), returning ciphertext || 16-byte tag.")
          :code $ quote $ defwasm-import chacha20-poly1305-seal (key32 nonce12 aad plaintext) |calcit:std-crypto/ops@0.1.0 |chacha20-poly1305-seal
          :examples $ []
          :schema $ quote $ Fn Buffer Buffer Buffer Buffer (-> (Result Buffer String))
        'constant-time-eq $ %{} 'CodeEntry (:doc "|Compare two byte buffers in constant time (returns false immediately only when lengths differ, constant-time across bytes when equal length).")
          :code $ quote $ defwasm-import constant-time-eq (a b) |calcit:std-crypto/ops@0.1.0 |constant-time-eq
          :examples $ []
          :schema $ quote $ Fn Buffer Buffer (-> Bool)
        'ed25519-public-key $ %{} 'CodeEntry (:doc "|Derive 32-byte Ed25519 public key from 32-byte secret seed.")
          :code $ quote $ defwasm-import ed25519-public-key (seed32) |calcit:std-crypto/ops@0.1.0 |ed25519-public-key
          :examples $ []
          :schema $ quote $ Fn Buffer (-> (Result Buffer String))
        'ed25519-sign $ %{} 'CodeEntry (:doc "|Sign `message` with 32-byte Ed25519 secret seed, returning 64-byte signature.")
          :code $ quote $ defwasm-import ed25519-sign (seed32 message) |calcit:std-crypto/ops@0.1.0 |ed25519-sign
          :examples $ []
          :schema $ quote $ Fn Buffer Buffer (-> (Result Buffer String))
        'ed25519-verify $ %{} 'CodeEntry (:doc "|Verify 64-byte Ed25519 signature against 32-byte public key and `message`.")
          :code $ quote $ defwasm-import ed25519-verify (pubkey32 message sig64) |calcit:std-crypto/ops@0.1.0 |ed25519-verify
          :examples $ []
          :schema $ quote $ Fn Buffer Buffer Buffer (-> (Result Bool String))
        'hmac-sha256 $ %{} 'CodeEntry (:doc "|Compute 32-byte HMAC-SHA256 MAC.")
          :code $ quote $ defwasm-import hmac-sha256 (key data) |calcit:std-crypto/ops@0.1.0 |hmac-sha256
          :examples $ []
          :schema $ quote $ Fn Buffer Buffer (-> Buffer)
        'hmac-sha256-verify $ %{} 'CodeEntry (:doc "|Verify 32-byte HMAC-SHA256 MAC in constant time.")
          :code $ quote $ defwasm-import hmac-sha256-verify (key data expected-mac) |calcit:std-crypto/ops@0.1.0 |hmac-sha256-verify
          :examples $ []
          :schema $ quote $ Fn Buffer Buffer Buffer (-> Bool)
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! () 0
          :examples $ []
          :schema $ quote $ Fn (-> Number)
        'pbkdf2-hmac-sha256 $ %{} 'CodeEntry (:doc "|Derive `out-len` (1..=1024) bytes using PBKDF2-HMAC-SHA256 with `iterations` (1..=1000000).")
          :code $ quote $ defwasm-import pbkdf2-hmac-sha256 (password salt iterations out-len) |calcit:std-crypto/ops@0.1.0 |pbkdf2-hmac-sha256
          :examples $ []
          :schema $ quote $ Fn Buffer Buffer UInt32 UInt32 (-> (Result Buffer String))
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! () 0
          :examples $ []
          :schema $ quote $ Fn (-> Number)

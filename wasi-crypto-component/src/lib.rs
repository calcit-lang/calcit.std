use argon2::{ARGON2ID_IDENT, Algorithm, Argon2, Params, PasswordHash, PasswordHasher, PasswordVerifier, Version};
use chacha20poly1305::aead::{Aead, Payload};
use chacha20poly1305::{ChaCha20Poly1305, KeyInit, Nonce};
use ed25519_dalek::{Signature, Signer, SigningKey, VerifyingKey};
use hmac::{Hmac, Mac};
use password_hash::SaltString;
use sha2::Sha256;
use subtle::ConstantTimeEq;

wit_bindgen::generate!({
  path: "../wit/crypto.wit",
  world: "std-crypto",
});

use exports::calcit::std_crypto::ops::Guest;

type HmacSha256 = Hmac<Sha256>;

const ARGON2ID_M_COST_KIB: u32 = 19_456;
const ARGON2ID_T_COST: u32 = 2;
const ARGON2ID_P_COST: u32 = 1;
const ARGON2ID_MIN_SALT_LEN: usize = 8;
const ARGON2ID_MAX_SALT_LEN: usize = 48;

const PBKDF2_MAX_ITERATIONS: u32 = 1_000_000;
const PBKDF2_MAX_OUT_LEN: u32 = 1_024;

struct StdCryptoComponent;

fn argon2id_hash_impl(password: &[u8], salt: &[u8]) -> Result<String, String> {
  if salt.len() < ARGON2ID_MIN_SALT_LEN {
    return Err(format!(
      "argon2id salt must be at least {ARGON2ID_MIN_SALT_LEN} bytes (got {} bytes)",
      salt.len()
    ));
  }
  if salt.len() > ARGON2ID_MAX_SALT_LEN {
    return Err(format!(
      "argon2id salt must be at most {ARGON2ID_MAX_SALT_LEN} bytes (got {} bytes)",
      salt.len()
    ));
  }
  let salt_str = SaltString::encode_b64(salt).map_err(|e| format!("invalid argon2id salt: {e}"))?;
  let params = Params::new(ARGON2ID_M_COST_KIB, ARGON2ID_T_COST, ARGON2ID_P_COST, None)
    .map_err(|e| format!("invalid argon2id parameters: {e}"))?;
  let argon2 = Argon2::new(Algorithm::Argon2id, Version::V0x13, params);
  let hash = argon2
    .hash_password(password, &salt_str)
    .map_err(|e| format!("argon2id hash failed: {e}"))?;
  Ok(hash.to_string())
}

fn argon2id_verify_impl(password: &[u8], phc_hash: &str) -> Result<bool, String> {
  let parsed = PasswordHash::new(phc_hash).map_err(|e| format!("invalid argon2id PHC string: {e}"))?;
  if parsed.algorithm != ARGON2ID_IDENT {
    return Err(format!(
      "unsupported PHC algorithm '{}': expected '{ARGON2ID_IDENT}'",
      parsed.algorithm
    ));
  }
  match Argon2::default().verify_password(password, &parsed) {
    Ok(()) => Ok(true),
    Err(password_hash::Error::Password) => Ok(false),
    Err(e) => Err(format!("argon2id verify failed: {e}")),
  }
}

fn pbkdf2_hmac_sha256_impl(password: &[u8], salt: &[u8], iterations: u32, out_len: u32) -> Result<Vec<u8>, String> {
  if iterations == 0 || iterations > PBKDF2_MAX_ITERATIONS {
    return Err(format!(
      "pbkdf2-hmac-sha256 iterations must be in 1..={PBKDF2_MAX_ITERATIONS} (got {iterations})"
    ));
  }
  if out_len == 0 || out_len > PBKDF2_MAX_OUT_LEN {
    return Err(format!(
      "pbkdf2-hmac-sha256 out-len must be in 1..={PBKDF2_MAX_OUT_LEN} (got {out_len})"
    ));
  }
  let mut out = vec![0u8; out_len as usize];
  pbkdf2::pbkdf2_hmac::<Sha256>(password, salt, iterations, &mut out);
  Ok(out)
}

fn hmac_sha256_impl(key: &[u8], data: &[u8]) -> Vec<u8> {
  let mut mac = <HmacSha256 as Mac>::new_from_slice(key).expect("HMAC-SHA256 accepts keys of any length");
  mac.update(data);
  mac.finalize().into_bytes().to_vec()
}

fn hmac_sha256_verify_impl(key: &[u8], data: &[u8], expected_mac: &[u8]) -> bool {
  let mut mac = <HmacSha256 as Mac>::new_from_slice(key).expect("HMAC-SHA256 accepts keys of any length");
  mac.update(data);
  mac.verify_slice(expected_mac).is_ok()
}

fn constant_time_eq_impl(a: &[u8], b: &[u8]) -> bool {
  if a.len() != b.len() {
    return false;
  }
  bool::from(a.ct_eq(b))
}

fn parse_ed25519_seed(seed32: &[u8]) -> Result<[u8; 32], String> {
  <[u8; 32]>::try_from(seed32).map_err(|_| format!("ed25519 seed must be 32 bytes (got {} bytes)", seed32.len()))
}

fn ed25519_public_key_impl(seed32: &[u8]) -> Result<Vec<u8>, String> {
  let seed = parse_ed25519_seed(seed32)?;
  let signing_key = SigningKey::from_bytes(&seed);
  Ok(signing_key.verifying_key().to_bytes().to_vec())
}

fn ed25519_sign_impl(seed32: &[u8], message: &[u8]) -> Result<Vec<u8>, String> {
  let seed = parse_ed25519_seed(seed32)?;
  let signing_key = SigningKey::from_bytes(&seed);
  let sig: Signature = signing_key.sign(message);
  Ok(sig.to_bytes().to_vec())
}

fn ed25519_verify_impl(pubkey32: &[u8], message: &[u8], sig64: &[u8]) -> Result<bool, String> {
  let pubkey_bytes =
    <[u8; 32]>::try_from(pubkey32).map_err(|_| format!("ed25519 public key must be 32 bytes (got {} bytes)", pubkey32.len()))?;
  let sig_bytes = <[u8; 64]>::try_from(sig64).map_err(|_| format!("ed25519 signature must be 64 bytes (got {} bytes)", sig64.len()))?;
  let verifying_key = VerifyingKey::from_bytes(&pubkey_bytes).map_err(|e| format!("invalid ed25519 public key encoding: {e}"))?;
  let sig = Signature::from_bytes(&sig_bytes);
  Ok(verifying_key.verify_strict(message, &sig).is_ok())
}

fn parse_aead_key_nonce<'a>(key32: &'a [u8], nonce12: &'a [u8]) -> Result<(ChaCha20Poly1305, &'a Nonce), String> {
  if key32.len() != 32 {
    return Err(format!("chacha20-poly1305 key must be 32 bytes (got {} bytes)", key32.len()));
  }
  if nonce12.len() != 12 {
    return Err(format!("chacha20-poly1305 nonce must be 12 bytes (got {} bytes)", nonce12.len()));
  }
  let cipher = ChaCha20Poly1305::new_from_slice(key32).map_err(|_| "invalid chacha20-poly1305 key length".to_string())?;
  let nonce = Nonce::from_slice(nonce12);
  Ok((cipher, nonce))
}

fn chacha20_poly1305_seal_impl(key32: &[u8], nonce12: &[u8], aad: &[u8], plaintext: &[u8]) -> Result<Vec<u8>, String> {
  let (cipher, nonce) = parse_aead_key_nonce(key32, nonce12)?;
  cipher
    .encrypt(nonce, Payload { msg: plaintext, aad })
    .map_err(|_| "chacha20-poly1305 encryption failed".to_string())
}

fn chacha20_poly1305_open_impl(key32: &[u8], nonce12: &[u8], aad: &[u8], ciphertext: &[u8]) -> Result<Vec<u8>, String> {
  let (cipher, nonce) = parse_aead_key_nonce(key32, nonce12)?;
  if ciphertext.len() < 16 {
    return Err(format!(
      "chacha20-poly1305 ciphertext must include 16-byte authentication tag (got {} bytes)",
      ciphertext.len()
    ));
  }
  cipher
    .decrypt(nonce, Payload { msg: ciphertext, aad })
    .map_err(|_| "chacha20-poly1305 authentication failed".to_string())
}

impl Guest for StdCryptoComponent {
  fn argon2id_hash(password: Vec<u8>, salt: Vec<u8>) -> Result<String, String> {
    argon2id_hash_impl(&password, &salt)
  }

  fn argon2id_verify(password: Vec<u8>, phc_hash: String) -> Result<bool, String> {
    argon2id_verify_impl(&password, &phc_hash)
  }

  fn pbkdf2_hmac_sha256(password: Vec<u8>, salt: Vec<u8>, iterations: u32, out_len: u32) -> Result<Vec<u8>, String> {
    pbkdf2_hmac_sha256_impl(&password, &salt, iterations, out_len)
  }

  fn hmac_sha256(key: Vec<u8>, data: Vec<u8>) -> Vec<u8> {
    hmac_sha256_impl(&key, &data)
  }

  fn hmac_sha256_verify(key: Vec<u8>, data: Vec<u8>, expected_mac: Vec<u8>) -> bool {
    hmac_sha256_verify_impl(&key, &data, &expected_mac)
  }

  fn constant_time_eq(a: Vec<u8>, b: Vec<u8>) -> bool {
    constant_time_eq_impl(&a, &b)
  }

  fn ed25519_public_key(seed32: Vec<u8>) -> Result<Vec<u8>, String> {
    ed25519_public_key_impl(&seed32)
  }

  fn ed25519_sign(seed32: Vec<u8>, message: Vec<u8>) -> Result<Vec<u8>, String> {
    ed25519_sign_impl(&seed32, &message)
  }

  fn ed25519_verify(pubkey32: Vec<u8>, message: Vec<u8>, sig64: Vec<u8>) -> Result<bool, String> {
    ed25519_verify_impl(&pubkey32, &message, &sig64)
  }

  fn chacha20_poly1305_seal(key32: Vec<u8>, nonce12: Vec<u8>, aad: Vec<u8>, plaintext: Vec<u8>) -> Result<Vec<u8>, String> {
    chacha20_poly1305_seal_impl(&key32, &nonce12, &aad, &plaintext)
  }

  fn chacha20_poly1305_open(key32: Vec<u8>, nonce12: Vec<u8>, aad: Vec<u8>, ciphertext: Vec<u8>) -> Result<Vec<u8>, String> {
    chacha20_poly1305_open_impl(&key32, &nonce12, &aad, &ciphertext)
  }
}

export!(StdCryptoComponent);

#[cfg(test)]
mod tests {
  use super::*;

  #[test]
  fn argon2id_roundtrips_and_validates_salt_and_phc() {
    let salt = b"0123456789abcdef";
    let phc = argon2id_hash_impl(b"correct horse battery staple", salt).unwrap();
    assert!(phc.starts_with("$argon2id$v=19$m=19456,t=2,p=1$"), "unexpected PHC: {phc}");
    assert!(argon2id_verify_impl(b"correct horse battery staple", &phc).unwrap());
    assert!(!argon2id_verify_impl(b"wrong password", &phc).unwrap());

    assert!(argon2id_hash_impl(b"pw", b"short7!").is_err());
    assert!(argon2id_hash_impl(b"pw", &[0x42; 49]).is_err());
    assert!(argon2id_verify_impl(b"pw", "not-a-phc-string").is_err());
    assert!(argon2id_verify_impl(b"pw", "$argon2i$v=19$m=4096,t=3,p=1$c2FsdHNhbHQ$AAAAAAAAAAA").is_err());
  }

  #[test]
  fn pbkdf2_matches_rfc_6070_sha256_vectors_and_bounds() {
    // RFC 7914 / standard PBKDF2-HMAC-SHA256 vector: password="password", salt="salt", c=1, dkLen=32
    let dk1 = pbkdf2_hmac_sha256_impl(b"password", b"salt", 1, 32).unwrap();
    assert_eq!(
      dk1,
      vec![
        0x12, 0x0f, 0xb6, 0xcf, 0xfc, 0xf8, 0xb3, 0x2c, 0x43, 0xe7, 0x22, 0x52, 0x56, 0xc4, 0xf8, 0x37, 0xa8, 0x65, 0x48, 0xc9, 0x2c,
        0xcc, 0x35, 0x48, 0x08, 0x05, 0x98, 0x7c, 0xb7, 0x0b, 0xe1, 0x7b,
      ]
    );

    // password="password", salt="salt", c=2, dkLen=32
    let dk2 = pbkdf2_hmac_sha256_impl(b"password", b"salt", 2, 32).unwrap();
    assert_eq!(
      dk2,
      vec![
        0xae, 0x4d, 0x0c, 0x95, 0xaf, 0x6b, 0x46, 0xd3, 0x2d, 0x0a, 0xdf, 0xf9, 0x28, 0xf0, 0x6d, 0xd0, 0x2a, 0x30, 0x3f, 0x8e, 0xf3,
        0xc2, 0x51, 0xdf, 0xd6, 0xe2, 0xd8, 0x5a, 0x95, 0x47, 0x4c, 0x43,
      ]
    );

    assert!(pbkdf2_hmac_sha256_impl(b"password", b"salt", 0, 32).is_err());
    assert!(pbkdf2_hmac_sha256_impl(b"password", b"salt", 1_000_001, 32).is_err());
    assert!(pbkdf2_hmac_sha256_impl(b"password", b"salt", 1, 0).is_err());
    assert!(pbkdf2_hmac_sha256_impl(b"password", b"salt", 1, 1025).is_err());
  }

  #[test]
  fn hmac_sha256_and_constant_time_eq_work() {
    // RFC 4231 Test Case 2
    let mac = hmac_sha256_impl(b"Jefe", b"what do ya want for nothing?");
    let expected = vec![
      0x5b, 0xdc, 0xc1, 0x46, 0xbf, 0x60, 0x75, 0x4e, 0x6a, 0x04, 0x24, 0x26, 0x08, 0x95, 0x75, 0xc7, 0x5a, 0x00, 0x3f, 0x08, 0x9d,
      0x27, 0x39, 0x83, 0x9d, 0xec, 0x58, 0xb9, 0x64, 0xec, 0x38, 0x43,
    ];
    assert_eq!(mac, expected);
    assert!(hmac_sha256_verify_impl(b"Jefe", b"what do ya want for nothing?", &expected));
    let mut bad = expected.clone();
    bad[31] ^= 1;
    assert!(!hmac_sha256_verify_impl(b"Jefe", b"what do ya want for nothing?", &bad));
    assert!(!hmac_sha256_verify_impl(b"Jefe", b"what do ya want for nothing?", &[0u8; 16]));

    assert!(constant_time_eq_impl(b"alpha", b"alpha"));
    assert!(!constant_time_eq_impl(b"alpha", b"alphb"));
    assert!(!constant_time_eq_impl(b"alpha", b"alph"));
  }

  #[test]
  fn ed25519_matches_rfc_8032_and_rejects_tampering() {
    // RFC 8032 §7.1 TEST 1 (empty message)
    let seed = [
      0x9d, 0x61, 0xb1, 0x9d, 0xef, 0xfd, 0x5a, 0x60, 0xba, 0x84, 0x4a, 0xf4, 0x92, 0xec, 0x2c, 0xc4, 0x44, 0x49, 0xc5, 0x69, 0x7b,
      0x32, 0x69, 0x19, 0x70, 0x3b, 0xac, 0x03, 0x1c, 0xae, 0x7f, 0x60,
    ];
    let expected_pk = vec![
      0xd7, 0x5a, 0x98, 0x01, 0x82, 0xb1, 0x0a, 0xb7, 0xd5, 0x4b, 0xfe, 0xd3, 0xc9, 0x64, 0x07, 0x3a, 0x0e, 0xe1, 0x72, 0xf3, 0xda,
      0xa6, 0x23, 0x25, 0xaf, 0x02, 0x1a, 0x68, 0xf7, 0x07, 0x51, 0x1a,
    ];
    let pk = ed25519_public_key_impl(&seed).unwrap();
    assert_eq!(pk, expected_pk);

    let sig = ed25519_sign_impl(&seed, b"").unwrap();
    assert_eq!(sig.len(), 64);
    assert!(ed25519_verify_impl(&pk, b"", &sig).unwrap());
    assert!(!ed25519_verify_impl(&pk, b"tampered", &sig).unwrap());

    assert!(ed25519_public_key_impl(&[0u8; 31]).is_err());
    assert!(ed25519_sign_impl(&[0u8; 33], b"msg").is_err());
    assert!(ed25519_verify_impl(&[0u8; 16], b"msg", &sig).is_err());
    assert!(ed25519_verify_impl(&pk, b"msg", &[0u8; 63]).is_err());
  }

  #[test]
  fn chacha20_poly1305_seals_opens_and_authenticates() {
    let key = [0x11u8; 32];
    let nonce = [0x22u8; 12];
    let aad = b"tenant:calcit";
    let plaintext = b"confidential payload";

    let sealed = chacha20_poly1305_seal_impl(&key, &nonce, aad, plaintext).unwrap();
    assert_eq!(sealed.len(), plaintext.len() + 16);
    let opened = chacha20_poly1305_open_impl(&key, &nonce, aad, &sealed).unwrap();
    assert_eq!(opened, plaintext);

    let mut tampered = sealed.clone();
    tampered[0] ^= 0xff;
    assert!(chacha20_poly1305_open_impl(&key, &nonce, aad, &tampered).is_err());
    assert!(chacha20_poly1305_open_impl(&key, &nonce, b"wrong-aad", &sealed).is_err());
    assert!(chacha20_poly1305_seal_impl(&[0u8; 31], &nonce, aad, plaintext).is_err());
    assert!(chacha20_poly1305_seal_impl(&key, &[0u8; 11], aad, plaintext).is_err());
    assert!(chacha20_poly1305_open_impl(&key, &nonce, aad, &[0u8; 15]).is_err());
  }
}

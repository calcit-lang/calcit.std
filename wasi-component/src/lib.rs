use sha2::{Digest, Sha256};

wit_bindgen::generate!({
  path: "../wit/hash.wit",
  world: "std-hash-ops",
});

struct StdHashComponent;

fn encode_lower_hex(bytes: &[u8]) -> String {
  const HEX: &[u8; 16] = b"0123456789abcdef";
  let mut out = String::with_capacity(bytes.len() * 2);
  for &byte in bytes {
    out.push(HEX[(byte >> 4) as usize] as char);
    out.push(HEX[(byte & 0x0f) as usize] as char);
  }
  out
}

fn compute_md5_hex(bytes: &[u8]) -> String {
  let digest = md5::compute(bytes);
  encode_lower_hex(&digest.0)
}

fn compute_sha256_hex(bytes: &[u8]) -> String {
  let digest = Sha256::digest(bytes);
  encode_lower_hex(&digest)
}

impl exports::calcit::std_hash::ops::Guest for StdHashComponent {
  fn md5(input: String) -> String {
    compute_md5_hex(input.as_bytes())
  }

  fn md5_bytes(input: Vec<u8>) -> String {
    compute_md5_hex(&input)
  }

  fn sha256(input: String) -> String {
    compute_sha256_hex(input.as_bytes())
  }

  fn sha256_bytes(input: Vec<u8>) -> String {
    compute_sha256_hex(&input)
  }
}

export!(StdHashComponent);

#[cfg(test)]
mod tests {
  use super::*;

  #[test]
  fn computes_lowercase_hex_md5_and_sha256() {
    assert_eq!(compute_md5_hex(b"hello"), "5d41402abc4b2a76b9719d911017c592");
    assert_eq!(compute_md5_hex("你好".as_bytes()), "7eca689f0d3389d9dea66ae112e5cfd7");
    assert_eq!(
      compute_sha256_hex(b"hello"),
      "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824"
    );
    assert_eq!(
      compute_sha256_hex("你好".as_bytes()),
      "670d9743542cae3ea7ebe36af56bd53648b0a1126162e78d81a32934a711302e"
    );
  }
}

use std::io::{Read, Write};

use flate2::Compression;
use flate2::read::{DeflateDecoder, MultiGzDecoder};
use flate2::write::{DeflateEncoder, GzEncoder};

wit_bindgen::generate!({
  path: "../wit/compress.wit",
  world: "std-compress-ops",
});

use exports::calcit::std_compress::ops::Guest;

struct StdCompressComponent;

fn read_bounded<R: Read>(reader: R, max_bytes: u32, format_name: &str) -> Result<Vec<u8>, String> {
  let limit = u64::from(max_bytes) + 1;
  let mut bounded = reader.take(limit);
  let mut out = Vec::new();
  bounded
    .read_to_end(&mut out)
    .map_err(|e| format!("invalid {format_name} stream: {e}"))?;
  if out.len() as u64 > u64::from(max_bytes) {
    return Err(format!("decompressed payload exceeds max-bytes limit ({max_bytes} bytes)"));
  }
  Ok(out)
}

fn gzip_compress_impl(input: &[u8]) -> Vec<u8> {
  let mut encoder = GzEncoder::new(Vec::new(), Compression::default());
  encoder.write_all(input).expect("in-memory gzip write cannot fail");
  encoder.finish().expect("in-memory gzip finish cannot fail")
}

fn gzip_decompress_impl(input: &[u8], max_bytes: u32) -> Result<Vec<u8>, String> {
  if input.is_empty() {
    return Err("invalid gzip stream: empty input".to_string());
  }
  let decoder = MultiGzDecoder::new(input);
  read_bounded(decoder, max_bytes, "gzip")
}

fn deflate_compress_impl(input: &[u8]) -> Vec<u8> {
  let mut encoder = DeflateEncoder::new(Vec::new(), Compression::default());
  encoder.write_all(input).expect("in-memory deflate write cannot fail");
  encoder.finish().expect("in-memory deflate finish cannot fail")
}

fn deflate_decompress_impl(input: &[u8], max_bytes: u32) -> Result<Vec<u8>, String> {
  if input.is_empty() {
    return Err("invalid deflate stream: empty input".to_string());
  }
  let mut decoder = DeflateDecoder::new(input);
  let out = read_bounded(&mut decoder, max_bytes, "deflate")?;
  if decoder.total_in() != input.len() as u64 {
    return Err(format!(
      "invalid deflate stream: trailing unconsumed bytes ({} of {} consumed)",
      decoder.total_in(),
      input.len()
    ));
  }
  Ok(out)
}

fn gzip_compress_text_impl(input: &str) -> Vec<u8> {
  gzip_compress_impl(input.as_bytes())
}

fn gzip_decompress_text_impl(input: &[u8], max_bytes: u32) -> Result<String, String> {
  let bytes = gzip_decompress_impl(input, max_bytes)?;
  String::from_utf8(bytes).map_err(|e| format!("decompressed gzip payload is not valid UTF-8: {e}"))
}

impl Guest for StdCompressComponent {
  fn gzip_compress(input: Vec<u8>) -> Vec<u8> {
    gzip_compress_impl(&input)
  }

  fn gzip_decompress(input: Vec<u8>, max_bytes: u32) -> Result<Vec<u8>, String> {
    gzip_decompress_impl(&input, max_bytes)
  }

  fn deflate_compress(input: Vec<u8>) -> Vec<u8> {
    deflate_compress_impl(&input)
  }

  fn deflate_decompress(input: Vec<u8>, max_bytes: u32) -> Result<Vec<u8>, String> {
    deflate_decompress_impl(&input, max_bytes)
  }

  fn gzip_compress_text(input: String) -> Vec<u8> {
    gzip_compress_text_impl(&input)
  }

  fn gzip_decompress_text(input: Vec<u8>, max_bytes: u32) -> Result<String, String> {
    gzip_decompress_text_impl(&input, max_bytes)
  }
}

export!(StdCompressComponent);

#[cfg(test)]
mod tests {
  use super::*;

  #[test]
  fn roundtrips_gzip_deflate_and_utf8_text() {
    let binary = vec![0u8, 255, 128, 127, 1, 2, 3, 0, 255];
    let gz = gzip_compress_impl(&binary);
    assert_eq!(&gz[..2], &[0x1f, 0x8b]);
    assert_eq!(gzip_decompress_impl(&gz, 64).unwrap(), binary);

    let empty_gz = gzip_compress_impl(&[]);
    assert_eq!(gzip_decompress_impl(&empty_gz, 0).unwrap(), Vec::<u8>::new());

    let raw_deflate = deflate_compress_impl(&binary);
    assert_eq!(deflate_decompress_impl(&raw_deflate, 64).unwrap(), binary);

    let empty_deflate = deflate_compress_impl(&[]);
    assert_eq!(deflate_decompress_impl(&empty_deflate, 0).unwrap(), Vec::<u8>::new());

    let text = "hello 你好 🚀";
    let gz_text = gzip_compress_text_impl(text);
    assert_eq!(gzip_decompress_text_impl(&gz_text, 64).unwrap(), text);
  }

  #[test]
  fn enforces_max_bytes_limit_without_unbounded_allocation() {
    let bomb_payload = vec![b'A'; 128 * 1024];
    let gz_bomb = gzip_compress_impl(&bomb_payload);
    let err = gzip_decompress_impl(&gz_bomb, 1024).unwrap_err();
    assert!(err.contains("exceeds max-bytes limit"), "unexpected error: {err}");

    let deflate_bomb = deflate_compress_impl(&bomb_payload);
    let err_deflate = deflate_decompress_impl(&deflate_bomb, 1024).unwrap_err();
    assert!(err_deflate.contains("exceeds max-bytes limit"), "unexpected error: {err_deflate}");

    let err_text = gzip_decompress_text_impl(&gz_bomb, 1024).unwrap_err();
    assert!(err_text.contains("exceeds max-bytes limit"), "unexpected error: {err_text}");

    // Exact boundary succeeds
    assert_eq!(gzip_decompress_impl(&gz_bomb, 128 * 1024).unwrap().len(), 128 * 1024);
    assert!(gzip_decompress_impl(&gz_bomb, 128 * 1024 - 1).is_err());
  }

  #[test]
  fn rejects_corrupt_streams_and_invalid_utf8() {
    assert!(gzip_decompress_impl(&[], 64).is_err());
    assert!(gzip_decompress_impl(&[0x1f, 0x8b, 0x08, 0x00, 0xff], 64).is_err());
    assert!(deflate_decompress_impl(&[], 64).is_err());
    assert!(deflate_decompress_impl(&[0xff, 0xff, 0xff], 64).is_err());

    let mut trailing_deflate = deflate_compress_impl(b"hello");
    trailing_deflate.extend_from_slice(&[0xde, 0xad, 0xbe, 0xef]);
    assert!(deflate_decompress_impl(&trailing_deflate, 64).is_err());

    let mut trailing_gzip = gzip_compress_impl(b"hello");
    trailing_gzip.extend_from_slice(&[0xde, 0xad, 0xbe, 0xef]);
    assert!(gzip_decompress_impl(&trailing_gzip, 64).is_err());

    let non_utf8_gz = gzip_compress_impl(&[0xff, 0xfe, 0xfd]);
    let utf8_err = gzip_decompress_text_impl(&non_utf8_gz, 64).unwrap_err();
    assert!(utf8_err.contains("not valid UTF-8"), "unexpected error: {utf8_err}");
  }
}

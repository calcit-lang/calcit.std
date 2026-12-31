
{} (:calcit-version |>=0.83.0)
  :version |0.10.0
  :dependencies $ {}
  :wasi-components $ {}
    |calcit:std-compress/ops@0.1.0 $ {} (:component |components/calcit-std-compress.wasm)
      :sha256 |c2b02fef263d8aeb0b35b1e9f5cf38c3246abfee3b27157054a5b831e927954c
      :wit |wit/compress.wit
      :capabilities $ #{} :pure
    |calcit:std-crypto/ops@0.1.0 $ {} (:component |components/calcit-std-crypto.wasm)
      :sha256 |0fb4b1482607591776ce1c7fbc54acf70d435ae9fa804f9784cc06c194f8a982
      :wit |wit/crypto.wit
      :capabilities $ #{} :pure
    |calcit:std-date/ops@0.1.0 $ {} (:component |components/calcit-std-date.wasm)
      :sha256 |8c5f77c2508d1dfed7db6fc34ed6857fe078a47c30c221e2795b41a0056d8135
      :wit |wit/date.wit
      :capabilities $ #{} :pure
    |calcit:std-hash/ops@0.1.0 $ {} (:component |components/calcit-std-hash.wasm)
      :sha256 |d47d8d922fa5557c9ecf2d0103422f50f62b01cb47145f5c047508dc775625c5
      :wit |wit/hash.wit
      :capabilities $ #{} :pure

{} (:calcit-version |>=0.80.1)
  :version |0.5.0
  :dependencies $ {}
  :wasi-components $ {}
    |calcit:std-date/ops@0.1.0 $ {}
      :component |components/calcit-std-date.wasm
      :wit |wit/date.wit
      :sha256 |8c5f77c2508d1dfed7db6fc34ed6857fe078a47c30c221e2795b41a0056d8135
      :capabilities $ #{} :pure
    |calcit:std-hash/ops@0.1.0 $ {}
      :component |components/calcit-std-hash.wasm
      :wit |wit/hash.wit
      :sha256 |d47d8d922fa5557c9ecf2d0103422f50f62b01cb47145f5c047508dc775625c5
      :capabilities $ #{} :pure

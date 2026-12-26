{}
  :about "|Machine-generated Snapshot by calcit-bindgen import-wit for calcit:std-compress/ops@0.1.0. Do not edit directly."
  :package |calcit
  :entries $ {} $ :default
    {} (:description "|Typed Calcit Snapshot bindings for calcit:std-compress/ops@0.1.0.")
      :init-fn 'calcit.std.compress.wit/main!
      :mode :native
      :reload-fn 'calcit.std.compress.wit/reload!
      :feature-policy $ {}
      :modules $ []
      :type-slots $ {}
  :files $ {} $ 'calcit.std.compress.wit
    %{} 'FileEntry
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.compress.wit
      :defs $ {}
        'deflate-compress $ %{} 'CodeEntry (:doc "|Compress raw bytes into a raw RFC 1951 DEFLATE byte stream.")
          :code $ quote $ defwasm-import deflate-compress (input) |calcit:std-compress/ops@0.1.0 |deflate-compress
          :examples $ []
          :schema $ quote $ Fn Buffer (-> Buffer)
        'deflate-decompress $ %{} 'CodeEntry (:doc "|Decompress a raw RFC 1951 DEFLATE byte stream, enforcing an upper bound of max-bytes on decompressed output.")
          :code $ quote $ defwasm-import deflate-decompress (input max-bytes) |calcit:std-compress/ops@0.1.0 |deflate-decompress
          :examples $ []
          :schema $ quote $ Fn Buffer UInt32 (-> (Result Buffer String))
        'gzip-compress $ %{} 'CodeEntry (:doc "|Compress raw bytes into a standard RFC 1952 Gzip byte stream.")
          :code $ quote $ defwasm-import gzip-compress (input) |calcit:std-compress/ops@0.1.0 |gzip-compress
          :examples $ []
          :schema $ quote $ Fn Buffer (-> Buffer)
        'gzip-compress-text $ %{} 'CodeEntry (:doc "|Compress a UTF-8 string into a standard RFC 1952 Gzip byte stream.")
          :code $ quote $ defwasm-import gzip-compress-text (input) |calcit:std-compress/ops@0.1.0 |gzip-compress-text
          :examples $ []
          :schema $ quote $ Fn String (-> Buffer)
        'gzip-decompress $ %{} 'CodeEntry (:doc "|Decompress an RFC 1952 Gzip byte stream, enforcing an upper bound of max-bytes on decompressed output.")
          :code $ quote $ defwasm-import gzip-decompress (input max-bytes) |calcit:std-compress/ops@0.1.0 |gzip-decompress
          :examples $ []
          :schema $ quote $ Fn Buffer UInt32 (-> (Result Buffer String))
        'gzip-decompress-text $ %{} 'CodeEntry (:doc "|Decompress an RFC 1952 Gzip byte stream into a validated UTF-8 string, enforcing an upper bound of max-bytes on decompressed output.")
          :code $ quote $ defwasm-import gzip-decompress-text (input max-bytes) |calcit:std-compress/ops@0.1.0 |gzip-decompress-text
          :examples $ []
          :schema $ quote $ Fn Buffer UInt32 (-> (Result String String))
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! () 0
          :examples $ []
          :schema $ quote $ Fn (-> Number)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! () 0
          :examples $ []
          :schema $ quote $ Fn (-> Number)

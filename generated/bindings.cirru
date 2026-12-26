{}
  :about "|Machine-generated Snapshot by calcit-bindgen import-wit for calcit:std-hash/ops@0.1.0. Do not edit directly."
  :package |calcit
  :entries $ {} $ :default
    {} (:description "|Typed Calcit Snapshot bindings for calcit:std-hash/ops@0.1.0.")
      :init-fn 'calcit.std.hash.wit/main!
      :mode :native
      :reload-fn 'calcit.std.hash.wit/reload!
      :feature-policy $ {}
      :modules $ []
      :type-slots $ {}
  :files $ {} $ 'calcit.std.hash.wit
    %{} 'FileEntry
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.hash.wit
      :defs $ {}
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! () 0
          :examples $ []
          :schema $ quote $ Fn (-> Number)
        'md5 $ %{} 'CodeEntry (:doc "|Calculate lowercase 32-character hexadecimal MD5 checksum of a UTF-8 string.")
          :code $ quote $ defwasm-import md5 (input) |calcit:std-hash/ops@0.1.0 |md5
          :examples $ []
          :schema $ quote $ Fn String (-> String)
        'md5-bytes $ %{} 'CodeEntry (:doc "|Calculate lowercase 32-character hexadecimal MD5 checksum of raw bytes.")
          :code $ quote $ defwasm-import md5-bytes (input) |calcit:std-hash/ops@0.1.0 |md5-bytes
          :examples $ []
          :schema $ quote $ Fn Buffer (-> String)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! () 0
          :examples $ []
          :schema $ quote $ Fn (-> Number)
        'sha256 $ %{} 'CodeEntry (:doc "|Calculate lowercase 64-character hexadecimal SHA-256 digest of a UTF-8 string.")
          :code $ quote $ defwasm-import sha256 (input) |calcit:std-hash/ops@0.1.0 |sha256
          :examples $ []
          :schema $ quote $ Fn String (-> String)
        'sha256-bytes $ %{} 'CodeEntry (:doc "|Calculate lowercase 64-character hexadecimal SHA-256 digest of raw bytes.")
          :code $ quote $ defwasm-import sha256-bytes (input) |calcit:std-hash/ops@0.1.0 |sha256-bytes
          :examples $ []
          :schema $ quote $ Fn Buffer (-> String)

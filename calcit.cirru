
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |calcit.std
  :entries $ {}
    :default $ {} (:description |) (:init-fn 'calcit.std.test/main!) (:mode :native) (:reload-fn 'calcit.std.test/reload!) (:target :native)
      :feature-policy $ {}
      :modules $ []
      :type-slots $ {}
    :stream-process $ {} (:description |) (:init-fn 'calcit.std.test.process/main!) (:mode :native) (:reload-fn 'calcit.std.test.process/main!) (:target :native)
      :feature-policy $ {}
      :modules $ []
      :type-slots $ {}
  :files $ {}
    'calcit.std.date $ %{} 'FileEntry
      :defs $ {}
        'Date0 $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct Date0 (:date Number)
          :examples $ []
          :schema $ quote StructDef
        'add-duration $ %{} 'CodeEntry
          :doc "|Add duration to Date object. Args: date object, numeric value, time unit (:days, :hours, :minutes, :seconds, etc). Example: (add-duration (get-time!) 7 :days)"
          :code $ quote $ defn add-duration (date n k)
            Date0 :date $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |add_duration (:date date) n k
          :examples $ [] $ quote
            add-duration (get-time!) 7 :days
          :schema $ quote $ Fn Date0 Number Tag (-> Date0) (:features :js-ffi)
        'extract-time $ %{} 'CodeEntry
          :doc "|Extract time components from Date object. Returns a Map with :year, :month, :day, :hour, :minute, :second fields. Example: (extract-time (get-time!))"
          :code $ quote $ defn extract-time (x)
            decode-tag-number-map $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |extract_time $ :date x
          :examples $ [] $ quote
            extract-time $ get-time!
          :schema $ quote $ Fn Date0
            -> $ Map Tag Number
            :features :js-ffi
          :tests $ [] $ %{} 'TestEntry (:name |checked-tag-number-map)
            :code $ quote $ let
                parts $ calcit.std.date/extract-time $ calcit.std.date/parse-time "|2014-11-28 21:00:09 +09:00" "|%Y-%m-%d %H:%M:%S %z"
              assert= (Some 2014) (get parts :year)
              assert= (Some 11) (get parts :month)
              assert= (Some 28) (get parts :day)
            :tags $ #{} :unit
        'format-time $ %{} 'CodeEntry
          :doc "||Format Date object to string. The optional format is Option<String>; (Option :none) uses ISO format, for example (format-time (get-time!) (Option :some \"|%Y-%m-%d\"))."
          :code $ quote $ defn format-time (time format)
            decode-string $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |format_time (:date time) format
          :examples $ [] $ quote
            format-time (get-time!) (Some |%Y-%m-%d)
          :schema $ quote $ Fn Date0 (Option String) (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |checked-string-format)
            :code $ quote $ assert= |2014-11-28
              calcit.std.date/format-time (calcit.std.date/parse-time "|2014-11-28 21:00:09 +09:00" "|%Y-%m-%d %H:%M:%S %z") (Some |%Y-%m-%d)
            :tags $ #{} :unit
        'from-ymd $ %{} 'CodeEntry
          :doc "|Create Date object from year, month, day. Args: year, month (1-12), day (1-31). Example: (from-ymd 2024 1 15)"
          :code $ quote $ defn from-ymd (y m d)
            match
              &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |from_ymd y m d
              (:single d)
                Date0 :date $ decode-number d
              (:ambiguous a b)
                raise $ str "|ambiguous: " a "| " b
              (:none) (raise "|cannot construct")
              _ $ raise |unreachable!
          :examples $ [] $ quote (from-ymd 2024 1 15)
          :schema $ quote $ Fn Number Number Number (-> Date0) (:features :js-ffi)
        'from-ywd $ %{} 'CodeEntry
          :doc "|Create Date object from year, week, day. Args: year, week (1-53), day (1-7, 1=Monday). Example: (from-ywd 2024 1 1)"
          :code $ quote $ defn from-ywd (y w d)
            match
              &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |from_ywd y w d
              (:single d)
                Date0 :date $ decode-number d
              (:ambiguous a b)
                raise $ str "|ambiguous: " a "| " b
              (:none) (raise "|cannot construct")
              _ $ raise |unreachable!
          :examples $ [] $ quote (from-ywd 2024 1 1)
          :schema $ quote $ Fn Number Number Number (-> Date0) (:features :js-ffi)
        'get-time! $ %{} 'CodeEntry
          :doc "|Get current system time as a Date object. Example: (get-time!)"
          :code $ quote $ defn get-time! ()
            Date0 :date $ decode-number $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |now_bang
          :examples $ [] $ quote (get-time!)
          :schema $ quote $ Fn (-> Date0) (:features :js-ffi)
        'get-timestamp $ %{} 'CodeEntry
          :doc "|Get timestamp (milliseconds) from Date object. Example: (get-timestamp (get-time!))"
          :code $ quote $ defn get-timestamp (date)
            decode-number $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |get_timestamp $ :date date
          :examples $ [] $ quote
            get-timestamp $ get-time!
          :schema $ quote $ Fn Date0 (-> Number)
          :tests $ [] $ %{} 'TestEntry (:name |checked-number-timestamp)
            :code $ quote $ assert= 1417176009000
              calcit.std.date/get-timestamp $ calcit.std.date/parse-time "|2014-11-28 21:00:09 +09:00" "|%Y-%m-%d %H:%M:%S %z"
            :tags $ #{} :unit
        'parse-time $ %{} 'CodeEntry
          :doc "|Parse time string to Date object. Args: time string, format string (e.g. %Y-%m-%d %H:%M:%S %z). Example: (parse-time \"|2024-01-01 12:00:00 +00:00\" \"|%Y-%m-%d %H:%M:%S %z\")"
          :code $ quote $ defn parse-time (time format)
            Date0 :date $ decode-number $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |parse_time time format
          :examples $ [] $ quote (parse-time "|2024-01-01 12:00:00 +00:00" "|%Y-%m-%d %H:%M:%S %z")
          :schema $ quote $ Fn String String (-> Date0) (:features :js-ffi)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.date
          :require
            calcit.std.$meta :refer $ calcit-dirname
            calcit.std.util :refer $ get-dylib-path decode-number decode-string decode-tag-number-map
    'calcit.std.fs $ %{} 'FileEntry
      :defs $ {}
        'append-file! $ %{} 'CodeEntry
          :doc "|Append content to end of file. Args: file path, content string. Example: (append-file! \"log.txt\" \"New log entry\")"
          :code $ quote $ defn append-file! (name content)
            decode-unit $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |append_file name content
          :examples $ []
          :schema $ quote $ Fn String String (-> Unit) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |checked-unit-append)
            :code $ quote $ let
                path |target/std-proofs/append-file.txt
              calcit.std.fs/create-dir-all! |target/std-proofs
              calcit.std.fs/write-file! path |a
              assert= true $ identical? &unit $ calcit.std.fs/append-file! path |b
              assert= "|ab\n" $ calcit.std.fs/read-file path
            :tags $ #{} :filesystem :unit
        'check-write-file! $ %{} 'CodeEntry
          :doc "|Check if file exists, write content if not exists or if the content differs. Args: file path, content string. Returns true when the file was written, false when the existing content was identical."
          :code $ quote $ defn check-write-file! (name content)
            decode-bool $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |check_write_file name content
          :examples $ []
          :schema $ quote $ Fn String String (-> Bool) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |checked-bool-result)
            :code $ quote $ let
                path |target/std-proofs/check-write.txt
              calcit.std.fs/create-dir-all! |target/std-proofs
              calcit.std.fs/write-file! path |old
              assert= true $ calcit.std.fs/check-write-file! path |new
              assert= false $ calcit.std.fs/check-write-file! path |new
              assert= |new $ calcit.std.fs/read-file path
            :tags $ #{} :filesystem :unit
        'create-dir! $ %{} 'CodeEntry
          :doc "|Create a directory at the given path. Fails if parent directory does not exist. Example: (create-dir! \"new-folder\")"
          :code $ quote $ defn create-dir! (name)
            decode-unit $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |create_dir name
          :examples $ []
          :schema $ quote $ Fn String (-> Unit) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |checked-unit-create-dir)
            :code $ quote $ let
                path |target/std-proofs/create-dir-once
              assert= true $ identical? &unit $ calcit.std.fs/create-dir-all! path
              assert= true $ calcit.std.fs/path-exists? path
            :tags $ #{} :filesystem :unit
        'create-dir-all! $ %{} 'CodeEntry
          :doc "|Create a directory and all necessary parent directories. Example: (create-dir-all! \"path/to/nested/dir\")"
          :code $ quote $ defn create-dir-all! (name)
            decode-unit $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |create_dir_all name
          :examples $ []
          :schema $ quote $ Fn String (-> Unit) (:features :js-ffi)
        'glob! $ %{} 'CodeEntry
          :doc "|Find files matching the glob pattern. Returns a list of matching file paths. Example: (glob! \"src/*.rs\")"
          :code $ quote $ defn glob! (name)
            decode-string-list $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |glob_call name
          :examples $ [] $ quote (glob! |src/**/*.rs)
          :schema $ quote $ Fn String
            -> $ List String
            :features :js-ffi
          :tests $ [] $ %{} 'TestEntry (:name |checked-string-list)
            :code $ quote $ assert= ([] |tests/fixtures/read-contracts/hello.txt) (calcit.std.fs/glob! |tests/fixtures/read-contracts/*.txt)
            :tags $ #{} :filesystem :unit
        'path-exists? $ %{} 'CodeEntry
          :doc "|Check if a file or directory exists at the given path. Returns boolean. Example: (path-exists? \"README.md\")"
          :code $ quote $ defn path-exists? (name)
            decode-bool $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |path_exists name
          :examples $ [] $ quote (path-exists? |file.txt)
          :schema $ quote $ Fn String (-> Bool) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |checked-bool-result)
            :code $ quote $ do
              assert= true $ calcit.std.fs/path-exists? |tests/fixtures/read-contracts/hello.txt
              assert= false $ calcit.std.fs/path-exists? |tests/fixtures/read-contracts/missing.txt
            :tags $ #{} :filesystem :unit
        'read-dir $ %{} 'CodeEntry
          :doc "|通过 native 模块列出直接子路径，返回 List<String>，顺序不保证，失败抛错；不执行写入。"
          :code $ quote $ defn read-dir (name)
            decode-string-list $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |read_dir name
          :examples $ [] $ quote (calcit.std.fs/read-dir |src)
          :schema $ quote $ Fn String
            -> $ List String
            :features :js-ffi
          :tests $ []
            %{} 'TestEntry (:name |lists-direct-children)
              :code $ quote $ let
                  items $ calcit.std.fs/read-dir |tests/fixtures/read-contracts
                assert= 2 $ items.len
                assert= true $ items.includes? |tests/fixtures/read-contracts/hello.txt
                assert= true $ items.includes? |tests/fixtures/read-contracts/nested
              :tags $ #{} :filesystem :unit
            %{} 'TestEntry (:name |missing-path-throws)
              :code $ quote $ let
                  failed $ ref false
                try (calcit.std.fs/read-dir |tests/fixtures/read-contracts/missing.txt)
                  fn (message)
                    hint-fn $ Fn String $ -> (List String)
                    assert= true $ message.includes? |read_dir_calcit_ffi_v1
                    reset! failed true
                    []
                assert= true @failed
              :tags $ #{} :filesystem :unit
        'read-dir! $ %{} 'CodeEntry
          :doc "|兼容入口，请改用 read-dir；读取失败仍抛错，结果顺序不保证。只在发布版消费者迁移及相关门禁完成后退场，不作为新代码首选。"
          :code $ quote $ def read-dir! calcit.std.fs/read-dir
          :examples $ []
          :schema $ quote $ Fn String
            -> $ List String
            :features :js-ffi
          :tags $ #{} :deprecated
          :tests $ [] $ %{} 'TestEntry (:name |legacy-directory-read)
            :code $ quote $ let
                items $ calcit.std.fs/read-dir! |tests/fixtures/read-contracts
              assert= 2 $ items.len
              assert= true $ items.includes? |tests/fixtures/read-contracts/hello.txt
              assert= true $ items.includes? |tests/fixtures/read-contracts/nested
            :tags $ #{} :filesystem :unit
        'read-file $ %{} 'CodeEntry
          :doc "|通过 native 模块同步读取 UTF-8 文件，返回 String，失败抛错；不返回 Result，不执行写入。示例见 attached examples。"
          :code $ quote $ defn read-file (name)
            decode-string $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |read_file name
          :examples $ [] $ quote (calcit.std.fs/read-file |README.md)
          :schema $ quote $ Fn String (-> String) (:features :js-ffi)
          :tests $ []
            %{} 'TestEntry (:name |reads-utf8-text)
              :code $ quote $ assert= "|Calcit 😀 native read\n" (calcit.std.fs/read-file |tests/fixtures/read-contracts/hello.txt)
              :tags $ #{} :filesystem :unit
            %{} 'TestEntry (:name |missing-path-throws)
              :code $ quote $ let
                  failed $ ref false
                try (calcit.std.fs/read-file |tests/fixtures/read-contracts/missing.txt)
                  fn (message)
                    hint-fn $ Fn String $ -> String
                    assert= true $ message.includes? |read_file_calcit_ffi_v1
                    reset! failed true
                    , |ignored
                assert= true @failed
              :tags $ #{} :filesystem :unit
        'read-file! $ %{} 'CodeEntry
          :doc "|兼容入口，请改用 read-file；读取失败仍抛错。只在发布版消费者迁移及相关门禁完成后退场，不作为新代码首选。"
          :code $ quote $ def read-file! calcit.std.fs/read-file
          :examples $ []
          :schema $ quote $ Fn String (-> String) (:features :js-ffi)
          :tags $ #{} :deprecated
          :tests $ [] $ %{} 'TestEntry (:name |legacy-call-and-callback)
            :code $ quote $ let
                path |tests/fixtures/read-contracts/hello.txt
                expected $ calcit.std.fs/read-file path
              assert= expected $ calcit.std.fs/read-file! path
              assert= ([] expected)
                map ([] path) calcit.std.fs/read-file!
            :tags $ #{} :filesystem :unit
        'read-file-by-line! $ %{} 'CodeEntry
          :doc "|Streams a file lazily through the blocking C-safe FFI and calls the callback once per line. The callback receives String and returns Unit. Line terminators are removed like BufRead::lines; callback failure or host closing stops reading immediately. Peak native memory is bounded by the reader buffer plus the longest line."
          :code $ quote $ defn read-file-by-line! (name cb)
            decode-unit $ &blocking-dylib-edn-fn (get-dylib-path |/dylibs/libcalcit_std) |read_file_by_line name cb
          :examples $ [] $ quote
            read-file-by-line! |Cargo.toml $ fn (line) &unit
          :schema $ quote $ Fn String
            Fn String $ -> Unit
            -> Unit
          :tests $ [] $ %{} 'TestEntry (:name |checked-unit-callback-result)
            :code $ quote $ let
                *count $ ref 0
              assert= true $ identical? &unit $ calcit.std.fs/read-file-by-line! |tests/fixtures/read-contracts/hello.txt
                fn (line) (swap! *count inc) &unit
              assert= 1 @*count
            :tags $ #{} :filesystem :unit
        'rename! $ %{} 'CodeEntry
          :doc "|Rename or move a file/directory. Args: source path, destination path. Example: (rename! \"old.txt\" \"new.txt\")"
          :code $ quote $ defn rename! (from to)
            decode-unit $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |rename_path from to
          :examples $ []
          :schema $ quote $ Fn String String (-> Unit) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |checked-unit-rename)
            :code $ quote $ let
                from |target/std-proofs/rename-from.txt
                to |target/std-proofs/rename-to.txt
              calcit.std.fs/create-dir-all! |target/std-proofs
              calcit.std.fs/write-file! from |moved
              assert= true $ identical? &unit $ calcit.std.fs/rename! from to
              assert= false $ calcit.std.fs/path-exists? from
              assert= |moved $ calcit.std.fs/read-file to
            :tags $ #{} :filesystem :unit
        'walk-dir $ %{} 'CodeEntry
          :doc "|通过 native 模块递归列出文件路径，返回 List<String>，顺序不保证，失败抛错；不执行写入。"
          :code $ quote $ defn walk-dir (name)
            decode-string-list $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |walk_dir name
          :examples $ []
          :schema $ quote $ Fn String
            -> $ List String
            :features :js-ffi
          :tests $ []
            %{} 'TestEntry (:name |lists-recursive-files)
              :code $ quote $ let
                  items $ calcit.std.fs/walk-dir |tests/fixtures/read-contracts
                assert= 2 $ items.len
                assert= true $ items.includes? |tests/fixtures/read-contracts/hello.txt
                assert= true $ items.includes? |tests/fixtures/read-contracts/nested/second.txt
              :tags $ #{} :filesystem :unit
            %{} 'TestEntry (:name |missing-path-throws)
              :code $ quote $ let
                  failed $ ref false
                try (calcit.std.fs/walk-dir |tests/fixtures/read-contracts/missing.txt)
                  fn (message)
                    hint-fn $ Fn String $ -> (List String)
                    assert= true $ message.includes? |walk_dir_calcit_ffi_v1
                    reset! failed true
                    []
                assert= true @failed
              :tags $ #{} :filesystem :unit
        'walk-dir! $ %{} 'CodeEntry
          :doc "|兼容入口，请改用 walk-dir；遍历失败仍抛错，结果顺序不保证。只在发布版消费者迁移及相关门禁完成后退场，不作为新代码首选。"
          :code $ quote $ def walk-dir! calcit.std.fs/walk-dir
          :examples $ []
          :schema $ quote $ Fn String
            -> $ List String
            :features :js-ffi
          :tags $ #{} :deprecated
          :tests $ [] $ %{} 'TestEntry (:name |legacy-recursive-read)
            :code $ quote $ let
                items $ calcit.std.fs/walk-dir! |tests/fixtures/read-contracts
              assert= 2 $ items.len
              assert= true $ items.includes? |tests/fixtures/read-contracts/hello.txt
              assert= true $ items.includes? |tests/fixtures/read-contracts/nested/second.txt
            :tags $ #{} :filesystem :unit
        'write-file! $ %{} 'CodeEntry
          :doc "|Write content to file (overwrite). Args: file path, content string. Example: (write-file! \"output.txt\" \"Hello, World!\")"
          :code $ quote $ defn write-file! (name content)
            decode-unit $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |write_file name content
          :examples $ []
          :schema $ quote $ Fn String String (-> Unit) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |checked-unit-write)
            :code $ quote $ let
                path |target/std-proofs/write-file.txt
              calcit.std.fs/create-dir-all! |target/std-proofs
              assert= true $ identical? &unit $ calcit.std.fs/write-file! path |written
              assert= |written $ calcit.std.fs/read-file path
            :tags $ #{} :filesystem :unit
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.fs
          :require
            calcit.std.$meta :refer $ calcit-dirname
            calcit.std.util :refer $ get-dylib-path decode-bool decode-string decode-string-list decode-unit
    'calcit.std.hash $ %{} 'FileEntry
      :defs $ {} $ 'md5
        %{} 'CodeEntry
          :doc "|Calculate MD5 hash of a string. Returns 32-character hexadecimal string. Example: (md5 \"hello\")"
          :code $ quote $ defn md5 (s)
            decode-string $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |md5 s
          :examples $ [] $ quote (md5 |hello)
          :ffi $ {} (:backend :native) (:invoke :sync) (:kind :pure-function) (:symbol |md5) (:transport :edn-buffer-v1)
          :schema $ quote $ Fn String (-> String) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |checked-empty-digest)
            :code $ quote $ assert= |d41d8cd98f00b204e9800998ecf8427e (calcit.std.hash/md5 |)
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.hash
          :require
            calcit.std.$meta :refer $ calcit-dirname
            calcit.std.util :refer $ get-dylib-path decode-string
    'calcit.std.path $ %{} 'FileEntry
      :defs $ {}
        'join-path $ %{} 'CodeEntry
          :doc "|Join multiple path segments into a complete path, handling separators automatically. Example: (join-path \"/home\" \"user\" \"documents\" \"file.txt\")"
          :code $ quote $ defn join-path (& xs)
            decode-string $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |join_path & xs
          :examples $ [] $ quote (join-path |/home |user |documents |file.txt)
          :schema $ quote $ Fn (& String) (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |checked-join)
            :code $ quote $ assert= |a/b/c.txt (calcit.std.path/join-path |a |b |c.txt)
            :tags $ #{} :unit
        'path-basename $ %{} 'CodeEntry
          :doc "|Get the filename part of a path (the last path component). Example: (path-basename \"/home/user/file.txt\")"
          :code $ quote $ defn path-basename (x)
            decode-string $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |path_basename x
          :examples $ [] $ quote (path-basename |/home/user/file.txt)
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |checked-basename)
            :code $ quote $ assert= |c.txt (calcit.std.path/path-basename |a/b/c.txt)
            :tags $ #{} :unit
        'path-dirname $ %{} 'CodeEntry
          :doc "|Get the directory part of a path (excluding the last component). Example: (path-dirname \"/home/user/file.txt\")"
          :code $ quote $ defn path-dirname (x)
            decode-string $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |path_dirname x
          :examples $ [] $ quote (path-dirname |/home/user/file.txt)
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |checked-dirname)
            :code $ quote $ assert= |a/b (calcit.std.path/path-dirname |a/b/c.txt)
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.path
          :require
            calcit.std.$meta :refer $ calcit-dirname
            calcit.std.util :refer $ get-dylib-path decode-string
    'calcit.std.process $ %{} 'FileEntry
      :defs $ {}
        'ProcessOutput $ %{} 'CodeEntry (:doc "|A streamed process output event.")
          :code $ quote $ defenum ProcessOutput (:stdout String) (:stderr String)
          :examples $ []
          :schema $ quote EnumDef
        'execute! $ %{} 'CodeEntry
          :doc "||Execute a command from a List<String>. The optional working directory defaults to ./; pass (Option :some path) to override it. Returns [stdout stderr]."
          :code $ quote $ defn execute! (command dir)
            let
                response $ decode-string-list $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |execute_command (.unwrap-or dir |./) command
              assert "|FFI result decode failed: execute! expected stdout and stderr" $ = 2 $ .len response
              , response
          :examples $ [] $ quote
            execute! ([] |ls |-la) None
          :schema $ quote $ Fn (List String) (Option String)
            -> $ List String
            :features :js-ffi
          :tests $ []
            %{} 'TestEntry (:name |checked-string-list)
              :code $ quote $ assert= ([] "|hi\n" |)
                calcit.std.process/execute! ([] |echo |hi) None
              :tags $ #{} :unit
            %{} 'TestEntry (:name |preserves-output-streams-on-nonzero-exit)
              :code $ quote $ assert= ([] |out |err)
                calcit.std.process/execute! ([] |sh |-c "|printf out; printf err >&2; exit 7") None
              :tags $ #{} :unit
        'on-ctrl-c $ %{} 'CodeEntry
          :doc "|兼容入口，请改用 on-ctrl-c!；保留同一函数引用、callback 和取消语义。发布版消费者迁移完成前不删除。"
          :code $ quote $ def on-ctrl-c calcit.std.process/on-ctrl-c!
          :examples $ [] $ quote
            let
                task $ on-ctrl-c $ fn () (println |Exiting...)
              task.cancel-with! :example-complete
          :schema $ quote $ Fn
            Fn (-> Unit) (:features :io :js-ffi :state)
            -> FfiTask
            :features :js-ffi
          :tags $ #{} :deprecated
          :tests $ [] $ %{} 'TestEntry (:name |same-callable)
            :code $ quote $ assert= on-ctrl-c calcit.std.process/on-ctrl-c!
            :tags $ #{} :lifecycle :unit
        'on-ctrl-c! $ %{} 'CodeEntry
          :doc "|注册处理 Ctrl+C 的零参数 callback，返回可取消的 FfiTask。callback 返回 Unit；! 表示注册宿主订阅，不改变退出或取消策略。"
          :code $ quote $ defn on-ctrl-c! (f)
            ffi:task $ &call-dylib-edn-fn (get-dylib-path |/dylibs/libcalcit_std) |on_ctrl_c f
          :examples $ [] $ quote
            let
                task $ on-ctrl-c! $ fn () (println |Exiting...)
              task.cancel-with! :example-complete
          :schema $ quote $ Fn
            Fn (-> Unit) (:features :io :js-ffi :state)
            -> FfiTask
            :features :js-ffi
          :tests $ [] $ %{} 'TestEntry (:name |effectful-callback-registers)
            :code $ quote $ let
                *seen $ ref 0
                task $ on-ctrl-c! $ fn () (reset! *seen 1) (println |shutdown) &unit
              task.cancel-with! :test
              assert= 0 @*seen
              , &unit
            :tags $ #{} :lifecycle :unit
        'stream! $ %{} 'CodeEntry
          :doc "|Start a process and stream tagged stdout/stderr events to callback. Runs asynchronously."
          :code $ quote $ defn stream! (command f dir)
            ffi:task $ &call-dylib-edn-fn (get-dylib-path |/dylibs/libcalcit_std) |stream_command (.unwrap-or dir |./) command f
          :examples $ [] $ quote
            stream!
              [] |sh |-c "|printf 'out-1\\n'; sleep 0.2; printf 'err-1\\n' >&2; sleep 0.2; printf 'out-2\\n'; sleep 0.2; printf 'err-2\\n' >&2"
              fn (event) (println |received-ProcessOutput event)
              , None
          :schema $ quote $ Fn (List String)
            Fn ProcessOutput $ -> Unit
            Option String
            -> FfiTask
            :features :js-ffi
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.process
          :require
            calcit.std.$meta :refer $ calcit-dirname
            calcit.std.util :refer $ get-dylib-path decode-string-list
    'calcit.std.pure $ %{} 'FileEntry
      :defs $ {}
        'Md5RoundState $ %{} 'CodeEntry (:doc "|Four 32-bit MD5 digest state words")
          :code $ quote $ defstruct Md5RoundState (:a Number) (:b Number) (:c Number) (:d Number)
          :examples $ []
          :schema $ quote StructDef
        'add32 $ %{} 'CodeEntry
          :doc "|32-bit modular addition keeping signed i32 range"
          :code $ quote $ defn add32 (a b)
            let
                s $ &+ a b
              if (&>= s 2147483648) (&- s 4294967296)
                if (&< s -2147483648) (&+ s 4294967296) s
          :examples $ []
          :schema $ quote $ Fn Number Number (-> Number)
        'bytes->hex $ %{} 'CodeEntry
          :doc "|Format list of byte integers 0..255 into lowercase hex string"
          :code $ quote $ defn bytes->hex (bs idx total acc)
            if (&>= idx total) acc $ let
                b $ &list:nth bs idx
                hi $ bit-and (bit-shr b 4) 15
                lo $ bit-and b 15
              recur bs (&+ idx 1) total $ &str:concat acc $ &str:concat (hex-nibble hi) (hex-nibble lo)
          :examples $ []
          :schema $ quote $ Fn (List Number) Number Number String (-> String)
        'hex-color-from-seed $ %{} 'CodeEntry
          :doc "|Pure Static Core 53-bit-safe deterministic #rrggbb color generator for native, JS, and WASM"
          :code $ quote $ defn hex-color-from-seed (seed)
            let
                low24 $ floor $ &- seed
                  &* 16777216 $ floor $ &/ seed 16777216
                mix0 $ bit-xor low24 65793
                r $ bit-or
                  bit-and (bit-shr mix0 16) 127
                  , 96
                g $ bit-or
                  bit-and (bit-shr mix0 8) 127
                  , 96
                b $ bit-or (bit-and mix0 127) 96
              &str:concat |# $ bytes->hex ([] r g b) 0 3 |
          :examples $ [] $ quote (hex-color-from-seed 42)
          :schema $ quote $ Fn Number (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |small-and-unix-ms-seeds)
            :code $ quote $ let
                c0 $ calcit.std.pure/hex-color-from-seed 0
                c1 $ calcit.std.pure/hex-color-from-seed 42
                c2 $ calcit.std.pure/hex-color-from-seed 1700000000000
              assert= 7 $ &str:count c0
              assert= |# $ &str:slice c0 0 1
              assert= 7 $ &str:count c1
              assert= |# $ &str:slice c1 0 1
              assert= 7 $ &str:count c2
              assert= |# $ &str:slice c2 0 1
              assert= c2 $ calcit.std.pure/hex-color-from-seed 1700000000000
            :tags $ #{} :unit
        'hex-nibble $ %{} 'CodeEntry (:doc "|Lowercase hex character for 0..15")
          :code $ quote $ defn hex-nibble (n)
            &str:slice |0123456789abcdef n $ &+ n 1
          :examples $ []
          :schema $ quote $ Fn Number (-> String)
        'md5 $ %{} 'CodeEntry
          :doc "|Pure Static Core RFC 1321 MD5 lowercase hex digest compatible with native, JS, and WASM"
          :code $ quote $ defn md5 (input)
            let
                raw $ string->utf8-bytes input
                padded $ md5-pad-bytes raw
                init-st $ Md5RoundState :a 1732584193 :b -271733879 :c -1732584194 :d 271733878
                ks $ md5-k-list
                ss $ md5-s-list
                final-st $ md5-process-blocks padded 0 (&list:count padded) init-st ks ss
              &str:concat
                md5-word->le-hex $ :a final-st
                &str:concat
                  md5-word->le-hex $ :b final-st
                  &str:concat
                    md5-word->le-hex $ :c final-st
                    md5-word->le-hex $ :d final-st
          :examples $ [] $ quote (md5 |abc)
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |rfc1321-and-utf8-vectors)
            :code $ quote $ do
              assert= |d41d8cd98f00b204e9800998ecf8427e $ calcit.std.pure/md5 |
              assert= |0cc175b9c0f1b6a831c399e269772661 $ calcit.std.pure/md5 |a
              assert= |900150983cd24fb0d6963f7d28e17f72 $ calcit.std.pure/md5 |abc
              assert= |f96b697d7cb7938d525a2f31aaf161d0 $ calcit.std.pure/md5 "|message digest"
              assert= |c3fcd3d76192e4007dfb496cca67e13b $ calcit.std.pure/md5 |abcdefghijklmnopqrstuvwxyz
              assert= |7eca689f0d3389d9dea66ae112e5cfd7 $ calcit.std.pure/md5 "|你好"
            :tags $ #{} :unit
        'md5-compress-block $ %{} 'CodeEntry
          :doc "|Execute 64 MD5 compression rounds on one 64-byte block"
          :code $ quote $ defn md5-compress-block (bytes offset st ks ss)
            let
                words $ md5-words-from-block bytes offset 0 $ []
                res $ md5-round-step words 0 st ks ss
              Md5RoundState :a
                add32 (:a st) (:a res)
                , :b
                  add32 (:b st) (:b res)
                  , :c
                    add32 (:c st) (:c res)
                    , :d $ add32 (:d st) (:d res)
          :examples $ []
          :schema $ quote $ Fn (List Number) Number Md5RoundState (List Number) (List Number) (-> Md5RoundState)
        'md5-k-list $ %{} 'CodeEntry (:doc "|64 signed 32-bit RFC 1321 sine constants")
          :code $ quote $ defn md5-k-list ()
            [] -680876936 -389564586 606105819 -1044525330 -176418897 1200080426 -1473231341 -45705983 1770035416 -1958414417 -42063 -1990404162 1804603682 -40341101 -1502002290 1236535329 -165796510 -1069501632 643717713 -373897302 -701558691 38016083 -660478335 -405537848 568446438 -1019803690 -187363961 1163531501 -1444681467 -51403784 1735328473 -1926607734 -378558 -2022574463 1839030562 -35309556 -1530992060 1272893353 -155497632 -1094730640 681279174 -358537222 -722521979 76029189 -640364487 -421815835 530742520 -995338651 -198630844 1126891415 -1416354905 -57434055 1700485571 -1894986606 -1051523 -2054922799 1873313359 -30611744 -1560198380 1309151649 -145523070 -1120210379 718787259 -343485551
          :examples $ []
          :schema $ quote $ Fn
            -> $ List Number
        'md5-pad-bytes $ %{} 'CodeEntry (:doc "|Apply RFC 1321 bit padding to UTF-8 input bytes")
          :code $ quote $ defn md5-pad-bytes (raw)
            let
                orig-len $ &list:count raw
                bit-lo $ &* orig-len 8
                with-80 $ append raw 128
                padded-zeros $ md5-zero-pad with-80
                b0 $ bit-and bit-lo 255
                b1 $ bit-and (ushr32 bit-lo 8) 255
                b2 $ bit-and (ushr32 bit-lo 16) 255
                b3 $ bit-and (ushr32 bit-lo 24) 255
              concat padded-zeros $ [] b0 b1 b2 b3 0 0 0 0
          :examples $ []
          :schema $ quote $ Fn (List Number)
            -> $ List Number
        'md5-process-blocks $ %{} 'CodeEntry
          :doc "|Fold 64-byte padded blocks through MD5 compression"
          :code $ quote $ defn md5-process-blocks (bytes offset total st ks ss)
            if (&>= offset total) st $ recur bytes (&+ offset 64) total (md5-compress-block bytes offset st ks ss) ks ss
          :examples $ []
          :schema $ quote $ Fn (List Number) Number Number Md5RoundState (List Number) (List Number) (-> Md5RoundState)
        'md5-round-step $ %{} 'CodeEntry (:doc "|Single MD5 compression round i=0..63")
          :code $ quote $ defn md5-round-step (words i st ks ss)
            if (&>= i 64) st $ let
                a $ :a st
                b $ :b st
                c $ :c st
                d $ :d st
                f $ cond
                    &< i 16
                    bit-or (bit-and b c)
                      bit-and (bit-not b) d
                  (&< i 32)
                    bit-or (bit-and d b)
                      bit-and (bit-not d) c
                  (&< i 48)
                    bit-xor b $ bit-xor c d
                  true $ bit-xor c $ bit-or b (bit-not d)
                g $ cond
                    &< i 16
                    , i
                  (&< i 32)
                    bit-and
                      &+ (&* 5 i) 1
                      , 15
                  (&< i 48)
                    bit-and
                      &+ (&* 3 i) 5
                      , 15
                  true $ bit-and (&* 7 i) 15
                k $ &list:nth ks i
                s $ &list:nth ss i
                w $ &list:nth words g
                sum $ add32 (add32 a f) (add32 k w)
                next-b $ add32 b $ rotl32 sum s
              recur words (&+ i 1)
                Md5RoundState :a d :b next-b :c b :d c
                , ks ss
          :examples $ []
          :schema $ quote $ Fn (List Number) Number Md5RoundState (List Number) (List Number) (-> Md5RoundState)
        'md5-s-list $ %{} 'CodeEntry (:doc "|64 MD5 left-rotation amounts")
          :code $ quote $ defn md5-s-list ()
            [] 7 12 17 22 7 12 17 22 7 12 17 22 7 12 17 22 5 9 14 20 5 9 14 20 5 9 14 20 5 9 14 20 4 11 16 23 4 11 16 23 4 11 16 23 4 11 16 23 6 10 15 21 6 10 15 21 6 10 15 21 6 10 15 21
          :examples $ []
          :schema $ quote $ Fn
            -> $ List Number
        'md5-word->le-hex $ %{} 'CodeEntry
          :doc "|Format one signed 32-bit word as 8 little-endian lowercase hex chars"
          :code $ quote $ defn md5-word->le-hex (w)
            bytes->hex
              [] (bit-and w 255)
                bit-and (ushr32 w 8) 255
                bit-and (ushr32 w 16) 255
                bit-and (ushr32 w 24) 255
              , 0 4 |
          :examples $ []
          :schema $ quote $ Fn Number (-> String)
        'md5-words-from-block $ %{} 'CodeEntry
          :doc "|Decode 16 little-endian signed 32-bit words from 64-byte block"
          :code $ quote $ defn md5-words-from-block (bytes offset idx acc)
            if (&>= idx 16) acc $ let
                p $ &+ offset $ &* idx 4
                b0 $ &list:nth bytes p
                b1 $ &list:nth bytes $ &+ p 1
                b2 $ &list:nth bytes $ &+ p 2
                b3 $ &list:nth bytes $ &+ p 3
                w $ bit-or
                  bit-or b0 $ bit-shl b1 8
                  bit-or (bit-shl b2 16) (bit-shl b3 24)
              recur bytes offset (&+ idx 1) (append acc w)
          :examples $ []
          :schema $ quote $ Fn (List Number) Number Number (List Number)
            -> $ List Number
        'md5-zero-pad $ %{} 'CodeEntry (:doc "|Append zero bytes until byte count mod 64 == 56")
          :code $ quote $ defn md5-zero-pad (acc)
            if
              &=
                bit-and (&list:count acc) 63
                , 56
              , acc $ recur $ append acc 0
          :examples $ []
          :schema $ quote $ Fn (List Number)
            -> $ List Number
        'rotl32 $ %{} 'CodeEntry (:doc "|32-bit unsigned left rotation on signed i32")
          :code $ quote $ defn rotl32 (x n)
            bit-or (bit-shl x n)
              ushr32 x $ &- 32 n
          :examples $ []
          :schema $ quote $ Fn Number Number (-> Number)
        'string->utf8-bytes $ %{} 'CodeEntry (:doc "|Encode String into UTF-8 byte list 0..255")
          :code $ quote $ defn string->utf8-bytes (s)
            string->utf8-loop s 0 (&str:count s) ([])
          :examples $ []
          :schema $ quote $ Fn String
            -> $ List Number
        'string->utf8-loop $ %{} 'CodeEntry (:doc "|UTF-8 codepoint loop matching RFC 3629")
          :code $ quote $ defn string->utf8-loop (s idx total acc)
            if (&>= idx total) acc $ let
                ch $ &str:slice s idx $ &+ idx 1
                cp $ get-char-code ch
                next-acc $ cond
                    &< cp 128
                    append acc cp
                  (&< cp 2048)
                    append
                      append acc $ bit-or 192 $ bit-shr cp 6
                      bit-or 128 $ bit-and cp 63
                  (&< cp 65536)
                    append
                      append
                        append acc $ bit-or 224 $ bit-shr cp 12
                        bit-or 128 $ bit-and (bit-shr cp 6) 63
                      bit-or 128 $ bit-and cp 63
                  true $ append
                    append
                      append
                        append acc $ bit-or 240 $ bit-shr cp 18
                        bit-or 128 $ bit-and (bit-shr cp 12) 63
                      bit-or 128 $ bit-and (bit-shr cp 6) 63
                    bit-or 128 $ bit-and cp 63
              recur s (&+ idx 1) total next-acc
          :examples $ []
          :schema $ quote $ Fn String Number Number (List Number)
            -> $ List Number
        'ushr32 $ %{} 'CodeEntry
          :doc "|32-bit unsigned logical right shift on signed i32"
          :code $ quote $ defn ushr32 (x n)
            if (&= n 0) x $ bit-and (bit-shr x n)
              bit-shr 2147483647 $ &- n 1
          :examples $ []
          :schema $ quote $ Fn Number Number (-> Number)
      :ns $ %{} 'NsEntry
        :doc "|Pure Static Core hashing and deterministic seed utilities usable across Native, JS, and WASM"
        :code $ quote $ ns calcit.std.pure
    'calcit.std.rand $ %{} 'FileEntry
      :defs $ {}
        'nanoid! $ %{} 'CodeEntry
          :doc "|Generate a nanoid string. Size and character set are Option values; omitted values use nanoid defaults."
          :code $ quote $ defn nanoid! (size chars)
            decode-string $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |call_nanoid size chars
          :examples $ [] $ quote
            nanoid! (Some 10) None
          :schema $ quote $ Fn (Option Number) (Option String) (-> String) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |checked-length)
            :code $ quote $ assert= 8
              (calcit.std.rand/nanoid! (Some 8) None)
                , .len
            :tags $ #{} :unit
        'rand $ %{} 'CodeEntry
          :doc "||Generate a random float. Omitted bounds use the default range; present bounds use Option<Number>, for example (rand (Option :some 10) (Option :some 100))."
          :code $ quote $ defn rand (from to)
            decode-number $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |rand from to
          :examples $ [] $ quote
            rand (Some 10) (Some 100)
          :schema $ quote $ Fn (Option Number) (Option Number) (-> Number) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |checked-number-range)
            :code $ quote $ let
                value $ calcit.std.rand/rand (Some 1) (Some 2)
              assert= true $ and (>= value 1) (< value 2)
            :tags $ #{} :unit
        'rand-between $ %{} 'CodeEntry (:doc "|Generate random float between from and to.")
          :code $ quote $ defn rand-between (x y)
            &+ x $ rand
              Some $ &- y x
              , None
          :examples $ [] $ quote (rand-between 10 20)
          :schema $ quote $ Fn Number Number (-> Number)
        'rand-hex-color! $ %{} 'CodeEntry
          :doc "|Generate random hexadecimal color string in format #rrggbb. Example: (rand-hex-color!)"
          :code $ quote $ defn rand-hex-color! ()
            decode-string $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |rand_hex_color
          :examples $ [] $ quote (rand-hex-color!)
          :schema $ quote $ Fn (-> String) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |checked-hex-color)
            :code $ quote $ let
                color $ calcit.std.rand/rand-hex-color!
              assert= 7 $ color.len
              assert= true $ color.starts-with? |#
            :tags $ #{} :unit
        'rand-int $ %{} 'CodeEntry
          :doc "||Generate a random integer. Omitted bounds use the default range; present bounds use Option<Number>, for example (rand-int (Option :some 10) (Option :some 100))."
          :code $ quote $ defn rand-int (from to)
            decode-number $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |rand_int from to
          :examples $ [] $ quote
            rand-int (Some 100) None
          :schema $ quote $ Fn (Option Number) (Option Number) (-> Number) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |checked-number-range)
            :code $ quote $ assert= 5
              calcit.std.rand/rand-int (Some 5) (Some 6)
            :tags $ #{} :unit
        'rand-nth $ %{} 'CodeEntry
          :doc "||Randomly select one element from a list. Returns (Option :none) when the list is empty."
          :code $ quote $ defn rand-nth (xs)
            if (.empty? xs) None $ get xs $ rand-int
              Some $ .len xs
              , None
          :examples $ [] $ quote
            rand-nth $ [] 1 2 3 4 5
          :schema $ quote $ Fn (List T)
            -> $ Option T
            :generics T
        'rand-shift $ %{} 'CodeEntry
          :doc "|Generate random float within center ± shift range."
          :code $ quote $ defn rand-shift (x y)
            &+ (&- x y)
              rand
                Some $ &* 2 y
                , None
          :examples $ [] $ quote (rand-shift 10 2)
          :schema $ quote $ Fn Number Number (-> Number)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.rand
          :require
            calcit.std.$meta :refer $ calcit-dirname
            calcit.std.util :refer $ get-dylib-path decode-number decode-string
    'calcit.std.test $ %{} 'FileEntry
      :defs $ {}
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! () (run-tests) (try-demos)
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! () (run-tests) (println "|reload not handled yet") &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'run-tests $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn run-tests () (fs/main!) (date/main!) (random/main!) (test-path)
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'test-path $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn test-path ()
            assert= |a/b $ join-path |a |b
            assert= |a $ join-path |a
            assert= |a/b/c $ join-path |a |b |c
            assert= |a/b $ path-dirname |a/b/c
            assert= |c $ path-basename |a/b/c
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :js-ffi)
        'try-ctrlc! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn try-ctrlc! ()
            on-ctrl-c! $ fn () (println "|TODO handler...") &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'try-demos $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn try-demos ()
            println $ md5 |
            println $ md5 |5
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'try-time! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn try-time! ()
            set-timeout! 4000 $ fn () (println |doing) &unit
            set-interval! 2000 $ fn () (println "|DO Do Do") &unit
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.test
          :require (calcit.std.test.fs :as fs) (calcit.std.test.date :as date) (calcit.std.test.rand :as random)
            calcit.std.process :refer $ on-ctrl-c!
            calcit.std.time :refer $ set-timeout! set-interval!
            calcit.std.hash :refer $ md5
            calcit.std.path :refer $ join-path path-dirname path-basename
    'calcit.std.test.date $ %{} 'FileEntry
      :defs $ {}
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! () (println &newline "|%%%% test date")
            println "|GET TIME" $ get-time!
            echo |time: $ format-time (get-time!) (Some "|%Y-%m-%d %H:%M:%S %z")
            assert= 1417176009000 $ get-timestamp $ parse-time "|2014-11-28 21:00:09 +09:00" "|%Y-%m-%d %H:%M:%S %z"
            dbg $ extract-time $ get-time!
            dbg $ from-ymd 2021 11 11
            dbg $ from-ywd 2021 45 6
            dbg $ format-time (from-ywd 2022 1 2) (Some "|%Y-%m-%d %H-%M")
            println $ format-time
              add-duration
                add-duration (get-time!) 1 :hours
                , 2 :minutes
              Some "|%Y-%m-%d %H-%M"
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! () (main!)
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.test.date
          :require $ calcit.std.date :refer $ parse-time format-time get-time! extract-time from-ymd from-ywd add-duration get-timestamp
    'calcit.std.test.fs $ %{} 'FileEntry
      :defs $ {} $ 'main!
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! () (println "|%%%% test for fs") (println calcit-filename calcit-dirname)
            println $ >
              .len $ calcit.std.fs/read-file |README.md
              , 1000
            let
                *c $ ref 0
              read-file-by-line! |README.md $ fn (line) (; println "|readling line:" line) (swap! *c inc) &unit
              println |lines @*c
            println (path-exists? |README.md) (path-exists? |build.js)
            println $ calcit.std.fs/read-dir |./
            println |dirs: $ execute! ([] |ls) None
            println "|all paths size:" $ .len $ calcit.std.fs/walk-dir |target
            println "|rs files:" $ glob! |src/*.rs
            create-dir! |target/dir1
            rename! |target/dir1 |target/dir4
            create-dir-all! |target/dir2/dir3
            check-write-file! |target/dir8/dir9/file.text |TODO
            append-file! |target/dir8/dir9/file.text $ str &newline "|NEWLINE TODO"
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.test.fs
          :require
            calcit.std.$meta :refer $ calcit-filename calcit-dirname
            calcit.std.fs :refer $ append-file! write-file! path-exists? create-dir! create-dir-all! rename! check-write-file! glob! read-file-by-line!
            calcit.std.process :refer $ execute!
    'calcit.std.test.process $ %{} 'FileEntry
      :defs $ {} $ 'main!
        %{} 'CodeEntry
          :doc "|Verify streamed stdout/stderr events from a child process."
          :code $ quote $ defn main! () (println |starting-streamed-process)
            stream!
              [] |sh |-c "|printf 'out-1\\n'; sleep 0.2; printf 'err-1\\n' >&2; sleep 0.2; printf 'out-2\\n'; sleep 0.2; printf 'err-2\\n' >&2"
              fn (event) (println |received-ProcessOutput event) &unit
              , None
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.test.process
          :require $ calcit.std.process :refer $ stream! ProcessOutput
    'calcit.std.test.rand $ %{} 'FileEntry
      :defs $ {} $ 'main!
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! () (println "|%%%%%% test random")
            assert-detect identity $ .some? $ rand-nth (range 10)
            assert= None $ rand-nth $ take (range 1) 0
            assert-detect identity $ <= 0 (rand None None) 100
            assert-detect identity $ <= 0
              rand (Some 10) None
              , 10
            assert-detect identity $ <= 20
              rand (Some 20) (Some 30)
              , 30
            assert "|try .rand-shift" $ &let
              x $ rand-shift 10 5
              and (>= x 5) (<= x 15)
            assert "|try .rand-between" $ &let
              x $ rand-between 10 5
              and (>= x 5) (<= x 10)
            assert-detect identity $ <= 0 (rand-int None None) 100
            assert-detect identity $ <= 0
              rand-int (Some 10) None
              , 10
            assert-detect identity $ <= 20
              rand-int (Some 20) (Some 30)
              , 30
            println "|%%%% test id"
            assert= 9 $ .len $ nanoid! (Some 9) None
            assert= |aaaaa $ nanoid! (Some 5) (Some |a)
            println $ rand-hex-color!
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.test.rand
          :require $ calcit.std.rand :refer $ rand rand-int rand-shift rand-nth rand-between nanoid! rand-hex-color!
    'calcit.std.time $ %{} 'FileEntry
      :defs $ {}
        'set-interval $ %{} 'CodeEntry
          :doc "|兼容入口，请改用 set-interval!；保留同一函数引用、callback 和取消语义。发布版消费者迁移完成前不删除。"
          :code $ quote $ def set-interval calcit.std.time/set-interval!
          :examples $ [] $ quote
            let
                task $ set-interval 10 $ fn () (println |tick)
              task.cancel-with! :example-complete
          :schema $ quote $ Fn Number
            Fn (-> Unit) (:features :io :js-ffi :state)
            -> FfiTask
            :features :js-ffi
          :tags $ #{} :deprecated
          :tests $ [] $ %{} 'TestEntry (:name |same-callable)
            :code $ quote $ assert= set-interval calcit.std.time/set-interval!
            :tags $ #{} :lifecycle :unit
        'set-interval! $ %{} 'CodeEntry
          :doc "|按毫秒间隔重复执行返回 Unit 的零参数 callback，返回可取消的 FfiTask。调用方应在卸载或重载时显式取消；! 表示启动宿主任务。"
          :code $ quote $ defn set-interval! (t cb)
            ffi:task $ &call-dylib-edn-fn (get-dylib-path |/dylibs/libcalcit_std) |set_interval t cb
          :examples $ [] $ quote
            let
                task $ set-interval! 10 $ fn () (println |tick)
              task.cancel-with! :example-complete
          :schema $ quote $ Fn Number
            Fn (-> Unit) (:features :io :js-ffi :state)
            -> FfiTask
            :features :js-ffi
        'set-timeout $ %{} 'CodeEntry
          :doc "|兼容入口，请改用 set-timeout!；保留同一函数引用、callback 和取消语义。发布版消费者迁移完成前不删除。"
          :code $ quote $ def set-timeout calcit.std.time/set-timeout!
          :examples $ [] $ quote
            let
                task $ set-timeout 10 $ fn () (println |timeout)
              task.cancel-with! :example-complete
          :schema $ quote $ Fn Number
            Fn (-> Unit) (:features :io :js-ffi :state)
            -> FfiTask
            :features :js-ffi
          :tags $ #{} :deprecated
          :tests $ [] $ %{} 'TestEntry (:name |same-callable)
            :code $ quote $ assert= set-timeout calcit.std.time/set-timeout!
            :tags $ #{} :lifecycle :unit
        'set-timeout! $ %{} 'CodeEntry
          :doc "|延时执行一次 callback，返回可取消的 FfiTask。参数依次为毫秒数和返回 Unit 的零参数函数；使用 ! 表示启动宿主任务，不表示改变失败处理。"
          :code $ quote $ defn set-timeout! (t cb)
            ffi:task $ &call-dylib-edn-fn (get-dylib-path |/dylibs/libcalcit_std) |set_timeout t cb
          :examples $ [] $ quote
            let
                task $ set-timeout! 10 $ fn () (println |timeout)
              task.cancel-with! :example-complete
          :schema $ quote $ Fn Number
            Fn (-> Unit) (:features :io :js-ffi :state)
            -> FfiTask
            :features :js-ffi
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.time
          :require
            calcit.std.$meta :refer $ calcit-dirname
            calcit.std.util :refer $ get-dylib-path
    'calcit.std.util $ %{} 'FileEntry
      :defs $ {}
        'decode-bool $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defmacro decode-bool (raw)
            quasiquote $ match (try-decode-map-as ~raw 'Bool)
              (:ok value) value
              (:err message)
                raise $ str "|FFI result decode failed: " message
          :examples $ []
          :schema $ quote $ Macro Syntax
            -> $ Expr Bool
          :tests $ []
            %{} 'TestEntry (:name |accepts-bool)
              :code $ quote $ assert= true (decode-bool true)
              :tags $ #{} :unit
            %{} 'TestEntry (:name |rejects-string)
              :code $ quote $ let
                  failed $ ref false
                try (decode-bool |true)
                  fn (message)
                    hint-fn $ Fn String $ -> Bool
                    assert= true $ message.includes? "|FFI result decode failed"
                    reset! failed true
                    , false
                assert= true @failed
              :tags $ #{} :unit
        'decode-number $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defmacro decode-number (raw)
            quasiquote $ match (try-decode-map-as ~raw 'Number)
              (:ok value) value
              (:err message)
                raise $ str "|FFI result decode failed: " message
          :examples $ []
          :schema $ quote $ Macro Syntax
            -> $ Expr Number
          :tests $ []
            %{} 'TestEntry (:name |accepts-number)
              :code $ quote $ assert= 3 (decode-number 3)
              :tags $ #{} :unit
            %{} 'TestEntry (:name |rejects-string)
              :code $ quote $ let
                  failed $ ref false
                try (decode-number |3)
                  fn (message)
                    hint-fn $ Fn String $ -> Number
                    assert= true $ message.includes? "|FFI result decode failed"
                    reset! failed true
                    , 0
                assert= true @failed
              :tags $ #{} :unit
        'decode-string $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defmacro decode-string (raw)
            quasiquote $ match (try-decode-map-as ~raw 'String)
              (:ok value) value
              (:err message)
                raise $ str "|FFI result decode failed: " message
          :examples $ []
          :schema $ quote $ Macro Syntax
            -> $ Expr String
          :tests $ []
            %{} 'TestEntry (:name |accepts-string)
              :code $ quote $ assert= |abc (decode-string |abc)
              :tags $ #{} :unit
            %{} 'TestEntry (:name |rejects-number)
              :code $ quote $ let
                  failed $ ref false
                try (decode-string 1)
                  fn (message)
                    hint-fn $ Fn String $ -> String
                    assert= true $ message.includes? "|FFI result decode failed"
                    reset! failed true
                    , |
                assert= true @failed
              :tags $ #{} :unit
        'decode-string-list $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defmacro decode-string-list (raw)
            quasiquote $ match
              try-decode-map-as ~raw $ List String
              (:ok value) value
              (:err message)
                raise $ str "|FFI result decode failed: " message
          :examples $ []
          :schema $ quote $ Macro Syntax
            -> $ Expr $ List String
          :tests $ []
            %{} 'TestEntry (:name |accepts-string-list)
              :code $ quote $ assert= ([] |a |b)
                decode-string-list $ [] |a |b
              :tags $ #{} :unit
            %{} 'TestEntry (:name |rejects-mixed-list)
              :code $ quote $ let
                  failed $ ref false
                try
                  decode-string-list $ [] |a 1
                  fn (message)
                    hint-fn $ Fn String $ -> (List String)
                    assert= true $ message.includes? "|FFI result decode failed"
                    reset! failed true
                    []
                assert= true @failed
              :tags $ #{} :unit
        'decode-tag-number-map $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defmacro decode-tag-number-map (raw)
            quasiquote $ match
              try-decode-map-as ~raw $ Map Tag Number
              (:ok value) value
              (:err message)
                raise $ str "|FFI result decode failed: " message
          :examples $ []
          :schema $ quote $ Macro Syntax
            -> $ Expr $ Map Tag Number
          :tests $ []
            %{} 'TestEntry (:name |accepts-tag-number-map)
              :code $ quote $ assert=
                {} (:a 1) (:b 2)
                decode-tag-number-map $ {} (:a 1) (:b 2)
              :tags $ #{} :unit
            %{} 'TestEntry (:name |rejects-string-value)
              :code $ quote $ let
                  failed $ ref false
                try
                  decode-tag-number-map $ {} $ :a |one
                  fn (message)
                    hint-fn $ Fn String $ -> (Map Tag Number)
                    assert= true $ message.includes? "|FFI result decode failed"
                    reset! failed true
                    {}
                assert= true @failed
              :tags $ #{} :unit
        'decode-unit $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defmacro decode-unit (raw)
            quasiquote $ let
                unit-raw% ~raw
              if (nil? unit-raw%) &unit $ raise $ str "|FFI result decode failed: expected nil for Unit, got " unit-raw%
          :examples $ []
          :schema $ quote $ Macro Syntax
            -> $ Expr Unit
          :tests $ []
            %{} 'TestEntry (:name |accepts-nil)
              :code $ quote $ assert= true
                identical? &unit $ decode-unit nil
              :tags $ #{} :unit
            %{} 'TestEntry (:name |rejects-string)
              :code $ quote $ let
                  failed $ ref false
                try (decode-unit |done)
                  fn (message)
                    hint-fn $ Fn String $ -> Unit
                    assert= true $ message.includes? "|FFI result decode failed"
                    reset! failed true
                    , &unit
                assert= true @failed
              :tags $ #{} :unit
        'get-dylib-ext $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defmacro get-dylib-ext ()
            let
                os $ &get-os
              if (= os :macos) |.dylib $ if (= os :windows) |.dll |.so
          :examples $ []
          :schema $ quote $ Macro
            -> $ Expr String
            :capabilities :platform-read
        'get-dylib-path $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn get-dylib-path (p)
            str (or-current-path calcit-dirname) p $ get-dylib-ext
          :examples $ []
          :schema $ quote $ Fn String (-> String)
        'or-current-path $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn or-current-path (p)
            if (blank? p) |. p
          :examples $ []
          :schema $ quote $ Fn String (-> String)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.util
          :require $ calcit.std.$meta :refer $ calcit-dirname

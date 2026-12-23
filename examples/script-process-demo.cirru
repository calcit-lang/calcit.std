#!/usr/bin/env -S calcit --script

{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |script-demo
  :entries $ {} $ :default
    {} (:init-fn 'script-demo.main/main!) (:reload-fn 'script-demo.main/reload!) (:target :native)
      :feature-policy $ {} $ :dynamic :error
      :modules $ [] |./../
  :files $ {} $ 'script-demo.main
    %{} 'FileEntry
      :defs $ {}
        'ScriptProcessReport $ %{} 'CodeEntry
          :doc "|Structured host context and child process summary serialized via format-cirru-edn-as."
          :code $ quote $ defstruct ScriptProcessReport (:cwd String)
            :args $ List String
            :env-count Number
            :child-ok? Bool
            :child-stdout String
          :schema $ quote StructDef
        'main! $ %{} 'CodeEntry
          :doc "|Standalone 0.78.0 --script example combining cwd, env-map, get-args, calcit.std.process, and format-cirru-edn-as."
          :code $ quote $ defn main! ()
            let
                host-cwd $ cwd
                host-env $ env-map
                script-args $ get-args
                ctrl-task $ on-ctrl-c! $ fn () (eprintln "|script interrupted by Ctrl+C")
                child-env $ assoc host-env |CALCIT_SCRIPT_DEMO |0.78.0
                opts $ struct-with default-process-options
                  :cwd $ Some host-cwd
                  :env child-env
                  :timeout-ms $ Some 3000
                res $ run-process! ([] |sh |-c "|printf 'demo=%s' \"$CALCIT_SCRIPT_DEMO\"") opts
                _ $ .cancel-with! ctrl-task :script-done
              match res
                (:ok out)
                  let
                      report $ ScriptProcessReport :cwd host-cwd :args script-args :env-count (count host-env) :child-ok? (:success? out) :child-stdout $ :stdout out
                    println $ format-cirru-edn-as report ScriptProcessReport
                (:err err)
                  do
                    eprintln $ format-process-error err
                    quit! 1
                    , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! () &unit
          :schema $ quote $ Fn (-> Unit)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns script-demo.main $ :require
          calcit.std.process :refer $ ProcessOptions ProcessResult ProcessError default-process-options format-process-error on-ctrl-c! run-process!

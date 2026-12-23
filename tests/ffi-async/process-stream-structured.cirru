ns app.main $ :require
  calcit.std.process :refer $ ProcessResult ProcessError ProcessOptions ProcessStreamEvent ProcessStreamControl default-process-options format-process-error stream-process!
  calcit.std.time :refer $ set-timeout!

let
    out-lines $ ref (assert-type ([]) (List String))
    err-lines $ ref (assert-type ([]) (List String))
    env-overrides $ {} (|CALCIT_NATIVE_STREAM_ENV |native-env-ok)
    opts $ ProcessOptions :cwd (Some |docs) :env env-overrides :stdin (Some "|native-stdin\n") :timeout-ms (Some 3000)
    res1 $ stream-process!
      [] |sh |-c "|test -f native-capabilities.md && cat && printf 'env=%s\\n' \"$CALCIT_NATIVE_STREAM_ENV\" && printf 'native-err\\n' >&2 && exit 5"
      , opts
      fn (event)
        fn-type $ Fn ProcessStreamEvent (-> Unit) (:features :io :js-ffi :state)
        match event
          (:stdout line)
            do
              swap! out-lines $ fn (xs) (.append xs line)
              , &unit
          (:stderr line)
            do
              swap! err-lines $ fn (xs) (.append xs line)
              , &unit
          (:exit result)
            do
              assert= ([] "|native-stdin\n" "|env=native-env-ok\n") (deref out-lines)
              assert= ([] "|native-err\n") (deref err-lines)
              assert=
                ProcessResult :exit-code (Some 5) :signal None :success? false :stdout | :stderr | :timed-out? false
                , result
              println |native-structured-exit-ok
          (:error err)
            raise $ str "|unexpected error in native stream 1: " (format-process-error err)
    res2 $ stream-process!
      [] |sh |-c "|exec sleep 3"
      struct-with default-process-options (:timeout-ms (Some 60))
      fn (event)
        fn-type $ Fn ProcessStreamEvent (-> Unit) (:features :io :js-ffi :state)
        match event
          (:error err)
            match err
              (:timeout ms)
                do
                  assert= 60 ms
                  println |native-structured-timeout-ok
              _ $ raise "|expected :timeout error in native stream 2"
          (:exit _) (raise "|unexpected :exit in timed-out native stream 2")
          _ &unit
    res3 $ stream-process!
      [] |sh |-c "|printf 'ready\\n'; exec sleep 5"
      , default-process-options
      fn (event)
        fn-type $ Fn ProcessStreamEvent (-> Unit) (:features :io :js-ffi :state)
        match event
          (:error err)
            match err
              (:cancelled reason)
                do
                  assert= |structured-smoke-cancel reason
                  println |native-structured-cancel-ok
              _ $ raise "|expected :cancelled error in native stream 3"
          (:exit _) (raise "|unexpected :exit in cancelled native stream 3")
          _ &unit
  assert= true $ .ok? res1
  assert= true $ .ok? res2
  match res3
    (:ok task)
      let
          _ $ set-timeout! 80 $ fn ()
            .cancel-with! task |structured-smoke-cancel
            , &unit
        , &unit
    (:err err)
      raise $ format-process-error err
  println |structured-process-streams-started

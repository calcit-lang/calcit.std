{}
  :about "|Machine-generated Snapshot by calcit-bindgen import-wit for calcit:std-date/ops@0.1.0. Do not edit directly."
  :package |calcit
  :entries $ {} $ :default
    {} (:description "|Typed Calcit Snapshot bindings for calcit:std-date/ops@0.1.0.")
      :init-fn 'calcit.std.date.wit/main!
      :mode :native
      :reload-fn 'calcit.std.date.wit/reload!
      :feature-policy $ {}
      :modules $ []
      :type-slots $ {}
  :files $ {} $ 'calcit.std.date.wit
    %{} 'FileEntry
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.date.wit
      :defs $ {}
        'DateParts $ %{} 'CodeEntry (:doc "|Calendar date and time fields extracted from a Unix epoch millisecond timestamp.")
          :code $ quote $ defstruct DateParts (:year Int32) (:month UInt32) (:day UInt32) (:hour UInt32) (:minute UInt32) (:second UInt32) (:millisecond UInt32) (:weekday-mon0 UInt32)
          :examples $ []
          :schema $ quote StructDef
        'format-offset $ %{} 'CodeEntry (:doc "|Format a Unix epoch millisecond timestamp at a fixed timezone offset (minutes east of UTC, strictly between -1440 and 1440, e.g. `480` for `UTC+08:00`) using a `chrono` strftime pattern.")
          :code $ quote $ defwasm-import format-offset (timestamp-ms offset-minutes pattern) |calcit:std-date/ops@0.1.0 |format-offset
          :examples $ []
          :schema $ quote $ Fn Int64 Int32 String (-> (Result String String))
        'format-utc $ %{} 'CodeEntry (:doc "|Format a Unix epoch millisecond timestamp in UTC (`+00:00`) using a `chrono` strftime pattern.")
          :code $ quote $ defwasm-import format-utc (timestamp-ms pattern) |calcit:std-date/ops@0.1.0 |format-utc
          :examples $ []
          :schema $ quote $ Fn Int64 String (-> (Result String String))
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! () 0
          :examples $ []
          :schema $ quote $ Fn (-> Number)
        'offset-parts $ %{} 'CodeEntry (:doc "|Extract calendar fields at a fixed timezone offset (minutes east of UTC, strictly between -1440 and 1440, e.g. `480` for `UTC+08:00`) from a Unix epoch millisecond timestamp.")
          :code $ quote $ defwasm-import offset-parts (timestamp-ms offset-minutes) |calcit:std-date/ops@0.1.0 |offset-parts
          :examples $ []
          :schema $ quote $ Fn Int64 Int32 (-> (Result calcit.std.date.wit/DateParts String))
        'parse-rfc3339-ms $ %{} 'CodeEntry (:doc "|Parse an RFC 3339 timestamp string (`Z` or explicit `+/-HH:MM` offset) into Unix epoch milliseconds.")
          :code $ quote $ defwasm-import parse-rfc3339-ms (text) |calcit:std-date/ops@0.1.0 |parse-rfc3339-ms
          :examples $ []
          :schema $ quote $ Fn String (-> (Result Int64 String))
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! () 0
          :examples $ []
          :schema $ quote $ Fn (-> Number)
        'to-rfc3339-utc $ %{} 'CodeEntry (:doc "|Format a Unix epoch millisecond timestamp as a canonical UTC RFC 3339 string (`YYYY-MM-DDTHH:MM:SS.sssZ`).")
          :code $ quote $ defwasm-import to-rfc3339-utc (timestamp-ms) |calcit:std-date/ops@0.1.0 |to-rfc3339-utc
          :examples $ []
          :schema $ quote $ Fn Int64 (-> (Result String String))
        'utc-parts $ %{} 'CodeEntry (:doc "|Extract UTC (`+00:00`) calendar fields from a Unix epoch millisecond timestamp.")
          :code $ quote $ defwasm-import utc-parts (timestamp-ms) |calcit:std-date/ops@0.1.0 |utc-parts
          :examples $ []
          :schema $ quote $ Fn Int64 (-> (Result calcit.std.date.wit/DateParts String))

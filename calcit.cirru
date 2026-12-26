
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |calcit.std
  :entries $ {}
    :browser-process $ {} (:init-fn 'calcit.std.test.process-js/main!) (:reload-fn 'calcit.std.test.process-js/main!) (:target :browser)
      :feature-policy $ {} $ :dynamic :error
      :modules $ []
    :default $ {} (:init-fn 'calcit.std.test/main!) (:reload-fn 'calcit.std.test/reload!) (:target :native)
      :modules $ []
    :js-process $ {} (:init-fn 'calcit.std.test.process-js/main!) (:reload-fn 'calcit.std.test.process-js/main!) (:target :node)
      :feature-policy $ {} $ :dynamic :error
      :modules $ []
    :stream-process $ {} (:init-fn 'calcit.std.test.process/main!) (:reload-fn 'calcit.std.test.process/main!) (:target :native)
      :modules $ []
  :files $ {}
    'calcit.std.cirru-edn $ %{} 'FileEntry
      :defs $ {}
        'AstNode $ %{} 'CodeEntry (:doc "|Indexed Cirru syntax node stored in flat arena")
          :code $ quote $ defenum AstNode (:leaf String)
            :list $ List Number
          :schema $ quote EnumDef
        'CirruLineFrame $ %{} 'CodeEntry
          :doc "|Active line/paren frame while parsing Cirru indentation and $"
          :code $ quote $ defstruct CirruLineFrame (:depth Number) (:is-dollar Bool)
            :items $ List Number
          :schema $ quote StructDef
        'CirruParseResult $ %{} 'CodeEntry
          :doc "|Parsed Cirru AST output storing root list indices and node arena"
          :code $ quote $ defstruct CirruParseResult
            :roots $ List Number
            :nodes $ List calcit.std.cirru-edn/AstNode
          :schema $ quote StructDef
        'CirruParseState $ %{} 'CodeEntry (:doc "|Internal parser state for Cirru syntax arena")
          :code $ quote $ defstruct CirruParseState
            :nodes $ List calcit.std.cirru-edn/AstNode
            :stack $ List calcit.std.cirru-edn/CirruLineFrame
            :roots $ List Number
          :schema $ quote StructDef
        'CirruTok $ %{} 'CodeEntry (:doc "|Lexical token on a single Cirru line")
          :code $ quote $ defenum CirruTok (:open) (:close) (:dollar) (:atom String)
          :schema $ quote EnumDef
        'EdnBuildState $ %{} 'CodeEntry
          :doc "|Arena accumulator while lowering Cirru AST into EdnNode"
          :code $ quote $ defstruct EdnBuildState
            :nodes $ List calcit.std.cirru-edn/EdnNode
          :schema $ quote StructDef
        'EdnDoc $ %{} 'CodeEntry (:doc "|Arena-backed parsed Cirru EDN document")
          :code $ quote $ defstruct EdnDoc (:root Number)
            :nodes $ List calcit.std.cirru-edn/EdnNode
          :schema $ quote StructDef
        'EdnMapPair $ %{} 'CodeEntry
          :doc "|Key and value EdnNode indices inside an EdnDoc map"
          :code $ quote $ defstruct EdnMapPair (:key Number) (:val Number)
          :schema $ quote StructDef
        'EdnNode $ %{} 'CodeEntry
          :doc "|Non-recursive indexed Cirru EDN node referencing child arena indices"
          :code $ quote $ defenum EdnNode (:nil) (:bool Bool) (:number Number) (:tag String) (:string String)
            :vec $ List Number
            :map $ List Number
            :tuple $ List Number
            :set $ List Number
          :schema $ quote EnumDef
        'EdnStep $ %{} 'CodeEntry
          :doc "|Result step carrying built EdnNode index and updated EdnBuildState"
          :code $ quote $ defstruct EdnStep (:idx Number) (:st calcit.std.cirru-edn/EdnBuildState)
          :schema $ quote StructDef
        'ScanTextStep $ %{} 'CodeEntry (:doc "|Scanned token text and next character cursor")
          :code $ quote $ defstruct ScanTextStep (:text String) (:next Number)
          :schema $ quote StructDef
        'add-cirru-node $ %{} 'CodeEntry
          :doc "|Append a AstNode and attach its index to parent frame or roots"
          :code $ quote $ defn add-cirru-node (st node)
            let
                idx $ &list:count $ :nodes st
                next-nodes $ append (:nodes st) node
                stack $ :stack st
                sn $ &list:count stack
              if (&= sn 0)
                -> st (assoc :nodes next-nodes)
                  assoc :roots $ append (:roots st) idx
                let
                    top $ &list:nth stack $ &- sn 1
                    rest-stack $ &list:slice stack 0 $ &- sn 1
                    next-top $ assoc top :items $ append (:items top) idx
                  -> st (assoc :nodes next-nodes)
                    assoc :stack $ append rest-stack next-top
          :schema $ quote $ Fn CirruParseState AstNode (-> CirruParseState)
        'add-edn-node $ %{} 'CodeEntry
          :doc "|Append an EdnNode to build state returning EdnStep"
          :code $ quote $ defn add-edn-node (st node)
            let
                idx $ &list:count $ :nodes st
                next-st $ assoc st :nodes $ append (:nodes st) node
              EdnStep :idx idx :st next-st
          :schema $ quote $ Fn EdnBuildState EdnNode (-> EdnStep)
        'apply-line-toks $ %{} 'CodeEntry
          :doc "|Feed tokens for one physical line into CirruParseState"
          :code $ quote $ defn apply-line-toks (st toks idx total depth paren-level)
            if (&>= idx total)
              if (&= paren-level 0) (Result :ok st) (Result :err "|Unclosed '(' in Cirru EDN line")
              let
                  tok $ &list:nth toks idx
                match tok
                  (:atom s)
                    recur
                      add-cirru-node st $ AstNode :leaf s
                      , toks (&+ idx 1) total depth paren-level
                  (:open)
                    let
                        frame $ CirruLineFrame :depth depth :is-dollar false :items $ []
                      recur
                        assoc st :stack $ append (:stack st) frame
                        , toks (&+ idx 1) total depth $ &+ paren-level 1
                  (:dollar)
                    let
                        frame $ CirruLineFrame :depth depth :is-dollar true :items $ []
                      recur
                        assoc st :stack $ append (:stack st) frame
                        , toks (&+ idx 1) total depth paren-level
                  (:close)
                    if (&<= paren-level 0) (Result :err "|Unexpected ')' in Cirru EDN line")
                      match (pop-paren-frame st depth)
                        (:ok next-st)
                          recur next-st toks (&+ idx 1) total depth $ &- paren-level 1
                        (:err msg) (Result :err msg)
          :schema $ quote $ Fn CirruParseState (List CirruTok) Number Number Number Number
            -> $ Result CirruParseState String
        'as-bool $ %{} 'CodeEntry (:doc "|Read Bool from EdnNode at idx")
          :code $ quote $ defn as-bool (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:bool v) (Result :ok v)
              _ $ Result :err "|Expected Bool in Cirru EDN"
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result Bool String
        'as-number $ %{} 'CodeEntry (:doc "|Read Number from EdnNode at idx")
          :code $ quote $ defn as-number (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:number v) (Result :ok v)
              _ $ Result :err "|Expected Number in Cirru EDN"
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result Number String
        'as-opt-string $ %{} 'CodeEntry
          :doc "|Read Option String from EdnNode (:nil or :string) at idx"
          :code $ quote $ defn as-opt-string (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:nil) (Result :ok None)
              (:string s)
                Result :ok $ Some s
              _ $ Result :err "|Expected String or nil in Cirru EDN"
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result (Option String) String
        'as-string $ %{} 'CodeEntry (:doc "|Read String from EdnNode at idx")
          :code $ quote $ defn as-string (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:string s) (Result :ok s)
              _ $ Result :err "|Expected String in Cirru EDN"
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result String String
        'as-tag $ %{} 'CodeEntry
          :doc "|Read Tag string (without leading ':' or quote) from EdnNode at idx"
          :code $ quote $ defn as-tag (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:tag t) (Result :ok t)
              _ $ Result :err "|Expected Tag in Cirru EDN"
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result String String
        'as-tuple $ %{} 'CodeEntry (:doc "|Read Tuple child indices from EdnNode at idx")
          :code $ quote $ defn as-tuple (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:tuple xs) (Result :ok xs)
              _ $ Result :err "|Expected :: Tuple in Cirru EDN"
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result (List Number) String
        'as-vec $ %{} 'CodeEntry (:doc "|Read Vector child indices from EdnNode at idx")
          :code $ quote $ defn as-vec (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:vec xs) (Result :ok xs)
              _ $ Result :err "|Expected [] Vector in Cirru EDN"
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result (List Number) String
        'cat $ %{} 'CodeEntry (:doc "|Concatenate a list of strings")
          :code $ quote $ defn cat (xs)
            foldl xs | $ fn (acc item) (&str:concat acc item)
          :schema $ quote $ Fn (List String) (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |basic)
            :code $ quote $ assert=
              cat $ [] |a |b |c
              , |abc
        'close-frames-to-depth $ %{} 'CodeEntry
          :doc "|Close all open stack frames with depth >= target"
          :code $ quote $ defn close-frames-to-depth (st target)
            let
                stack $ :stack st
                sn $ &list:count stack
              if (&= sn 0) st $ let
                  top $ &list:nth stack $ &- sn 1
                if
                  &>= (:depth top) target
                  recur (pop-top-frame st) target
                  , st
          :schema $ quote $ Fn CirruParseState Number (-> CirruParseState)
        'count-leading-spaces $ %{} 'CodeEntry (:doc "|Count leading ASCII space characters in a line")
          :code $ quote $ defn count-leading-spaces (line idx n)
            if (&>= idx n) n $ if
              &=
                &str:slice line idx $ &+ idx 1
                , "| "
              recur line (&+ idx 1) n
              , idx
          :schema $ quote $ Fn String Number Number (-> Number)
        'eval-cirru-items $ %{} 'CodeEntry
          :doc "|Evaluate AstNode children into vec or set EdnNode"
          :code $ quote $ defn eval-cirru-items (cirru-nodes items idx total acc st depth kind)
            if (&>= idx total)
              let
                  node $ if (&= kind |set) (EdnNode :set acc) (EdnNode :vec acc)
                Result :ok $ add-edn-node st node
              match
                eval-cirru-node cirru-nodes (&list:nth items idx) st depth
                (:err msg) (Result :err msg)
                (:ok res)
                  recur cirru-nodes items (&+ idx 1) total
                    append acc $ :idx res
                    :st res
                    , depth kind
          :schema $ quote $ Fn (List AstNode) (List Number) Number Number (List Number) EdnBuildState Number String
            -> $ Result EdnStep String
        'eval-cirru-list $ %{} 'CodeEntry (:doc "|Evaluate a AstNode :list items into EdnNode")
          :code $ quote $ defn eval-cirru-list (cirru-nodes items st depth)
            if
              &<= (&list:count items) 0
              Result :err "|Empty list is invalid in Cirru EDN"
              let
                  head-node $ &list:nth cirru-nodes $ &list:nth items 0
                match head-node
                  (:list _)
                    Result :err "|Expected operator symbol at start of Cirru EDN list"
                  (:leaf op)
                    cond
                        &= op |do
                        let
                            cnt $ &list:count items
                          if (&<= cnt 1)
                            Result :ok $ add-edn-node st $ EdnNode :nil
                            eval-cirru-node cirru-nodes
                              &list:nth items $ &- cnt 1
                              , st $ &+ depth 1
                      (or (&= op |{}) (&= op |&{}))
                        eval-cirru-map cirru-nodes items 1 (&list:count items) ([]) st $ &+ depth 1
                      (or (&= op |[]) (or (&= op |') (&= op |list)))
                        eval-cirru-items cirru-nodes items 1 (&list:count items) ([]) st (&+ depth 1) |vec
                      (&= op |#{})
                        eval-cirru-items cirru-nodes items 1 (&list:count items) ([]) st (&+ depth 1) |set
                      (&= op |::)
                        eval-cirru-tuple cirru-nodes items st $ &+ depth 1
                      true $ Result :err $ &str:concat "|Unsupported Cirru EDN operator: " op
          :schema $ quote $ Fn (List AstNode) (List Number) EdnBuildState Number
            -> $ Result EdnStep String
        'eval-cirru-map $ %{} 'CodeEntry (:doc "|Evaluate {} pair list entries into EdnNode :map")
          :code $ quote $ defn eval-cirru-map (cirru-nodes items idx total acc st depth)
            if (&>= idx total)
              Result :ok $ add-edn-node st $ EdnNode :map acc
              let
                  entry-node $ &list:nth cirru-nodes $ &list:nth items idx
                match entry-node
                  (:leaf _) (Result :err "|Expected (key val) pair inside {} map")
                  (:list pair)
                    if
                      not $ &= (&list:count pair) 2
                      Result :err "|Expected 2-element pair inside {} map"
                      match
                        eval-cirru-node cirru-nodes (&list:nth pair 0) st depth
                        (:err msg) (Result :err msg)
                        (:ok k-res)
                          match
                            eval-cirru-node cirru-nodes (&list:nth pair 1) (:st k-res) depth
                            (:err msg) (Result :err msg)
                            (:ok v-res)
                              let
                                  next-acc $ append
                                    append acc $ :idx k-res
                                    :idx v-res
                                recur cirru-nodes items (&+ idx 1) total next-acc (:st v-res) depth
          :schema $ quote $ Fn (List AstNode) (List Number) Number Number (List Number) EdnBuildState Number
            -> $ Result EdnStep String
        'eval-cirru-node $ %{} 'CodeEntry
          :doc "|Evaluate a single AstNode at node-idx into EdnNode arena"
          :code $ quote $ defn eval-cirru-node (cirru-nodes node-idx st depth)
            if (&> depth 64) (Result :err "|Cirru EDN nesting depth exceeds 64")
              match (&list:nth cirru-nodes node-idx)
                (:leaf s)
                  let
                      len $ &str:count s
                    cond
                        &= s |nil
                        Result :ok $ add-edn-node st $ EdnNode :nil
                      (&= s |true)
                        Result :ok $ add-edn-node st $ EdnNode :bool true
                      (&= s |false)
                        Result :ok $ add-edn-node st $ EdnNode :bool false
                      (and (&> len 0) (&= (&str:slice s 0 1) ||))
                        Result :ok $ add-edn-node st $ EdnNode :string (&str:slice s 1 len)
                      (and (&> len 1) (or (&= (&str:slice s 0 1) |:) (&= (&str:slice s 0 1) |')))
                        Result :ok $ add-edn-node st $ EdnNode :tag (&str:slice s 1 len)
                      true $ match (parse-float s)
                        (:ok n)
                          Result :ok $ add-edn-node st $ EdnNode :number n
                        (:err _)
                          Result :err $ &str:concat "|Invalid Cirru EDN atom: " s
                (:list items) (eval-cirru-list cirru-nodes items st depth)
          :schema $ quote $ Fn (List AstNode) Number EdnBuildState Number
            -> $ Result EdnStep String
        'eval-cirru-tuple $ %{} 'CodeEntry (:doc "|Evaluate :: tag payload... into EdnNode :tuple")
          :code $ quote $ defn eval-cirru-tuple (cirru-nodes items st depth)
            if
              &< (&list:count items) 2
              Result :err "|:: tuple requires at least a tag"
              match
                eval-cirru-items cirru-nodes items 1 (&list:count items) ([]) st depth |vec
                (:err msg) (Result :err msg)
                (:ok res)
                  let
                      vec-idx $ :idx res
                      next-st $ :st res
                    match
                      &list:nth (:nodes next-st) vec-idx
                      (:vec indices)
                        if
                          &< (&list:count indices) 1
                          Result :err "|:: tuple empty"
                          match
                            &list:nth (:nodes next-st) (&list:nth indices 0)
                            (:tag _)
                              Result :ok $ add-edn-node next-st $ EdnNode :tuple indices
                            _ $ Result :err "|:: tuple first element must be a tag"
                      _ $ Result :err "|Internal error evaluating :: tuple"
          :schema $ quote $ Fn (List AstNode) (List Number) EdnBuildState Number
            -> $ Result EdnStep String
        'fmt-bool $ %{} 'CodeEntry (:doc "|Format Bool literal as Cirru EDN token")
          :code $ quote $ defn fmt-bool (b) (if b |true |false)
          :schema $ quote $ Fn Bool (-> String)
        'fmt-map-entries $ %{} 'CodeEntry
          :doc "|Format rendered key/val entry strings into a single-line Cirru EDN map literal"
          :code $ quote $ defn fmt-map-entries (entries)
            if
              &= (&list:count entries) 0
              , |{} $ &str:concat "|{} " $ join-spaces entries
          :schema $ quote $ Fn (List String) (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |basic)
            :code $ quote $ do
              assert=
                fmt-map-entries $ []
                , |{}
              assert=
                fmt-map-entries $ [] |a=1 |b=2
                , "|{} a=1 b=2"
        'fmt-num $ %{} 'CodeEntry (:doc "|Format Number literal as native Cirru EDN token")
          :code $ quote $ defn fmt-num (n)
            let
                wrapped $ format-cirru-edn-as n Number
              &str:slice wrapped 3 $ &str:count wrapped
          :schema $ quote $ Fn Number (-> String)
        'fmt-opt-str $ %{} 'CodeEntry
          :doc "|Format Option String as nil or Cirru EDN string token"
          :code $ quote $ defn fmt-opt-str (o)
            match o
              (:none) |nil
              (:some s) (fmt-str s)
          :schema $ quote $ Fn (Option String) (-> String)
        'fmt-str $ %{} 'CodeEntry (:doc "|Format String as exact native Cirru EDN token")
          :code $ quote $ defn fmt-str (s)
            let
                wrapped $ format-cirru-edn-as s String
              &str:slice wrapped 3 $ &str:count wrapped
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |formats-plain-and-escaped-leaves)
            :code $ quote $ do
              assert= ||abc $ calcit.std.cirru-edn/fmt-str |abc
              assert= "|\"|a b\"" $ calcit.std.cirru-edn/fmt-str "|a b"
              assert= ||42 $ calcit.std.cirru-edn/fmt-str |42
              assert= "|\"|a\\\"b\\nc\"" $ calcit.std.cirru-edn/fmt-str "|a\"b\nc"
              assert= |:home $ calcit.std.cirru-edn/fmt-tag |home
              assert= |42 $ calcit.std.cirru-edn/fmt-num 42
              assert= |true $ calcit.std.cirru-edn/fmt-bool true
              assert= |false $ calcit.std.cirru-edn/fmt-bool false
              assert= |nil $ calcit.std.cirru-edn/fmt-opt-str None
              assert= ||ok $ calcit.std.cirru-edn/fmt-opt-str $ Some |ok
            :tags $ #{} :unit
        'fmt-tag $ %{} 'CodeEntry (:doc "|Format Tag name string as :tag token")
          :code $ quote $ defn fmt-tag (t) (&str:concat |: t)
          :schema $ quote $ Fn String (-> String)
        'join-spaces $ %{} 'CodeEntry
          :doc "|Join a list of non-empty strings with single spaces"
          :code $ quote $ defn join-spaces (xs)
            foldl xs | $ fn (acc item)
              if (&= acc |) item $ &str:concat (&str:concat acc "| ") item
          :schema $ quote $ Fn (List String) (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |basic)
            :code $ quote $ do
              assert=
                join-spaces $ []
                , |
              assert=
                join-spaces $ [] |a |b |c
                , "|a b c"
        'map-get-tag $ %{} 'CodeEntry
          :doc "|Find value index for a :tag key inside EdnNode :map"
          :code $ quote $ defn map-get-tag (doc map-idx key-tag)
            match
              &list:nth (:nodes doc) map-idx
              (:map flat)
                map-get-tag-loop doc flat 0 (&list:count flat) key-tag
              _ None
          :schema $ quote $ Fn EdnDoc Number String
            -> $ Option Number
        'map-get-tag-loop $ %{} 'CodeEntry
          :doc "|Linear scan of alternating key/val indices in EdnNode :map"
          :code $ quote $ defn map-get-tag-loop (doc flat idx total key-tag)
            if
              &>= (&+ idx 1) total
              , None $ let
                  k-idx $ &list:nth flat idx
                  v-idx $ &list:nth flat $ &+ idx 1
                match
                  &list:nth (:nodes doc) k-idx
                  (:tag k)
                    if (&= k key-tag) (Some v-idx)
                      recur doc flat (&+ idx 2) total key-tag
                  _ $ recur doc flat (&+ idx 2) total key-tag
          :schema $ quote $ Fn EdnDoc (List Number) Number Number String
            -> $ Option Number
        'map-pairs $ %{} 'CodeEntry (:doc "|Extract list of EdnMapPair from EdnNode :map")
          :code $ quote $ defn map-pairs (doc map-idx)
            match
              &list:nth (:nodes doc) map-idx
              (:map flat)
                Result :ok $ map-pairs-loop flat 0 (&list:count flat) ([])
              _ $ Result :err "|Expected {} Map in Cirru EDN"
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result (List EdnMapPair) String
        'map-pairs-loop $ %{} 'CodeEntry (:doc "|Build EdnMapPair list from flat map list")
          :code $ quote $ defn map-pairs-loop (flat idx total acc)
            if
              &>= (&+ idx 1) total
              , acc $ recur flat (&+ idx 2) total $ append acc
                EdnMapPair :key (&list:nth flat idx) :val $ &list:nth flat $ &+ idx 1
          :schema $ quote $ Fn (List Number) Number Number (List EdnMapPair)
            -> $ List EdnMapPair
        'node-at $ %{} 'CodeEntry (:doc "|Fetch EdnNode at index")
          :code $ quote $ defn node-at (doc idx)
            &list:nth (:nodes doc) idx
          :schema $ quote $ Fn EdnDoc Number (-> EdnNode)
        'parse-cirru-ast $ %{} 'CodeEntry (:doc "|Parse Cirru source text into CirruParseResult")
          :code $ quote $ defn parse-cirru-ast (text)
            let
                lines $ split-cr-lines text 0 0 (&str:count text) ([])
                init-st $ CirruParseState :nodes ([]) :stack ([]) :roots $ []
              parse-cirru-ast-lines lines 0 (&list:count lines) init-st
          :schema $ quote $ Fn String
            -> $ Result CirruParseResult String
        'parse-cirru-ast-lines $ %{} 'CodeEntry (:doc "|Fold physical lines into CirruParseState")
          :code $ quote $ defn parse-cirru-ast-lines (lines idx total st)
            if (&>= idx total)
              let
                  final-st $ close-frames-to-depth st 0
                Result :ok $ CirruParseResult :roots (:roots final-st) :nodes $ :nodes final-st
              let
                  line $ &list:nth lines idx
                  len $ &str:count line
                  spaces $ count-leading-spaces line 0 len
                if
                  or (&>= spaces len)
                    &=
                      &str:slice line spaces $ &+ spaces 1
                      , |;
                  recur lines (&+ idx 1) total st
                  if
                    not $ &= (bit-and spaces 1) 0
                    Result :err "|Odd indentation in Cirru EDN"
                    match
                      tokenize-line line spaces len $ []
                      (:err msg) (Result :err msg)
                      (:ok toks)
                        if
                          &= (&list:count toks) 0
                          recur lines (&+ idx 1) total st
                          let
                              depth $ bit-shr spaces 1
                              st1 $ close-frames-to-depth st depth
                              stack1 $ :stack st1
                              sn $ &list:count stack1
                              parent-depth $ if (&= sn 0) -1 $ :depth
                                &list:nth stack1 $ &- sn 1
                            if
                              &> depth $ &+ parent-depth 1
                              Result :err "|Invalid indentation jump in Cirru EDN"
                              let
                                  line-frame $ CirruLineFrame :depth depth :is-dollar false :items $ []
                                  st2 $ assoc st1 :stack $ append stack1 line-frame
                                match
                                  apply-line-toks st2 toks 0 (&list:count toks) depth 0
                                  (:err msg) (Result :err msg)
                                  (:ok next-st)
                                    recur lines (&+ idx 1) total next-st
          :schema $ quote $ Fn (List String) Number Number CirruParseState
            -> $ Result CirruParseResult String
        'parse-cirru-edn-doc $ %{} 'CodeEntry
          :doc "|Parse full Cirru EDN text (single-line or indented) into EdnDoc"
          :code $ quote $ defn parse-cirru-edn-doc (text)
            match (parse-cirru-ast text)
              (:err msg) (Result :err msg)
              (:ok parsed)
                let
                    roots $ :roots parsed
                    cirru-nodes $ :nodes parsed
                  if
                    not $ &= (&list:count roots) 1
                    Result :err "|Expected single Cirru EDN root expression"
                    let
                        st0 $ EdnBuildState :nodes $ []
                      match
                        eval-cirru-node cirru-nodes (&list:nth roots 0) st0 0
                        (:err msg) (Result :err msg)
                        (:ok res)
                          Result :ok $ EdnDoc :root (:idx res) :nodes $ :nodes (:st res)
          :schema $ quote $ Fn String
            -> $ Result EdnDoc String
          :tests $ []
            %{} 'TestEntry (:name |roundtrip-and-errors)
              :code $ quote $ let
                  doc1 $ .unwrap $ parse-cirru-edn-doc "|:: :user/sign-up $ [] |alice |pw"
                  top1 $ .unwrap $ as-tuple doc1 (:root doc1)
                assert= (Result :ok |user/sign-up)
                  as-tag doc1 $ &list:nth top1 0
                let
                    arr $ .unwrap $ as-vec doc1 (&list:nth top1 1)
                  assert= (Result :ok |alice)
                    as-string doc1 $ &list:nth arr 0
                  assert= (Result :ok |pw)
                    as-string doc1 $ &list:nth arr 1
                let
                    multiline $ format-cirru-edn
                      {}
                        :sessions $ {}
                        :users $ {} $ |u1
                          {} (:id |u1) (:score -12.5) (:ok? true) (:empty |) (:esc "|a\nb \"q\"")
                      , false
                    doc2 $ .unwrap $ parse-cirru-edn-doc multiline
                    root2 $ :root doc2
                    users-idx $ .unwrap $ map-get-tag doc2 root2 |users
                    u-pairs $ .unwrap $ map-pairs doc2 users-idx
                    u1-val $ :val $ &list:nth u-pairs 0
                    esc-idx $ .unwrap $ map-get-tag doc2 u1-val |esc
                    score-idx $ .unwrap $ map-get-tag doc2 u1-val |score
                    ok-idx $ .unwrap $ map-get-tag doc2 u1-val |ok?
                    empty-idx $ .unwrap $ map-get-tag doc2 u1-val |empty
                  assert= (Result :ok "|a\nb \"q\"") (as-string doc2 esc-idx)
                  assert= (Result :ok -12.5) (as-number doc2 score-idx)
                  assert= (Result :ok true) (as-bool doc2 ok-idx)
                  assert= (Result :ok |) (as-string doc2 empty-idx)
                assert "|unclosed paren returns Err" $ .err? $ parse-cirru-edn-doc "|:: :user/sign-up ([] |a"
                assert "|empty doc returns Err" $ .err? $ parse-cirru-edn-doc "|   \n; comment only\n"
              :tags $ #{} :unit
            %{} 'TestEntry (:name |parses-ws-edn-and-indented-storage)
              :code $ quote $ do
                let
                    wire-res $ calcit.std.cirru-edn/parse-cirru-edn-doc "|:: :router/change $ {} (:name :home) (:title \"|Home\")"
                    doc $ .unwrap wire-res
                    items $ .unwrap $ calcit.std.cirru-edn/as-tuple doc (:root doc)
                    op-tag $ .unwrap $ calcit.std.cirru-edn/as-tag doc
                      .unwrap $ get items 0
                    payload-idx $ .unwrap $ get items 1
                    name-idx $ .unwrap $ calcit.std.cirru-edn/map-get-tag doc payload-idx |name
                    title-idx $ .unwrap $ calcit.std.cirru-edn/map-get-tag doc payload-idx |title
                  assert= |router/change op-tag
                  assert= |home $ .unwrap $ calcit.std.cirru-edn/as-tag doc name-idx
                  assert= |Home $ .unwrap $ calcit.std.cirru-edn/as-string doc title-idx
                let
                    snap-text "|{} (:sessions ({}))\n  :users $ {} $ |u1\n    {} (:id |u1) (:active? true) (:score 42) (:note nil)\n"
                    snap $ .unwrap $ calcit.std.cirru-edn/parse-cirru-edn-doc snap-text
                    users-idx $ .unwrap $ calcit.std.cirru-edn/map-get-tag snap (:root snap) |users
                    pairs $ .unwrap $ calcit.std.cirru-edn/map-pairs snap users-idx
                    p0 $ .unwrap $ get pairs 0
                    u1-idx $ :val p0
                    active-idx $ .unwrap $ calcit.std.cirru-edn/map-get-tag snap u1-idx |active?
                    score-idx $ .unwrap $ calcit.std.cirru-edn/map-get-tag snap u1-idx |score
                    note-idx $ .unwrap $ calcit.std.cirru-edn/map-get-tag snap u1-idx |note
                  assert= |u1 $ .unwrap $ calcit.std.cirru-edn/as-string snap (:key p0)
                  assert= true $ .unwrap $ calcit.std.cirru-edn/as-bool snap active-idx
                  assert= 42 $ .unwrap $ calcit.std.cirru-edn/as-number snap score-idx
                  assert= None $ .unwrap $ calcit.std.cirru-edn/as-opt-string snap note-idx
                  assert= (Some |u1)
                    .unwrap $ calcit.std.cirru-edn/as-opt-string snap $ :key p0
              :tags $ #{} :unit
            %{} 'TestEntry (:name |rejects-invalid-cirru-edn)
              :code $ quote $ do
                assert= true $
                  calcit.std.cirru-edn/parse-cirru-edn-doc "|\"unclosed"
                  , .err?
                assert= true $
                  calcit.std.cirru-edn/parse-cirru-edn-doc |
                  , .err?
              :tags $ #{} :unit
        'pop-paren-frame $ %{} 'CodeEntry
          :doc "|Close dollar frames until matching open-paren frame at same depth"
          :code $ quote $ defn pop-paren-frame (st depth)
            let
                stack $ :stack st
                sn $ &list:count stack
              if (&= sn 0) (Result :err "|Unmatched ')' in Cirru EDN")
                let
                    top $ &list:nth stack $ &- sn 1
                  if
                    not $ &= (:depth top) depth
                    Result :err "|Mismatched ')' depth in Cirru EDN"
                    let
                        next-st $ pop-top-frame st
                      if (:is-dollar top) (recur next-st depth) (Result :ok next-st)
          :schema $ quote $ Fn CirruParseState Number
            -> $ Result CirruParseState String
        'pop-top-frame $ %{} 'CodeEntry
          :doc "|Finalize top frame into AstNode :list and append its index to enclosing frame or roots"
          :code $ quote $ defn pop-top-frame (st)
            let
                stack $ :stack st
                sn $ &list:count stack
                top $ &list:nth stack $ &- sn 1
                rest-stack $ &list:slice stack 0 $ &- sn 1
                list-idx $ &list:count $ :nodes st
                next-nodes $ append (:nodes st)
                  AstNode :list $ :items top
                rsn $ &list:count rest-stack
              if (&= rsn 0)
                -> st (assoc :nodes next-nodes)
                  assoc :stack $ []
                  assoc :roots $ append (:roots st) list-idx
                let
                    parent $ &list:nth rest-stack $ &- rsn 1
                    prefix $ &list:slice rest-stack 0 $ &- rsn 1
                    next-parent $ assoc parent :items $ append (:items parent) list-idx
                  -> st (assoc :nodes next-nodes)
                    assoc :stack $ append prefix next-parent
          :schema $ quote $ Fn CirruParseState (-> CirruParseState)
        'scan-atom $ %{} 'CodeEntry
          :doc "|Scan an unquoted Cirru atom token until space or paren"
          :code $ quote $ defn scan-atom (line start idx n)
            if (&>= idx n)
              ScanTextStep :text (&str:slice line start idx) :next idx
              let
                  ch $ &str:slice line idx $ &+ idx 1
                if
                  or (&= ch "| ")
                    or (&= ch "|(") (&= ch "|)")
                  ScanTextStep :text (&str:slice line start idx) :next idx
                  recur line start (&+ idx 1) n
          :schema $ quote $ Fn String Number Number Number (-> ScanTextStep)
        'scan-quoted $ %{} 'CodeEntry
          :doc "|Scan a double-quoted Cirru token handling escape sequences"
          :code $ quote $ defn scan-quoted (line idx n acc)
            if (&>= idx n) (Result :err "|Unterminated quoted string in Cirru EDN")
              let
                  ch $ &str:slice line idx $ &+ idx 1
                cond
                    &= ch "|\""
                    Result :ok $ ScanTextStep :text acc :next $ &+ idx 1
                  (&= ch |\)
                    if
                      &>= (&+ idx 1) n
                      Result :err "|Trailing backslash inside Cirru EDN string"
                      let
                          esc $ &str:slice line (&+ idx 1) (&+ idx 2)
                          next-idx $ &+ idx 2
                        cond
                            &= esc "|\""
                            recur line next-idx n $ &str:concat acc "|\""
                          (&= esc |\)
                            recur line next-idx n $ &str:concat acc |\
                          (&= esc |n)
                            recur line next-idx n $ &str:concat acc "|\n"
                          (&= esc |t)
                            recur line next-idx n $ &str:concat acc "|\t"
                          (&= esc |r)
                            recur line next-idx n $ &str:concat acc "|"
                          true $ Result :err $ &str:concat "|Unsupported escape in Cirru EDN: \\" esc
                  true $ recur line (&+ idx 1) n $ &str:concat acc ch
          :schema $ quote $ Fn String Number Number String
            -> $ Result ScanTextStep String
        'split-cr-lines $ %{} 'CodeEntry (:doc "|Split text into lines stripping optional CR")
          :code $ quote $ defn split-cr-lines (text start idx n acc)
            if (&>= idx n)
              if (&< start n)
                let
                    raw $ &str:slice text start n
                    rlen $ &str:count raw
                    clean $ if
                      and (&> rlen 0)
                        &=
                          &str:slice raw (&- rlen 1) rlen
                          , "|"
                      &str:slice raw 0 $ &- rlen 1
                      , raw
                  append acc clean
                , acc
              if
                &=
                  &str:slice text idx $ &+ idx 1
                  , "|\n"
                let
                    raw $ &str:slice text start idx
                    rlen $ &str:count raw
                    clean $ if
                      and (&> rlen 0)
                        &=
                          &str:slice raw (&- rlen 1) rlen
                          , "|"
                      &str:slice raw 0 $ &- rlen 1
                      , raw
                  recur text (&+ idx 1) (&+ idx 1) n $ append acc clean
                recur text start (&+ idx 1) n acc
          :schema $ quote $ Fn String Number Number Number (List String)
            -> $ List String
        'tokenize-line $ %{} 'CodeEntry (:doc "|Tokenize a single physical Cirru line")
          :code $ quote $ defn tokenize-line (line idx n acc)
            if (&>= idx n) (Result :ok acc)
              let
                  ch $ &str:slice line idx $ &+ idx 1
                cond
                    &= ch "| "
                    recur line (&+ idx 1) n acc
                  (&= ch |;) (Result :ok acc)
                  (&= ch "|(")
                    recur line (&+ idx 1) n $ append acc $ CirruTok :open
                  (&= ch "|)")
                    recur line (&+ idx 1) n $ append acc $ CirruTok :close
                  (&= ch |$)
                    let
                        is-delim $ or
                          &= (&+ idx 1) n
                          let
                              next-ch $ &str:slice line (&+ idx 1) (&+ idx 2)
                            or (&= next-ch "| ") (&= next-ch "|)")
                      if is-delim
                        recur line (&+ idx 1) n $ append acc $ CirruTok :dollar
                        let
                            atom-res $ scan-atom line idx (&+ idx 1) n
                          recur line (:next atom-res) n $ append acc $ CirruTok :atom (:text atom-res)
                  (&= ch "|\"")
                    match
                      scan-quoted line (&+ idx 1) n |
                      (:err msg) (Result :err msg)
                      (:ok res)
                        recur line (:next res) n $ append acc $ CirruTok :atom (:text res)
                  true $ let
                      atom-res $ scan-atom line idx (&+ idx 1) n
                      atom-s $ :text atom-res
                      next-idx $ :next atom-res
                    if (&= atom-s |,) (recur line next-idx n acc)
                      recur line next-idx n $ append acc $ CirruTok :atom atom-s
          :schema $ quote $ Fn String Number Number (List CirruTok)
            -> $ Result (List CirruTok) String
      :ns $ %{} 'NsEntry
        :doc "|Pure Static Core Cirru EDN parser and leaf formatter for WASI components"
        :code $ quote $ ns calcit.std.cirru-edn
    'calcit.std.compress.wit $ %{} 'FileEntry
      :defs $ {}
        'deflate-compress $ %{} 'CodeEntry
          :doc "|Compress raw bytes into a raw RFC 1951 DEFLATE byte stream."
          :code $ quote $ defwasm-import deflate-compress (input) |calcit:std-compress/ops@0.1.0 |deflate-compress
          :schema $ quote $ Fn Buffer (-> Buffer)
        'deflate-decompress $ %{} 'CodeEntry
          :doc "|Decompress a raw RFC 1951 DEFLATE byte stream, enforcing an upper bound of max-bytes on decompressed output."
          :code $ quote $ defwasm-import deflate-decompress (input max-bytes) |calcit:std-compress/ops@0.1.0 |deflate-decompress
          :schema $ quote $ Fn Buffer UInt32
            -> $ Result Buffer String
        'gzip-compress $ %{} 'CodeEntry
          :doc "|Compress raw bytes into a standard RFC 1952 Gzip byte stream."
          :code $ quote $ defwasm-import gzip-compress (input) |calcit:std-compress/ops@0.1.0 |gzip-compress
          :schema $ quote $ Fn Buffer (-> Buffer)
        'gzip-compress-text $ %{} 'CodeEntry
          :doc "|Compress a UTF-8 string into a standard RFC 1952 Gzip byte stream."
          :code $ quote $ defwasm-import gzip-compress-text (input) |calcit:std-compress/ops@0.1.0 |gzip-compress-text
          :schema $ quote $ Fn String (-> Buffer)
        'gzip-decompress $ %{} 'CodeEntry
          :doc "|Decompress an RFC 1952 Gzip byte stream, enforcing an upper bound of max-bytes on decompressed output."
          :code $ quote $ defwasm-import gzip-decompress (input max-bytes) |calcit:std-compress/ops@0.1.0 |gzip-decompress
          :schema $ quote $ Fn Buffer UInt32
            -> $ Result Buffer String
        'gzip-decompress-text $ %{} 'CodeEntry
          :doc "|Decompress an RFC 1952 Gzip byte stream into a validated UTF-8 string, enforcing an upper bound of max-bytes on decompressed output."
          :code $ quote $ defwasm-import gzip-decompress-text (input max-bytes) |calcit:std-compress/ops@0.1.0 |gzip-decompress-text
          :schema $ quote $ Fn Buffer UInt32
            -> $ Result String String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.compress.wit
    'calcit.std.crypto $ %{} 'FileEntry
      :defs $ {}
        'Sha256State $ %{} 'CodeEntry
          :doc "|Eight 32-bit SHA-256 working/digest state words."
          :code $ quote $ defstruct Sha256State (:a Number) (:b Number) (:c Number) (:d Number) (:e Number) (:f Number) (:g Number) (:h Number)
          :schema $ quote StructDef
          :tags $ #{} :internal
        'append-be32 $ %{} 'CodeEntry
          :doc "|Append a 32-bit word as 4 big-endian bytes to a byte list."
          :code $ quote $ defn append-be32 (acc w)
            append
              append
                append
                  append acc $ bit-and (ushr32 w 24) 255
                  bit-and (ushr32 w 16) 255
                bit-and (ushr32 w 8) 255
              bit-and w 255
          :schema $ quote $ Fn (List Number) Number
            -> $ List Number
          :tags $ #{} :internal
        'concat-bytes $ %{} 'CodeEntry (:doc "|Concatenate two byte lists.")
          :code $ quote $ defn concat-bytes (a b)
            foldl b a $ fn (acc x) (append acc x)
          :schema $ quote $ Fn (List Number) (List Number)
            -> $ List Number
          :tags $ #{} :internal
        'hmac-sha256 $ %{} 'CodeEntry
          :doc "|Pure Static Core RFC 2104 / RFC 4231 HMAC-SHA-256 returning a 64-char lowercase hex digest."
          :code $ quote $ defn hmac-sha256 (key msg)
            let
                mac $ hmac-sha256-bytes (string->utf8-bytes key) (string->utf8-bytes msg)
              bytes->hex mac 0 32 |
          :schema $ quote $ Fn String String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |rfc4231-vectors)
            :code $ quote $ do
              assert= |5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843 $ calcit.std.crypto/hmac-sha256 |Jefe "|what do ya want for nothing?"
              let
                  key-20 $ [] 11 11 11 11 11 11 11 11 11 11 11 11 11 11 11 11 11 11 11 11
                  msg-1 $ calcit.std.pure/string->utf8-bytes "|Hi There"
                  mac-1 $ calcit.std.crypto/hmac-sha256-bytes key-20 msg-1
                assert= |b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7 $ calcit.std.pure/bytes->hex mac-1 0 32 |
              let
                  key-131 $ map (range 131)
                    fn (_) 170
                  msg-6 $ calcit.std.pure/string->utf8-bytes "|Test Using Larger Than Block-Size Key - Hash Key First"
                  mac-6 $ calcit.std.crypto/hmac-sha256-bytes key-131 msg-6
                assert= |60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54 $ calcit.std.pure/bytes->hex mac-6 0 32 |
            :tags $ #{} :unit
        'hmac-sha256-bytes $ %{} 'CodeEntry
          :doc "|Pure Static Core RFC 2104 / RFC 4231 HMAC-SHA-256 returning 32 raw bytes (0..255)."
          :code $ quote $ defn hmac-sha256-bytes (key-bytes msg-bytes)
            let
                k0 $ if
                  &> (&list:count key-bytes) 64
                  sha256-bytes key-bytes
                  , key-bytes
                k64 $ pad-key-64 k0
                ipad $ xor-bytes k64 54 0 64 $ []
                opad $ xor-bytes k64 92 0 64 $ []
                inner $ sha256-bytes $ concat-bytes ipad msg-bytes
              sha256-bytes $ concat-bytes opad inner
          :schema $ quote $ Fn (List Number) (List Number)
            -> $ List Number
        'num-at $ %{} 'CodeEntry
          :doc "|Internal Static Core helper reading a number from List<Number>."
          :code $ quote $ defn num-at (xs idx)
            match (.get xs idx)
              (:some v) v
              (:none) 0
          :schema $ quote $ Fn (List Number) Number (-> Number)
          :tags $ #{} :internal
        'pad-key-64 $ %{} 'CodeEntry
          :doc "|Pad a byte list with trailing zeros to 64 bytes for HMAC block size."
          :code $ quote $ defn pad-key-64 (bs)
            if
              &>= (&list:count bs) 64
              , bs $ recur $ append bs 0
          :schema $ quote $ Fn (List Number)
            -> $ List Number
          :tags $ #{} :internal
        'rotr32 $ %{} 'CodeEntry (:doc "|32-bit unsigned right rotation on signed i32.")
          :code $ quote $ defn rotr32 (x n)
            bit-or (ushr32 x n)
              bit-shl x $ &- 32 n
          :schema $ quote $ Fn Number Number (-> Number)
          :tags $ #{} :internal
        'sha256 $ %{} 'CodeEntry
          :doc "|Pure Static Core FIPS 180-4 SHA-256 lowercase 64-char hex digest of a UTF-8 String."
          :code $ quote $ defn sha256 (s)
            let
                digest $ sha256-bytes $ string->utf8-bytes s
              bytes->hex digest 0 32 |
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |fips180-4-vectors)
            :code $ quote $ do
              assert= |e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 $ calcit.std.crypto/sha256 |
              assert= |ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad $ calcit.std.crypto/sha256 |abc
              assert= |248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1 $ calcit.std.crypto/sha256 |abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq
            :tags $ #{} :unit
        'sha256-bytes $ %{} 'CodeEntry
          :doc "|Pure Static Core FIPS 180-4 SHA-256 returning 32 raw digest bytes (0..255)."
          :code $ quote $ defn sha256-bytes (bs)
            let
                padded $ sha256-pad-bytes bs
                ks $ sha256-k-list
                init-st $ Sha256State :a 1779033703 :b -1150833019 :c 1013904242 :d -1521486534 :e 1359893119 :f -1694144372 :g 528734635 :h 1541459225
                final-st $ sha256-process-blocks padded 0 (&list:count padded) init-st ks
                empty-out $ []
              append-be32
                append-be32
                  append-be32
                    append-be32
                      append-be32
                        append-be32
                          append-be32
                            append-be32 empty-out $ :a final-st
                            :b final-st
                          :c final-st
                        :d final-st
                      :e final-st
                    :f final-st
                  :g final-st
                :h final-st
          :schema $ quote $ Fn (List Number)
            -> $ List Number
        'sha256-k-list $ %{} 'CodeEntry
          :doc "|64 FIPS 180-4 SHA-256 round constants as signed 32-bit integers."
          :code $ quote $ defn sha256-k-list ()
            [] 1116352408 1899447441 -1245643825 -373957723 961987163 1508970993 -1841331548 -1424204075 -670586216 310598401 607225278 1426881987 1925078388 -2132889090 -1680079193 -1046744716 -459576895 -272742522 264347078 604807628 770255983 1249150122 1555081692 1996064986 -1740746414 -1473132947 -1341970488 -1084653625 -958395405 -710438585 113926993 338241895 666307205 773529912 1294757372 1396182291 1695183700 1986661051 -2117940946 -1838011259 -1564481375 -1474664885 -1035236496 -949202525 -778901479 -694614492 -200395387 275423344 430227734 506948616 659060556 883997877 958139571 1322822218 1537002063 1747873779 1955562222 2024104815 -2067236844 -1933114872 -1866530822 -1538233109 -1090935817 -965641998
          :schema $ quote $ Fn
            -> $ List Number
          :tags $ #{} :internal
        'sha256-pad-bytes $ %{} 'CodeEntry
          :doc "|Apply FIPS 180-4 padding with 64-bit big-endian bit length."
          :code $ quote $ defn sha256-pad-bytes (bs)
            let
                bit-len $ &* (&list:count bs) 8
                hi $ floor $ &/ bit-len 4294967296
                lo $ &- bit-len $ &* hi 4294967296
                padded $ sha256-zero-pad $ append bs 128
                b0 $ bit-and (ushr32 hi 24) 255
                b1 $ bit-and (ushr32 hi 16) 255
                b2 $ bit-and (ushr32 hi 8) 255
                b3 $ bit-and hi 255
                b4 $ bit-and (ushr32 lo 24) 255
                b5 $ bit-and (ushr32 lo 16) 255
                b6 $ bit-and (ushr32 lo 8) 255
                b7 $ bit-and lo 255
              append
                append
                  append
                    append
                      append
                        append
                          append (append padded b0) b1
                          , b2
                        , b3
                      , b4
                    , b5
                  , b6
                , b7
          :schema $ quote $ Fn (List Number)
            -> $ List Number
          :tags $ #{} :internal
        'sha256-process-blocks $ %{} 'CodeEntry
          :doc "|Fold 64-byte padded blocks through SHA-256 compression."
          :code $ quote $ defn sha256-process-blocks (bs offset total st ks)
            if (&>= offset total) st $ let
                w16 $ sha256-schedule-init bs offset 0 $ []
                w64 $ sha256-schedule-expand 16 w16
                comp $ sha256-round 0 st w64 ks
                next-st $ Sha256State :a
                  add32 (:a st) (:a comp)
                  , :b
                    add32 (:b st) (:b comp)
                    , :c
                      add32 (:c st) (:c comp)
                      , :d
                        add32 (:d st) (:d comp)
                        , :e
                          add32 (:e st) (:e comp)
                          , :f
                            add32 (:f st) (:f comp)
                            , :g
                              add32 (:g st) (:g comp)
                              , :h $ add32 (:h st) (:h comp)
              recur bs (&+ offset 64) total next-st ks
          :schema $ quote $ Fn (List Number) Number Number Sha256State (List Number) (-> Sha256State)
          :tags $ #{} :internal
        'sha256-round $ %{} 'CodeEntry
          :doc "|Execute 64 SHA-256 compression rounds on one 64-byte block."
          :code $ quote $ defn sha256-round (i st w ks)
            if (&>= i 64) st $ let
                a $ :a st
                b $ :b st
                c $ :c st
                d $ :d st
                e $ :e st
                f $ :f st
                g $ :g st
                h $ :h st
                s1 $ bit-xor (rotr32 e 6)
                  bit-xor (rotr32 e 11) (rotr32 e 25)
                ch $ bit-xor (bit-and e f)
                  bit-and (bit-not e) g
                temp1 $ add32
                  add32 (add32 h s1)
                    add32 ch $ num-at ks i
                  num-at w i
                s0 $ bit-xor (rotr32 a 2)
                  bit-xor (rotr32 a 13) (rotr32 a 22)
                maj $ bit-xor (bit-and a b)
                  bit-xor (bit-and a c) (bit-and b c)
                temp2 $ add32 s0 maj
                next-st $ Sha256State :a (add32 temp1 temp2) :b a :c b :d c :e (add32 d temp1) :f e :g f :h g
              recur (&+ i 1) next-st w ks
          :schema $ quote $ Fn Number Sha256State (List Number) (List Number) (-> Sha256State)
          :tags $ #{} :internal
        'sha256-schedule-expand $ %{} 'CodeEntry
          :doc "|Expand 16 SHA-256 message words to 64 schedule words."
          :code $ quote $ defn sha256-schedule-expand (i w)
            if (&>= i 64) w $ let
                w15 $ num-at w $ &- i 15
                w2 $ num-at w $ &- i 2
                w16 $ num-at w $ &- i 16
                w7 $ num-at w $ &- i 7
                s0 $ bit-xor (rotr32 w15 7)
                  bit-xor (rotr32 w15 18) (ushr32 w15 3)
                s1 $ bit-xor (rotr32 w2 17)
                  bit-xor (rotr32 w2 19) (ushr32 w2 10)
                wi $ add32 (add32 w16 s0) (add32 w7 s1)
              recur (&+ i 1) (append w wi)
          :schema $ quote $ Fn Number (List Number)
            -> $ List Number
          :tags $ #{} :internal
        'sha256-schedule-init $ %{} 'CodeEntry
          :doc "|Decode 16 big-endian 32-bit words from a 64-byte block."
          :code $ quote $ defn sha256-schedule-init (bs offset i acc)
            if (&>= i 16) acc $ let
                base $ &+ offset $ &* i 4
                b0 $ num-at bs base
                b1 $ num-at bs $ &+ base 1
                b2 $ num-at bs $ &+ base 2
                b3 $ num-at bs $ &+ base 3
                w $ bit-or (bit-shl b0 24)
                  bit-or (bit-shl b1 16)
                    bit-or (bit-shl b2 8) b3
              recur bs offset (&+ i 1) (append acc w)
          :schema $ quote $ Fn (List Number) Number Number (List Number)
            -> $ List Number
          :tags $ #{} :internal
        'sha256-zero-pad $ %{} 'CodeEntry
          :doc "|Append zero bytes until byte count mod 64 == 56."
          :code $ quote $ defn sha256-zero-pad (bs)
            if
              &=
                &number:rem (&list:count bs) 64
                , 56
              , bs $ recur $ append bs 0
          :schema $ quote $ Fn (List Number)
            -> $ List Number
          :tags $ #{} :internal
        'xor-bytes $ %{} 'CodeEntry
          :doc "|XOR every byte in a list with a constant byte mask."
          :code $ quote $ defn xor-bytes (bs mask i n acc)
            if (&>= i n) acc $ recur bs mask (&+ i 1) n $ append acc
              bit-xor (num-at bs i) mask
          :schema $ quote $ Fn (List Number) Number Number Number (List Number)
            -> $ List Number
          :tags $ #{} :internal
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.crypto $ :require
          calcit.std.pure :refer $ add32 ushr32 string->utf8-bytes bytes->hex
    'calcit.std.crypto.wit $ %{} 'FileEntry
      :defs $ {}
        'argon2id-hash $ %{} 'CodeEntry
          :doc "|Hash a password with Argon2id (m=19456 KiB, t=2, p=1) and caller-supplied salt (>= 8 bytes), returning a PHC string."
          :code $ quote $ defwasm-import argon2id-hash (password salt) |calcit:std-crypto/ops@0.1.0 |argon2id-hash
          :schema $ quote $ Fn Buffer Buffer
            -> $ Result String String
        'argon2id-hash-text $ %{} 'CodeEntry
          :doc "|Hash a UTF-8 password string with Argon2id (m=19456 KiB, t=2, p=1) and caller-supplied salt (>= 8 bytes), returning a PHC string."
          :code $ quote $ defn argon2id-hash-text (password salt)
            fn-type $ Fn String Buffer $ -> (Result String String)
            argon2id-hash (.to-utf8-bytes password) salt
          :schema $ quote $ Fn String Buffer
            -> $ Result String String
        'argon2id-verify $ %{} 'CodeEntry
          :doc "|Verify a password against an Argon2id PHC string in constant time."
          :code $ quote $ defwasm-import argon2id-verify (password phc-hash) |calcit:std-crypto/ops@0.1.0 |argon2id-verify
          :schema $ quote $ Fn Buffer String
            -> $ Result Bool String
        'argon2id-verify-text $ %{} 'CodeEntry
          :doc "|Verify a UTF-8 password string against an Argon2id PHC string in constant time."
          :code $ quote $ defn argon2id-verify-text (password phc-hash)
            fn-type $ Fn String String $ -> (Result Bool String)
            argon2id-verify (.to-utf8-bytes password) phc-hash
          :schema $ quote $ Fn String String
            -> $ Result Bool String
        'chacha20-poly1305-open $ %{} 'CodeEntry
          :doc "|Decrypt ChaCha20-Poly1305 `ciphertext` (32-byte key, 12-byte nonce, AAD), returning plaintext on authentic tag."
          :code $ quote $ defwasm-import chacha20-poly1305-open (key32 nonce12 aad ciphertext) |calcit:std-crypto/ops@0.1.0 |chacha20-poly1305-open
          :schema $ quote $ Fn Buffer Buffer Buffer Buffer
            -> $ Result Buffer String
        'chacha20-poly1305-seal $ %{} 'CodeEntry
          :doc "|Encrypt `plaintext` with ChaCha20-Poly1305 (32-byte key, 12-byte nonce, AAD), returning ciphertext || 16-byte tag."
          :code $ quote $ defwasm-import chacha20-poly1305-seal (key32 nonce12 aad plaintext) |calcit:std-crypto/ops@0.1.0 |chacha20-poly1305-seal
          :schema $ quote $ Fn Buffer Buffer Buffer Buffer
            -> $ Result Buffer String
        'constant-time-eq $ %{} 'CodeEntry
          :doc "|Compare two byte buffers in constant time (returns false immediately only when lengths differ, constant-time across bytes when equal length)."
          :code $ quote $ defwasm-import constant-time-eq (a b) |calcit:std-crypto/ops@0.1.0 |constant-time-eq
          :schema $ quote $ Fn Buffer Buffer (-> Bool)
        'constant-time-eq-text $ %{} 'CodeEntry
          :doc "|Compare two UTF-8 strings by their raw byte representations in constant time."
          :code $ quote $ defn constant-time-eq-text (a b)
            fn-type $ Fn String String $ -> Bool
            constant-time-eq (.to-utf8-bytes a) (.to-utf8-bytes b)
          :schema $ quote $ Fn String String (-> Bool)
        'ed25519-public-key $ %{} 'CodeEntry
          :doc "|Derive 32-byte Ed25519 public key from 32-byte secret seed."
          :code $ quote $ defwasm-import ed25519-public-key (seed32) |calcit:std-crypto/ops@0.1.0 |ed25519-public-key
          :schema $ quote $ Fn Buffer
            -> $ Result Buffer String
        'ed25519-sign $ %{} 'CodeEntry
          :doc "|Sign `message` with 32-byte Ed25519 secret seed, returning 64-byte signature."
          :code $ quote $ defwasm-import ed25519-sign (seed32 message) |calcit:std-crypto/ops@0.1.0 |ed25519-sign
          :schema $ quote $ Fn Buffer Buffer
            -> $ Result Buffer String
        'ed25519-verify $ %{} 'CodeEntry
          :doc "|Verify 64-byte Ed25519 signature against 32-byte public key and `message`."
          :code $ quote $ defwasm-import ed25519-verify (pubkey32 message sig64) |calcit:std-crypto/ops@0.1.0 |ed25519-verify
          :schema $ quote $ Fn Buffer Buffer Buffer
            -> $ Result Bool String
        'hmac-sha256 $ %{} 'CodeEntry (:doc "|Compute 32-byte HMAC-SHA256 MAC.")
          :code $ quote $ defwasm-import hmac-sha256 (key data) |calcit:std-crypto/ops@0.1.0 |hmac-sha256
          :schema $ quote $ Fn Buffer Buffer (-> Buffer)
        'hmac-sha256-text $ %{} 'CodeEntry
          :doc "|Compute 32-byte HMAC-SHA256 MAC over a UTF-8 key string and UTF-8 data string."
          :code $ quote $ defn hmac-sha256-text (key data)
            fn-type $ Fn String String $ -> Buffer
            hmac-sha256 (.to-utf8-bytes key) (.to-utf8-bytes data)
          :schema $ quote $ Fn String String (-> Buffer)
        'hmac-sha256-verify $ %{} 'CodeEntry
          :doc "|Verify 32-byte HMAC-SHA256 MAC in constant time."
          :code $ quote $ defwasm-import hmac-sha256-verify (key data expected-mac) |calcit:std-crypto/ops@0.1.0 |hmac-sha256-verify
          :schema $ quote $ Fn Buffer Buffer Buffer (-> Bool)
        'hmac-sha256-verify-text $ %{} 'CodeEntry
          :doc "|Verify 32-byte HMAC-SHA256 MAC against a UTF-8 key string and UTF-8 data string in constant time."
          :code $ quote $ defn hmac-sha256-verify-text (key data expected-mac)
            fn-type $ Fn String String Buffer $ -> Bool
            hmac-sha256-verify (.to-utf8-bytes key) (.to-utf8-bytes data) expected-mac
          :schema $ quote $ Fn String String Buffer (-> Bool)
        'pbkdf2-hmac-sha256 $ %{} 'CodeEntry
          :doc "|Derive `out-len` (1..=1024) bytes using PBKDF2-HMAC-SHA256 with `iterations` (1..=1000000)."
          :code $ quote $ defwasm-import pbkdf2-hmac-sha256 (password salt iterations out-len) |calcit:std-crypto/ops@0.1.0 |pbkdf2-hmac-sha256
          :schema $ quote $ Fn Buffer Buffer UInt32 UInt32
            -> $ Result Buffer String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.crypto.wit
    'calcit.std.date $ %{} 'FileEntry
      :defs $ {}
        'Date0 $ %{} 'CodeEntry
          :code $ quote $ defstruct Date0 (:date Number)
          :schema $ quote StructDef
        'add-duration $ %{} 'CodeEntry
          :doc "|Add duration to Date object. Args: date object, numeric value, time unit (:days, :hours, :minutes, :seconds, etc). Example: (add-duration (get-time!) 7 :days)"
          :code $ quote $ defn add-duration (date n k)
            Date0 :date $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |add_duration (:date date) n k
          :examples $ [] $ quote
            add-duration (get-time!) 7 :days
          :schema $ quote $ Fn Date0 Number Tag (-> Date0) (:features :js-ffi)
        'extract-time $ %{} 'CodeEntry
          :doc "|Extract UTC (+00:00) calendar components (:year, :month, :month0, :day, :hour, :minute, :second, :weekday, :week, :week0) from a Date0 instant. For explicit offsets or host local time, use extract-time-offset or extract-time-local."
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
        'extract-time-local $ %{} 'CodeEntry
          :doc "|Extract calendar components (including :offset-minutes) of a Date0 instant in the host Local timezone."
          :code $ quote $ defn extract-time-local (x)
            decode-tag-number-map $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |extract_time_local $ :date x
          :schema $ quote $ Fn Date0
            -> $ Map Tag Number
            :features :js-ffi
          :tests $ [] $ %{} 'TestEntry (:name |roundtrips-local-from-ymd)
            :code $ quote $ let
                d $ calcit.std.date/from-ymd 2024 3 15
                parts $ calcit.std.date/extract-time-local d
              assert= (Some 2024) (get parts :year)
              assert= (Some 3) (get parts :month)
              assert= (Some 15) (get parts :day)
              assert= (Some 0) (get parts :hour)
              assert= true $ .some? $ get parts :offset-minutes
            :tags $ #{} :unit
        'extract-time-offset $ %{} 'CodeEntry
          :doc "|Extract calendar components (:year, :month, :month0, :day, :hour, :minute, :second, :weekday, :week, :week0, :offset-minutes) of a Date0 instant at an explicit FixedOffset (integer minutes east of UTC)."
          :code $ quote $ defn extract-time-offset (x offset-minutes)
            decode-tag-number-map $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |extract_time_offset (:date x) offset-minutes
          :schema $ quote $ Fn Date0 Number
            -> $ Map Tag Number
            :features :js-ffi
          :tests $ [] $ %{} 'TestEntry (:name |extracts-offset-components)
            :code $ quote $ let
                d $ calcit.std.date/from-ymd-offset 2024 3 15 480
                parts $ calcit.std.date/extract-time-offset d 480
              assert= (Some 2024) (get parts :year)
              assert= (Some 3) (get parts :month)
              assert= (Some 15) (get parts :day)
              assert= (Some 0) (get parts :hour)
              assert= (Some 480) (get parts :offset-minutes)
            :tags $ #{} :unit
        'format-time $ %{} 'CodeEntry
          :doc "|Format a Date0 instant in UTC (+00:00). Pass Option<String> format (None uses RFC3339). For explicit offsets or host local time, use format-time-offset or format-time-local."
          :code $ quote $ defn format-time (time format)
            decode-string $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |format_time (:date time) format
          :examples $ [] $ quote
            format-time (get-time!) (Some |%Y-%m-%d)
          :schema $ quote $ Fn Date0 (Option String) (-> String)
          :tests $ []
            %{} 'TestEntry (:name |checked-string-format)
              :code $ quote $ assert= |2014-11-28
                calcit.std.date/format-time (calcit.std.date/parse-time "|2014-11-28 21:00:09 +09:00" "|%Y-%m-%d %H:%M:%S %z") (Some |%Y-%m-%d)
              :tags $ #{} :unit
            %{} 'TestEntry (:name |formats-pre-epoch-utc)
              :code $ quote $ let
                  d $ calcit.std.date/Date0 :date -500
                assert= "|1969-12-31 23:59:59 +0000" $ calcit.std.date/format-time d $ Some "|%Y-%m-%d %H:%M:%S %z"
              :tags $ #{} :unit
        'format-time-local $ %{} 'CodeEntry
          :doc "|Format a Date0 instant in the host Local timezone. Passing None formats as RFC3339 with the local UTC offset."
          :code $ quote $ defn format-time-local (time format)
            decode-string $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |format_time_local (:date time) format
          :schema $ quote $ Fn Date0 (Option String) (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |formats-local-rfc3339)
            :code $ quote $ let
                d $ calcit.std.date/from-ymd 2024 3 15
                s $ calcit.std.date/format-time-local d $ Some |%Y-%m-%d
              assert= |2024-03-15 s
            :tags $ #{} :unit
        'format-time-offset $ %{} 'CodeEntry
          :doc "|Format a Date0 instant at an explicit FixedOffset given in integer minutes east of UTC (e.g. 0 for UTC, 480 for +08:00, -300 for -05:00). Passing None formats as RFC3339."
          :code $ quote $ defn format-time-offset (time format offset-minutes)
            decode-string $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |format_time_offset (:date time) format offset-minutes
          :schema $ quote $ Fn Date0 (Option String) Number (-> String)
          :tests $ []
            %{} 'TestEntry (:name |formats-fixed-offset)
              :code $ quote $ let
                  d $ calcit.std.date/from-ymd-utc 2024 3 15
                assert= "|2024-03-15 00:00 +0000" $ calcit.std.date/format-time-offset d (Some "|%Y-%m-%d %H:%M %z") 0
                assert= "|2024-03-15 08:00 +0800" $ calcit.std.date/format-time-offset d (Some "|%Y-%m-%d %H:%M %z") 480
                assert= "|2024-03-14 19:00 -0500" $ calcit.std.date/format-time-offset d (Some "|%Y-%m-%d %H:%M %z") -300
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|offset minutes") (:name |rejects-out-of-range-offset)
              :code $ quote $ calcit.std.date/format-time-offset (calcit.std.date/from-ymd-utc 2024 3 15) None 1440
              :tags $ #{} :unit
        'from-ymd $ %{} 'CodeEntry
          :doc "|Create a Date0 instant for midnight (00:00:00) on year/month/day in the host Local timezone; raises on nonexistent or DST-ambiguous local times. Prefer from-ymd-utc or from-ymd-offset for timezone-independent code."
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
        'from-ymd-offset $ %{} 'CodeEntry
          :doc "|Create a Date0 instant for midnight (00:00:00) on year/month/day at an explicit FixedOffset (integer minutes east of UTC). Never DST-ambiguous."
          :code $ quote $ defn from-ymd-offset (y m d offset-minutes)
            Date0 :date $ decode-number $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |from_ymd_offset y m d offset-minutes
          :schema $ quote $ Fn Number Number Number Number (-> Date0) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |constructs-fixed-offset-midnight)
            :code $ quote $ let
                d $ calcit.std.date/from-ymd-offset 2024 3 15 480
              assert= "|2024-03-14 16:00 +0000" $ calcit.std.date/format-time d $ Some "|%Y-%m-%d %H:%M %z"
            :tags $ #{} :unit
        'from-ymd-utc $ %{} 'CodeEntry
          :doc "|Create a Date0 instant for midnight (00:00:00 +00:00) on year/month/day in UTC. Never DST-ambiguous."
          :code $ quote $ defn from-ymd-utc (y m d) (from-ymd-offset y m d 0)
          :schema $ quote $ Fn Number Number Number (-> Date0) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |constructs-utc-midnight)
            :code $ quote $ let
                d $ calcit.std.date/from-ymd-utc 2024 1 1
              assert= 1704067200000 $ calcit.std.date/get-timestamp d
              assert= "|2024-01-01 00:00 +0000" $ calcit.std.date/format-time d $ Some "|%Y-%m-%d %H:%M %z"
            :tags $ #{} :unit
        'from-ywd $ %{} 'CodeEntry
          :doc "|Create a Date0 instant for midnight (00:00:00) on ISO year/week/weekday (0=Sunday..6=Saturday) in the host Local timezone; raises on nonexistent or DST-ambiguous local times. Prefer from-ywd-utc or from-ywd-offset for timezone-independent code."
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
          :tests $ []
            %{} 'TestEntry (:name |constructs-iso-week-date)
              :code $ quote $ let
                  d1 $ calcit.std.date/from-ywd 2024 1 1
                  d0 $ calcit.std.date/from-ymd 2024 1 1
                assert= (calcit.std.date/get-timestamp d0) (calcit.std.date/get-timestamp d1)
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|weekday in 0..=6") (:name |rejects-out-of-range-weekday)
              :code $ quote $ calcit.std.date/from-ywd 2024 1 7
              :tags $ #{} :unit
        'from-ywd-offset $ %{} 'CodeEntry
          :doc "|Create a Date0 instant for midnight (00:00:00) on ISO year/week/weekday (0=Sunday..6=Saturday) at an explicit FixedOffset (integer minutes east of UTC). Never DST-ambiguous."
          :code $ quote $ defn from-ywd-offset (y w d offset-minutes)
            Date0 :date $ decode-number $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |from_ywd_offset y w d offset-minutes
          :schema $ quote $ Fn Number Number Number Number (-> Date0) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |constructs-fixed-offset-iso-week)
            :code $ quote $ let
                d $ calcit.std.date/from-ywd-offset 2024 1 1 480
              assert=
                calcit.std.date/get-timestamp $ calcit.std.date/from-ymd-offset 2024 1 1 480
                calcit.std.date/get-timestamp d
            :tags $ #{} :unit
        'from-ywd-utc $ %{} 'CodeEntry
          :doc "|Create a Date0 instant for midnight (00:00:00 +00:00) on ISO year/week/weekday (0=Sunday..6=Saturday) in UTC. Never DST-ambiguous."
          :code $ quote $ defn from-ywd-utc (y w d) (from-ywd-offset y w d 0)
          :schema $ quote $ Fn Number Number Number (-> Date0) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |constructs-utc-iso-week)
            :code $ quote $ let
                d $ calcit.std.date/from-ywd-utc 2024 1 1
              assert= 1704067200000 $ calcit.std.date/get-timestamp d
            :tags $ #{} :unit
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
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.date $ :require
          calcit.std.$meta :refer $ calcit-dirname
          calcit.std.util :refer $ get-dylib-path decode-number decode-string decode-tag-number-map
    'calcit.std.date.wit $ %{} 'FileEntry
      :defs $ {}
        'DateParts $ %{} 'CodeEntry
          :doc "|Calendar date and time fields extracted from a Unix epoch millisecond timestamp."
          :code $ quote $ defstruct DateParts (:year Int32) (:month UInt32) (:day UInt32) (:hour UInt32) (:minute UInt32) (:second UInt32) (:millisecond UInt32) (:weekday-mon0 UInt32)
          :schema $ quote StructDef
        'format-offset $ %{} 'CodeEntry
          :doc "|Format a Unix epoch millisecond timestamp at a fixed timezone offset (minutes east of UTC, strictly between -1440 and 1440, e.g. 480 for UTC+08:00) using a chrono strftime pattern."
          :code $ quote $ defwasm-import format-offset (timestamp-ms offset-minutes pattern) |calcit:std-date/ops@0.1.0 |format-offset
          :schema $ quote $ Fn Int64 Int32 String
            -> $ Result String String
        'format-utc $ %{} 'CodeEntry
          :doc "|Format a Unix epoch millisecond timestamp in UTC (+00:00) using a chrono strftime pattern."
          :code $ quote $ defwasm-import format-utc (timestamp-ms pattern) |calcit:std-date/ops@0.1.0 |format-utc
          :schema $ quote $ Fn Int64 String
            -> $ Result String String
        'offset-parts $ %{} 'CodeEntry
          :doc "|Extract calendar fields at a fixed timezone offset (minutes east of UTC, strictly between -1440 and 1440, e.g. 480 for UTC+08:00) from a Unix epoch millisecond timestamp."
          :code $ quote $ defwasm-import offset-parts (timestamp-ms offset-minutes) |calcit:std-date/ops@0.1.0 |offset-parts
          :schema $ quote $ Fn Int64 Int32
            -> $ Result DateParts String
        'parse-rfc3339-ms $ %{} 'CodeEntry
          :doc "|Parse an RFC 3339 timestamp string (Z or explicit +/-HH:MM offset) into Unix epoch milliseconds."
          :code $ quote $ defwasm-import parse-rfc3339-ms (text) |calcit:std-date/ops@0.1.0 |parse-rfc3339-ms
          :schema $ quote $ Fn String
            -> $ Result Int64 String
        'to-rfc3339-utc $ %{} 'CodeEntry
          :doc "|Format a Unix epoch millisecond timestamp as a canonical UTC RFC 3339 string (YYYY-MM-DDTHH:MM:SS.sssZ)."
          :code $ quote $ defwasm-import to-rfc3339-utc (timestamp-ms) |calcit:std-date/ops@0.1.0 |to-rfc3339-utc
          :schema $ quote $ Fn Int64
            -> $ Result String String
        'utc-parts $ %{} 'CodeEntry
          :doc "|Extract UTC (+00:00) calendar fields from a Unix epoch millisecond timestamp."
          :code $ quote $ defwasm-import utc-parts (timestamp-ms) |calcit:std-date/ops@0.1.0 |utc-parts
          :schema $ quote $ Fn Int64
            -> $ Result DateParts String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.date.wit
    'calcit.std.encoding $ %{} 'FileEntry
      :defs $ {}
        'b64-char-val $ %{} 'CodeEntry (:doc "|Internal Base64/Base64URL sextet decoder.")
          :code $ quote $ defn b64-char-val (ch url?)
            let
                c $ get-char-code ch
              cond
                  and (&>= c 65) (&<= c 90)
                  Some $ &- c 65
                (and (&>= c 97) (&<= c 122))
                  Some $ &- c 71
                (and (&>= c 48) (&<= c 57))
                  Some $ &+ c 4
                (and (not url?) (&= c 43))
                  Some 62
                (and (not url?) (&= c 47))
                  Some 63
                (and url? (&= c 45))
                  Some 62
                (and url? (&= c 95))
                  Some 63
                true None
          :schema $ quote $ Fn String Bool
            -> $ Option Number
          :tags $ #{} :internal
        'b64-decode-loop $ %{} 'CodeEntry
          :doc "|Internal Base64/Base64URL decoding loop over unpadded input."
          :code $ quote $ defn b64-decode-loop (s i n url? acc)
            if (&>= i n) (Result :ok acc)
              let
                  rem $ &- n i
                if (&< rem 2) (Result :err "|base64-decode: invalid trailing length")
                  let
                      v0 $ b64-char-val
                        &str:slice s i $ &+ i 1
                        , url?
                      v1 $ b64-char-val
                        &str:slice s (&+ i 1) (&+ i 2)
                        , url?
                    match v0
                      (:none) (Result :err "|base64-decode: invalid character")
                      (:some a)
                        match v1
                          (:none) (Result :err "|base64-decode: invalid character")
                          (:some b)
                            cond
                                &= rem 2
                                if
                                  not= (bit-and b 15) 0
                                  Result :err "|base64-decode: non-zero trailing bits"
                                  let
                                      byte0 $ bit-or (bit-shl a 2) (bit-shr b 4)
                                    Result :ok $ append acc byte0
                              (&= rem 3)
                                match
                                  b64-char-val
                                    &str:slice s (&+ i 2) (&+ i 3)
                                    , url?
                                  (:none) (Result :err "|base64-decode: invalid character")
                                  (:some c)
                                    if
                                      not= (bit-and c 3) 0
                                      Result :err "|base64-decode: non-zero trailing bits"
                                      let
                                          byte0 $ bit-or (bit-shl a 2) (bit-shr b 4)
                                          byte1 $ bit-or
                                            bit-shl (bit-and b 15) 4
                                            bit-shr c 2
                                        Result :ok $ append (append acc byte0) byte1
                              true $ match
                                b64-char-val
                                  &str:slice s (&+ i 2) (&+ i 3)
                                  , url?
                                (:none) (Result :err "|base64-decode: invalid character")
                                (:some c)
                                  match
                                    b64-char-val
                                      &str:slice s (&+ i 3) (&+ i 4)
                                      , url?
                                    (:none) (Result :err "|base64-decode: invalid character")
                                    (:some d)
                                      let
                                          byte0 $ bit-or (bit-shl a 2) (bit-shr b 4)
                                          byte1 $ bit-or
                                            bit-shl (bit-and b 15) 4
                                            bit-shr c 2
                                          byte2 $ bit-or
                                            bit-shl (bit-and c 3) 6
                                            , d
                                        recur s (&+ i 4) n url? $ append
                                          append (append acc byte0) byte1
                                          , byte2
          :schema $ quote $ Fn String Number Number Bool (List Number)
            -> $ Result (List Number) String
          :tags $ #{} :internal
        'b64-encode-core $ %{} 'CodeEntry
          :doc "|Internal Base64/Base64URL encoder over a 64-character alphabet."
          :code $ quote $ defn b64-encode-core (bs alphabet pad?)
            let
                n $ &list:count bs
              loop
                  i 0
                  out |
                if (&>= i n) out $ let
                    rem $ &- n i
                    b0 $ byte-at bs i
                    b1 $ if (&> rem 1)
                      byte-at bs $ &+ i 1
                      , 0
                    b2 $ if (&> rem 2)
                      byte-at bs $ &+ i 2
                      , 0
                    c0 $ bit-and (bit-shr b0 2) 63
                    c1 $ bit-or
                      bit-shl (bit-and b0 3) 4
                      bit-and (bit-shr b1 4) 15
                    c2 $ bit-or
                      bit-shl (bit-and b1 15) 2
                      bit-and (bit-shr b2 6) 3
                    c3 $ bit-and b2 63
                    s0 $ &str:slice alphabet c0 $ &+ c0 1
                    s1 $ &str:slice alphabet c1 $ &+ c1 1
                    s2 $ if (&> rem 1)
                      &str:slice alphabet c2 $ &+ c2 1
                      if pad? |= |
                    s3 $ if (&> rem 2)
                      &str:slice alphabet c3 $ &+ c3 1
                      if pad? |= |
                  recur (&+ i 3)
                    &str:concat out $ &str:concat s0 $ &str:concat s1 (&str:concat s2 s3)
          :schema $ quote $ Fn (List Number) String Bool (-> String)
          :tags $ #{} :internal
        'base64-decode $ %{} 'CodeEntry
          :doc "|Decode standard RFC 4648 Base64 into a strict UTF-8 String."
          :code $ quote $ defn base64-decode (s)
            match (base64-decode-bytes s)
              (:err e) (Result :err e)
              (:ok bs) (utf8-bytes->string bs)
          :schema $ quote $ Fn String
            -> $ Result String String
          :tests $ [] $ %{} 'TestEntry (:name |rfc4648-roundtrip)
            :code $ quote $ do
              assert= (Result :ok |) (calcit.std.encoding/base64-decode |)
              assert= (Result :ok |f) (calcit.std.encoding/base64-decode |Zg==)
              assert= (Result :ok |fo) (calcit.std.encoding/base64-decode |Zm8=)
              assert= (Result :ok |foobar) (calcit.std.encoding/base64-decode |Zm9vYmFy)
              assert=
                Result :ok $ [] 251 255
                calcit.std.encoding/base64-decode-bytes |+/8=
              assert-detect identity $ .err? $ calcit.std.encoding/base64-decode |abc
              assert-detect identity $ .err? $ calcit.std.encoding/base64-decode |Zh==
            :tags $ #{} :unit
        'base64-decode-bytes $ %{} 'CodeEntry
          :doc "|Strictly decode standard RFC 4648 Base64 into raw bytes (0..255)."
          :code $ quote $ defn base64-decode-bytes (s)
            let
                n $ &str:count s
              cond
                  &= n 0
                  Result :ok $ []
                (not= (&number:rem n 4) 0)
                  Result :err "|base64-decode: length must be a multiple of 4"
                true $ let
                    unpadded-len $ cond
                        and (&>= n 2)
                          &=
                            &str:slice s (&- n 2) n
                            , |==
                        &- n 2
                      (&= (&str:slice s (&- n 1) n) |=)
                        &- n 1
                      true n
                  b64-decode-loop s 0 unpadded-len false $ []
          :schema $ quote $ Fn String
            -> $ Result (List Number) String
        'base64-encode $ %{} 'CodeEntry
          :doc "|Encode a UTF-8 String into standard RFC 4648 Base64."
          :code $ quote $ defn base64-encode (s)
            base64-encode-bytes $ string->utf8-bytes s
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |rfc4648-vectors)
            :code $ quote $ do
              assert= | $ calcit.std.encoding/base64-encode |
              assert= |Zg== $ calcit.std.encoding/base64-encode |f
              assert= |Zm8= $ calcit.std.encoding/base64-encode |fo
              assert= |Zm9v $ calcit.std.encoding/base64-encode |foo
              assert= |Zm9vYg== $ calcit.std.encoding/base64-encode |foob
              assert= |Zm9vYmE= $ calcit.std.encoding/base64-encode |fooba
              assert= |Zm9vYmFy $ calcit.std.encoding/base64-encode |foobar
              assert= |+/8= $ calcit.std.encoding/base64-encode-bytes $ [] 251 255
            :tags $ #{} :unit
        'base64-encode-bytes $ %{} 'CodeEntry
          :doc "|Encode raw bytes (0..255) into standard RFC 4648 Base64 with \"=\" padding."
          :code $ quote $ defn base64-encode-bytes (bs)
            b64-encode-core bs |ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/ true
          :schema $ quote $ Fn (List Number) (-> String)
        'base64url-decode $ %{} 'CodeEntry
          :doc "|Decode RFC 4648 §5 Base64URL into a strict UTF-8 String."
          :code $ quote $ defn base64url-decode (s)
            match (base64url-decode-bytes s)
              (:err e) (Result :err e)
              (:ok bs) (utf8-bytes->string bs)
          :schema $ quote $ Fn String
            -> $ Result String String
          :tests $ [] $ %{} 'TestEntry (:name |rfc4648-url-roundtrip)
            :code $ quote $ do
              assert= (Result :ok |foobar) (calcit.std.encoding/base64url-decode |Zm9vYmFy)
              assert= (Result :ok |f) (calcit.std.encoding/base64url-decode |Zg)
              assert=
                Result :ok $ [] 251 255
                calcit.std.encoding/base64url-decode-bytes |-_8
              assert=
                Result :ok $ [] 251 255
                calcit.std.encoding/base64url-decode-bytes |-_8=
              assert-detect identity $ .err? $ calcit.std.encoding/base64url-decode |a
              assert-detect identity $ .err? $ calcit.std.encoding/base64url-decode |+/8=
            :tags $ #{} :unit
        'base64url-decode-bytes $ %{} 'CodeEntry
          :doc "|Decode unpadded or padded RFC 4648 §5 Base64URL into raw bytes (0..255)."
          :code $ quote $ defn base64url-decode-bytes (s)
            let
                n $ &str:count s
              cond
                  &= n 0
                  Result :ok $ []
                true $ let
                    unpadded-len $ cond
                        and (&>= n 2)
                          &=
                            &str:slice s (&- n 2) n
                            , |==
                        &- n 2
                      (&= (&str:slice s (&- n 1) n) |=)
                        &- n 1
                      true n
                  if
                    &= (&number:rem unpadded-len 4) 1
                    Result :err "|base64url-decode: invalid length"
                    b64-decode-loop s 0 unpadded-len true $ []
          :schema $ quote $ Fn String
            -> $ Result (List Number) String
        'base64url-encode $ %{} 'CodeEntry
          :doc "|Encode a UTF-8 String into unpadded RFC 4648 §5 Base64URL."
          :code $ quote $ defn base64url-encode (s)
            base64url-encode-bytes $ string->utf8-bytes s
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |rfc4648-url-vectors)
            :code $ quote $ do
              assert= | $ calcit.std.encoding/base64url-encode |
              assert= |Zg $ calcit.std.encoding/base64url-encode |f
              assert= |Zm9vYmFy $ calcit.std.encoding/base64url-encode |foobar
              assert= |-_8 $ calcit.std.encoding/base64url-encode-bytes $ [] 251 255
            :tags $ #{} :unit
        'base64url-encode-bytes $ %{} 'CodeEntry
          :doc "|Encode raw bytes (0..255) into unpadded RFC 4648 §5 Base64URL."
          :code $ quote $ defn base64url-encode-bytes (bs)
            b64-encode-core bs |ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_ false
          :schema $ quote $ Fn (List Number) (-> String)
        'byte-at $ %{} 'CodeEntry
          :doc "|Internal helper reading a byte from List<Number> with 0 fallback."
          :code $ quote $ defn byte-at (bs idx)
            match (.get bs idx)
              (:some v) v
              (:none) 0
          :schema $ quote $ Fn (List Number) Number (-> Number)
          :tags $ #{} :internal
        'hex-char->nibble $ %{} 'CodeEntry
          :doc "|Internal helper decoding an ASCII hex digit to Option<Number> 0..15."
          :code $ quote $ defn hex-char->nibble (ch)
            let
                c $ get-char-code ch
              cond
                  and (&>= c 48) (&<= c 57)
                  Some $ &- c 48
                (and (&>= c 97) (&<= c 102))
                  Some $ &- c 87
                (and (&>= c 65) (&<= c 70))
                  Some $ &- c 55
                true None
          :schema $ quote $ Fn String
            -> $ Option Number
          :tags $ #{} :internal
        'hex-decode $ %{} 'CodeEntry
          :doc "|Decode a hexadecimal string into a strict UTF-8 String."
          :code $ quote $ defn hex-decode (s)
            match (hex-decode-bytes s)
              (:err e) (Result :err e)
              (:ok bs) (utf8-bytes->string bs)
          :schema $ quote $ Fn String
            -> $ Result String String
          :tests $ [] $ %{} 'TestEntry (:name |rfc4648-roundtrip)
            :code $ quote $ do
              assert= (Result :ok |) (calcit.std.encoding/hex-decode |)
              assert= (Result :ok |foobar) (calcit.std.encoding/hex-decode |666F6f626172)
              assert=
                Result :ok $ [] 0 10 255
                calcit.std.encoding/hex-decode-bytes |000aFF
              assert-detect identity $ .err? $ calcit.std.encoding/hex-decode |abc
              assert-detect identity $ .err? $ calcit.std.encoding/hex-decode |zz
            :tags $ #{} :unit
        'hex-decode-bytes $ %{} 'CodeEntry
          :doc "|Decode an uppercase or lowercase hexadecimal string into raw bytes (0..255)."
          :code $ quote $ defn hex-decode-bytes (s)
            let
                n $ &str:count s
              if
                not= (&number:rem n 2) 0
                Result :err "|hex-decode: input length must be even"
                hex-decode-loop s 0 n $ []
          :schema $ quote $ Fn String
            -> $ Result (List Number) String
        'hex-decode-loop $ %{} 'CodeEntry (:doc "|Internal hex decoding loop.")
          :code $ quote $ defn hex-decode-loop (s i n acc)
            if (&>= i n) (Result :ok acc)
              let
                  c0 $ &str:slice s i $ &+ i 1
                  c1 $ &str:slice s (&+ i 1) (&+ i 2)
                match (hex-char->nibble c0)
                  (:none)
                    Result :err $ &str:concat "|hex-decode: invalid hex character: " c0
                  (:some hi)
                    match (hex-char->nibble c1)
                      (:none)
                        Result :err $ &str:concat "|hex-decode: invalid hex character: " c1
                      (:some lo)
                        recur s (&+ i 2) n $ append acc $ &+ (&* hi 16) lo
          :schema $ quote $ Fn String Number Number (List Number)
            -> $ Result (List Number) String
          :tags $ #{} :internal
        'hex-encode $ %{} 'CodeEntry
          :doc "|Encode a UTF-8 String into a lowercase hexadecimal string (RFC 4648 base16)."
          :code $ quote $ defn hex-encode (s)
            hex-encode-bytes $ string->utf8-bytes s
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |rfc4648-vectors)
            :code $ quote $ do
              assert= | $ calcit.std.encoding/hex-encode |
              assert= |66 $ calcit.std.encoding/hex-encode |f
              assert= |666f $ calcit.std.encoding/hex-encode |fo
              assert= |666f6f $ calcit.std.encoding/hex-encode |foo
              assert= |666f6f626172 $ calcit.std.encoding/hex-encode |foobar
              assert= |000aff $ calcit.std.encoding/hex-encode-bytes $ [] 0 10 255
            :tags $ #{} :unit
        'hex-encode-bytes $ %{} 'CodeEntry
          :doc "|Encode a list of bytes (0..255) into a lowercase hexadecimal string (RFC 4648 base16)."
          :code $ quote $ defn hex-encode-bytes (bs)
            bytes->hex bs 0 (&list:count bs) |
          :schema $ quote $ Fn (List Number) (-> String)
        'hex-nibble-upper $ %{} 'CodeEntry
          :doc "|Internal helper formatting a 4-bit nibble 0..15 as uppercase hex."
          :code $ quote $ defn hex-nibble-upper (n)
            &str:slice |0123456789ABCDEF n $ &+ n 1
          :schema $ quote $ Fn Number (-> String)
          :tags $ #{} :internal
        'url-decode $ %{} 'CodeEntry
          :doc "|Decode an RFC 3986 percent-encoded string into a strict UTF-8 String."
          :code $ quote $ defn url-decode (s)
            match
              url-decode-loop s 0 (&str:count s) ([])
              (:err e) (Result :err e)
              (:ok bs) (utf8-bytes->string bs)
          :schema $ quote $ Fn String
            -> $ Result String String
          :tests $ [] $ %{} 'TestEntry (:name |rfc3986-roundtrip)
            :code $ quote $ do
              assert= (Result :ok "|hello world!") (calcit.std.encoding/url-decode |hello%20world%21)
              assert= (Result :ok |a/b?c=d&e=f) (calcit.std.encoding/url-decode |a%2fb%3Fc%3Dd%26e%3Df)
              assert= (Result :ok "|中文") (calcit.std.encoding/url-decode |%E4%B8%AD%E6%96%87)
              assert-detect identity $ .err? $ calcit.std.encoding/url-decode |bad%2
              assert-detect identity $ .err? $ calcit.std.encoding/url-decode |bad%ZZ
            :tags $ #{} :unit
        'url-decode-loop $ %{} 'CodeEntry (:doc "|Internal RFC 3986 percent-decoding loop.")
          :code $ quote $ defn url-decode-loop (s i n acc)
            if (&>= i n) (Result :ok acc)
              let
                  ch $ &str:slice s i $ &+ i 1
                if (&= ch |%)
                  if
                    &>= (&+ i 2) n
                    Result :err "|url-decode: incomplete percent-escape"
                    match
                      hex-char->nibble $ &str:slice s (&+ i 1) (&+ i 2)
                      (:none) (Result :err "|url-decode: invalid hex escape")
                      (:some hi)
                        match
                          hex-char->nibble $ &str:slice s (&+ i 2) (&+ i 3)
                          (:none) (Result :err "|url-decode: invalid hex escape")
                          (:some lo)
                            recur s (&+ i 3) n $ append acc $ &+ (&* hi 16) lo
                  let
                      ch-bytes $ string->utf8-bytes ch
                      next-acc $ foldl ch-bytes acc $ fn (cur b) (append cur b)
                    recur s (&+ i 1) n next-acc
          :schema $ quote $ Fn String Number Number (List Number)
            -> $ Result (List Number) String
          :tags $ #{} :internal
        'url-encode $ %{} 'CodeEntry
          :doc "|Percent-encode a UTF-8 String according to RFC 3986 (leaving A-Z a-z 0-9 - . _ ~ unescaped)."
          :code $ quote $ defn url-encode (s)
            let
                bs $ string->utf8-bytes s
                n $ &list:count bs
              loop
                  i 0
                  out |
                if (&>= i n) out $ let
                    b $ byte-at bs i
                    piece $ if (url-unreserved? b) (char-from-code b)
                      &str:concat |% $ &str:concat
                        hex-nibble-upper $ bit-and (bit-shr b 4) 15
                        hex-nibble-upper $ bit-and b 15
                  recur (&+ i 1) (&str:concat out piece)
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |rfc3986-vectors)
            :code $ quote $ do
              assert= |hello-world_1.0~test $ calcit.std.encoding/url-encode |hello-world_1.0~test
              assert= |hello%20world%21 $ calcit.std.encoding/url-encode "|hello world!"
              assert= |a%2Fb%3Fc%3Dd%26e%3Df $ calcit.std.encoding/url-encode |a/b?c=d&e=f
              assert= |%E4%B8%AD%E6%96%87 $ calcit.std.encoding/url-encode "|中文"
            :tags $ #{} :unit
        'url-unreserved? $ %{} 'CodeEntry
          :doc "|Internal predicate for RFC 3986 unreserved URI bytes."
          :code $ quote $ defn url-unreserved? (b)
            or
              and (&>= b 65) (&<= b 90)
              and (&>= b 97) (&<= b 122)
              and (&>= b 48) (&<= b 57)
              &= b 45
              &= b 46
              &= b 95
              &= b 126
          :schema $ quote $ Fn Number (-> Bool)
          :tags $ #{} :internal
        'utf8-bytes->string $ %{} 'CodeEntry
          :doc "|Strictly decode a list of UTF-8 bytes (0..255) into a String per RFC 3629."
          :code $ quote $ defn utf8-bytes->string (bs)
            let
                n $ &list:count bs
              loop
                  i 0
                  out |
                if (&>= i n) (Result :ok out)
                  let
                      b0 $ byte-at bs i
                    cond
                        &< b0 128
                        recur (&+ i 1)
                          &str:concat out $ char-from-code b0
                      (and (&>= b0 194) (&<= b0 223))
                        if
                          &>= (&+ i 1) n
                          Result :err "|invalid UTF-8: truncated 2-byte sequence"
                          let
                              b1 $ byte-at bs $ &+ i 1
                            if
                              not= (bit-and b1 192) 128
                              Result :err "|invalid UTF-8: bad continuation byte"
                              let
                                  cp $ bit-or
                                    bit-shl (bit-and b0 31) 6
                                    bit-and b1 63
                                recur (&+ i 2)
                                  &str:concat out $ char-from-code cp
                      (and (&>= b0 224) (&<= b0 239))
                        if
                          &>= (&+ i 2) n
                          Result :err "|invalid UTF-8: truncated 3-byte sequence"
                          let
                              b1 $ byte-at bs $ &+ i 1
                              b2 $ byte-at bs $ &+ i 2
                            if
                              or
                                not= (bit-and b1 192) 128
                                not= (bit-and b2 192) 128
                              Result :err "|invalid UTF-8: bad continuation byte"
                              let
                                  cp $ bit-or
                                    bit-shl (bit-and b0 15) 12
                                    bit-or
                                      bit-shl (bit-and b1 63) 6
                                      bit-and b2 63
                                cond
                                    &< cp 2048
                                    Result :err "|invalid UTF-8: overlong 3-byte encoding"
                                  (and (&>= cp 55296) (&<= cp 57343))
                                    Result :err "|invalid UTF-8: surrogate codepoint"
                                  true $ recur (&+ i 3)
                                    &str:concat out $ char-from-code cp
                      (and (&>= b0 240) (&<= b0 244))
                        if
                          &>= (&+ i 3) n
                          Result :err "|invalid UTF-8: truncated 4-byte sequence"
                          let
                              b1 $ byte-at bs $ &+ i 1
                              b2 $ byte-at bs $ &+ i 2
                              b3 $ byte-at bs $ &+ i 3
                            if
                              or
                                not= (bit-and b1 192) 128
                                not= (bit-and b2 192) 128
                                not= (bit-and b3 192) 128
                              Result :err "|invalid UTF-8: bad continuation byte"
                              let
                                  cp $ bit-or
                                    bit-shl (bit-and b0 7) 18
                                    bit-or
                                      bit-shl (bit-and b1 63) 12
                                      bit-or
                                        bit-shl (bit-and b2 63) 6
                                        bit-and b3 63
                                cond
                                    &< cp 65536
                                    Result :err "|invalid UTF-8: overlong 4-byte encoding"
                                  (&> cp 1114111) (Result :err "|invalid UTF-8: codepoint out of range")
                                  true $ recur (&+ i 4)
                                    &str:concat out $ char-from-code cp
                      true $ Result :err "|invalid UTF-8: illegal leading byte"
          :schema $ quote $ Fn (List Number)
            -> $ Result String String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.encoding $ :require
          calcit.std.pure :refer $ string->utf8-bytes bytes->hex hex-nibble
    'calcit.std.fs $ %{} 'FileEntry
      :defs $ {}
        'append-file! $ %{} 'CodeEntry
          :doc "|Compatibility entrypoint equivalent to append-line!: appends content followed by a trailing newline (\\n) to end of file, creating the file if it does not exist. Prefer append-text! (no implicit newline) or append-line! (explicit trailing \\n) in new code."
          :code $ quote $ defn append-file! (name content)
            decode-unit $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |append_file name content
          :schema $ quote $ Fn String String (-> Unit) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |checked-unit-append)
            :code $ quote $ let
                path |target/std-proofs/append-file.txt
              calcit.std.fs/create-dir-all! |target/std-proofs
              calcit.std.fs/write-file! path |a
              assert= true $ identical? &unit $ calcit.std.fs/append-file! path |b
              assert= "|ab\n" $ calcit.std.fs/read-file path
            :tags $ #{} :filesystem :unit
        'append-line! $ %{} 'CodeEntry
          :doc "|Append content followed by an explicit trailing newline (\\n) to end of file, creating the file if it does not exist. Args: file path, content string. Example: (append-line! \"log.txt\" \"New log entry\")"
          :code $ quote $ defn append-line! (name content)
            decode-unit $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |append_line name content
          :schema $ quote $ Fn String String (-> Unit) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |explicit-trailing-newline)
            :code $ quote $ let
                path |target/std-proofs/append-line.txt
              calcit.std.fs/create-dir-all! |target/std-proofs
              calcit.std.fs/write-file! path |a
              assert= true $ identical? &unit $ calcit.std.fs/append-line! path |b
              assert= true $ identical? &unit $ calcit.std.fs/append-line! path |c
              assert= "|ab\nc\n" $ calcit.std.fs/read-file path
            :tags $ #{} :filesystem :unit
        'append-text! $ %{} 'CodeEntry
          :doc "|Append raw text content to end of file without adding a trailing newline, creating the file if it does not exist. Args: file path, content string. Example: (append-text! \"log.txt\" \"chunk\")"
          :code $ quote $ defn append-text! (name content)
            decode-unit $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |append_text name content
          :schema $ quote $ Fn String String (-> Unit) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |raw-append-no-newline)
            :code $ quote $ let
                path |target/std-proofs/append-text.txt
              calcit.std.fs/create-dir-all! |target/std-proofs
              calcit.std.fs/write-file! path |a
              assert= true $ identical? &unit $ calcit.std.fs/append-text! path |b
              assert= true $ identical? &unit $ calcit.std.fs/append-text! path |
              assert= true $ identical? &unit $ calcit.std.fs/append-text! path |c
              assert= |abc $ calcit.std.fs/read-file path
            :tags $ #{} :filesystem :unit
        'check-write-file! $ %{} 'CodeEntry
          :doc "|Check if file exists, write content if not exists or if the content differs. Args: file path, content string. Returns true when the file was written, false when the existing content was identical."
          :code $ quote $ defn check-write-file! (name content)
            decode-bool $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |check_write_file name content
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
          :doc "|转发至 Calcit core 的 (.read-dir (fs:path name)) 并将 FsPath 映射为 String 列表，失败抛出异常；新代码请直接使用 (.read-dir (fs:path path)) 获取显式 Result<List<FsPath>, String>。"
          :code $ quote $ defn read-dir (name)
            match
              .read-dir $ fs:path name
              (:ok entries)
                map entries $ fn (entry) (.to-string entry)
              (:err message) (raise message)
          :examples $ [] $ quote (calcit.std.fs/read-dir |src)
          :schema $ quote $ Fn String
            -> $ List String
            :features :io
          :tests $ []
            %{} 'TestEntry (:name |lists-direct-children)
              :code $ quote $ let
                  items $ calcit.std.fs/read-dir |tests/fixtures/read-contracts
                assert= 2 $ items.len
                assert= true $ items.includes? |tests/fixtures/read-contracts/hello.txt
                assert= true $ items.includes? |tests/fixtures/read-contracts/nested
              :tags $ #{} :filesystem :unit
            %{} 'TestEntry (:expect-trap |fs-path:read-dir) (:name |missing-path-throws)
              :code $ quote $ calcit.std.fs/read-dir |tests/fixtures/read-contracts/missing.txt
              :tags $ #{} :filesystem :fspath-core :unit
            %{} 'TestEntry (:name |current-dir-matches-core-fspath)
              :code $ quote $ let
                  wrapper-items $ calcit.std.fs/read-dir |.
                  core-res $ .read-dir $ fs:path |.
                match core-res
                  (:ok entries)
                    let
                        core-items $ map entries $ fn (entry) (.to-string entry)
                      assert= true $ > (.len wrapper-items) 0
                      assert= core-items wrapper-items
                  (:err message) (raise message)
              :tags $ #{} :filesystem :fspath-core :unit
        'read-dir! $ %{} 'CodeEntry
          :doc "|已弃用的兼容入口，请改用 Calcit core (.read-dir (fs:path path))（或 calcit.std.fs/read-dir）；读取失败仍抛错。只在发布版消费者迁移及相关门禁完成后退场，不作为新代码首选。"
          :code $ quote $ def read-dir! calcit.std.fs/read-dir
          :schema $ quote $ Fn String
            -> $ List String
            :features :io
          :tags $ #{} :deprecated
          :tests $ [] $ %{} 'TestEntry (:name |legacy-directory-read)
            :code $ quote $ let
                items $ calcit.std.fs/read-dir! |tests/fixtures/read-contracts
              assert= 2 $ items.len
              assert= true $ items.includes? |tests/fixtures/read-contracts/hello.txt
              assert= true $ items.includes? |tests/fixtures/read-contracts/nested
            :tags $ #{} :filesystem :unit
        'read-file $ %{} 'CodeEntry
          :doc "|转发至 Calcit core 的 (.read-text (fs:path name))，成功返回 UTF-8 String，失败抛出异常；新代码请直接使用 (.read-text (fs:path path)) 获取显式 Result<String, String>。"
          :code $ quote $ defn read-file (name)
            match
              .read-text $ fs:path name
              (:ok content) content
              (:err message) (raise message)
          :examples $ [] $ quote (calcit.std.fs/read-file |README.md)
          :schema $ quote $ Fn String (-> String) (:features :io)
          :tests $ []
            %{} 'TestEntry (:name |reads-utf8-text)
              :code $ quote $ assert= "|Calcit 😀 native read\n" (calcit.std.fs/read-file |tests/fixtures/read-contracts/hello.txt)
              :tags $ #{} :filesystem :unit
            %{} 'TestEntry (:expect-trap |fs-path:read-text) (:name |missing-path-throws)
              :code $ quote $ calcit.std.fs/read-file |tests/fixtures/read-contracts/missing.txt
              :tags $ #{} :filesystem :fspath-core :unit
            %{} 'TestEntry (:name |matches-core-fspath)
              :code $ quote $ let
                  path |tests/fixtures/read-contracts/hello.txt
                  core-result $ .read-text $ fs:path path
                match core-result
                  (:ok expected)
                    assert= expected $ calcit.std.fs/read-file path
                  (:err message) (raise message)
              :tags $ #{} :filesystem :unit
            %{} 'TestEntry (:name |roundtrip-matches-core-fspath)
              :code $ quote $ let
                  entries $ calcit.std.fs/read-dir |.
                  candidates $ filter entries $ fn (item)
                    or (.ends-with? item |.cirru) (.ends-with? item |.mjs)
                match (first candidates)
                  (:some target)
                    match
                      .read-text $ fs:path target
                      (:ok expected)
                        assert= expected $ calcit.std.fs/read-file target
                      (:err message) (raise message)
                  (:none)
                    raise "|expected at least one .cirru or .mjs file in current directory"
              :tags $ #{} :filesystem :fspath-core :unit
        'read-file! $ %{} 'CodeEntry
          :doc "|已弃用的兼容入口，请改用 Calcit core (.read-text (fs:path path))（或 calcit.std.fs/read-file）；读取失败仍抛错。只在发布版消费者迁移及相关门禁完成后退场，不作为新代码首选。"
          :code $ quote $ def read-file! calcit.std.fs/read-file
          :schema $ quote $ Fn String (-> String) (:features :io)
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
          :doc "|通过 native 模块递归列出文件路径（仅文件、不含目录），返回 List<String>，失败抛错；若需跨后端 Result<List<FsPath>, String> 且包含目录项，请直接使用 Calcit core (.walk-dir (fs:path path))。"
          :code $ quote $ defn walk-dir (name)
            decode-string-list $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |walk_dir name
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
            %{} 'TestEntry (:expect-trap |walk_dir_calcit_ffi_v1) (:name |missing-path-throws)
              :code $ quote $ calcit.std.fs/walk-dir |tests/fixtures/read-contracts/missing.txt
              :tags $ #{} :filesystem :unit
        'walk-dir! $ %{} 'CodeEntry
          :doc "|已弃用的兼容入口，请改用 walk-dir（仅文件）或 Calcit core (.walk-dir (fs:path path))（含目录且返回 Result）；遍历失败仍抛错。"
          :code $ quote $ def walk-dir! calcit.std.fs/walk-dir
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
          :doc "|转发至 Calcit core 的 (.write-text! (fs:path name) content)，成功返回 Unit，失败抛出异常；新代码请直接使用 (.write-text! (fs:path path) content) 获取显式 Result<Unit, String>。"
          :code $ quote $ defn write-file! (name content)
            match
              .write-text! (fs:path name) content
              (:ok _) &unit
              (:err message) (raise message)
          :schema $ quote $ Fn String String (-> Unit) (:features :io)
          :tests $ []
            %{} 'TestEntry (:name |checked-unit-write)
              :code $ quote $ let
                  path |target/std-proofs/write-file.txt
                calcit.std.fs/create-dir-all! |target/std-proofs
                assert= true $ identical? &unit $ calcit.std.fs/write-file! path |written
                assert= |written $ calcit.std.fs/read-file path
              :tags $ #{} :filesystem :unit
            %{} 'TestEntry (:expect-trap |fs-path:write-text) (:name |missing-parent-throws)
              :code $ quote $ calcit.std.fs/write-file! |target/std-proofs-missing-parent/nested/file.txt |written
              :tags $ #{} :filesystem :fspath-core :unit
            %{} 'TestEntry (:name |roundtrip-matches-core-fspath)
              :code $ quote $ let
                  path |target/std-proofs/write-file-core.txt
                  payload "|written via FsPath wrapper"
                calcit.std.fs/create-dir-all! |target/std-proofs
                assert= true $ identical? &unit $ calcit.std.fs/write-file! path payload
                assert= (Result :ok payload)
                  .read-text $ fs:path path
                assert= payload $ calcit.std.fs/read-file path
              :tags $ #{} :filesystem :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.fs $ :require
          calcit.std.$meta :refer $ calcit-dirname
          calcit.std.util :refer $ get-dylib-path decode-bool decode-string decode-string-list decode-unit
    'calcit.std.hash $ %{} 'FileEntry
      :defs $ {} $ 'md5
        %{} 'CodeEntry
          :doc "|Calculate legacy non-cryptographic MD5 checksum of a UTF-8 string as a 32-character lowercase hexadecimal string. Do not use for passwords, authentication, or security signatures. Example: (md5 \"hello\")"
          :code $ quote $ defn md5 (s)
            decode-string $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |md5 s
          :examples $ [] $ quote (md5 |hello)
          :ffi $ {} (:backend :native) (:invoke :sync) (:kind :pure-function) (:symbol |md5) (:transport :edn-buffer-v1)
          :schema $ quote $ Fn String (-> String) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |checked-empty-digest)
            :code $ quote $ assert= |d41d8cd98f00b204e9800998ecf8427e (calcit.std.hash/md5 |)
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.hash $ :require
          calcit.std.$meta :refer $ calcit-dirname
          calcit.std.util :refer $ get-dylib-path decode-string
    'calcit.std.hash.wit $ %{} 'FileEntry
      :defs $ {}
        'md5 $ %{} 'CodeEntry
          :doc "|Calculate lowercase 32-character hexadecimal MD5 checksum of a UTF-8 string via the portable WASI Component."
          :code $ quote $ defwasm-import md5 (input) |calcit:std-hash/ops@0.1.0 |md5
          :schema $ quote $ Fn String (-> String)
        'md5-bytes $ %{} 'CodeEntry
          :doc "|Calculate lowercase 32-character hexadecimal MD5 checksum of raw bytes via the portable WASI Component."
          :code $ quote $ defwasm-import md5-bytes (input) |calcit:std-hash/ops@0.1.0 |md5-bytes
          :schema $ quote $ Fn Buffer (-> String)
        'sha256 $ %{} 'CodeEntry
          :doc "|Calculate lowercase 64-character hexadecimal SHA-256 digest of a UTF-8 string via the portable WASI Component."
          :code $ quote $ defwasm-import sha256 (input) |calcit:std-hash/ops@0.1.0 |sha256
          :schema $ quote $ Fn String (-> String)
        'sha256-bytes $ %{} 'CodeEntry
          :doc "|Calculate lowercase 64-character hexadecimal SHA-256 digest of raw bytes via the portable WASI Component."
          :code $ quote $ defwasm-import sha256-bytes (input) |calcit:std-hash/ops@0.1.0 |sha256-bytes
          :schema $ quote $ Fn Buffer (-> String)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.hash.wit
    'calcit.std.log $ %{} 'FileEntry
      :defs $ {}
        'LogEntry $ %{} 'CodeEntry
          :doc "|Structured log record compatible with Linux k3s / wk3s stdout and stderr JSON log collectors."
          :code $ quote $ defstruct LogEntry (:level LogLevel) (:service String) (:message String)
            :request-id $ Option String
            :fields $ List LogField
          :schema $ quote StructDef
        'LogField $ %{} 'CodeEntry
          :doc "|Structured key-value string attribute attached to a LogEntry."
          :code $ quote $ defstruct LogField (:key String) (:value String)
          :schema $ quote StructDef
        'LogLevel $ %{} 'CodeEntry
          :doc "|Structured microservice log severity level (:debug, :info, :warn, :error)."
          :code $ quote $ defenum LogLevel (:debug) (:info) (:warn) (:error)
          :schema $ quote EnumDef
        'ascii-lower $ %{} 'CodeEntry (:doc "|Internal ASCII case-folding helper.")
          :code $ quote $ defn ascii-lower (s)
            let
                n $ &str:count s
              loop
                  i 0
                  acc |
                if (&>= i n) acc $ let
                    ch $ &str:slice s i $ &+ i 1
                    code $ get-char-code ch
                    lower-ch $ if
                      and (&>= code 65) (&<= code 90)
                      char-from-code $ &+ code 32
                      , ch
                  recur (&+ i 1) (&str:concat acc lower-ch)
          :schema $ quote $ Fn String (-> String)
          :tags $ #{} :internal
        'emit-json-log! $ %{} 'CodeEntry
          :doc "|Emit a formatted single-line JSON log entry at an explicit millisecond timestamp (:debug/:info to stdout via println, :warn/:error to stderr via eprintln)."
          :code $ quote $ defn emit-json-log! (entry ts-ms)
            let
                line $ format-json-log entry ts-ms
              match (:level entry)
                (:debug) (println line)
                (:info) (println line)
                (:warn) (eprintln line)
                (:error) (eprintln line)
          :schema $ quote $ Fn LogEntry Number (-> Unit) (:features :io)
        'format-json-log $ %{} 'CodeEntry
          :doc "|Format a LogEntry and Unix epoch millisecond timestamp (Number or Int64) as a single-line RFC 8259 JSON log line for k3s and wk3s log collectors. Reserved envelope keys in :fields are prefixed with field_."
          :code $ quote $ defn format-json-log (entry ts-ms)
            let
                ts-json $ match
                  number->int64 $ floor ts-ms
                  (:ok n) (format-json-as n Int64)
                  (:err _) |0
                lvl-json $ quote-json-string $ log-level->string (:level entry)
                svc-json $ quote-json-string $ :service entry
                msg-json $ quote-json-string $ :message entry
                req-part $ match (:request-id entry)
                  (:some req-id)
                    &str:concat "|,\"request_id\":" $ quote-json-string req-id
                  (:none) |
                fields-part $ format-log-fields $ :fields entry
              str "|{\"ts_ms\":" ts-json "|,\"level\":" lvl-json "|,\"service\":" svc-json "|,\"msg\":" msg-json req-part fields-part |}
          :schema $ quote $ Fn LogEntry Number (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |structured-json-log-formatting)
            :code $ quote $ let
                ts-i64 $ assert-type 1700000000123 Int64
                basic $ calcit.std.log/LogEntry :level (calcit.std.log/LogLevel :info) :service |unionid-auth :message "|server ready" :request-id None :fields $ []
                basic-line $ calcit.std.log/format-json-log basic ts-i64
                rich-fields $ [] (calcit.std.log/log-field |route |/api/v1/login) (calcit.std.log/log-field |tenant "|中文租户🚀") (calcit.std.log/log-field |route |/api/v2/login) (calcit.std.log/log-field |level |debug)
                rich $ calcit.std.log/LogEntry :level (calcit.std.log/LogLevel :error) :service |wasi-gateway :message "|upstream \"db\"\nfailed\twith \\timeout" :request-id (Some |017f22e2-79b0-7cc3-98c4-dc0c0c07398f) :fields rich-fields
                rich-line $ calcit.std.log/format-json-log rich 1700000000999.8
                dbg-line $ calcit.std.log/format-json-log
                  calcit.std.log/LogEntry :level (calcit.std.log/LogLevel :debug) :service |svc :message |dbg :request-id None :fields $ []
                  , 0
                warn-line $ calcit.std.log/format-json-log
                  calcit.std.log/LogEntry :level (calcit.std.log/LogLevel :warn) :service |svc :message |wrn :request-id None :fields $ []
                  , 42
              assert= "|{\"ts_ms\":1700000000123,\"level\":\"info\",\"service\":\"unionid-auth\",\"msg\":\"server ready\"}" basic-line
              assert= "|{\"ts_ms\":0,\"level\":\"debug\",\"service\":\"svc\",\"msg\":\"dbg\"}" dbg-line
              assert= "|{\"ts_ms\":42,\"level\":\"warn\",\"service\":\"svc\",\"msg\":\"wrn\"}" warn-line
              assert= "|{\"ts_ms\":1700000000999,\"level\":\"error\",\"service\":\"wasi-gateway\",\"msg\":\"upstream \\\"db\\\"\\nfailed\\twith \\\\timeout\",\"request_id\":\"017f22e2-79b0-7cc3-98c4-dc0c0c07398f\",\"route\":\"/api/v2/login\",\"tenant\":\"中文租户🚀\",\"field_level\":\"debug\"}" rich-line
              assert= false $ .includes? rich-line $ char-from-code 10
              match (json:parse rich-line)
                (:err err) (raise err)
                (:ok parsed)
                  match parsed
                    (:object obj)
                      do
                        assert=
                          Some $ JsonValue :string |error
                          get obj |level
                        assert=
                          Some $ JsonValue :string |debug
                          get obj |field_level
                        assert=
                          Some $ JsonValue :string |/api/v2/login
                          get obj |route
                        assert=
                          Some $ JsonValue :string "|中文租户🚀"
                          get obj |tenant
                    _ $ raise "|expected parsed JSON log to be a JsonValue :object"
            :tags $ #{} :unit
        'format-log-fields $ %{} 'CodeEntry
          :doc "|Internal helper serializing deduplicated LogField attributes as trailing JSON object entries."
          :code $ quote $ defn format-log-fields (fields)
            let
                n $ .len fields
                deduped $ loop
                    i 0
                    acc $ []
                  if (&>= i n) acc $ match (.get fields i)
                    (:none)
                      recur (&+ i 1) acc
                    (:some f)
                      recur (&+ i 1)
                        upsert-log-field acc
                          normalize-field-key $ :key f
                          :value f
                m $ .len deduped
              loop
                  j 0
                  buf |
                if (&>= j m) buf $ match (.get deduped j)
                  (:none)
                    recur (&+ j 1) buf
                  (:some f)
                    let
                        pair $ str |,
                          quote-json-string $ :key f
                          , |: $ quote-json-string (:value f)
                      recur (&+ j 1) (&str:concat buf pair)
          :schema $ quote $ Fn (List LogField) (-> String)
          :tags $ #{} :internal
        'hex-nibble $ %{} 'CodeEntry
          :doc "|Internal helper formatting a 4-bit nibble 0..15 as lowercase hex."
          :code $ quote $ defn hex-nibble (n)
            &str:slice |0123456789abcdef n $ &+ n 1
          :schema $ quote $ Fn Number (-> String)
          :tags $ #{} :internal
        'log-debug! $ %{} 'CodeEntry
          :doc "|Emit a single-line JSON debug log to stdout stamped with unix-time-ms."
          :code $ quote $ defn log-debug! (service message request-id fields)
            log-entry! $ LogEntry :level (LogLevel :debug) :service service :message message :request-id request-id :fields fields
          :schema $ quote $ Fn String String (Option String) (List LogField) (-> Unit) (:features :io)
        'log-enabled? $ %{} 'CodeEntry
          :doc "|Return true when level meets or exceeds min-level severity."
          :code $ quote $ defn log-enabled? (level min-level)
            &>= (log-level-rank level) (log-level-rank min-level)
          :schema $ quote $ Fn LogLevel LogLevel (-> Bool)
          :tests $ [] $ %{} 'TestEntry (:name |severity-threshold-comparison)
            :code $ quote $ do
              assert= false $ calcit.std.log/log-enabled? (calcit.std.log/LogLevel :debug) (calcit.std.log/LogLevel :info)
              assert= true $ calcit.std.log/log-enabled? (calcit.std.log/LogLevel :info) (calcit.std.log/LogLevel :info)
              assert= true $ calcit.std.log/log-enabled? (calcit.std.log/LogLevel :error) (calcit.std.log/LogLevel :warn)
            :tags $ #{} :unit
        'log-entry! $ %{} 'CodeEntry
          :doc "|Emit a structured JSON LogEntry stamped with the current unix-time-ms."
          :code $ quote $ defn log-entry! (entry)
            emit-json-log! entry $ floor $ unix-time-ms
          :schema $ quote $ Fn LogEntry (-> Unit) (:features :io)
        'log-error! $ %{} 'CodeEntry
          :doc "|Emit a single-line JSON error log to stderr stamped with unix-time-ms."
          :code $ quote $ defn log-error! (service message request-id fields)
            log-entry! $ LogEntry :level (LogLevel :error) :service service :message message :request-id request-id :fields fields
          :schema $ quote $ Fn String String (Option String) (List LogField) (-> Unit) (:features :io)
        'log-field $ %{} 'CodeEntry (:doc "|Construct a nominal LogField key-value pair.")
          :code $ quote $ defn log-field (k v) (LogField :key k :value v)
          :schema $ quote $ Fn String String (-> LogField)
        'log-info! $ %{} 'CodeEntry
          :doc "|Emit a single-line JSON info log to stdout stamped with unix-time-ms."
          :code $ quote $ defn log-info! (service message request-id fields)
            log-entry! $ LogEntry :level (LogLevel :info) :service service :message message :request-id request-id :fields fields
          :schema $ quote $ Fn String String (Option String) (List LogField) (-> Unit) (:features :io)
          :tests $ [] $ %{} 'TestEntry (:name |emits-structured-log-lines)
            :code $ quote $ do
              calcit.std.log/log-debug! |std-log-test "|debug smoke" None $ []
              calcit.std.log/log-info! |std-log-test "|info smoke" (Some |req-1)
                [] $ calcit.std.log/log-field |k |v
              calcit.std.log/log-warn! |std-log-test "|warn smoke" None $ []
              calcit.std.log/log-error! |std-log-test "|error smoke" (Some |req-2) ([])
              assert= true true
            :tags $ #{} :clock
        'log-level->string $ %{} 'CodeEntry
          :doc "|Format a LogLevel enum value into its canonical lowercase string (debug, info, warn, error)."
          :code $ quote $ defn log-level->string (level)
            match level
              (:debug) |debug
              (:info) |info
              (:warn) |warn
              (:error) |error
          :schema $ quote $ Fn LogLevel (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |formats-all-levels)
            :code $ quote $ do
              assert= |debug $ calcit.std.log/log-level->string $ calcit.std.log/LogLevel :debug
              assert= |info $ calcit.std.log/log-level->string $ calcit.std.log/LogLevel :info
              assert= |warn $ calcit.std.log/log-level->string $ calcit.std.log/LogLevel :warn
              assert= |error $ calcit.std.log/log-level->string $ calcit.std.log/LogLevel :error
            :tags $ #{} :unit
        'log-level-rank $ %{} 'CodeEntry
          :doc "|Return numeric severity rank for LogLevel (:debug 10, :info 20, :warn 30, :error 40)."
          :code $ quote $ defn log-level-rank (level)
            match level
              (:debug) 10
              (:info) 20
              (:warn) 30
              (:error) 40
          :schema $ quote $ Fn LogLevel (-> Number)
        'log-warn! $ %{} 'CodeEntry
          :doc "|Emit a single-line JSON warn log to stderr stamped with unix-time-ms."
          :code $ quote $ defn log-warn! (service message request-id fields)
            log-entry! $ LogEntry :level (LogLevel :warn) :service service :message message :request-id request-id :fields fields
          :schema $ quote $ Fn String String (Option String) (List LogField) (-> Unit) (:features :io)
        'normalize-field-key $ %{} 'CodeEntry
          :doc "|Internal helper preventing custom LogField keys from colliding with reserved JSON log envelope keys."
          :code $ quote $ defn normalize-field-key (k)
            if
              or (&= k |) (&= k |ts_ms) (&= k |level) (&= k |service) (&= k |msg) (&= k |request_id)
              &str:concat |field_ k
              , k
          :schema $ quote $ Fn String (-> String)
          :tags $ #{} :internal
        'parse-log-level $ %{} 'CodeEntry
          :doc "|Parse a case-insensitive log level string (debug, info, warn/warning, error) into Option<LogLevel>."
          :code $ quote $ defn parse-log-level (s)
            let
                norm $ ascii-lower $ .trim s
              cond
                  &= norm |debug
                  Some $ LogLevel :debug
                (&= norm |info)
                  Some $ LogLevel :info
                (or (&= norm |warn) (&= norm |warning))
                  Some $ LogLevel :warn
                (&= norm |error)
                  Some $ LogLevel :error
                true None
          :schema $ quote $ Fn String
            -> $ Option LogLevel
          :tests $ [] $ %{} 'TestEntry (:name |parses-levels-case-insensitively)
            :code $ quote $ do
              assert=
                Some $ calcit.std.log/LogLevel :debug
                calcit.std.log/parse-log-level |DEBUG
              assert=
                Some $ calcit.std.log/LogLevel :info
                calcit.std.log/parse-log-level "| info "
              assert=
                Some $ calcit.std.log/LogLevel :warn
                calcit.std.log/parse-log-level |warn
              assert=
                Some $ calcit.std.log/LogLevel :warn
                calcit.std.log/parse-log-level |WARNING
              assert=
                Some $ calcit.std.log/LogLevel :error
                calcit.std.log/parse-log-level |Error
              assert= None $ calcit.std.log/parse-log-level |trace
              assert= None $ calcit.std.log/parse-log-level |
            :tags $ #{} :unit
        'quote-json-string $ %{} 'CodeEntry
          :doc "|Format a UTF-8 String as a single-line RFC 8259 JSON string literal, escaping quotes, backslashes, ASCII control chars (0x00..0x1f), and U+2028/U+2029 line separators."
          :code $ quote $ defn quote-json-string (s)
            let
                n $ &str:count s
              loop
                  i 0
                  acc "|\""
                if (&>= i n) (&str:concat acc "|\"")
                  let
                      ch $ &str:slice s i $ &+ i 1
                      code $ get-char-code ch
                      escaped $ cond
                          &= code 34
                          , "|\\\""
                        (&= code 92) |\\
                        (&= code 8) |\b
                        (&= code 9) |\t
                        (&= code 10) |\n
                        (&= code 12) |\f
                        (&= code 13) |\r
                        (&< code 32)
                          let
                              hi $ hex-nibble $ floor (&/ code 16)
                              lo $ hex-nibble $ &number:rem code 16
                            &str:concat |\u00 $ &str:concat hi lo
                        (&= code 8232) |\u2028
                        (&= code 8233) |\u2029
                        true ch
                    recur (&+ i 1) (&str:concat acc escaped)
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |rfc8259-and-ndjson-escaping)
            :code $ quote $ let
                raw $ str (char-from-code 0) (char-from-code 8) (char-from-code 9) (char-from-code 10) (char-from-code 12) (char-from-code 13) (char-from-code 27) (char-from-code 31) (char-from-code 8232) (char-from-code 8233) "|\"\\hello 你好🚀"
                encoded $ calcit.std.log/quote-json-string raw
              assert= "|\"\\u0000\\b\\t\\n\\f\\r\\u001b\\u001f\\u2028\\u2029\\\"\\\\hello 你好🚀\"" encoded
              assert= (Result :ok raw) (try-parse-json-as encoded String)
            :tags $ #{} :unit
        'upsert-log-field $ %{} 'CodeEntry
          :doc "|Internal helper preserving first-seen key order while keeping the latest value for duplicate field keys."
          :code $ quote $ defn upsert-log-field (acc k v)
            let
                n $ .len acc
              loop
                  i 0
                  replaced? false
                  out $ []
                if (&>= i n)
                  if replaced? out $ append out $ LogField :key k :value v
                  match (.get acc i)
                    (:none)
                      recur (&+ i 1) replaced? out
                    (:some item)
                      if
                        &= (:key item) k
                        recur (&+ i 1) true $ append out $ LogField :key k :value v
                        recur (&+ i 1) replaced? $ append out item
          :schema $ quote $ Fn (List LogField) String String
            -> $ List LogField
          :tags $ #{} :internal
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.log
    'calcit.std.path $ %{} 'FileEntry
      :defs $ {}
        'find-ext-dot-index $ %{} 'CodeEntry
          :doc "|Internal helper returning the index of the extension dot in a path string."
          :code $ quote $ defn find-ext-dot-index (p)
            let
                n $ &str:count p
              loop
                  idx $ &- n 1
                if (&< idx 0) None $ let
                    ch $ &str:slice p idx $ &+ idx 1
                  cond
                      or (&= ch |/) (&= ch |\)
                      , None
                    (&= ch |.)
                      if
                        or
                          &= idx $ &- n 1
                          &= idx 0
                        , None $ let
                            prev $ &str:slice p (&- idx 1) idx
                          if
                            or (&= prev |/) (&= prev |\)
                            , None $ Some idx
                    true $ recur $ &- idx 1
          :schema $ quote $ Fn String
            -> $ Option Number
          :tags $ #{} :internal
        'join-path $ %{} 'CodeEntry
          :doc "|Join multiple path segments into a complete path, handling separators automatically. Example: (join-path ([] \"/home\" \"user\" \"documents\" \"file.txt\"))"
          :code $ quote $ defn join-path (xs)
            if (.empty? xs) (raise "|join-path expected at least one path segment")
              let
                  first-seg $ match (.first xs)
                    (:some s) s
                    (:none) |
                  rest-segs $ &list:rest xs
                foldl rest-segs first-seg $ fn (acc seg)
                  cond
                      .starts-with? seg |/
                      , seg
                    (&= seg |) acc
                    (&= acc |) seg
                    (.ends-with? acc |/) (&str:concat acc seg)
                    true $ &str:concat (&str:concat acc |/) seg
          :examples $ [] $ quote
            join-path $ [] |/home |user |documents |file.txt
          :schema $ quote $ Fn (List String) (-> String)
          :tests $ []
            %{} 'TestEntry (:name |checked-join)
              :code $ quote $ assert= |a/b/c.txt
                calcit.std.path/join-path $ [] |a |b |c.txt
              :tags $ #{} :unit
            %{} 'TestEntry (:name |posix-edge-cases)
              :code $ quote $ do
                assert= |a/b $ calcit.std.path/join-path $ [] |a |b
                assert= |a/b $ calcit.std.path/join-path $ [] |a/ |b
                assert= |/b/c $ calcit.std.path/join-path $ [] |a |/b |c
                assert= |a/c $ calcit.std.path/join-path $ [] |a | |c
                assert= |/home/user/doc.md $ calcit.std.path/join-path $ [] |/home |user |doc.md
              :tags $ #{} :unit
        'last-slash-index $ %{} 'CodeEntry
          :doc "|Internal helper returning the index of the last \"/\" in a path."
          :code $ quote $ defn last-slash-index (p)
            let
                n $ &str:count p
              if (&= n 0) None $ loop
                  idx $ &- n 1
                cond
                    &< idx 0
                    , None
                  (&= (&str:slice p idx (&+ idx 1)) |/)
                    Some idx
                  true $ recur $ &- idx 1
          :schema $ quote $ Fn String
            -> $ Option Number
          :tags $ #{} :internal
        'path-basename $ %{} 'CodeEntry
          :doc "|Get the filename part of a path (the last path component). Example: (path-basename \"/home/user/file.txt\")"
          :code $ quote $ defn path-basename (x)
            let
                trimmed $ strip-trailing-slashes x
              if (&= trimmed |)
                raise $ &str:concat "|cannot read basename from: " x
                let
                    base $ match (last-slash-index trimmed)
                      (:none) trimmed
                      (:some slash-idx)
                        &str:slice trimmed (&+ slash-idx 1) (&str:count trimmed)
                  if
                    or (&= base |.) (&= base |..)
                    raise $ &str:concat "|cannot read basename from: " x
                    , base
          :examples $ [] $ quote (path-basename |/home/user/file.txt)
          :schema $ quote $ Fn String (-> String)
          :tests $ []
            %{} 'TestEntry (:name |checked-basename)
              :code $ quote $ assert= |c.txt (calcit.std.path/path-basename |a/b/c.txt)
              :tags $ #{} :unit
            %{} 'TestEntry (:name |posix-edge-cases)
              :code $ quote $ do
                assert= |b $ calcit.std.path/path-basename |/a/b/
                assert= |file.txt $ calcit.std.path/path-basename |file.txt
                assert= |c.txt $ calcit.std.path/path-basename |/a/b/c.txt
              :tags $ #{} :unit
        'path-dirname $ %{} 'CodeEntry
          :doc "|Get the directory part of a path (excluding the last component). Example: (path-dirname \"/home/user/file.txt\")"
          :code $ quote $ defn path-dirname (x)
            let
                trimmed $ strip-trailing-slashes x
              if (&= trimmed |)
                raise $ &str:concat "|cannot read dirname from: " x
                match (last-slash-index trimmed)
                  (:none) |
                  (:some slash-idx)
                    let
                        prefix $ &str:slice trimmed 0 slash-idx
                        clean-prefix $ strip-trailing-slashes prefix
                      if (&= clean-prefix |) |/ clean-prefix
          :examples $ [] $ quote (path-dirname |/home/user/file.txt)
          :schema $ quote $ Fn String (-> String)
          :tests $ []
            %{} 'TestEntry (:name |checked-dirname)
              :code $ quote $ assert= |a/b (calcit.std.path/path-dirname |a/b/c.txt)
              :tags $ #{} :unit
            %{} 'TestEntry (:name |posix-edge-cases)
              :code $ quote $ do
                assert= |/ $ calcit.std.path/path-dirname |/file.txt
                assert= |/a $ calcit.std.path/path-dirname |/a/b/
                assert= | $ calcit.std.path/path-dirname |file.txt
                assert= |a $ calcit.std.path/path-dirname |a//b
              :tags $ #{} :unit
        'path-extname $ %{} 'CodeEntry
          :doc "|Return the file extension including the leading dot (e.g. \".txt\"), or \"\" when absent. Pure Static Core across Native, JS, and WASM."
          :code $ quote $ defn path-extname (p)
            match (find-ext-dot-index p)
              (:some idx)
                &str:slice p idx $ &str:count p
              (:none) |
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |extname-cases)
            :code $ quote $ do
              assert= |.txt $ calcit.std.path/path-extname |foo/bar.txt
              assert= |.gz $ calcit.std.path/path-extname |a/b.tar.gz
              assert= | $ calcit.std.path/path-extname |a.b/c
              assert= | $ calcit.std.path/path-extname |.gitignore
              assert= | $ calcit.std.path/path-extname |foo/.bashrc
              assert= |.local $ calcit.std.path/path-extname |foo/.env.local
              assert= | $ calcit.std.path/path-extname |foo/bar.
              assert= | $ calcit.std.path/path-extname |..
              assert= | $ calcit.std.path/path-extname |.
              assert= | $ calcit.std.path/path-extname |
              assert= | $ calcit.std.path/path-extname |a/b/c/
              assert= |.rs $ calcit.std.path/path-extname |C:\dir\file.rs
            :tags $ #{} :unit
        'path-is-abs? $ %{} 'CodeEntry
          :doc "|Return true when a POSIX path starts with '/'. Pure Static Core across Native, JS, and WASM."
          :code $ quote $ defn path-is-abs? (p) (p .starts-with? |/)
          :schema $ quote $ Fn String (-> Bool)
          :tests $ [] $ %{} 'TestEntry (:name |is-abs-cases)
            :code $ quote $ do
              assert= true $ calcit.std.path/path-is-abs? |/
              assert= true $ calcit.std.path/path-is-abs? |/usr/local/bin
              assert= false $ calcit.std.path/path-is-abs? |usr/local/bin
              assert= false $ calcit.std.path/path-is-abs? |./foo
              assert= false $ calcit.std.path/path-is-abs? |../foo
              assert= false $ calcit.std.path/path-is-abs? |
            :tags $ #{} :unit
        'path-normalize $ %{} 'CodeEntry
          :doc "|Lexically normalize a POSIX path by collapsing duplicate slashes and resolving \".\" and \"..\" segments. Pure Static Core across Native, JS, and WASM."
          :code $ quote $ defn path-normalize (p)
            if
              &= 0 $ &str:count p
              , |. $ let
                  abs? $ p .starts-with? |/
                  parts $ p .split |/
                  init-stack $ []
                  stack $ foldl parts init-stack $ fn (acc seg)
                    cond
                        or (&= seg |) (&= seg |.)
                        , acc
                      (&= seg |..)
                        let
                            n $ &list:count acc
                            can-pop? $ and (&> n 0)
                              not=
                                match (acc .last)
                                  (:some s) s
                                  (:none) |
                                , |..
                          if can-pop?
                            &list:slice acc 0 $ &- n 1
                            if abs? acc $ append acc |..
                      true $ append acc seg
                  joined $ join-string stack |/
                cond
                  abs? $ &str:concat |/ joined
                  (&= joined |) |.
                  true joined
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |normalize-cases)
            :code $ quote $ do
              assert= |a/c/d $ calcit.std.path/path-normalize |a/b/../c/./d
              assert= |/a $ calcit.std.path/path-normalize |/a/b/..
              assert= |/ $ calcit.std.path/path-normalize |/a/b/../..
              assert= |/ $ calcit.std.path/path-normalize |/..
              assert= |/a/b $ calcit.std.path/path-normalize |/../../a//b/
              assert= |../a/b $ calcit.std.path/path-normalize |../a/b
              assert= |../b $ calcit.std.path/path-normalize |a/../../b
              assert= |a/b $ calcit.std.path/path-normalize |a//b/
              assert= |. $ calcit.std.path/path-normalize |.
              assert= |a $ calcit.std.path/path-normalize |./a/./
              assert= |. $ calcit.std.path/path-normalize |
              assert= |/ $ calcit.std.path/path-normalize |/
              assert= |/ $ calcit.std.path/path-normalize |///
            :tags $ #{} :unit
        'path-split $ %{} 'CodeEntry
          :doc "|Split a POSIX path into non-empty path segments, ignoring leading, trailing, and duplicate slashes. Pure Static Core across Native, JS, and WASM."
          :code $ quote $ defn path-split (p)
            let
                parts $ p .split |/
                init $ []
              foldl parts init $ fn (acc seg)
                if (&= seg |) acc $ append acc seg
          :schema $ quote $ Fn String
            -> $ List String
          :tests $ [] $ %{} 'TestEntry (:name |split-cases)
            :code $ quote $ do
              assert= ([] |a |b |c) (calcit.std.path/path-split |a/b/c)
              assert= ([] |a |b |c) (calcit.std.path/path-split |/a//b/c/)
              assert= ([]) (calcit.std.path/path-split |)
              assert= ([]) (calcit.std.path/path-split |/)
              assert= ([]) (calcit.std.path/path-split |///)
              assert= ([] |a |. |b |.. |c) (calcit.std.path/path-split |a/./b/../c)
            :tags $ #{} :unit
        'path-strip-ext $ %{} 'CodeEntry
          :doc "|Strip the file extension from a path if present, preserving directories and dotfiles without extension. Pure Static Core across Native, JS, and WASM."
          :code $ quote $ defn path-strip-ext (p)
            match (find-ext-dot-index p)
              (:some idx) (&str:slice p 0 idx)
              (:none) p
          :schema $ quote $ Fn String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |strip-ext-cases)
            :code $ quote $ do
              assert= |foo/bar $ calcit.std.path/path-strip-ext |foo/bar.txt
              assert= |a/b.tar $ calcit.std.path/path-strip-ext |a/b.tar.gz
              assert= |a.b/c $ calcit.std.path/path-strip-ext |a.b/c
              assert= |.gitignore $ calcit.std.path/path-strip-ext |.gitignore
              assert= |foo/.bashrc $ calcit.std.path/path-strip-ext |foo/.bashrc
              assert= |foo/.env $ calcit.std.path/path-strip-ext |foo/.env.local
              assert= |foo/bar. $ calcit.std.path/path-strip-ext |foo/bar.
              assert= | $ calcit.std.path/path-strip-ext |
            :tags $ #{} :unit
        'path-with-ext $ %{} 'CodeEntry
          :doc "|Replace or append a file extension on a path. An empty extension strips the existing extension; empty paths, '.', '..', and trailing directory paths are returned unchanged. Pure Static Core across Native, JS, and WASM."
          :code $ quote $ defn path-with-ext (p ext)
            cond
                or (&= p |) (&= p |.) (&= p |..) (p .ends-with? |/) (p .ends-with? |\)
                , p
              (&= ext |) (path-strip-ext p)
              true $ let
                  base $ path-strip-ext p
                  normalized-ext $ if (ext .starts-with? |.) ext $ &str:concat |. ext
                &str:concat base normalized-ext
          :schema $ quote $ Fn String String (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |with-ext-cases)
            :code $ quote $ do
              assert= |foo/bar.md $ calcit.std.path/path-with-ext |foo/bar.txt |.md
              assert= |foo/bar.md $ calcit.std.path/path-with-ext |foo/bar.txt |md
              assert= |foo/bar.json $ calcit.std.path/path-with-ext |foo/bar |.json
              assert= |foo/bar $ calcit.std.path/path-with-ext |foo/bar.txt |
              assert= |a/b.tar.bz2 $ calcit.std.path/path-with-ext |a/b.tar.gz |.bz2
              assert= |.gitignore.bak $ calcit.std.path/path-with-ext |.gitignore |.bak
              assert= |foo/.env.prod $ calcit.std.path/path-with-ext |foo/.env.local |prod
              assert= | $ calcit.std.path/path-with-ext | |.txt
              assert= |. $ calcit.std.path/path-with-ext |. |.txt
              assert= |.. $ calcit.std.path/path-with-ext |.. |.txt
              assert= |a/b/ $ calcit.std.path/path-with-ext |a/b/ |.txt
            :tags $ #{} :unit
        'strip-trailing-slashes $ %{} 'CodeEntry
          :doc "|Internal helper stripping trailing POSIX slashes from a path."
          :code $ quote $ defn strip-trailing-slashes (p)
            let
                n $ &str:count p
              if (&= n 0) | $ loop
                  idx $ &- n 1
                cond
                    &< idx 0
                    , |
                  (&= (&str:slice p idx (&+ idx 1)) |/)
                    recur $ &- idx 1
                  true $ &str:slice p 0 $ &+ idx 1
          :schema $ quote $ Fn String (-> String)
          :tags $ #{} :internal
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.path
    'calcit.std.process $ %{} 'FileEntry
      :defs $ {}
        'ProcessError $ %{} 'CodeEntry
          :doc "|Structured operational error for process execution and streaming."
          :code $ quote $ defenum ProcessError (:spawn-failed String) (:invalid-utf8 String) (:stdin-failed String) (:timeout Number) (:unsupported-backend String) (:cancelled String)
          :schema $ quote EnumDef
        'ProcessOptions $ %{} 'CodeEntry
          :doc "|Configuration options for structured process execution and streaming. Empty :env inherits parent environment variables; non-empty :env overlays entries onto the inherited environment. Use default-process-options with struct-with for partial overrides."
          :code $ quote $ defstruct ProcessOptions
            :cwd $ Option String
            :env $ Map String String
            :stdin $ Option String
            :timeout-ms $ Option Number
          :schema $ quote StructDef
        'ProcessOutput $ %{} 'CodeEntry (:doc "|A streamed process output event.")
          :code $ quote $ defenum ProcessOutput (:stdout String) (:stderr String)
          :schema $ quote EnumDef
        'ProcessResult $ %{} 'CodeEntry
          :doc "|Structured process execution result with optional exit-code (None when terminated by signal), optional signal name, success?, UTF-8 stdout/stderr, and timed-out? flag."
          :code $ quote $ defstruct ProcessResult
            :exit-code $ Option Number
            :signal $ Option String
            :success? Bool
            :stdout String
            :stderr String
            :timed-out? Bool false
          :schema $ quote StructDef
          :tests $ [] $ %{} 'TestEntry (:name |defaults-and-signal-fields)
            :code $ quote $ let
                ok-res $ ProcessResult :exit-code (Some 0) :signal None :success? true :stdout |ok :stderr |
                sig-res $ ProcessResult :exit-code None :signal (Some |SIGTERM) :success? false :stdout | :stderr | :timed-out? false
              assert= (Some 0) (:exit-code ok-res)
              assert= None $ :signal ok-res
              assert= false $ :timed-out? ok-res
              assert= (Some |SIGTERM) (:signal sig-res)
              assert= None $ :exit-code sig-res
            :tags $ #{} :portable-process :unit
        'ProcessStreamControl $ %{} 'CodeEntry
          :doc "|Lifecycle cancellation trait for structured process stream tasks across Native and JS backends."
          :code $ quote $ deftrait ProcessStreamControl
            .cancel! $ Fn Self (-> Unit) (:features :io :js-ffi :state)
            .cancel-with! $ Fn Self String (-> Unit) (:features :io :js-ffi :state)
          :schema $ quote Trait
        'ProcessStreamEvent $ %{} 'CodeEntry
          :doc "|Structured event emitted by stream-process!: zero or more :stdout/:stderr chunks followed by a single terminal :exit or :error event."
          :code $ quote $ defenum ProcessStreamEvent (:stdout String) (:stderr String) (:exit ProcessResult) (:error ProcessError)
          :schema $ quote EnumDef
        'ProcessStreamTask $ %{} 'CodeEntry
          :doc "|Cancellable handle returned by stream-process! supporting .cancel! and .cancel-with! across Native and Node.js."
          :code $ quote $ defstruct ProcessStreamTask (:impls ProcessStreamControl)
            :cancel-fn $ Fn String (-> Unit) (:features :io :js-ffi :state)
          :schema $ quote StructDef
        'ProcessStreamTaskControlImpl $ %{} 'CodeEntry
          :doc "|ProcessStreamControl implementation for ProcessStreamTask."
          :code $ quote $ defimpl ProcessStreamTask ProcessStreamControl
            .cancel! $ fn (self)
              fn-type $ Fn ProcessStreamTask (-> Unit) (:features :io :js-ffi :state)
              (:cancel-fn self) |cancelled
            .cancel-with! $ fn (self reason)
              fn-type $ Fn ProcessStreamTask String (-> Unit) (:features :io :js-ffi :state)
              (:cancel-fn self) reason
          :schema $ quote Impl
          :tags $ #{} :internal
        'RawProcessRunWire $ %{} 'CodeEntry
          :doc "|Internal wire shape decoded from native run_process."
          :code $ quote $ defstruct RawProcessRunWire (:ok? Bool)
            :result $ Option ProcessResult
            :error-kind $ Option String
            :error-message $ Option String
            :error-timeout-ms $ Option Number
          :schema $ quote StructDef
          :tags $ #{} :internal
        'RawStreamEventWire $ %{} 'CodeEntry
          :doc "|Internal wire shape decoded from native stream_process async callbacks."
          :code $ quote $ defstruct RawStreamEventWire (:kind String) (:text String)
            :result $ Option ProcessResult
            :error-kind $ Option String
            :error-timeout-ms $ Option Number
          :schema $ quote StructDef
          :tags $ #{} :internal
        'RawStreamPrepareWire $ %{} 'CodeEntry
          :doc "|Internal wire shape decoded from native prepare_stream_process."
          :code $ quote $ defstruct RawStreamPrepareWire (:ok? Bool)
            :stream-id $ Option Number
            :error-kind $ Option String
            :error-message $ Option String
            :error-timeout-ms $ Option Number
          :schema $ quote StructDef
          :tags $ #{} :internal
        'decode-stream-event-wire $ %{} 'CodeEntry
          :doc "|Internal helper converting a validated RawStreamEventWire into a nominal ProcessStreamEvent."
          :code $ quote $ defn decode-stream-event-wire (wire)
            let
                kind $ :kind wire
              cond
                  = kind |stdout
                  ProcessStreamEvent :stdout $ :text wire
                (= kind |stderr)
                  ProcessStreamEvent :stderr $ :text wire
                (= kind |exit)
                  match (:result wire)
                    (:some result) (ProcessStreamEvent :exit result)
                    (:none)
                      ProcessStreamEvent :error $ ProcessError :spawn-failed "|missing ProcessResult in exit stream event"
                (= kind |error)
                  ProcessStreamEvent :error $ decode-wire-error (:error-kind wire)
                    Some $ :text wire
                    :error-timeout-ms wire
                true $ ProcessStreamEvent :error $ ProcessError :spawn-failed (str "|unknown stream event kind: " kind)
          :schema $ quote $ Fn RawStreamEventWire (-> ProcessStreamEvent)
          :tags $ #{} :internal
        'decode-wire-error $ %{} 'CodeEntry
          :doc "|Internal helper converting wire error fields into a nominal ProcessError."
          :code $ quote $ defn decode-wire-error (opt-kind opt-message opt-timeout-ms)
            let
                kind $ .unwrap-or opt-kind |spawn-failed
                msg $ .unwrap-or opt-message |
              cond
                  = kind |spawn-failed
                  ProcessError :spawn-failed msg
                (= kind |invalid-utf8) (ProcessError :invalid-utf8 msg)
                (= kind |stdin-failed) (ProcessError :stdin-failed msg)
                (= kind |timeout)
                  ProcessError :timeout $ .unwrap-or opt-timeout-ms 0
                (= kind |unsupported-backend) (ProcessError :unsupported-backend msg)
                (= kind |cancelled) (ProcessError :cancelled msg)
                true $ ProcessError :spawn-failed $ str "|unknown process error kind: " kind "| " msg
          :schema $ quote $ Fn (Option String) (Option String) (Option Number) (-> ProcessError)
          :tags $ #{} :internal
        'default-process-options $ %{} 'CodeEntry
          :doc "|Default ProcessOptions value with inherited working directory, inherited environment, closed stdin, and no timeout."
          :code $ quote $ def default-process-options
            ProcessOptions :cwd None :env ({}) :stdin None :timeout-ms None
          :schema $ quote ProcessOptions
          :tests $ [] $ %{} 'TestEntry (:name |sensible-defaults-and-override)
            :code $ quote $ let
                custom $ struct-with default-process-options
                  :cwd $ Some |docs
                  :timeout-ms $ Some 250
              assert= None $ :cwd default-process-options
              assert= ({}) (:env default-process-options)
              assert= None $ :stdin default-process-options
              assert= None $ :timeout-ms default-process-options
              assert= (Some |docs) (:cwd custom)
              assert= (Some 250) (:timeout-ms custom)
            :tags $ #{} :portable-process :unit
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
        'execute-result! $ %{} 'CodeEntry
          :doc "|Execute a command from a List<String> with optional working directory (defaults to ./). Returns Result<ProcessResult, String>; prefer run-process! for full ProcessOptions and structured ProcessError."
          :code $ quote $ defn execute-result! (command dir)
            match
              run-process! command $ struct-with default-process-options $ :cwd
                Some $ .unwrap-or dir |./
              (:ok result) (Result :ok result)
              (:err err)
                Result :err $ format-process-error err
          :examples $ [] $ quote
            calcit.std.process/execute-result! ([] |echo |hi) None
          :schema $ quote $ Fn (List String) (Option String)
            -> $ Result ProcessResult String
            :features :js-ffi
          :tests $ []
            %{} 'TestEntry (:name |zero-exit-structured-result)
              :code $ quote $ assert=
                Result :ok $ calcit.std.process/ProcessResult :exit-code (Some 0) :signal None :success? true :stdout "|hi\n" :stderr | :timed-out? false
                calcit.std.process/execute-result! ([] |echo |hi) None
              :tags $ #{} :unit
            %{} 'TestEntry (:name |nonzero-exit-preserves-code-and-streams)
              :code $ quote $ assert=
                Result :ok $ calcit.std.process/ProcessResult :exit-code (Some 7) :signal None :success? false :stdout |out :stderr |err :timed-out? false
                calcit.std.process/execute-result! ([] |sh |-c "|printf out; printf err >&2; exit 7") None
              :tags $ #{} :unit
            %{} 'TestEntry (:name |custom-cwd-and-operational-errors)
              :code $ quote $ let
                  cwd-res $ calcit.std.process/execute-result! ([] |sh |-c "|test -f native-capabilities.md") (Some |docs)
                  empty-res $ calcit.std.process/execute-result! ([]) None
                  missing-res $ calcit.std.process/execute-result! ([] |/nonexistent-calcit-std-bin-xyz) None
                assert=
                  Result :ok $ calcit.std.process/ProcessResult :exit-code (Some 0) :signal None :success? true :stdout | :stderr | :timed-out? false
                  , cwd-res
                assert= true $ match empty-res
                  (:err _) true
                  (:ok _) false
                assert= true $ match missing-res
                  (:err _) true
                  (:ok _) false
              :tags $ #{} :unit
        'format-process-error $ %{} 'CodeEntry
          :doc "|Format a structured ProcessError into a descriptive human-readable String."
          :code $ quote $ defn format-process-error (err)
            match err
              (:spawn-failed msg) (str "|process spawn failed: " msg)
              (:invalid-utf8 msg) (str "|process output is not valid UTF-8: " msg)
              (:stdin-failed msg) (str "|process stdin write failed: " msg)
              (:timeout ms)
                str "|process timed out after " (to-string ms) |ms
              (:unsupported-backend msg) (str "|unsupported process backend: " msg)
              (:cancelled reason) (str "|process cancelled: " reason)
          :schema $ quote $ Fn ProcessError (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |formats-all-variants)
            :code $ quote $ do
              assert= "|process timed out after 50ms" $ format-process-error $ ProcessError :timeout 50
              assert= "|process cancelled: reload" $ format-process-error $ ProcessError :cancelled |reload
              assert= true $ .includes?
                format-process-error $ ProcessError :unsupported-backend |browser
                , |browser
            :tags $ #{} :portable-process :unit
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
        'run-process! $ %{} 'CodeEntry
          :doc "|Execute a subprocess synchronously with ProcessOptions (cwd, env overlay, stdin, timeout-ms), returning Result<ProcessResult, ProcessError>. Non-zero exit codes and signal terminations return Result :ok with :success? false; spawn failure, non-UTF-8 output, stdin failure, and timeout return Result :err."
          :code $ quote $ defn run-process! (command options)
            let
                has-cwd? $ .some? $ :cwd options
                cwd-val $ .unwrap-or (:cwd options) |
                has-stdin? $ .some? $ :stdin options
                stdin-val $ .unwrap-or (:stdin options) |
                has-timeout? $ .some? $ :timeout-ms options
                timeout-val $ .unwrap-or (:timeout-ms options) 0
                raw $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |run_process command has-cwd? cwd-val (:env options) has-stdin? stdin-val has-timeout? timeout-val
              match (try-decode-map-as raw RawProcessRunWire)
                (:ok wire)
                  if (:ok? wire)
                    match (:result wire)
                      (:some result) (Result :ok result)
                      (:none)
                        raise "|FFI result decode failed: run_process missing ProcessResult"
                    Result :err $ decode-wire-error (:error-kind wire) (:error-message wire) (:error-timeout-ms wire)
                (:err message)
                  raise $ str "|FFI result decode failed: " message
          :examples $ [] $ quote
            calcit.std.process/run-process! ([] |echo |hello) calcit.std.process/default-process-options
          :schema $ quote $ Fn (List String) ProcessOptions
            -> $ Result ProcessResult ProcessError
            :features :js-ffi
          :tests $ []
            %{} 'TestEntry (:name |zero-exit)
              :code $ quote $ assert=
                Result :ok $ ProcessResult :exit-code (Some 0) :signal None :success? true :stdout "|hello\n" :stderr | :timed-out? false
                run-process! ([] |echo |hello) default-process-options
              :tags $ #{} :unit
            %{} 'TestEntry (:name |nonzero-exit-and-stdout-stderr)
              :code $ quote $ assert=
                Result :ok $ ProcessResult :exit-code (Some 9) :signal None :success? false :stdout |out-body :stderr |err-body :timed-out? false
                run-process!
                  [] |sh |-c "|printf 'out-body'; printf 'err-body' >&2; exit 9"
                  , default-process-options
              :tags $ #{} :unit
            %{} 'TestEntry (:name |cwd-env-and-stdin)
              :code $ quote $ let
                  env-overrides $ {} $ |CALCIT_STD_TEST_ENV |env-ok
                  opts $ ProcessOptions :cwd (Some |docs) :env env-overrides :stdin (Some |stdin-ok) :timeout-ms $ Some 2000
                  res $ run-process!
                    [] |sh |-c "|test -f native-capabilities.md && cat && printf ':%s' \"$CALCIT_STD_TEST_ENV\""
                    , opts
                assert=
                  Result :ok $ ProcessResult :exit-code (Some 0) :signal None :success? true :stdout |stdin-ok:env-ok :stderr | :timed-out? false
                  , res
              :tags $ #{} :unit
            %{} 'TestEntry (:name |timeout-returns-structured-error)
              :code $ quote $ assert=
                Result :err $ ProcessError :timeout 50
                run-process! ([] |sh |-c "|exec sleep 3")
                  struct-with default-process-options $ :timeout-ms $ Some 50
              :tags $ #{} :unit
            %{} 'TestEntry (:name |spawn-failed-and-invalid-utf8-and-signal)
              :code $ quote $ let
                  missing-bin $ run-process! ([] |/nonexistent-calcit-std-bin-xyz) default-process-options
                  empty-cmd $ run-process! ([]) default-process-options
                  bad-cwd $ run-process! ([] |echo |hi)
                    struct-with default-process-options $ :cwd $ Some |/nonexistent-calcit-std-dir-xyz
                  bad-utf8 $ run-process! ([] |sh |-c "|printf '\\377'") default-process-options
                  sig-res $ run-process! ([] |sh |-c "|kill -TERM $$") default-process-options
                assert= true $ match missing-bin
                  (:err err)
                    match err
                      (:spawn-failed _) true
                      _ false
                  (:ok _) false
                assert= true $ match empty-cmd
                  (:err err)
                    match err
                      (:spawn-failed _) true
                      _ false
                  (:ok _) false
                assert= true $ match bad-cwd
                  (:err err)
                    match err
                      (:spawn-failed _) true
                      _ false
                  (:ok _) false
                assert= true $ match bad-utf8
                  (:err err)
                    match err
                      (:invalid-utf8 _) true
                      _ false
                  (:ok _) false
                assert=
                  Result :ok $ ProcessResult :exit-code None :signal (Some |SIGTERM) :success? false :stdout | :stderr | :timed-out? false
                  , sig-res
              :tags $ #{} :unit
            %{} 'TestEntry (:name |stdin-failed-on-closed-pipe)
              :code $ quote $ let
                  big-in $ .repeat |x 300000
                  res $ run-process! ([] |sh |-c "|exec 0<&-")
                    ProcessOptions :cwd None :env ({}) :stdin (Some big-in) :timeout-ms $ Some 2000
                assert= true $ match res
                  (:err err)
                    match err
                      (:stdin-failed _) true
                      _ false
                  (:ok _) false
              :tags $ #{} :unit
            %{} 'TestEntry (:name |host-cwd-and-env-map-context)
              :code $ quote $ let
                  host-dir $ cwd
                  host-env $ env-map
                  merged-env $ assoc host-env |CALCIT_STD_SCRIPT_CTX |ctx-078
                  opts $ struct-with default-process-options
                    :cwd $ Some host-dir
                    :env merged-env
                    :timeout-ms $ Some 2000
                  res $ run-process! ([] |sh |-c "|printf '%s' \"$CALCIT_STD_SCRIPT_CTX\"") opts
                assert= true $ > (count host-dir) 0
                assert=
                  Result :ok $ ProcessResult :exit-code (Some 0) :signal None :success? true :stdout |ctx-078 :stderr | :timed-out? false
                  , res
              :tags $ #{} :unit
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
        'stream-process! $ %{} 'CodeEntry
          :doc "|Start a subprocess asynchronously with ProcessOptions, delivering line-framed ProcessStreamEvent (:stdout, :stderr) and a single terminal :exit or :error event to callback. Returns Result<ProcessStreamTask, ProcessError>."
          :code $ quote $ defn stream-process! (command options f)
            let
                has-cwd? $ .some? $ :cwd options
                cwd-val $ .unwrap-or (:cwd options) |
                has-stdin? $ .some? $ :stdin options
                stdin-val $ .unwrap-or (:stdin options) |
                has-timeout? $ .some? $ :timeout-ms options
                timeout-val $ .unwrap-or (:timeout-ms options) 0
                raw-prep $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |prepare_stream_process command has-cwd? cwd-val (:env options) has-stdin? stdin-val has-timeout? timeout-val
              match (try-decode-map-as raw-prep RawStreamPrepareWire)
                (:ok prep)
                  if (:ok? prep)
                    match (:stream-id prep)
                      (:some stream-id)
                        let
                            attach-res $ &try-call-dylib-edn-fn (get-dylib-path |/dylibs/libcalcit_std) |stream_process stream-id $ fn (raw-event)
                              match (try-decode-map-as raw-event RawStreamEventWire)
                                (:ok wire)
                                  f $ decode-stream-event-wire wire
                                (:err msg)
                                  f $ ProcessStreamEvent :error $ ProcessError :spawn-failed (str "|FFI stream event decode failed: " msg)
                          match attach-res
                            (:ok _cap)
                              Result :ok $ ProcessStreamTask :cancel-fn $ fn (reason)
                                fn-type $ Fn String (-> Unit) (:features :io :js-ffi :state)
                                decode-unit $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |cancel_stream_process stream-id reason
                            (:err msg)
                              do
                                decode-unit $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |cancel_stream_process stream-id |attach-failed
                                Result :err $ ProcessError :spawn-failed msg
                      (:none)
                        raise "|FFI result decode failed: prepare_stream_process missing stream-id"
                    Result :err $ decode-wire-error (:error-kind prep) (:error-message prep) (:error-timeout-ms prep)
                (:err message)
                  raise $ str "|FFI result decode failed: " message
          :examples $ [] $ quote
            let
                res $ calcit.std.process/stream-process! ([] |echo |stream-ok) calcit.std.process/default-process-options $ fn (event) (println event)
              assert= true $ .ok? res
          :schema $ quote $ Fn (List String) ProcessOptions
            Fn ProcessStreamEvent (-> Unit) (:features :io :js-ffi :state)
            -> $ Result ProcessStreamTask ProcessError
            :features :io :js-ffi :state
          :tests $ [] $ %{} 'TestEntry (:name |synchronous-spawn-failure-returns-err)
            :code $ quote $ let
                noop-cb $ fn (_event)
                  fn-type $ Fn ProcessStreamEvent (-> Unit) (:features :io :js-ffi :state)
                  , &unit
                missing-res $ stream-process! ([] |/nonexistent-calcit-std-bin-xyz) default-process-options noop-cb
                empty-res $ stream-process! ([]) default-process-options noop-cb
              assert= true $ match missing-res
                (:err err)
                  match err
                    (:spawn-failed _) true
                    _ false
                (:ok _) false
              assert= true $ match empty-res
                (:err err)
                  match err
                    (:spawn-failed _) true
                    _ false
                (:ok _) false
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.process $ :require
          calcit.std.$meta :refer $ calcit-dirname
          calcit.std.util :refer $ get-dylib-path decode-unit decode-string-list
    'calcit.std.process.js $ %{} 'FileEntry
      :defs $ {}
        'JsArgsBox $ %{} 'CodeEntry
          :doc "|Internal descriptor converting List<String> to a native JS Array via to-js-dict."
          :code $ quote $ defstruct JsArgsBox
            :args $ List String
          :schema $ quote StructDef
          :tags $ #{} :internal
        'JsArgsCarrier $ %{} 'CodeEntry
          :doc "|Internal host view extracting a native JS Array JsObject from JsArgsBox."
          :code $ quote $ deftrait JsArgsCarrier (:args JsObject)
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
          :tags $ #{} :internal
        'JsEmptyDict $ %{} 'CodeEntry
          :doc "|Internal empty struct descriptor producing a plain {} JS object via to-js-dict."
          :code $ quote $ defstruct JsEmptyDict
          :schema $ quote StructDef
          :tags $ #{} :internal
        'JsObjectStaticHost $ %{} 'CodeEntry (:doc "|Internal host interface for Object.assign.")
          :code $ quote $ deftrait JsObjectStaticHost
            .assign $ Fn JsObjectStaticHost JsObject JsObject $ -> JsObject
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
          :tags $ #{} :internal
        'JsReflectHost $ %{} 'CodeEntry
          :doc "|Internal host interface for Reflect.get and Reflect.set."
          :code $ quote $ deftrait JsReflectHost
            .get $ Fn JsReflectHost JsObject String $ -> JsValue
            .set! $ Fn JsReflectHost JsObject String String $ -> Bool
          :ffi $ {} (:backend :js) (:kind :external-object)
            :names $ {} (:get |get) (:set! |set)
          :schema $ quote Trait
          :tags $ #{} :internal
        'JsSpawnStreamOptionsDesc $ %{} 'CodeEntry
          :doc "|Internal descriptor for child_process.spawn options."
          :code $ quote $ defstruct JsSpawnStreamOptionsDesc
            :cwd $ Option String
            :env $ Option JsObject
            :stdio $ List String
            :windows-hide Bool
          :schema $ quote StructDef
          :tags $ #{} :internal
        'JsSpawnSyncOptionsDesc $ %{} 'CodeEntry
          :doc "|Internal descriptor for child_process.spawnSync options."
          :code $ quote $ defstruct JsSpawnSyncOptionsDesc
            :cwd $ Option String
            :env $ Option JsObject
            :input $ Option String
            :stdio $ List String
            :timeout $ Option Number
            :kill-signal $ Option String
            :max-buffer Number
            :windows-hide Bool
          :schema $ quote StructDef
          :tags $ #{} :internal
        'JsTextDecodeOptsDesc $ %{} 'CodeEntry
          :doc "|Internal descriptor for TextDecoder.prototype.decode({ stream })."
          :code $ quote $ defstruct JsTextDecodeOptsDesc (:stream Bool)
          :schema $ quote StructDef
          :tags $ #{} :internal
        'JsTextDecoderHost $ %{} 'CodeEntry
          :doc "|Internal host interface for Web/Node TextDecoder."
          :code $ quote $ deftrait JsTextDecoderHost
            .decode $ Fn JsTextDecoderHost JsValue JsObject $ -> String
            .flush $ Fn JsTextDecoderHost $ -> String
          :ffi $ {} (:backend :js) (:kind :external-object)
            :names $ {} (:decode |decode) (:flush |decode)
          :schema $ quote Trait
          :tags $ #{} :internal
        'JsTextDecoderInitDesc $ %{} 'CodeEntry
          :doc "|Internal descriptor for new TextDecoder('utf-8', { fatal: true })."
          :code $ quote $ defstruct JsTextDecoderInitDesc (:fatal Bool)
          :schema $ quote StructDef
          :tags $ #{} :internal
        'JsTimersGlobalHost $ %{} 'CodeEntry
          :doc "|Internal host interface for globalThis.setTimeout and clearTimeout."
          :code $ quote $ deftrait JsTimersGlobalHost
            .set-timeout $ Fn JsTimersGlobalHost
              Fn (-> Unit) (:features :io :js-ffi :state)
              , Number $ -> JsValue
            .clear-timeout $ Fn JsTimersGlobalHost JsValue $ -> Unit
          :ffi $ {} (:backend :js) (:kind :external-object)
            :names $ {} (:clear-timeout |clearTimeout) (:set-timeout |setTimeout)
          :schema $ quote Trait
          :tags $ #{} :internal
        'NodeChildHandleHost $ %{} 'CodeEntry
          :doc "|Internal host interface for a spawned Node.js ChildProcess."
          :code $ quote $ deftrait NodeChildHandleHost
            .on-error $ Fn NodeChildHandleHost String
              Fn JsValue (-> Unit) (:features :io :js-ffi :state)
              -> JsObject
            .on-close $ Fn NodeChildHandleHost String
              Fn JsValue JsValue (-> Unit) (:features :io :js-ffi :state)
              -> JsObject
            .kill $ Fn NodeChildHandleHost String $ -> Bool
          :ffi $ {} (:backend :js) (:kind :external-object)
            :names $ {} (:on-close |on) (:on-error |on)
          :schema $ quote Trait
          :tags $ #{} :internal
        'NodeChildProcessHost $ %{} 'CodeEntry (:doc "|Internal host interface for node:child_process.")
          :code $ quote $ deftrait NodeChildProcessHost
            .spawn-sync $ Fn NodeChildProcessHost String JsObject JsObject $ -> JsValue
            .spawn $ Fn NodeChildProcessHost String JsObject JsObject $ -> JsValue
          :ffi $ {} (:backend :js) (:kind :external-object)
            :names $ {} (:spawn |spawn) (:spawn-sync |spawnSync)
          :schema $ quote Trait
          :tags $ #{} :internal
        'NodeEventEmitterHost $ %{} 'CodeEntry
          :doc "|Internal host interface for Node.js Readable stream event attachment."
          :code $ quote $ deftrait NodeEventEmitterHost
            .on $ Fn NodeEventEmitterHost String
              Fn JsValue (-> Unit) (:features :io :js-ffi :state)
              -> JsObject
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
          :tags $ #{} :internal
        'NodeHostBundle $ %{} 'CodeEntry
          :doc "|Internal resolved Node.js process + child_process host bundle."
          :code $ quote $ defstruct NodeHostBundle (:child-process NodeChildProcessHost) (:base-env JsObject)
          :schema $ quote StructDef
          :tags $ #{} :internal
        'NodeProcessHost $ %{} 'CodeEntry
          :doc "|Internal host interface for globalThis.process with getBuiltinModule."
          :code $ quote $ deftrait NodeProcessHost (:env JsObject)
            .get-builtin-module $ Fn NodeProcessHost String $ -> JsValue
          :ffi $ {} (:backend :js) (:kind :external-object)
            :names $ {} $ :get-builtin-module |getBuiltinModule
          :schema $ quote Trait
          :tags $ #{} :internal
        'NodeSignalProcessHost $ %{} 'CodeEntry
          :doc "|Internal host interface for Node.js globalThis.process SIGINT listener lifecycle."
          :code $ quote $ deftrait NodeSignalProcessHost
            .get-builtin-module $ Fn NodeSignalProcessHost String $ -> JsValue
            .on $ Fn NodeSignalProcessHost String
              Fn (-> Unit) (:features :io :js-ffi :state)
              -> JsObject
            .remove-listener $ Fn NodeSignalProcessHost String
              Fn (-> Unit) (:features :io :js-ffi :state)
              -> JsObject
            .listener-count $ Fn NodeSignalProcessHost String $ -> Number
            .emit $ Fn NodeSignalProcessHost String $ -> Bool
          :ffi $ {} (:backend :js) (:kind :external-object)
            :names $ {} (:get-builtin-module |getBuiltinModule) (:listener-count |listenerCount) (:remove-listener |removeListener)
          :schema $ quote Trait
          :tags $ #{} :internal
        'NodeWritableStdinHost $ %{} 'CodeEntry
          :doc "|Internal host interface for ChildProcess.stdin writable stream."
          :code $ quote $ deftrait NodeWritableStdinHost
            .on $ Fn NodeWritableStdinHost String
              Fn JsValue (-> Unit) (:features :io :js-ffi :state)
              -> JsObject
            .end $ Fn NodeWritableStdinHost String $ -> Unit
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
          :tags $ #{} :internal
        'build-js-args-array $ %{} 'CodeEntry
          :doc "|Internal helper converting List<String> to a native JS Array JsObject."
          :code $ quote $ defn build-js-args-array (xs)
            let
                boxed $ to-js-dict $ JsArgsBox :args xs
                carrier $ js-cast boxed JsArgsCarrier
              carrier :args
          :schema $ quote $ Fn (List String) (-> JsObject) (:features :js-ffi)
          :tags $ #{} :internal
        'build-merged-env $ %{} 'CodeEntry
          :doc "|Internal helper overlaying ProcessOptions :env entries onto Node process.env when non-empty."
          :code $ quote $ defn build-merged-env (base-env env-overrides)
            if (.empty? env-overrides) None $ let
                obj-static $ js-cast js/Object JsObjectStaticHost
                reflect $ js-cast js/Reflect JsReflectHost
                target $ .assign obj-static
                  to-js-dict $ JsEmptyDict
                  , base-env
                pairs $ .to-list env-overrides
              foldl pairs &unit $ fn (_acc pair)
                fn-type $ Fn Unit (Tuple String String) (-> Unit) (:features :js-ffi)
                let[] (k v) pair $ let
                    _ $ .set! reflect target k v
                  , &unit
              Some target
          :schema $ quote $ Fn JsObject (Map String String)
            -> $ Option JsObject
            :features :js-ffi
          :tags $ #{} :internal
        'decode-js-output-buffer $ %{} 'CodeEntry
          :doc "|Internal helper strictly decoding a Node Buffer JsValue as UTF-8, returning ProcessError :invalid-utf8 on invalid byte sequences."
          :code $ quote $ defn decode-js-output-buffer (raw label)
            if (js-value:nullish? raw) (Result :ok |)
              match (js-value:as-buffer raw)
                (:some buf)
                  match (.to-utf8 buf)
                    (:ok text) (Result :ok text)
                    (:err msg)
                      Result :err $ ProcessError :invalid-utf8 $ str "|command " label "| is not UTF-8: " msg
                (:none)
                  match (js-value:as-string raw)
                    (:some text) (Result :ok text)
                    (:none)
                      Result :err $ ProcessError :spawn-failed $ str "|unexpected non-Buffer " label "| payload from Node spawnSync"
          :schema $ quote $ Fn JsValue String
            -> $ Result String ProcessError
            :features :js-ffi
          :tags $ #{} :internal
        'default-process-options $ %{} 'CodeEntry
          :doc "|Re-exported default ProcessOptions for JS callers."
          :code $ quote $ def default-process-options proc/default-process-options
          :schema $ quote ProcessOptions
        'drain-complete-lines! $ %{} 'CodeEntry
          :doc "|Internal helper emitting all newline-terminated lines from pending buffer and returning the remaining partial line."
          :code $ quote $ defn drain-complete-lines! (pending is-stderr? emit-fn)
            match (.split-once pending "|\n")
              (:some pair)
                let[] (head tail) pair $ let
                    line $ str head "|\n"
                    ev $ if is-stderr? (ProcessStreamEvent :stderr line) (ProcessStreamEvent :stdout line)
                  emit-fn ev
                  recur tail is-stderr? emit-fn
              (:none) pending
          :schema $ quote $ Fn String Bool
            Fn ProcessStreamEvent (-> Unit) (:features :io :js-ffi :state)
            -> String
            :features :io :js-ffi :state
          :tags $ #{} :internal
        'finite-positive-timeout? $ %{} 'CodeEntry
          :doc "|Internal helper checking that a timeout-ms Number is finite and strictly positive."
          :code $ quote $ defn finite-positive-timeout? (ms)
            and (> ms 0)
              < (- ms ms) 1
          :schema $ quote $ Fn Number (-> Bool)
          :tags $ #{} :internal
        'format-process-error $ %{} 'CodeEntry
          :doc "|Re-exported human-readable formatter for ProcessError."
          :code $ quote $ defn format-process-error (err) (proc/format-process-error err)
          :schema $ quote $ Fn ProcessError (-> String)
        'on-ctrl-c! $ %{} 'CodeEntry
          :doc "|Register a zero-argument Ctrl+C (SIGINT) callback on Node.js globalThis.process, returning Result<ProcessStreamTask, ProcessError> whose .cancel! / .cancel-with! idempotently removes the SIGINT listener. Returns Result :err (ProcessError :unsupported-backend ...) in Browser and non-Node JS runtimes."
          :code $ quote $ defn on-ctrl-c! (f)
            on-ctrl-c-with-global! (js-value:from js/globalThis) f
          :examples $ [] $ quote
            match
              calcit.std.process.js/on-ctrl-c! $ fn () $ println "|Shutting down..."
              (:ok task) (.cancel-with! task |example-complete)
              (:err err)
                eprintln $ calcit.std.process.js/format-process-error err
          :schema $ quote $ Fn
            Fn (-> Unit) (:features :io :js-ffi :state)
            -> $ Result ProcessStreamTask ProcessError
            :features :io :js-ffi :state
          :tests $ []
            %{} 'TestEntry (:name |browser-returns-unsupported-backend)
              :code $ quote $ let
                  check-browser! $ fn ()
                    fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                    let
                        fake-browser $ js-value:from $ to-js-dict (JsEmptyDict)
                        noop $ fn ()
                          fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                          , &unit
                        res $ on-ctrl-c-with-global! fake-browser noop
                      assert= true $ match res
                        (:err err)
                          match err
                            (:unsupported-backend _) true
                            _ false
                        (:ok _) false
                    , &unit
                check-browser!
              :tags $ #{} :js-process :unit
            %{} 'TestEntry (:name |registers-sigint-and-cancels-idempotently)
              :code $ quote $ let
                  check-sigint! $ fn ()
                    fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                    match
                      resolve-node-signal-host-from $ js-value:from js/globalThis
                      (:none)
                        raise "|expected Node.js process signal host in js-process test"
                      (:some sig-proc)
                        let
                            before $ .listener-count sig-proc |SIGINT
                            *seen1 $ ref 0
                            *seen2 $ ref 0
                            res1 $ on-ctrl-c! $ fn ()
                              fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                              swap! *seen1 $ fn (n) (+ n 1)
                              , &unit
                            res2 $ on-ctrl-c! $ fn ()
                              fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                              swap! *seen2 $ fn (n) (+ n 1)
                              , &unit
                          match res1
                            (:err err)
                              raise $ format-process-error err
                            (:ok task1)
                              match res2
                                (:err err)
                                  raise $ format-process-error err
                                (:ok task2)
                                  do
                                    assert= (+ before 2) (.listener-count sig-proc |SIGINT)
                                    let
                                        _ $ .emit sig-proc |SIGINT
                                      , &unit
                                    assert= 1 @*seen1
                                    assert= 1 @*seen2
                                    .cancel-with! task1 |first-cancel
                                    .cancel! task1
                                    assert= (+ before 1) (.listener-count sig-proc |SIGINT)
                                    let
                                        _ $ .emit sig-proc |SIGINT
                                      , &unit
                                    assert= 1 @*seen1
                                    assert= 2 @*seen2
                                    .cancel! task2
                                    .cancel-with! task2 |second-cancel
                                    assert= before $ .listener-count sig-proc |SIGINT
                    , &unit
                check-sigint!
              :tags $ #{} :js-process :unit
        'on-ctrl-c-with-global! $ %{} 'CodeEntry
          :doc "|Internal testable entrypoint registering a SIGINT listener against a provided globalThis candidate."
          :code $ quote $ defn on-ctrl-c-with-global! (raw-global f)
            match (resolve-node-signal-host-from raw-global)
              (:none)
                Result :err $ ProcessError :unsupported-backend "|Ctrl+C signal subscription requires Native or Node.js process"
              (:some sig-proc)
                let
                    cancelled-ref $ ref false
                    listener $ fn ()
                      fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                      if (deref cancelled-ref) &unit $ f
                  match
                    try-js $ .on sig-proc |SIGINT listener
                    (:err msg)
                      Result :err $ ProcessError :unsupported-backend msg
                    (:ok _)
                      Result :ok $ ProcessStreamTask :cancel-fn $ fn (_reason)
                        fn-type $ Fn String (-> Unit) (:features :io :js-ffi :state)
                        if (deref cancelled-ref) &unit $ do (reset! cancelled-ref true)
                          let
                              _ $ try-js $ .remove-listener sig-proc |SIGINT listener
                            , &unit
          :schema $ quote $ Fn JsValue
            Fn (-> Unit) (:features :io :js-ffi :state)
            -> $ Result ProcessStreamTask ProcessError
            :features :io :js-ffi :state
          :tags $ #{} :internal
        'resolve-node-host-from $ %{} 'CodeEntry
          :doc "|Internal non-throwing detector resolving node:child_process from a candidate globalThis JsValue. Returns None in Browser, WebWorker, and non-Node JS runtimes without faking process capabilities."
          :code $ quote $ defn resolve-node-host-from (raw-global)
            match (js-value:as-object raw-global)
              (:none) None
              (:some global-obj)
                let
                    reflect $ js-cast js/Reflect JsReflectHost
                    proc-res $ try-js $ .get reflect global-obj |process
                  match proc-res
                    (:err _) None
                    (:ok raw-proc)
                      match (js-value:as-object raw-proc)
                        (:none) None
                        (:some proc-obj)
                          match (try-js-cast proc-obj NodeProcessHost)
                            (:none) None
                            (:some node-proc)
                              match
                                try-js $ .get-builtin-module node-proc |node:child_process
                                (:err _) None
                                (:ok raw-cp)
                                  match (js-value:as-object raw-cp)
                                    (:none) None
                                    (:some cp-obj)
                                      match (try-js-cast cp-obj NodeChildProcessHost)
                                        (:none) None
                                        (:some cp-host)
                                          Some $ NodeHostBundle :child-process cp-host :base-env $ node-proc :env
          :schema $ quote $ Fn JsValue
            -> $ Option NodeHostBundle
            :features :js-ffi
          :tags $ #{} :internal
        'resolve-node-signal-host-from $ %{} 'CodeEntry
          :doc "|Internal non-throwing detector resolving Node.js signal-capable globalThis.process. Returns None in Browser, WebWorker, and non-Node JS runtimes."
          :code $ quote $ defn resolve-node-signal-host-from (raw-global)
            match (js-value:as-object raw-global)
              (:none) None
              (:some global-obj)
                let
                    reflect $ js-cast js/Reflect JsReflectHost
                    proc-res $ try-js $ .get reflect global-obj |process
                  match proc-res
                    (:err _) None
                    (:ok raw-proc)
                      match (js-value:as-object raw-proc)
                        (:none) None
                        (:some proc-obj) (try-js-cast proc-obj NodeSignalProcessHost)
          :schema $ quote $ Fn JsValue
            -> $ Option NodeSignalProcessHost
            :features :js-ffi
          :tags $ #{} :internal
        'run-process! $ %{} 'CodeEntry
          :doc "|Execute a subprocess synchronously on Node.js with ProcessOptions, returning Result<ProcessResult, ProcessError>. In Browser or non-Node JS runtimes, returns Result :err (ProcessError :unsupported-backend ...) cleanly without throwing."
          :code $ quote $ defn run-process! (command options)
            run-process-with-global! (js-value:from js/globalThis) command options
          :examples $ [] $ quote
            calcit.std.process.js/run-process! ([] |echo |hello) calcit.std.process.js/default-process-options
          :schema $ quote $ Fn (List String) ProcessOptions
            -> $ Result ProcessResult ProcessError
            :features :js-ffi
          :tests $ []
            %{} 'TestEntry (:name |browser-returns-unsupported-backend)
              :code $ quote $ let
                  run-check! $ fn ()
                    fn-type $ Fn (-> Unit) (:features :js-ffi)
                    let
                        fake-browser-global $ js-value:from $ to-js-dict (JsEmptyDict)
                        res $ run-process-with-global! fake-browser-global ([] |echo |hello) default-process-options
                      assert= true $ match res
                        (:err err)
                          match err
                            (:unsupported-backend _) true
                            _ false
                        (:ok _) false
                    , &unit
                run-check!
              :tags $ #{} :js-process :unit
            %{} 'TestEntry (:name |zero-and-nonzero-exit-with-streams)
              :code $ quote $ let
                  ok-res $ run-process! ([] |echo |hello) default-process-options
                  nz-res $ run-process! ([] |sh |-c "|printf 'out-js'; printf 'err-js' >&2; exit 7") default-process-options
                assert=
                  Result :ok $ ProcessResult :exit-code (Some 0) :signal None :success? true :stdout "|hello\n" :stderr | :timed-out? false
                  , ok-res
                assert=
                  Result :ok $ ProcessResult :exit-code (Some 7) :signal None :success? false :stdout |out-js :stderr |err-js :timed-out? false
                  , nz-res
              :tags $ #{} :js-process :unit
            %{} 'TestEntry (:name |cwd-env-and-stdin)
              :code $ quote $ let
                  env-overrides $ {} $ |CALCIT_STD_JS_PROC_ENV |js-env-ok
                  opts $ ProcessOptions :cwd (Some |/tmp) :env env-overrides :stdin (Some |js-stdin) :timeout-ms $ Some 2000
                  res $ run-process!
                    [] |sh |-c "|cat && printf ':%s:%s' \"$CALCIT_STD_JS_PROC_ENV\" \"$(pwd)\""
                    , opts
                assert= true $ match res
                  (:ok out)
                    and
                      = (Some 0) (:exit-code out)
                      and (:success? out)
                        and
                          .starts-with? (:stdout out) |js-stdin:js-env-ok:
                          .ends-with? (:stdout out) |/tmp
                  (:err _) false
              :tags $ #{} :js-process :unit
            %{} 'TestEntry (:name |timeout-spawn-failed-invalid-utf8-and-signal)
              :code $ quote $ let
                  timeout-res $ run-process! ([] |sh |-c "|exec sleep 3")
                    struct-with default-process-options $ :timeout-ms $ Some 50
                  missing-res $ run-process! ([] |/nonexistent-calcit-js-bin-xyz) default-process-options
                  empty-res $ run-process! ([]) default-process-options
                  bad-cwd-res $ run-process! ([] |echo |hi)
                    struct-with default-process-options $ :cwd $ Some |/nonexistent-calcit-js-dir-xyz
                  bad-utf8-res $ run-process! ([] |sh |-c "|printf '\\377'") default-process-options
                  sig-res $ run-process! ([] |sh |-c "|kill -TERM $$") default-process-options
                assert=
                  Result :err $ ProcessError :timeout 50
                  , timeout-res
                assert= true $ match missing-res
                  (:err err)
                    match err
                      (:spawn-failed _) true
                      _ false
                  (:ok _) false
                assert= true $ match empty-res
                  (:err err)
                    match err
                      (:spawn-failed _) true
                      _ false
                  (:ok _) false
                assert= true $ match bad-cwd-res
                  (:err err)
                    match err
                      (:spawn-failed _) true
                      _ false
                  (:ok _) false
                assert= true $ match bad-utf8-res
                  (:err err)
                    match err
                      (:invalid-utf8 _) true
                      _ false
                  (:ok _) false
                assert=
                  Result :ok $ ProcessResult :exit-code None :signal (Some |SIGTERM) :success? false :stdout | :stderr | :timed-out? false
                  , sig-res
              :tags $ #{} :js-process :unit
            %{} 'TestEntry (:name |stdin-failed-on-closed-pipe)
              :code $ quote $ let
                  big-in $ .repeat |x 300000
                  res $ run-process! ([] |sh |-c "|exec 0<&-")
                    ProcessOptions :cwd None :env ({}) :stdin (Some big-in) :timeout-ms $ Some 2000
                assert= true $ match res
                  (:err err)
                    match err
                      (:stdin-failed _) true
                      _ false
                  (:ok _) false
              :tags $ #{} :js-process :unit
        'run-process-with-global! $ %{} 'CodeEntry
          :doc "|Internal testable entrypoint executing run-process! against a provided globalThis candidate."
          :code $ quote $ defn run-process-with-global! (raw-global command options)
            match (resolve-node-host-from raw-global)
              (:none)
                Result :err $ ProcessError :unsupported-backend "|process execution requires Native or Node.js child_process"
              (:some bundle)
                match
                  validate-command-and-timeout command $ :timeout-ms options
                  (:err err) (Result :err err)
                  (:ok pair)
                    let[] (program extra-args) pair $ let
                        cp $ :child-process bundle
                        js-args $ build-js-args-array extra-args
                        merged-env $ build-merged-env (:base-env bundle) (:env options)
                        stdio $ if
                          .some? $ :stdin options
                          [] |pipe |pipe |pipe
                          [] |ignore |pipe |pipe
                        kill-sig $ if
                          .some? $ :timeout-ms options
                          Some |SIGKILL
                          , None
                        opts-desc $ JsSpawnSyncOptionsDesc :cwd (:cwd options) :env merged-env :input (:stdin options) :stdio stdio :timeout (:timeout-ms options) :kill-signal kill-sig :max-buffer 67108864 :windows-hide true
                        js-opts $ to-js-dict opts-desc
                      match
                        try-js $ .spawn-sync cp program js-args js-opts
                        (:err msg)
                          Result :err $ ProcessError :spawn-failed msg
                        (:ok raw-res)
                          match (js-value:as-object raw-res)
                            (:none)
                              Result :err $ ProcessError :spawn-failed "|Node spawnSync returned non-object payload"
                            (:some res-obj)
                              let
                                  reflect $ js-cast js/Reflect JsReflectHost
                                  raw-err $ .get reflect res-obj |error
                                if
                                  not $ js-value:nullish? raw-err
                                  match (js-value:as-object raw-err)
                                    (:none)
                                      Result :err $ ProcessError :spawn-failed "|Node spawnSync failed with unknown error"
                                    (:some err-obj)
                                      let
                                          code $ .unwrap-or
                                            js-value:as-string $ .get reflect err-obj |code
                                            , |
                                          msg $ .unwrap-or
                                            js-value:as-string $ .get reflect err-obj |message
                                            , "|process execution failed"
                                        cond
                                            = code |ETIMEDOUT
                                            Result :err $ ProcessError :timeout $ .unwrap-or (:timeout-ms options) 0
                                          (= code |EPIPE)
                                            Result :err $ ProcessError :stdin-failed msg
                                          true $ Result :err $ ProcessError :spawn-failed msg
                                  match
                                    decode-js-output-buffer (.get reflect res-obj |stdout) |stdout
                                    (:err err) (Result :err err)
                                    (:ok stdout-text)
                                      match
                                        decode-js-output-buffer (.get reflect res-obj |stderr) |stderr
                                        (:err err) (Result :err err)
                                        (:ok stderr-text)
                                          let
                                              exit-code $ js-value:as-number $ .get reflect res-obj |status
                                              signal $ js-value:as-string $ .get reflect res-obj |signal
                                              success? $ and
                                                = exit-code $ Some 0
                                                .none? signal
                                            Result :ok $ ProcessResult :exit-code exit-code :signal signal :success? success? :stdout stdout-text :stderr stderr-text :timed-out? false
          :schema $ quote $ Fn JsValue (List String) ProcessOptions
            -> $ Result ProcessResult ProcessError
            :features :js-ffi
          :tags $ #{} :internal
        'stream-process! $ %{} 'CodeEntry
          :doc "|Start a subprocess asynchronously on Node.js with ProcessOptions, delivering line-framed ProcessStreamEvent (:stdout, :stderr) and a single terminal :exit or :error event to callback. Returns Result :err (ProcessError :unsupported-backend ...) in Browser environments."
          :code $ quote $ defn stream-process! (command options f)
            stream-process-with-global! (js-value:from js/globalThis) command options f
          :examples $ [] $ quote
            calcit.std.process.js/stream-process! ([] |echo |hello) calcit.std.process.js/default-process-options $ fn (event) (println event)
          :schema $ quote $ Fn (List String) ProcessOptions
            Fn ProcessStreamEvent (-> Unit) (:features :io :js-ffi :state)
            -> $ Result ProcessStreamTask ProcessError
            :features :io :js-ffi :state
          :tests $ [] $ %{} 'TestEntry
            :name |browser-and-spawn-failures-return-structured-err
            :code $ quote $ let
                check-stream! $ fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  let
                      noop-cb $ fn (_ev)
                        fn-type $ Fn ProcessStreamEvent (-> Unit) (:features :io :js-ffi :state)
                        , &unit
                      fake-browser $ js-value:from $ to-js-dict (JsEmptyDict)
                      browser-res $ stream-process-with-global! fake-browser ([] |echo |hi) default-process-options noop-cb
                      missing-res $ stream-process! ([] |/nonexistent-calcit-js-stream-bin-xyz) default-process-options noop-cb
                      empty-res $ stream-process! ([]) default-process-options noop-cb
                    assert= true $ match browser-res
                      (:err err)
                        match err
                          (:unsupported-backend _) true
                          _ false
                      (:ok _) false
                    assert= true $ match missing-res
                      (:err err)
                        match err
                          (:spawn-failed _) true
                          _ false
                      (:ok _) false
                    assert= true $ match empty-res
                      (:err err)
                        match err
                          (:spawn-failed _) true
                          _ false
                      (:ok _) false
                  , &unit
              check-stream!
            :tags $ #{} :js-process :unit
        'stream-process-with-global! $ %{} 'CodeEntry
          :doc "|Internal testable entrypoint executing stream-process! against a provided globalThis candidate."
          :code $ quote $ defn stream-process-with-global! (raw-global command options f)
            match (resolve-node-host-from raw-global)
              (:none)
                Result :err $ ProcessError :unsupported-backend "|process streaming requires Native or Node.js child_process"
              (:some bundle)
                match
                  validate-command-and-timeout command $ :timeout-ms options
                  (:err err) (Result :err err)
                  (:ok pair)
                    let[] (program extra-args) pair $ let
                        cp $ :child-process bundle
                        reflect $ js-cast js/Reflect JsReflectHost
                        js-args $ build-js-args-array extra-args
                        merged-env $ build-merged-env (:base-env bundle) (:env options)
                        stdio $ if
                          .some? $ :stdin options
                          [] |pipe |pipe |pipe
                          [] |ignore |pipe |pipe
                        opts-desc $ JsSpawnStreamOptionsDesc :cwd (:cwd options) :env merged-env :stdio stdio :windows-hide true
                        js-opts $ to-js-dict opts-desc
                      match
                        try-js $ .spawn cp program js-args js-opts
                        (:err msg)
                          Result :err $ ProcessError :spawn-failed msg
                        (:ok raw-child)
                          match (js-value:as-object raw-child)
                            (:none)
                              Result :err $ ProcessError :spawn-failed "|Node spawn returned non-object payload"
                            (:some child-obj)
                              match (try-js-cast child-obj NodeChildHandleHost)
                                (:none)
                                  Result :err $ ProcessError :spawn-failed "|Node spawn handle missing expected ChildProcess methods"
                                (:some child)
                                  match
                                    js-value:as-number $ .get reflect child-obj |pid
                                    (:none)
                                      do
                                        let
                                            _ $ .on-error child |error $ fn (_err)
                                              fn-type $ Fn JsValue (-> Unit) (:features :io :js-ffi :state)
                                              , &unit
                                          , &unit
                                        Result :err $ ProcessError :spawn-failed $ str "|failed to spawn `" program "|`"
                                    (:some _pid)
                                      let
                                          finished-ref $ ref false
                                          timer-ref $ ref $ assert-type None (Option JsValue)
                                          timers-opt $ try-js-cast js/globalThis JsTimersGlobalHost
                                          clear-timer! $ fn ()
                                            fn-type $ Fn (-> Unit) (:features :js-ffi :state)
                                            match (deref timer-ref)
                                              (:some handle)
                                                do (reset! timer-ref None)
                                                  match timers-opt
                                                    (:some timers) (.clear-timeout timers handle)
                                                    (:none) &unit
                                              (:none) &unit
                                          finish-with! $ fn (terminal-ev)
                                            fn-type $ Fn ProcessStreamEvent (-> Unit) (:features :io :js-ffi :state)
                                            if (deref finished-ref) &unit $ do (reset! finished-ref true) (clear-timer!) (f terminal-ev)
                                          fatal-init $ to-js-dict $ JsTextDecoderInitDesc :fatal true
                                          stream-decode-opts $ to-js-dict $ JsTextDecodeOptsDesc :stream true
                                          out-decoder $ js-cast (calcit.js/new js/TextDecoder |utf-8 fatal-init) JsTextDecoderHost
                                          err-decoder $ js-cast (calcit.js/new js/TextDecoder |utf-8 fatal-init) JsTextDecoderHost
                                          out-buf-ref $ ref |
                                          err-buf-ref $ ref |
                                        match
                                          js-value:as-object $ .get reflect child-obj |stdout
                                          (:some out-obj)
                                            match (try-js-cast out-obj NodeEventEmitterHost)
                                              (:some out-stream)
                                                let
                                                    _ $ .on out-stream |data $ fn (chunk)
                                                      fn-type $ Fn JsValue (-> Unit) (:features :io :js-ffi :state)
                                                      if (deref finished-ref) &unit $ match
                                                        try-js $ .decode out-decoder chunk stream-decode-opts
                                                        (:ok decoded)
                                                          let
                                                              combined $ str (deref out-buf-ref) decoded
                                                              rest-line $ drain-complete-lines! combined false f
                                                            reset! out-buf-ref rest-line
                                                            , &unit
                                                        (:err msg)
                                                          do
                                                            let
                                                                _ $ .kill child |SIGKILL
                                                              , &unit
                                                            finish-with! $ ProcessStreamEvent :error $ ProcessError :invalid-utf8 (str "|command stdout is not UTF-8: " msg)
                                                  , &unit
                                              (:none) &unit
                                          (:none) &unit
                                        match
                                          js-value:as-object $ .get reflect child-obj |stderr
                                          (:some err-obj)
                                            match (try-js-cast err-obj NodeEventEmitterHost)
                                              (:some err-stream)
                                                let
                                                    _ $ .on err-stream |data $ fn (chunk)
                                                      fn-type $ Fn JsValue (-> Unit) (:features :io :js-ffi :state)
                                                      if (deref finished-ref) &unit $ match
                                                        try-js $ .decode err-decoder chunk stream-decode-opts
                                                        (:ok decoded)
                                                          let
                                                              combined $ str (deref err-buf-ref) decoded
                                                              rest-line $ drain-complete-lines! combined true f
                                                            reset! err-buf-ref rest-line
                                                            , &unit
                                                        (:err msg)
                                                          do
                                                            let
                                                                _ $ .kill child |SIGKILL
                                                              , &unit
                                                            finish-with! $ ProcessStreamEvent :error $ ProcessError :invalid-utf8 (str "|command stderr is not UTF-8: " msg)
                                                  , &unit
                                              (:none) &unit
                                          (:none) &unit
                                        match (:stdin options)
                                          (:some input-text)
                                            match
                                              js-value:as-object $ .get reflect child-obj |stdin
                                              (:some in-obj)
                                                match (try-js-cast in-obj NodeWritableStdinHost)
                                                  (:some in-stream)
                                                    do
                                                      let
                                                          _ $ .on in-stream |error $ fn (raw-in-err)
                                                            fn-type $ Fn JsValue (-> Unit) (:features :io :js-ffi :state)
                                                            if (deref finished-ref) &unit $ let
                                                                msg $ match (js-value:as-object raw-in-err)
                                                                  (:some eo)
                                                                    .unwrap-or
                                                                      js-value:as-string $ .get reflect eo |message
                                                                      , "|stdin write failed"
                                                                  (:none) "|stdin write failed"
                                                              let
                                                                  _ $ .kill child |SIGKILL
                                                                , &unit
                                                              finish-with! $ ProcessStreamEvent :error $ ProcessError :stdin-failed msg
                                                        , &unit
                                                      let
                                                          _ $ try-js $ .end in-stream input-text
                                                        , &unit
                                                  (:none) &unit
                                              (:none) &unit
                                          (:none) &unit
                                        match (:timeout-ms options)
                                          (:some timeout-ms)
                                            match timers-opt
                                              (:some timers)
                                                let
                                                    handle $ .set-timeout timers
                                                      fn ()
                                                        fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                                                        if (deref finished-ref) &unit $ do
                                                          let
                                                              _ $ .kill child |SIGKILL
                                                            , &unit
                                                          finish-with! $ ProcessStreamEvent :error $ ProcessError :timeout timeout-ms
                                                      , timeout-ms
                                                  reset! timer-ref $ Some handle
                                                  , &unit
                                              (:none) &unit
                                          (:none) &unit
                                        let
                                            _ $ .on-error child |error $ fn (raw-err)
                                              fn-type $ Fn JsValue (-> Unit) (:features :io :js-ffi :state)
                                              let
                                                  msg $ match (js-value:as-object raw-err)
                                                    (:some eo)
                                                      .unwrap-or
                                                        js-value:as-string $ .get reflect eo |message
                                                        , "|stream process error"
                                                    (:none) "|stream process error"
                                                finish-with! $ ProcessStreamEvent :error $ ProcessError :spawn-failed msg
                                            _ $ .on-close child |close $ fn (raw-code raw-signal)
                                              fn-type $ Fn JsValue JsValue (-> Unit) (:features :io :js-ffi :state)
                                              if (deref finished-ref) &unit $ match
                                                try-js $ .flush out-decoder
                                                (:err msg)
                                                  finish-with! $ ProcessStreamEvent :error $ ProcessError :invalid-utf8 (str "|command stdout is not UTF-8: " msg)
                                                (:ok out-tail)
                                                  match
                                                    try-js $ .flush err-decoder
                                                    (:err msg)
                                                      finish-with! $ ProcessStreamEvent :error $ ProcessError :invalid-utf8 (str "|command stderr is not UTF-8: " msg)
                                                    (:ok err-tail)
                                                      let
                                                          final-out $ drain-complete-lines!
                                                            str (deref out-buf-ref) out-tail
                                                            , false f
                                                          final-err $ drain-complete-lines!
                                                            str (deref err-buf-ref) err-tail
                                                            , true f
                                                          _ $ if
                                                            not $ .empty? final-out
                                                            f $ ProcessStreamEvent :stdout final-out
                                                            , &unit
                                                          _ $ if
                                                            not $ .empty? final-err
                                                            f $ ProcessStreamEvent :stderr final-err
                                                            , &unit
                                                          exit-code $ js-value:as-number raw-code
                                                          signal $ js-value:as-string raw-signal
                                                          success? $ and
                                                            = exit-code $ Some 0
                                                            .none? signal
                                                        finish-with! $ ProcessStreamEvent :exit $ ProcessResult :exit-code exit-code :signal signal :success? success? :stdout | :stderr | :timed-out? false
                                          , &unit
                                        Result :ok $ ProcessStreamTask :cancel-fn $ fn (reason)
                                          fn-type $ Fn String (-> Unit) (:features :io :js-ffi :state)
                                          if (deref finished-ref) &unit $ do
                                            let
                                                _ $ .kill child |SIGKILL
                                              , &unit
                                            finish-with! $ ProcessStreamEvent :error $ ProcessError :cancelled reason
          :schema $ quote $ Fn JsValue (List String) ProcessOptions
            Fn ProcessStreamEvent (-> Unit) (:features :io :js-ffi :state)
            -> $ Result ProcessStreamTask ProcessError
            :features :io :js-ffi :state
          :tags $ #{} :internal
        'validate-command-and-timeout $ %{} 'CodeEntry
          :doc "|Internal helper validating non-empty command list and optional positive finite timeout-ms."
          :code $ quote $ defn validate-command-and-timeout (command opt-timeout)
            match (.get command 0)
              (:none)
                Result :err $ ProcessError :spawn-failed "|command list cannot be empty"
              (:some program)
                let
                    extra-args $ .slice command 1 $ Some (.len command)
                  if (.empty? program)
                    Result :err $ ProcessError :spawn-failed "|executable name cannot be empty"
                    match opt-timeout
                      (:none)
                        Result :ok $ [] program extra-args
                      (:some ms)
                        if (finite-positive-timeout? ms)
                          Result :ok $ [] program extra-args
                          Result :err $ ProcessError :spawn-failed $ str "|timeout-ms must be a positive finite number, got " (to-string ms)
          :schema $ quote $ Fn (List String) (Option Number)
            -> $ Result
              Tuple String $ List String
              , ProcessError
          :tags $ #{} :internal
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.process.js $ :require (calcit.std.process :as proc)
          calcit.std.process :refer $ ProcessResult ProcessError ProcessOptions ProcessStreamEvent ProcessStreamTask ProcessStreamControl
    'calcit.std.pure $ %{} 'FileEntry
      :defs $ {}
        'Md5RoundState $ %{} 'CodeEntry (:doc "|Four 32-bit MD5 digest state words")
          :code $ quote $ defstruct Md5RoundState (:a Number) (:b Number) (:c Number) (:d Number)
          :schema $ quote StructDef
        'add32 $ %{} 'CodeEntry
          :doc "|32-bit modular addition keeping signed i32 range"
          :code $ quote $ defn add32 (a b)
            let
                s $ &+ a b
              if (&>= s 2147483648) (&- s 4294967296)
                if (&< s -2147483648) (&+ s 4294967296) s
          :schema $ quote $ Fn Number Number (-> Number)
        'approx-eq? $ %{} 'CodeEntry
          :doc "|Return true when numbers a and b differ by at most eps (|a - b| <= eps). Pure Static Core across Native, JS, and WASM."
          :code $ quote $ defn approx-eq? (a b eps)
            &<=
              abs $ &- a b
              , eps
          :schema $ quote $ Fn Number Number Number (-> Bool)
          :tests $ [] $ %{} 'TestEntry (:name |approx-eq-cases)
            :code $ quote $ do
              assert= true $ calcit.std.pure/approx-eq? (&+ 0.1 0.2) 0.3 0.000000001
              assert= true $ calcit.std.pure/approx-eq? 5 5 0
              assert= true $ calcit.std.pure/approx-eq? 1.0 1.05 0.0500001
              assert= false $ calcit.std.pure/approx-eq? 1.0 1.1 0.05
              assert= true $ calcit.std.pure/approx-eq? -3.14 -3.141 0.01
              assert= false $ calcit.std.pure/approx-eq? 1 1 -0.1
            :tags $ #{} :unit
        'bytes->hex $ %{} 'CodeEntry
          :doc "|Format list of byte integers 0..255 into lowercase hex string"
          :code $ quote $ defn bytes->hex (bs idx total acc)
            if (&>= idx total) acc $ let
                b $ &list:nth bs idx
                hi $ bit-and (bit-shr b 4) 15
                lo $ bit-and b 15
              recur bs (&+ idx 1) total $ &str:concat acc $ &str:concat (hex-nibble hi) (hex-nibble lo)
          :schema $ quote $ Fn (List Number) Number Number String (-> String)
        'clamp $ %{} 'CodeEntry
          :doc "|Clamp number x into the inclusive range [lo, hi]."
          :code $ quote $ defn clamp (x lo hi)
            cond
                &< x lo
                , lo
              (&> x hi) hi
              true x
          :schema $ quote $ Fn Number Number Number (-> Number)
          :tests $ [] $ %{} 'TestEntry (:name |clamp-bounds)
            :code $ quote $ do
              assert= 5 $ calcit.std.pure/clamp 5 0 10
              assert= 0 $ calcit.std.pure/clamp -3 0 10
              assert= 10 $ calcit.std.pure/clamp 15 0 10
              assert= 0 $ calcit.std.pure/clamp 0 0 10
              assert= 10 $ calcit.std.pure/clamp 10 0 10
              assert= -5 $ calcit.std.pure/clamp -5 -10 -2
            :tags $ #{} :unit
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
          :schema $ quote $ Fn Number (-> String)
        'in-range? $ %{} 'CodeEntry
          :doc "|Return true when number x lies within the inclusive range [lo, hi]."
          :code $ quote $ defn in-range? (x lo hi)
            and (&>= x lo) (&<= x hi)
          :schema $ quote $ Fn Number Number Number (-> Bool)
          :tests $ [] $ %{} 'TestEntry (:name |inclusive-range-check)
            :code $ quote $ do
              assert= true $ calcit.std.pure/in-range? 5 0 10
              assert= true $ calcit.std.pure/in-range? 0 0 10
              assert= true $ calcit.std.pure/in-range? 10 0 10
              assert= false $ calcit.std.pure/in-range? -1 0 10
              assert= false $ calcit.std.pure/in-range? 11 0 10
            :tags $ #{} :unit
        'lerp $ %{} 'CodeEntry
          :doc "|Linearly interpolate between a and b by factor t."
          :code $ quote $ defn lerp (a b t)
            &+ a $ &* (&- b a) t
          :schema $ quote $ Fn Number Number Number (-> Number)
          :tests $ [] $ %{} 'TestEntry (:name |linear-interpolation)
            :code $ quote $ do
              assert= 0 $ calcit.std.pure/lerp 0 10 0
              assert= 10 $ calcit.std.pure/lerp 0 10 1
              assert= 5 $ calcit.std.pure/lerp 0 10 0.5
              assert= 12.5 $ calcit.std.pure/lerp 10 20 0.25
              assert= 5 $ calcit.std.pure/lerp 10 0 0.5
            :tags $ #{} :unit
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
          :schema $ quote $ Fn (List Number) Number Md5RoundState (List Number) (List Number) (-> Md5RoundState)
        'md5-k-list $ %{} 'CodeEntry (:doc "|64 signed 32-bit RFC 1321 sine constants")
          :code $ quote $ defn md5-k-list ()
            [] -680876936 -389564586 606105819 -1044525330 -176418897 1200080426 -1473231341 -45705983 1770035416 -1958414417 -42063 -1990404162 1804603682 -40341101 -1502002290 1236535329 -165796510 -1069501632 643717713 -373897302 -701558691 38016083 -660478335 -405537848 568446438 -1019803690 -187363961 1163531501 -1444681467 -51403784 1735328473 -1926607734 -378558 -2022574463 1839030562 -35309556 -1530992060 1272893353 -155497632 -1094730640 681279174 -358537222 -722521979 76029189 -640364487 -421815835 530742520 -995338651 -198630844 1126891415 -1416354905 -57434055 1700485571 -1894986606 -1051523 -2054922799 1873313359 -30611744 -1560198380 1309151649 -145523070 -1120210379 718787259 -343485551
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
          :schema $ quote $ Fn (List Number)
            -> $ List Number
        'md5-process-blocks $ %{} 'CodeEntry
          :doc "|Fold 64-byte padded blocks through MD5 compression"
          :code $ quote $ defn md5-process-blocks (bytes offset total st ks ss)
            if (&>= offset total) st $ recur bytes (&+ offset 64) total (md5-compress-block bytes offset st ks ss) ks ss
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
          :schema $ quote $ Fn (List Number) Number Md5RoundState (List Number) (List Number) (-> Md5RoundState)
        'md5-s-list $ %{} 'CodeEntry (:doc "|64 MD5 left-rotation amounts")
          :code $ quote $ defn md5-s-list ()
            [] 7 12 17 22 7 12 17 22 7 12 17 22 7 12 17 22 5 9 14 20 5 9 14 20 5 9 14 20 5 9 14 20 4 11 16 23 4 11 16 23 4 11 16 23 4 11 16 23 6 10 15 21 6 10 15 21 6 10 15 21 6 10 15 21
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
          :schema $ quote $ Fn (List Number) Number Number (List Number)
            -> $ List Number
        'md5-zero-pad $ %{} 'CodeEntry (:doc "|Append zero bytes until byte count mod 64 == 56")
          :code $ quote $ defn md5-zero-pad (acc)
            if
              &=
                bit-and (&list:count acc) 63
                , 56
              , acc $ recur $ append acc 0
          :schema $ quote $ Fn (List Number)
            -> $ List Number
        'rotl32 $ %{} 'CodeEntry (:doc "|32-bit unsigned left rotation on signed i32")
          :code $ quote $ defn rotl32 (x n)
            bit-or (bit-shl x n)
              ushr32 x $ &- 32 n
          :schema $ quote $ Fn Number Number (-> Number)
        'round-to $ %{} 'CodeEntry
          :doc "|Round number x to digits decimal places (positive for fractional places, 0 for nearest integer, negative for powers of 10). Pure Static Core across Native, JS, and WASM."
          :code $ quote $ defn round-to (x digits)
            cond
                &> digits 0
                let
                    factor $ pow 10 digits
                  &/
                    round $ &* x factor
                    , factor
              (&< digits 0)
                let
                    scale $ pow 10 $ &- 0 digits
                  &*
                    round $ &/ x scale
                    , scale
              true $ round x
          :schema $ quote $ Fn Number Number (-> Number)
          :tests $ [] $ %{} 'TestEntry (:name |round-to-cases)
            :code $ quote $ do
              assert= 3.14 $ calcit.std.pure/round-to 3.14159 2
              assert= 3.1416 $ calcit.std.pure/round-to 3.14159 4
              assert= 4 $ calcit.std.pure/round-to 3.6 0
              assert= 3 $ calcit.std.pure/round-to 3.4 0
              assert= -2.6 $ calcit.std.pure/round-to -2.567 1
              assert= 1200 $ calcit.std.pure/round-to 1234 -2
              assert= 0 $ calcit.std.pure/round-to 0 3
            :tags $ #{} :unit
        'sign $ %{} 'CodeEntry
          :doc "|Return -1 for negative numbers, 1 for positive numbers, and 0 for zero. Pure Static Core across Native, JS, and WASM."
          :code $ quote $ defn sign (x)
            cond
                &< x 0
                , -1
              (&> x 0) 1
              true 0
          :schema $ quote $ Fn Number (-> Number)
          :tests $ [] $ %{} 'TestEntry (:name |sign-cases)
            :code $ quote $ do
              assert= 1 $ calcit.std.pure/sign 42
              assert= 1 $ calcit.std.pure/sign 0.001
              assert= 0 $ calcit.std.pure/sign 0
              assert= 0 $ calcit.std.pure/sign -0
              assert= -1 $ calcit.std.pure/sign -0.5
              assert= -1 $ calcit.std.pure/sign -100
            :tags $ #{} :unit
        'string->utf8-bytes $ %{} 'CodeEntry (:doc "|Encode String into UTF-8 byte list 0..255")
          :code $ quote $ defn string->utf8-bytes (s)
            string->utf8-loop s 0 (&str:count s) ([])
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
          :schema $ quote $ Fn String Number Number (List Number)
            -> $ List Number
        'ushr32 $ %{} 'CodeEntry
          :doc "|32-bit unsigned logical right shift on signed i32"
          :code $ quote $ defn ushr32 (x n)
            if (&= n 0) x $ bit-and (bit-shr x n)
              bit-shr 2147483647 $ &- n 1
          :schema $ quote $ Fn Number Number (-> Number)
      :ns $ %{} 'NsEntry
        :doc "|Pure Static Core hashing and deterministic seed utilities usable across Native, JS, and WASM"
        :code $ quote $ ns calcit.std.pure
    'calcit.std.rand $ %{} 'FileEntry
      :defs $ {}
        'byte->hex $ %{} 'CodeEntry
          :doc "|Internal helper formatting a byte 0..255 as two lowercase hex digits."
          :code $ quote $ defn byte->hex (b)
            let
                hi $ bit-and (bit-shr b 4) 15
                lo $ bit-and b 15
              &str:concat (hex-nibble hi) (hex-nibble lo)
          :schema $ quote $ Fn Number (-> String)
          :tags $ #{} :internal
        'ensure-finite $ %{} 'CodeEntry
          :doc "|Internal helper rejecting NaN and +/-Infinity bounds."
          :code $ quote $ defn ensure-finite (x label)
            if
              integer? $ floor x
              , x $ raise $ &str:concat label "| expected a finite number"
          :schema $ quote $ Fn Number String (-> Number)
          :tags $ #{} :internal
        'ensure-int $ %{} 'CodeEntry
          :doc "|Internal helper rejecting NaN, +/-Infinity, and non-integer bounds."
          :code $ quote $ defn ensure-int (x label)
            if (integer? x) x $ raise $ &str:concat label "| expected a finite integer"
          :schema $ quote $ Fn Number String (-> Number)
          :tags $ #{} :internal
        'hex-char-val $ %{} 'CodeEntry
          :doc "|Internal helper decoding a single hexadecimal character to 0..15."
          :code $ quote $ defn hex-char-val (ch)
            let
                code $ get-char-code ch
              cond
                  and (&>= code 48) (&<= code 57)
                  &- code 48
                (and (&>= code 97) (&<= code 102))
                  &- code 87
                (and (&>= code 65) (&<= code 70))
                  &- code 55
                true 0
          :schema $ quote $ Fn String (-> Number)
          :tags $ #{} :internal
        'hex-nibble $ %{} 'CodeEntry
          :doc "|Internal helper formatting a 4-bit nibble 0..15 as lowercase hex."
          :code $ quote $ defn hex-nibble (n)
            &str:slice |0123456789abcdef n $ &+ n 1
          :schema $ quote $ Fn Number (-> String)
          :tags $ #{} :internal
        'nanoid! $ %{} 'CodeEntry
          :doc "|Generate a nanoid string. Size and character set are Option values; omitted values use nanoid defaults."
          :code $ quote $ defn nanoid! (size chars)
            let
                n $ match size
                  (:none)
                    match chars
                      (:none) 21
                      (:some _) (raise "|nanoid! requires size when chars is present")
                  (:some raw-n)
                    if
                      and (integer? raw-n) (&>= raw-n 0) (&<= raw-n 1048576)
                      , raw-n $ raise "|nanoid! size expected a finite non-negative integer"
                alphabet $ match chars
                  (:none) |_-0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ
                  (:some s) s
                alen $ &str:count alphabet
              cond
                  &= n 0
                  , |
                (&= alen 0) (raise "|nanoid! charset cannot be empty")
                (&= alen 1)
                  let
                      ch $ &str:slice alphabet 0 1
                    loop
                        rem n
                        acc |
                      if (&<= rem 0) acc $ recur (&- rem 1) (&str:concat acc ch)
                (&<= alen 256)
                  let
                      mask $ nanoid-mask alen
                      step $ if
                        &< (&* n 2) 64
                        , 64 $ if
                          &> (&* n 2) 4096
                          , 4096 (&* n 2)
                    loop
                        out |
                        out-len 0
                      if (&>= out-len n) out $ let
                          bs $ random-bytes-chunk! step
                          blen $ &list:count bs
                          filled $ loop
                              i 0
                              cur out
                              cur-len out-len
                            cond
                                &>= cur-len n
                                , cur
                              (&>= i blen) cur
                              true $ let
                                  b $ match (get bs i)
                                    (:some v) v
                                    (:none) 0
                                  idx $ bit-and b mask
                                if (&< idx alen)
                                  recur (&+ i 1)
                                    &str:concat cur $ &str:slice alphabet idx $ &+ idx 1
                                    &+ cur-len 1
                                  recur (&+ i 1) cur cur-len
                        recur filled $ &str:count filled
                true $ loop
                    rem n
                    acc |
                  if (&<= rem 0) acc $ let
                      idx $ floor $ &* (rand-unit!) alen
                    recur (&- rem 1)
                      &str:concat acc $ &str:slice alphabet idx $ &+ idx 1
          :examples $ [] $ quote
            nanoid! (Some 10) None
          :schema $ quote $ Fn (Option Number) (Option String) (-> String) (:features :io)
          :tests $ []
            %{} 'TestEntry (:name |checked-length)
              :code $ quote $ assert= 8
                (calcit.std.rand/nanoid! (Some 8) None)
                  , .len
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap |non-negative) (:name |rejects-negative-size)
              :code $ quote $ calcit.std.rand/nanoid! (Some -1) None
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap |non-negative) (:name |rejects-fractional-size)
              :code $ quote $ calcit.std.rand/nanoid! (Some 2.5) None
              :tags $ #{} :unit
            %{} 'TestEntry (:name |custom-charset)
              :code $ quote $ do
                assert= |aaaaa $ calcit.std.rand/nanoid! (Some 5) (Some |a)
                assert= 21 $ &str:count $ calcit.std.rand/nanoid! None None
                assert= | $ calcit.std.rand/nanoid! (Some 0) None
              :tags $ #{} :unit
        'nanoid-mask $ %{} 'CodeEntry
          :doc "|Internal helper computing the bitmask for unbiased nanoid rejection sampling."
          :code $ quote $ defn nanoid-mask (alphabet-len)
            loop
                m 1
              if
                &>= m $ &- alphabet-len 1
                , m $ recur $ &+ (&* m 2) 1
          :schema $ quote $ Fn Number (-> Number)
          :tags $ #{} :internal
        'rand $ %{} 'CodeEntry
          :doc "|Generate a random float. Omitted bounds (None None) return [0, 100); use rand-float! for [0, 1). With (Some max) None returns [0, max) for max >= 0; with (Some from) (Some to) returns [from, to) for from <= to (or from when equal). Rejects NaN, +/-Infinity, reversed ranges, and overflowing spans."
          :code $ quote $ defn rand (from to)
            match from
              (:none)
                match to
                  (:none)
                    &* (rand-unit!) 100
                  (:some t)
                    let
                        _ $ ensure-finite t "|rand to"
                      raise "|rand requires from when to is some"
              (:some a)
                let
                    va $ ensure-finite a "|rand from"
                  match to
                    (:none)
                      if (&< va 0) (raise "|rand expected upper bound >= 0")
                        &* (rand-unit!) va
                    (:some b)
                      let
                          vb $ ensure-finite b "|rand to"
                        if (&> va vb) (raise "|rand expected from <= to")
                          let
                              delta $ ensure-finite (&- vb va) "|rand range"
                            &+ va $ &* (rand-unit!) delta
          :examples $ [] $ quote
            rand (Some 10) (Some 100)
          :schema $ quote $ Fn (Option Number) (Option Number) (-> Number) (:features :io)
          :tests $ []
            %{} 'TestEntry (:name |checked-number-range)
              :code $ quote $ let
                  value $ calcit.std.rand/rand (Some 1) (Some 2)
                assert= true $ and (>= value 1) (< value 2)
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap |finite) (:name |rejects-nan)
              :code $ quote $ calcit.std.rand/rand
                Some $ &/ 0 0
                , None
              :tags $ #{} :unit
            %{} 'TestEntry (:name |default-range)
              :code $ quote $ let
                  value $ calcit.std.rand/rand None None
                assert= true $ and (>= value 0) (< value 100)
              :tags $ #{} :unit
            %{} 'TestEntry (:name |equal-bounds-returns-bound)
              :code $ quote $ assert= 5
                calcit.std.rand/rand (Some 5) (Some 5)
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|upper bound >= 0") (:name |rejects-negative-upper)
              :code $ quote $ calcit.std.rand/rand (Some -1) None
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|from <= to") (:name |rejects-reversed-range)
              :code $ quote $ calcit.std.rand/rand (Some 10) (Some 5)
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap |finite) (:name |rejects-overflowing-span)
              :code $ quote $ calcit.std.rand/rand (Some -1e308) (Some 1e308)
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|requires from") (:name |rejects-missing-from)
              :code $ quote $ calcit.std.rand/rand None (Some 5)
              :tags $ #{} :unit
        'rand-between $ %{} 'CodeEntry
          :doc "|Generate a random float in [min(x, y), max(x, y)). Reversed bounds (x > y) are normalized automatically; rejects NaN, +/-Infinity, and overflowing spans."
          :code $ quote $ defn rand-between (x y)
            let
                vx $ ensure-finite x "|rand-between x"
                vy $ ensure-finite y "|rand-between y"
                lo $ if (&<= vx vy) vx vy
                hi $ if (&<= vx vy) vy vx
                delta $ ensure-finite (&- hi lo) "|rand-between range"
              &+ lo $ &* (rand-unit!) delta
          :examples $ [] $ quote (rand-between 10 20)
          :schema $ quote $ Fn Number Number (-> Number) (:features :io)
          :tests $ []
            %{} 'TestEntry (:name |ordered-and-reversed-bounds)
              :code $ quote $ let
                  a $ calcit.std.rand/rand-between 5 10
                  b $ calcit.std.rand/rand-between 10 5
                assert= true $ and (>= a 5) (< a 10)
                assert= true $ and (>= b 5) (< b 10)
                assert= 5 $ calcit.std.rand/rand-between 5 5
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap |finite) (:name |rejects-nan)
              :code $ quote $ calcit.std.rand/rand-between (&/ 0 0) 5
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap |finite) (:name |rejects-overflowing-span)
              :code $ quote $ calcit.std.rand/rand-between -1e308 1e308
              :tags $ #{} :unit
        'rand-float! $ %{} 'CodeEntry
          :doc "|Generate a cryptographically secure uniform float in [0.0, 1.0) over core secure-random-bytes."
          :code $ quote $ defn rand-float! () (rand-unit!)
          :schema $ quote $ Fn (-> Number) (:features :io)
          :tests $ [] $ %{} 'TestEntry (:name |unit-interval)
            :code $ quote $ let
                value $ calcit.std.rand/rand-float!
              assert= true $ and (>= value 0) (< value 1)
            :tags $ #{} :unit
        'rand-hex-color! $ %{} 'CodeEntry
          :doc "|Generate random hexadecimal color string in format #rrggbb. Example: (rand-hex-color!)"
          :code $ quote $ defn rand-hex-color! ()
            let
                bs $ random-bytes-chunk! 3
                b0 $ match (get bs 0)
                  (:some v) v
                  (:none) 0
                b1 $ match (get bs 1)
                  (:some v) v
                  (:none) 0
                b2 $ match (get bs 2)
                  (:some v) v
                  (:none) 0
              &str:concat |# $ &str:concat (byte->hex b0)
                &str:concat (byte->hex b1) (byte->hex b2)
          :examples $ [] $ quote (rand-hex-color!)
          :schema $ quote $ Fn (-> String) (:features :io)
          :tests $ [] $ %{} 'TestEntry (:name |checked-hex-color)
            :code $ quote $ let
                color $ calcit.std.rand/rand-hex-color!
              assert= 7 $ color.len
              assert= true $ color.starts-with? |#
            :tags $ #{} :unit
        'rand-int $ %{} 'CodeEntry
          :doc "|Generate a random integer. Omitted bounds (None None) return an integer in [0, 100). With (Some max) None returns an integer in [0, max) for integer max > 0; with (Some from) (Some to) returns an integer in [from, to) for integers from < to. Rejects NaN, +/-Infinity, non-integer bounds, and empty/reversed ranges."
          :code $ quote $ defn rand-int (from to)
            match from
              (:none)
                match to
                  (:none)
                    floor $ &* (rand-unit!) 100
                  (:some t)
                    let
                        _ $ ensure-finite t "|rand-int to"
                      raise "|rand-int requires from when to is some"
              (:some a)
                let
                    va $ ensure-int a "|rand-int from"
                  match to
                    (:none)
                      if (&<= va 0) (raise "|rand-int expected upper bound > 0")
                        floor $ &* (rand-unit!) va
                    (:some b)
                      let
                          vb $ ensure-int b "|rand-int to"
                        if (&>= va vb) (raise "|rand-int expected from < to")
                          let
                              delta $ ensure-finite (&- vb va) "|rand-int range"
                            floor $ &+ va $ &* (rand-unit!) delta
          :examples $ [] $ quote
            rand-int (Some 100) None
          :schema $ quote $ Fn (Option Number) (Option Number) (-> Number) (:features :io)
          :tests $ []
            %{} 'TestEntry (:name |checked-number-range)
              :code $ quote $ assert= 5
                calcit.std.rand/rand-int (Some 5) (Some 6)
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap |finite) (:name |rejects-infinity)
              :code $ quote $ calcit.std.rand/rand-int (Some 0)
                Some $ &/ 1 0
              :tags $ #{} :unit
            %{} 'TestEntry (:name |default-range)
              :code $ quote $ let
                  value $ calcit.std.rand/rand-int None None
                assert= true $ and (integer? value) (>= value 0) (< value 100)
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|finite integer") (:name |rejects-non-integer-upper)
              :code $ quote $ calcit.std.rand/rand-int (Some 1.5) None
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|finite integer") (:name |rejects-non-integer-bounds)
              :code $ quote $ calcit.std.rand/rand-int (Some 1.5) (Some 3)
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|upper bound > 0") (:name |rejects-non-positive-upper)
              :code $ quote $ calcit.std.rand/rand-int (Some 0) None
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|from < to") (:name |rejects-reversed-range)
              :code $ quote $ calcit.std.rand/rand-int (Some 10) (Some 5)
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|from < to") (:name |rejects-equal-bounds)
              :code $ quote $ calcit.std.rand/rand-int (Some 5) (Some 5)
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
            :features :io
        'rand-shift $ %{} 'CodeEntry
          :doc "|Generate a random float in [center - shift, center + shift) for finite center and shift >= 0. Rejects negative shift, NaN, +/-Infinity, and overflowing spans."
          :code $ quote $ defn rand-shift (x y)
            let
                center $ ensure-finite x "|rand-shift center"
                shift $ ensure-finite y "|rand-shift shift"
              if (&< shift 0) (raise "|rand-shift expected shift >= 0")
                let
                    lo $ ensure-finite (&- center shift) "|rand-shift lower bound"
                    span $ ensure-finite (&* 2 shift) "|rand-shift span"
                  &+ lo $ &* (rand-unit!) span
          :examples $ [] $ quote (rand-shift 10 2)
          :schema $ quote $ Fn Number Number (-> Number) (:features :io)
          :tests $ []
            %{} 'TestEntry (:name |symmetric-range)
              :code $ quote $ let
                  v $ calcit.std.rand/rand-shift 10 4
                assert= true $ and (>= v 6) (< v 14)
                assert= 10 $ calcit.std.rand/rand-shift 10 0
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|shift >= 0") (:name |rejects-negative-shift)
              :code $ quote $ calcit.std.rand/rand-shift 10 -1
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap |finite) (:name |rejects-non-finite)
              :code $ quote $ calcit.std.rand/rand-shift 10 (&/ 1 0)
              :tags $ #{} :unit
        'rand-unit! $ %{} 'CodeEntry
          :doc "|Internal helper generating a 53-bit uniform float in [0.0, 1.0) over core secure-random-bytes."
          :code $ quote $ defn rand-unit! ()
            let
                bs $ random-bytes-chunk! 7
                b0 $ match (get bs 0)
                  (:some v) v
                  (:none) 0
                b1 $ match (get bs 1)
                  (:some v) v
                  (:none) 0
                b2 $ match (get bs 2)
                  (:some v) v
                  (:none) 0
                b3 $ match (get bs 3)
                  (:some v) v
                  (:none) 0
                b4 $ match (get bs 4)
                  (:some v) v
                  (:none) 0
                b5 $ match (get bs 5)
                  (:some v) v
                  (:none) 0
                b6 $ match (get bs 6)
                  (:some v) v
                  (:none) 0
                u53 $ &+
                  &*
                    &+
                      &*
                        &+
                          &*
                            &+
                              &*
                                &+
                                  &*
                                    &+ (&* b0 256) b1
                                    , 256
                                  , b2
                                , 256
                              , b3
                            , 256
                          , b4
                        , 256
                      , b5
                    , 32
                  bit-shr b6 3
              &/ u53 9007199254740992
          :schema $ quote $ Fn (-> Number) (:features :io)
          :tags $ #{} :internal
        'random-bytes-chunk! $ %{} 'CodeEntry
          :doc "|Internal helper reading up to 65536 cryptographically secure random bytes via core secure-random-bytes."
          :code $ quote $ defn random-bytes-chunk! (n)
            random-bytes-loop! n $ []
          :schema $ quote $ Fn Number
            -> $ List Number
            :features :io
          :tags $ #{} :internal
        'random-bytes-loop! $ %{} 'CodeEntry
          :doc "|Internal loop collecting cryptographically secure random bytes in 8-byte chunks."
          :code $ quote $ defn random-bytes-loop! (rem acc)
            if (&<= rem 0) acc $ let
                chunk $ if (&> rem 8) 8 rem
              match (secure-random-bytes chunk)
                (:err msg) (raise msg)
                (:ok buf)
                  let
                      s $ .debug buf
                      next-acc $ loop
                          i 0
                          cur acc
                        if (&>= i chunk) cur $ let
                            off $ &+ 9 $ &* i 3
                            hi $ hex-char-val $ &str:slice s off (&+ off 1)
                            lo $ hex-char-val $ &str:slice s (&+ off 1) (&+ off 2)
                          recur (&+ i 1)
                            append cur $ &+ (&* hi 16) lo
                    recur (&- rem chunk) next-acc
          :schema $ quote $ Fn Number (List Number)
            -> $ List Number
            :features :io
          :tags $ #{} :internal
        'uuid-v4! $ %{} 'CodeEntry
          :doc "|Generate an RFC 4122 version 4 UUID string (xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx) backed by core secure-random-bytes."
          :code $ quote $ defn uuid-v4! ()
            let
                bs $ random-bytes-chunk! 16
                b0 $ match (get bs 0)
                  (:some v) v
                  (:none) 0
                b1 $ match (get bs 1)
                  (:some v) v
                  (:none) 0
                b2 $ match (get bs 2)
                  (:some v) v
                  (:none) 0
                b3 $ match (get bs 3)
                  (:some v) v
                  (:none) 0
                b4 $ match (get bs 4)
                  (:some v) v
                  (:none) 0
                b5 $ match (get bs 5)
                  (:some v) v
                  (:none) 0
                b6 $ bit-or
                  bit-and
                    match (get bs 6)
                      (:some v) v
                      (:none) 0
                    , 15
                  , 64
                b7 $ match (get bs 7)
                  (:some v) v
                  (:none) 0
                b8 $ bit-or
                  bit-and
                    match (get bs 8)
                      (:some v) v
                      (:none) 0
                    , 63
                  , 128
                b9 $ match (get bs 9)
                  (:some v) v
                  (:none) 0
                b10 $ match (get bs 10)
                  (:some v) v
                  (:none) 0
                b11 $ match (get bs 11)
                  (:some v) v
                  (:none) 0
                b12 $ match (get bs 12)
                  (:some v) v
                  (:none) 0
                b13 $ match (get bs 13)
                  (:some v) v
                  (:none) 0
                b14 $ match (get bs 14)
                  (:some v) v
                  (:none) 0
                b15 $ match (get bs 15)
                  (:some v) v
                  (:none) 0
                p1 $ &str:concat (byte->hex b0)
                  &str:concat (byte->hex b1)
                    &str:concat (byte->hex b2) (byte->hex b3)
                p2 $ &str:concat (byte->hex b4) (byte->hex b5)
                p3 $ &str:concat (byte->hex b6) (byte->hex b7)
                p4 $ &str:concat (byte->hex b8) (byte->hex b9)
                p5 $ &str:concat (byte->hex b10)
                  &str:concat (byte->hex b11)
                    &str:concat (byte->hex b12)
                      &str:concat (byte->hex b13)
                        &str:concat (byte->hex b14) (byte->hex b15)
              &str:concat p1 $ &str:concat |- $ &str:concat p2
                &str:concat |- $ &str:concat p3 $ &str:concat |-
                  &str:concat p4 $ &str:concat |- p5
          :schema $ quote $ Fn (-> String) (:features :io)
          :tests $ [] $ %{} 'TestEntry (:name |rfc4122-format)
            :code $ quote $ let
                u1 $ calcit.std.rand/uuid-v4!
                u2 $ calcit.std.rand/uuid-v4!
                v $ &str:slice u1 14 15
                variant $ &str:slice u1 19 20
              assert= 36 $ &str:count u1
              assert= |- $ &str:slice u1 8 9
              assert= |- $ &str:slice u1 13 14
              assert= |- $ &str:slice u1 18 19
              assert= |- $ &str:slice u1 23 24
              assert= |4 v
              assert-detect identity $ or (&= variant |8) (&= variant |9) (&= variant |a) (&= variant |b)
              assert-detect identity $ not= u1 u2
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.rand
    'calcit.std.test $ %{} 'FileEntry
      :defs $ {}
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! () (run-tests) (try-demos)
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! () (run-tests) (println "|reload not handled yet") &unit
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'run-tests $ %{} 'CodeEntry
          :code $ quote $ defn run-tests () (fs/main!) (date/main!) (random/main!) (test-path)
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'test-path $ %{} 'CodeEntry
          :code $ quote $ defn test-path ()
            assert= |a/b $ join-path $ [] |a |b
            assert= |a $ join-path $ [] |a
            assert= |a/b/c $ join-path $ [] |a |b |c
            assert= |a/b $ path-dirname |a/b/c
            assert= |c $ path-basename |a/b/c
            , &unit
          :schema $ quote $ Fn (-> Unit)
        'try-ctrlc! $ %{} 'CodeEntry
          :code $ quote $ defn try-ctrlc! ()
            on-ctrl-c! $ fn () (println "|TODO handler...") &unit
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'try-demos $ %{} 'CodeEntry
          :code $ quote $ defn try-demos ()
            println $ md5 |
            println $ md5 |5
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'try-time! $ %{} 'CodeEntry
          :code $ quote $ defn try-time! ()
            set-timeout! 4000 $ fn () (println |doing) &unit
            set-interval! 2000 $ fn () (println "|DO Do Do") &unit
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.test $ :require (calcit.std.test.fs :as fs) (calcit.std.test.date :as date) (calcit.std.test.rand :as random)
          calcit.std.process :refer $ on-ctrl-c!
          calcit.std.time :refer $ set-timeout! set-interval!
          calcit.std.hash :refer $ md5
          calcit.std.path :refer $ join-path path-dirname path-basename
    'calcit.std.test.date $ %{} 'FileEntry
      :defs $ {}
        'main! $ %{} 'CodeEntry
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
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! () (main!)
          :schema $ quote $ Fn (-> Unit) (:features :io)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.test.date $ :require
          calcit.std.date :refer $ parse-time format-time get-time! extract-time from-ymd from-ywd add-duration get-timestamp
    'calcit.std.test.fs $ %{} 'FileEntry
      :defs $ {} $ 'main!
        %{} 'CodeEntry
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
          :schema $ quote $ Fn (-> Unit) (:features :io)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.test.fs $ :require
          calcit.std.$meta :refer $ calcit-filename calcit-dirname
          calcit.std.fs :refer $ append-file! write-file! path-exists? create-dir! create-dir-all! rename! check-write-file! glob! read-file-by-line!
          calcit.std.process :refer $ execute!
    'calcit.std.test.portable $ %{} 'FileEntry
      :defs $ {}
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            let
                v4 $ uuid-v4!
                v7 $ uuid-v7!
              assert= true $ valid-uuid? v4
              assert= true $ valid-uuid? v7
              assert= true $ valid-uuid? nil-uuid
              assert= true $ valid-uuid? max-uuid
              assert=
                Some $ assert-type 4 UInt8
                uuid-version v4
              assert=
                Some $ assert-type 7 UInt8
                uuid-version v7
              assert= true $ .some? $ uuid-v7-timestamp-ms v7
              match (parse-uuid v7)
                (:ok parsed)
                  assert= v7 $ uuid->string parsed
                (:err err) (raise err)
              assert= (Result :ok |017f22e2-79b0-7cc3-98c4-dc0c0c07398f)
                uuid-v7-from-parts 1645557742000 $ &buffer 12 195 24 196 220 12 12 7 57 143
              assert= (Result :ok |919108f7-52d1-4320-9bac-f847db4148a8)
                uuid-v4-from-bytes $ &buffer 145 145 8 247 82 209 51 32 91 172 248 71 219 65 72 168
              assert=
                Some $ LogLevel :info
                parse-log-level |INFO
              assert= true $ log-enabled? (LogLevel :warn) (LogLevel :info)
              let
                  entry $ LogEntry :level (LogLevel :info) :service |wasi-portable-smoke :message "|request \"ok\"\ndone" :request-id (Some v7) :fields $ [] (log-field |uuid_v4 v4)
                  line $ format-json-log entry 1700000000123
                assert= false $ .includes? line $ char-from-code 10
                assert= true $ .includes? line "|\"service\":\"wasi-portable-smoke\""
                log-info! |wasi-portable-smoke "|wasi portable uuid+log smoke passed" (Some v7)
                  [] $ log-field |uuid_v4 v4
                log-warn! |wasi-portable-smoke "|wasi stderr warn smoke" (Some v4) ([])
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! () &unit
          :schema $ quote $ Fn (-> Unit)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.test.portable $ :require
          calcit.std.uuid :refer $ Uuid nil-uuid max-uuid uuid-v4! uuid-v7! uuid-v4-from-bytes uuid-v7-from-parts valid-uuid? uuid-version uuid-v7-timestamp-ms parse-uuid uuid->string
          calcit.std.log :refer $ LogLevel LogField LogEntry log-field format-json-log log-info! log-warn! parse-log-level log-enabled?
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
          :schema $ quote $ Fn (-> Unit) (:features :io)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.test.process $ :require
          calcit.std.process :refer $ stream! ProcessOutput
    'calcit.std.test.process-js $ %{} 'FileEntry
      :defs $ {} $ 'main!
        %{} 'CodeEntry
          :doc "|End-to-end Node.js verification for calcit.std.process.js synchronous and streaming process contracts."
          :code $ quote $ defn main! ()
            let
                sync-res $ run-process! ([] |echo |js-entry-ok) default-process-options
                out-events $ ref $ assert-type ([]) (List String)
                err-events $ ref $ assert-type ([]) (List String)
                exit-ref $ ref $ assert-type None (Option ProcessResult)
                timeout-seen $ ref false
                cancel-seen $ ref false
                *ctrl-c-seen $ ref 0
                env-overrides $ {} $ |CALCIT_JS_STREAM_VAR |stream-env
                stream-opts $ ProcessOptions :cwd (Some |docs) :env env-overrides :stdin (Some "|line-from-stdin\n") :timeout-ms $ Some 3000
              assert=
                Result :ok $ ProcessResult :exit-code (Some 0) :signal None :success? true :stdout "|js-entry-ok\n" :stderr | :timed-out? false
                , sync-res
              let
                  ctrl-res $ on-ctrl-c! $ fn ()
                    fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                    swap! *ctrl-c-seen $ fn (n) (+ n 1)
                    , &unit
                match ctrl-res
                  (:ok ctrl-task)
                    do (.cancel-with! ctrl-task |entry-cleanup) (.cancel! ctrl-task) (assert= 0 @*ctrl-c-seen) (println |js-ctrl-c-cancel-verified)
                  (:err err)
                    raise $ format-process-error err
              let
                  s1 $ stream-process!
                    [] |sh |-c "|test -f native-capabilities.md && cat && printf 'env=%s\\n' \"$CALCIT_JS_STREAM_VAR\" && printf 'err-stream\\n' >&2 && exit 3"
                    , stream-opts $ fn (ev)
                      fn-type $ Fn ProcessStreamEvent (-> Unit) (:features :io :js-ffi :state)
                      match ev
                        (:stdout line)
                          do
                            swap! out-events $ fn (xs) (.append xs line)
                            , &unit
                        (:stderr line)
                          do
                            swap! err-events $ fn (xs) (.append xs line)
                            , &unit
                        (:exit result)
                          do
                            reset! exit-ref $ Some result
                            assert= ([] "|line-from-stdin\n" "|env=stream-env\n") (deref out-events)
                            assert= ([] "|err-stream\n") (deref err-events)
                            assert=
                              ProcessResult :exit-code (Some 3) :signal None :success? false :stdout | :stderr | :timed-out? false
                              , result
                            println |js-stream-exit-verified
                        (:error err)
                          raise $ str "|unexpected error in s1: " $ format-process-error err
                assert= true $ .ok? s1
              let
                  s2 $ stream-process! ([] |sh |-c "|exec sleep 3")
                    struct-with default-process-options $ :timeout-ms $ Some 60
                    fn (ev)
                      fn-type $ Fn ProcessStreamEvent (-> Unit) (:features :io :js-ffi :state)
                      match ev
                        (:error err)
                          match err
                            (:timeout ms)
                              do (assert= 60 ms) (reset! timeout-seen true) (println |js-stream-timeout-verified)
                            _ $ raise "|expected :timeout error in s2"
                        (:exit _) (raise "|unexpected :exit on timed-out stream s2")
                        _ &unit
                assert= true $ .ok? s2
              let
                  s3 $ stream-process! ([] |sh |-c "|exec sleep 5") default-process-options $ fn (ev)
                    fn-type $ Fn ProcessStreamEvent (-> Unit) (:features :io :js-ffi :state)
                    match ev
                      (:error err)
                        match err
                          (:cancelled reason)
                            do (assert= |manual-stop reason) (reset! cancel-seen true) (println |js-stream-cancel-verified)
                          _ $ raise "|expected :cancelled error in s3"
                      (:exit _) (raise "|unexpected :exit on cancelled stream s3")
                      _ &unit
                match s3
                  (:ok task) (.cancel-with! task |manual-stop)
                  (:err err)
                    raise $ format-process-error err
              , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.test.process-js $ :require
          calcit.std.process :refer $ ProcessResult ProcessError ProcessOptions ProcessStreamEvent ProcessStreamControl
          calcit.std.process.js :refer $ default-process-options format-process-error on-ctrl-c! run-process! stream-process!
    'calcit.std.test.rand $ %{} 'FileEntry
      :defs $ {} $ 'main!
        %{} 'CodeEntry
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
            let
                u $ uuid-v4!
              assert= 36 $ &str:count u
              assert= |4 $ &str:slice u 14 15
            println $ rand-hex-color!
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.test.rand $ :require
          calcit.std.rand :refer $ rand rand-int rand-shift rand-nth rand-between nanoid! rand-hex-color! uuid-v4!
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
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.time $ :require
          calcit.std.$meta :refer $ calcit-dirname
          calcit.std.util :refer $ get-dylib-path
    'calcit.std.utc-date $ %{} 'FileEntry
      :defs $ {}
        'UtcDateTime $ %{} 'CodeEntry
          :doc "|UTC calendar date and time with millisecond precision (proleptic Gregorian calendar)."
          :code $ quote $ defstruct UtcDateTime (:year Number) (:month Number) (:day Number) (:hour Number) (:minute Number) (:second Number) (:millisecond Number)
          :schema $ quote StructDef
        'add-ms $ %{} 'CodeEntry
          :doc "|Add delta milliseconds (positive or negative) to a UtcDateTime."
          :code $ quote $ defn add-ms (dt delta-ms)
            from-epoch-ms $ &+ (to-epoch-ms dt) delta-ms
          :schema $ quote $ Fn UtcDateTime Number (-> UtcDateTime)
          :tests $ [] $ %{} 'TestEntry (:name |arithmetic-and-diff)
            :code $ quote $ let
                t0 $ calcit.std.utc-date/from-epoch-ms 1709164800000
                t1 $ calcit.std.utc-date/add-ms t0 86400000
                t2 $ calcit.std.utc-date/add-ms t0 -86400000
              assert= |2024-02-29T00:00:00.000Z $ calcit.std.utc-date/format-iso8601 t0
              assert= |2024-03-01T00:00:00.000Z $ calcit.std.utc-date/format-iso8601 t1
              assert= |2024-02-28T00:00:00.000Z $ calcit.std.utc-date/format-iso8601 t2
              assert= 86400000 $ calcit.std.utc-date/diff-ms t1 t0
              assert= -86400000 $ calcit.std.utc-date/diff-ms t2 t0
            :tags $ #{} :unit
        'days-from-civil $ %{} 'CodeEntry
          :doc "|Howard Hinnant days-from-civil: days since 1970-01-01 for proleptic Gregorian (year, month, day)."
          :code $ quote $ defn days-from-civil (y m d)
            let
                y0 $ if (&<= m 2) (&- y 1) y
                era $ floor $ &/ y0 400
                yoe $ &- y0 $ &* era 400
                mp $ if (&> m 2) (&- m 3) (&+ m 9)
                doy $ &+
                  floor $ &/
                    &+ (&* 153 mp) 2
                    , 5
                  &- d 1
                doe $ &-
                  &+ (&* yoe 365)
                    &+
                      floor $ &/ yoe 4
                      , doy
                  floor $ &/ yoe 100
              &-
                &+ (&* era 146097) doe
                , 719468
          :schema $ quote $ Fn Number Number Number (-> Number)
          :tags $ #{} :internal
        'days-in-month $ %{} 'CodeEntry
          :doc "|Return the number of days in (year, month) for 1..12, or 0 for invalid month."
          :code $ quote $ defn days-in-month (y m)
            cond
                or (&= m 1) (&= m 3) (&= m 5) (&= m 7) (&= m 8) (&= m 10) (&= m 12)
                , 31
              (or (&= m 4) (&= m 6) (&= m 9) (&= m 11))
                , 30
              (&= m 2)
                if (leap-year? y) 29 28
              true 0
          :schema $ quote $ Fn Number Number (-> Number)
        'diff-ms $ %{} 'CodeEntry
          :doc "|Return signed millisecond difference (a - b) between two UtcDateTime values."
          :code $ quote $ defn diff-ms (a b)
            &- (to-epoch-ms a) (to-epoch-ms b)
          :schema $ quote $ Fn UtcDateTime UtcDateTime (-> Number)
        'format-iso8601 $ %{} 'CodeEntry
          :doc "|Format a UtcDateTime as an RFC 3339 / ISO-8601 UTC string (YYYY-MM-DDTHH:MM:SS.sssZ)."
          :code $ quote $ defn format-iso8601 (dt)
            let
                ys $ format-year $ :year dt
                ms $ pad-zero (:month dt) 2
                ds $ pad-zero (:day dt) 2
                hs $ pad-zero (:hour dt) 2
                mins $ pad-zero (:minute dt) 2
                secs $ pad-zero (:second dt) 2
                mils $ pad-zero (:millisecond dt) 3
              &str:concat ys $ &str:concat |- $ &str:concat ms
                &str:concat |- $ &str:concat ds $ &str:concat |T
                  &str:concat hs $ &str:concat |: $ &str:concat mins
                    &str:concat |: $ &str:concat secs $ &str:concat |. (&str:concat mils |Z)
          :schema $ quote $ Fn UtcDateTime (-> String)
        'format-year $ %{} 'CodeEntry
          :doc "|Format a year as 4+ zero-padded digits (with leading minus for negative years)."
          :code $ quote $ defn format-year (y)
            if (&< y 0)
              &str:concat |- $ pad-zero (&- 0 y) 4
              pad-zero y 4
          :schema $ quote $ Fn Number (-> String)
          :tags $ #{} :internal
        'from-epoch-ms $ %{} 'CodeEntry
          :doc "|Convert Unix epoch milliseconds (negative, zero, or post-2038) to a UtcDateTime using Howard Hinnant civil-from-days."
          :code $ quote $ defn from-epoch-ms (ms)
            let
                days $ floor $ &/ ms 86400000
                rem-ms $ &- ms $ &* days 86400000
                hour $ floor $ &/ rem-ms 3600000
                rem-h $ &- rem-ms $ &* hour 3600000
                minute $ floor $ &/ rem-h 60000
                rem-m $ &- rem-h $ &* minute 60000
                second $ floor $ &/ rem-m 1000
                millisecond $ &- rem-m $ &* second 1000
                z $ &+ days 719468
                era $ floor $ &/ z 146097
                doe $ &- z $ &* era 146097
                yoe $ floor $ &/
                  &-
                    &+
                      &- doe $ floor $ &/ doe 1460
                      floor $ &/ doe 36524
                    floor $ &/ doe 146096
                  , 365
                y0 $ &+ yoe $ &* era 400
                doy $ &- doe $ &-
                  &+ (&* 365 yoe)
                    floor $ &/ yoe 4
                  floor $ &/ yoe 100
                mp $ floor $ &/
                  &+ (&* 5 doy) 2
                  , 153
                day $ &+
                  &- doy $ floor $ &/
                    &+ (&* 153 mp) 2
                    , 5
                  , 1
                month $ if (&< mp 10) (&+ mp 3) (&- mp 9)
                year $ if (&<= month 2) (&+ y0 1) y0
              UtcDateTime :year year :month month :day day :hour hour :minute minute :second second :millisecond millisecond
          :schema $ quote $ Fn Number (-> UtcDateTime)
          :tests $ [] $ %{} 'TestEntry (:name |epoch-negative-and-post2038)
            :code $ quote $ do
              let
                  ep0 $ calcit.std.utc-date/from-epoch-ms 0
                assert= |1970-01-01T00:00:00.000Z $ calcit.std.utc-date/format-iso8601 ep0
                assert= 0 $ calcit.std.utc-date/to-epoch-ms ep0
              let
                  neg $ calcit.std.utc-date/from-epoch-ms -1
                assert= |1969-12-31T23:59:59.999Z $ calcit.std.utc-date/format-iso8601 neg
                assert= -1 $ calcit.std.utc-date/to-epoch-ms neg
              let
                  post2038 $ calcit.std.utc-date/from-epoch-ms 2147483648000
                assert= |2038-01-19T03:14:08.000Z $ calcit.std.utc-date/format-iso8601 post2038
                assert= 2147483648000 $ calcit.std.utc-date/to-epoch-ms post2038
              let
                  y2100 $ calcit.std.utc-date/from-epoch-ms 4107542400000
                assert= |2100-03-01T00:00:00.000Z $ calcit.std.utc-date/format-iso8601 y2100
                assert= 4107542400000 $ calcit.std.utc-date/to-epoch-ms y2100
            :tags $ #{} :unit
        'leap-year? $ %{} 'CodeEntry
          :doc "|Return true when a proleptic Gregorian year is a leap year."
          :code $ quote $ defn leap-year? (y)
            and
              &= (&number:rem y 4) 0
              or
                not= (&number:rem y 100) 0
                &= (&number:rem y 400) 0
          :schema $ quote $ Fn Number (-> Bool)
        'now-utc! $ %{} 'CodeEntry
          :doc "|Return the current UTC date-time via core unix-time-ms (Native, JS, and WASI Preview 1)."
          :code $ quote $ defn now-utc! ()
            from-epoch-ms $ unix-time-ms
          :schema $ quote $ Fn (-> UtcDateTime) (:features :io)
          :tests $ [] $ %{} 'TestEntry (:name |current-utc-sanity)
            :code $ quote $ let
                now $ calcit.std.utc-date/now-utc!
                iso $ calcit.std.utc-date/format-iso8601 now
              assert-detect identity $ &>= (:year now) 2024
              assert= 24 $ &str:count iso
            :tags $ #{} :clock
        'pad-zero $ %{} 'CodeEntry
          :doc "|Left-pad a non-negative integer string with ASCII zeros to width."
          :code $ quote $ defn pad-zero (n width)
            let
                s $ .to-string n
              loop
                  cur s
                if
                  &>= (&str:count cur) width
                  , cur $ recur $ &str:concat |0 cur
          :schema $ quote $ Fn Number Number (-> String)
          :tags $ #{} :internal
        'parse-digits $ %{} 'CodeEntry
          :doc "|Parse exactly count ASCII decimal digits starting at start."
          :code $ quote $ defn parse-digits (s start width)
            let
                end $ &+ start width
              if
                &> end $ &str:count s
                , None $ loop
                    i start
                    acc 0
                  if (&>= i end) (Some acc)
                    let
                        code $ get-char-code $ &str:slice s i (&+ i 1)
                      if
                        and (&>= code 48) (&<= code 57)
                        recur (&+ i 1)
                          &+ (&* acc 10) (&- code 48)
                        , None
          :schema $ quote $ Fn String Number Number
            -> $ Option Number
          :tags $ #{} :internal
        'parse-frac-ms $ %{} 'CodeEntry
          :doc "|Parse optional fractional seconds returning [millisecond, next-pos]."
          :code $ quote $ defn parse-frac-ms (s pos n)
            if
              and (&< pos n)
                &=
                  &str:slice s pos $ &+ pos 1
                  , |.
              loop
                  i $ &+ pos 1
                  digits 0
                  ms-acc 0
                if (&>= i n)
                  if (&= digits 0)
                    Result :err "|parse-iso8601: missing fractional digits after '.'"
                    Result :ok $ [] ms-acc i
                  let
                      code $ get-char-code $ &str:slice s i (&+ i 1)
                    if
                      and (&>= code 48) (&<= code 57)
                      let
                          d $ &- code 48
                          next-ms $ cond
                              &= digits 0
                              &+ ms-acc $ &* d 100
                            (&= digits 1)
                              &+ ms-acc $ &* d 10
                            (&= digits 2) (&+ ms-acc d)
                            true ms-acc
                        recur (&+ i 1) (&+ digits 1) next-ms
                      if (&= digits 0)
                        Result :err "|parse-iso8601: missing fractional digits after '.'"
                        Result :ok $ [] ms-acc i
              Result :ok $ [] 0 pos
          :schema $ quote $ Fn String Number Number
            -> $ Result (List Number) String
          :tags $ #{} :internal
        'parse-iso8601 $ %{} 'CodeEntry
          :doc "|Parse an RFC 3339 / ISO-8601 timestamp (Z or +/-HH:MM, optional fractional seconds) into a normalized UtcDateTime."
          :code $ quote $ defn parse-iso8601 (s)
            let
                n $ &str:count s
              if (&< n 20) (Result :err "|parse-iso8601: timestamp too short")
                let
                    sep1 $ &str:slice s 4 5
                    sep2 $ &str:slice s 7 8
                    sep-t $ &str:slice s 10 11
                    sep3 $ &str:slice s 13 14
                    sep4 $ &str:slice s 16 17
                  if
                    not $ and (&= sep1 |-) (&= sep2 |-)
                      or (&= sep-t |T) (&= sep-t |t) (&= sep-t "| ")
                      &= sep3 |:
                      &= sep4 |:
                    Result :err "|parse-iso8601: invalid date/time separators"
                    match (parse-digits s 0 4)
                      (:none) (Result :err "|parse-iso8601: invalid year")
                      (:some year)
                        match (parse-digits s 5 2)
                          (:none) (Result :err "|parse-iso8601: invalid month")
                          (:some month)
                            match (parse-digits s 8 2)
                              (:none) (Result :err "|parse-iso8601: invalid day")
                              (:some day)
                                match (parse-digits s 11 2)
                                  (:none) (Result :err "|parse-iso8601: invalid hour")
                                  (:some hour)
                                    match (parse-digits s 14 2)
                                      (:none) (Result :err "|parse-iso8601: invalid minute")
                                      (:some minute)
                                        match (parse-digits s 17 2)
                                          (:none) (Result :err "|parse-iso8601: invalid second")
                                          (:some second)
                                            let
                                                max-day $ days-in-month year month
                                              cond
                                                  or (&< month 1) (&> month 12)
                                                  Result :err "|parse-iso8601: month out of range"
                                                (or (&< day 1) (&> day max-day))
                                                  Result :err "|parse-iso8601: day out of range"
                                                (&> hour 23) (Result :err "|parse-iso8601: hour out of range")
                                                (&> minute 59) (Result :err "|parse-iso8601: minute out of range")
                                                (&> second 59) (Result :err "|parse-iso8601: second out of range")
                                                true $ match (parse-frac-ms s 19 n)
                                                  (:err e) (Result :err e)
                                                  (:ok pair)
                                                    let
                                                        ms $ match (.get pair 0)
                                                          (:some v) v
                                                          (:none) 0
                                                        tz-pos $ match (.get pair 1)
                                                          (:some v) v
                                                          (:none) n
                                                      match (parse-tz-offset-ms s tz-pos n)
                                                        (:err e) (Result :err e)
                                                        (:ok offset-ms)
                                                          let
                                                              local-dt $ UtcDateTime :year year :month month :day day :hour hour :minute minute :second second :millisecond ms
                                                            if (&= offset-ms 0) (Result :ok local-dt)
                                                              Result :ok $ from-epoch-ms $ &- (to-epoch-ms local-dt) offset-ms
          :schema $ quote $ Fn String
            -> $ Result UtcDateTime String
          :tests $ [] $ %{} 'TestEntry (:name |rfc3339-and-leap-years)
            :code $ quote $ do
              assert= (Result :ok |2024-02-29T12:34:56.789Z)
                match (calcit.std.utc-date/parse-iso8601 |2024-02-29T12:34:56.789Z)
                  (:ok dt)
                    Result :ok $ calcit.std.utc-date/format-iso8601 dt
                  (:err e) (Result :err e)
              assert= (Result :ok |2000-02-29T00:00:00.000Z)
                match (calcit.std.utc-date/parse-iso8601 |2000-02-29T00:00:00Z)
                  (:ok dt)
                    Result :ok $ calcit.std.utc-date/format-iso8601 dt
                  (:err e) (Result :err e)
              assert= (Result :ok |2014-11-28T12:00:09.500Z)
                match (calcit.std.utc-date/parse-iso8601 |2014-11-28T21:00:09.5+09:00)
                  (:ok dt)
                    Result :ok $ calcit.std.utc-date/format-iso8601 dt
                  (:err e) (Result :err e)
              assert= (Result :ok |2025-01-01T05:00:00.000Z)
                match (calcit.std.utc-date/parse-iso8601 |2024-12-31T23:00:00-06:00)
                  (:ok dt)
                    Result :ok $ calcit.std.utc-date/format-iso8601 dt
                  (:err e) (Result :err e)
              assert-detect identity $ .err? $ calcit.std.utc-date/parse-iso8601 |2023-02-29T00:00:00Z
              assert-detect identity $ .err? $ calcit.std.utc-date/parse-iso8601 |1900-02-29T00:00:00Z
              assert-detect identity $ .err? $ calcit.std.utc-date/parse-iso8601 |2024-13-01T00:00:00Z
              assert-detect identity $ .err? $ calcit.std.utc-date/parse-iso8601 |not-a-date
            :tags $ #{} :unit
        'parse-tz-offset-ms $ %{} 'CodeEntry
          :doc "|Parse RFC 3339 timezone suffix (Z, z, +HH:MM, or -HH:MM) into signed milliseconds."
          :code $ quote $ defn parse-tz-offset-ms (s pos n)
            let
                rem $ &- n pos
              cond
                  &= rem 1
                  let
                      ch $ &str:slice s pos $ &+ pos 1
                    if
                      or (&= ch |Z) (&= ch |z)
                      Result :ok 0
                      Result :err "|parse-iso8601: invalid timezone suffix"
                (&= rem 6)
                  let
                      sign-ch $ &str:slice s pos $ &+ pos 1
                      colon-ch $ &str:slice s (&+ pos 3) (&+ pos 4)
                    if
                      and
                        or (&= sign-ch |+) (&= sign-ch |-)
                        &= colon-ch |:
                      match
                        parse-digits s (&+ pos 1) 2
                        (:none) (Result :err "|parse-iso8601: invalid timezone offset hour")
                        (:some oh)
                          match
                            parse-digits s (&+ pos 4) 2
                            (:none) (Result :err "|parse-iso8601: invalid timezone offset minute")
                            (:some om)
                              if
                                or (&> oh 23) (&> om 59)
                                Result :err "|parse-iso8601: timezone offset out of range"
                                let
                                    mag $ &+ (&* oh 3600000) (&* om 60000)
                                  Result :ok $ if (&= sign-ch |+) mag $ &- 0 mag
                      Result :err "|parse-iso8601: invalid timezone offset format"
                true $ Result :err "|parse-iso8601: expected Z or +/-HH:MM timezone"
          :schema $ quote $ Fn String Number Number
            -> $ Result Number String
          :tags $ #{} :internal
        'to-epoch-ms $ %{} 'CodeEntry
          :doc "|Convert a UtcDateTime to Unix epoch milliseconds."
          :code $ quote $ defn to-epoch-ms (dt)
            let
                days $ days-from-civil (:year dt) (:month dt) (:day dt)
              &+ (&* days 86400000)
                &+
                  &* (:hour dt) 3600000
                  &+
                    &* (:minute dt) 60000
                    &+
                      &* (:second dt) 1000
                      :millisecond dt
          :schema $ quote $ Fn UtcDateTime (-> Number)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.utc-date
    'calcit.std.util $ %{} 'FileEntry
      :defs $ {}
        'decode-bool $ %{} 'CodeEntry
          :code $ quote $ defmacro decode-bool (raw)
            quasiquote $ match (try-decode-map-as ~raw 'Bool)
              (:ok value) value
              (:err message)
                raise $ str "|FFI result decode failed: " message
          :schema $ quote $ Macro Syntax
            -> $ Expr Bool
          :tests $ []
            %{} 'TestEntry (:name |accepts-bool)
              :code $ quote $ assert= true (decode-bool true)
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|FFI result decode failed") (:name |rejects-string)
              :code $ quote $ decode-bool |true
              :tags $ #{} :unit
        'decode-number $ %{} 'CodeEntry
          :code $ quote $ defmacro decode-number (raw)
            quasiquote $ match (try-decode-map-as ~raw 'Number)
              (:ok value) value
              (:err message)
                raise $ str "|FFI result decode failed: " message
          :schema $ quote $ Macro Syntax
            -> $ Expr Number
          :tests $ []
            %{} 'TestEntry (:name |accepts-number)
              :code $ quote $ assert= 3 (decode-number 3)
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|FFI result decode failed") (:name |rejects-string)
              :code $ quote $ decode-number |3
              :tags $ #{} :unit
        'decode-string $ %{} 'CodeEntry
          :code $ quote $ defmacro decode-string (raw)
            quasiquote $ match (try-decode-map-as ~raw 'String)
              (:ok value) value
              (:err message)
                raise $ str "|FFI result decode failed: " message
          :schema $ quote $ Macro Syntax
            -> $ Expr String
          :tests $ []
            %{} 'TestEntry (:name |accepts-string)
              :code $ quote $ assert= |abc (decode-string |abc)
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|FFI result decode failed") (:name |rejects-number)
              :code $ quote $ decode-string 1
              :tags $ #{} :unit
        'decode-string-list $ %{} 'CodeEntry
          :code $ quote $ defmacro decode-string-list (raw)
            quasiquote $ match
              try-decode-map-as ~raw $ List String
              (:ok value) value
              (:err message)
                raise $ str "|FFI result decode failed: " message
          :schema $ quote $ Macro Syntax
            -> $ Expr $ List String
          :tests $ []
            %{} 'TestEntry (:name |accepts-string-list)
              :code $ quote $ assert= ([] |a |b)
                decode-string-list $ [] |a |b
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|FFI result decode failed") (:name |rejects-mixed-list)
              :code $ quote $ decode-string-list ([] |a 1)
              :tags $ #{} :unit
        'decode-tag-number-map $ %{} 'CodeEntry
          :code $ quote $ defmacro decode-tag-number-map (raw)
            quasiquote $ match
              try-decode-map-as ~raw $ Map Tag Number
              (:ok value) value
              (:err message)
                raise $ str "|FFI result decode failed: " message
          :schema $ quote $ Macro Syntax
            -> $ Expr $ Map Tag Number
          :tests $ []
            %{} 'TestEntry (:name |accepts-tag-number-map)
              :code $ quote $ assert=
                {} (:a 1) (:b 2)
                decode-tag-number-map $ {} (:a 1) (:b 2)
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|FFI result decode failed") (:name |rejects-string-value)
              :code $ quote $ decode-tag-number-map
                {} $ :a |one
              :tags $ #{} :unit
        'decode-unit $ %{} 'CodeEntry
          :code $ quote $ defmacro decode-unit (raw)
            quasiquote $ match
              try-decode-map-as ~raw $ Option Unit
              (:ok _) &unit
              (:err message)
                raise $ str "|FFI result decode failed: " message
          :schema $ quote $ Macro Syntax
            -> $ Expr Unit
          :tests $ []
            %{} 'TestEntry (:name |accepts-nil)
              :code $ quote $ let
                  check $ fn ()
                    fn-type $ Fn (-> Unit) (:open :host)
                    assert= true $ identical? &unit $ decode-unit nil
                    , &unit
                check
              :tags $ #{} :unit
            %{} 'TestEntry (:expect-trap "|FFI result decode failed") (:name |rejects-string)
              :code $ quote $ decode-unit |done
              :tags $ #{} :unit
        'get-dylib-ext $ %{} 'CodeEntry
          :code $ quote $ defmacro get-dylib-ext ()
            let
                os $ &get-os
              if (= os :macos) |.dylib $ if (= os :windows) |.dll |.so
          :schema $ quote $ Macro
            -> $ Expr String
            :capabilities :platform-read
        'get-dylib-path $ %{} 'CodeEntry
          :code $ quote $ defn get-dylib-path (p)
            str (or-current-path calcit-dirname) p $ get-dylib-ext
          :schema $ quote $ Fn String (-> String)
        'or-current-path $ %{} 'CodeEntry
          :code $ quote $ defn or-current-path (p)
            if (blank? p) |. p
          :schema $ quote $ Fn String (-> String)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.util $ :require
          calcit.std.$meta :refer $ calcit-dirname
    'calcit.std.uuid $ %{} 'FileEntry
      :defs $ {}
        'Uuid $ %{} 'CodeEntry
          :doc "|Nominal RFC 9562 UUID wrapper storing a canonical 36-character lowercase UUID string (xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx)."
          :code $ quote $ defstruct Uuid (:value String)
          :schema $ quote StructDef
        'buffer->hex $ %{} 'CodeEntry
          :doc "|Internal helper encoding a Buffer of arbitrary byte length into lowercase hexadecimal text."
          :code $ quote $ defn buffer->hex (buf)
            if
              &= (.len buf) 0
              , | $ let
                  edn $ format-cirru-edn-as buf Buffer
                &str:slice edn 4 $ &str:count edn
          :schema $ quote $ Fn Buffer (-> String)
          :tags $ #{} :internal
        'format-ts48-hex $ %{} 'CodeEntry
          :doc "|Internal helper formatting a 48-bit unsigned integer timestamp (0..281474976710655) as 12 big-endian lowercase hex digits."
          :code $ quote $ defn format-ts48-hex (ts-ms)
            loop
                i 0
                cur ts-ms
                acc |
              if (&>= i 12) acc $ let
                  nib $ &number:rem cur 16
                  next-cur $ floor $ &/ cur 16
                recur (&+ i 1) next-cur $ &str:concat (hex-nibble nib) acc
          :schema $ quote $ Fn Number (-> String)
          :tags $ #{} :internal
        'hex-char->nibble $ %{} 'CodeEntry
          :doc "|Internal helper decoding a single ASCII hex digit into Option<Number> 0..15."
          :code $ quote $ defn hex-char->nibble (ch)
            let
                code $ get-char-code ch
              cond
                  and (&>= code 48) (&<= code 57)
                  Some $ &- code 48
                (and (&>= code 97) (&<= code 102))
                  Some $ &- code 87
                (and (&>= code 65) (&<= code 70))
                  Some $ &- code 55
                true None
          :schema $ quote $ Fn String
            -> $ Option Number
          :tags $ #{} :internal
        'hex-nibble $ %{} 'CodeEntry
          :doc "|Internal helper formatting a 4-bit nibble 0..15 as a single lowercase hexadecimal character."
          :code $ quote $ defn hex-nibble (n)
            &str:slice |0123456789abcdef n $ &+ n 1
          :schema $ quote $ Fn Number (-> String)
          :tags $ #{} :internal
        'max-uuid $ %{} 'CodeEntry
          :doc "|RFC 9562 Section 5.10 Max UUID constant (all 128 bits set to one)."
          :code $ quote $ def max-uuid |ffffffff-ffff-ffff-ffff-ffffffffffff
          :schema $ quote String
        'nil-uuid $ %{} 'CodeEntry
          :doc "|RFC 9562 Section 5.9 Nil UUID constant (all 128 bits set to zero)."
          :code $ quote $ def nil-uuid |00000000-0000-0000-0000-000000000000
          :schema $ quote String
        'normalize-uuid-shape $ %{} 'CodeEntry
          :doc "|Internal helper verifying 8-4-4-4-12 hexadecimal hyphen layout and normalizing hex digits to lowercase."
          :code $ quote $ defn normalize-uuid-shape (s)
            if
              not= (&str:count s) 36
              , None $ loop
                  i 0
                  acc |
                if (&>= i 36) (Some acc)
                  let
                      ch $ &str:slice s i $ &+ i 1
                    if (uuid-hyphen-pos? i)
                      if (&= ch |-)
                        recur (&+ i 1) (&str:concat acc |-)
                        , None
                      match (hex-char->nibble ch)
                        (:some nib)
                          recur (&+ i 1)
                            &str:concat acc $ hex-nibble nib
                        (:none) None
          :schema $ quote $ Fn String
            -> $ Option String
          :tags $ #{} :internal
        'parse-uuid $ %{} 'CodeEntry
          :doc "|Validate an RFC 9562 UUID string and normalize it into a canonical lowercase nominal Uuid."
          :code $ quote $ defn parse-uuid (s)
            match (normalize-uuid-shape s)
              (:none)
                Result :err $ str "|invalid RFC 9562 UUID format: " s
              (:some lower)
                if (valid-uuid? lower)
                  Result :ok $ Uuid :value lower
                  Result :err $ str "|invalid RFC 9562 UUID version or variant: " s
          :schema $ quote $ Fn String
            -> $ Result Uuid String
          :tests $ [] $ %{} 'TestEntry (:name |parse-and-normalize)
            :code $ quote $ do
              assert=
                Result :ok $ calcit.std.uuid/Uuid :value |017f22e2-79b0-7cc3-98c4-dc0c0c07398f
                calcit.std.uuid/parse-uuid |017F22E2-79B0-7CC3-98C4-DC0C0C07398F
              assert=
                Result :ok $ calcit.std.uuid/Uuid :value calcit.std.uuid/nil-uuid
                calcit.std.uuid/parse-uuid calcit.std.uuid/nil-uuid
              assert= true $ result:err? $ calcit.std.uuid/parse-uuid |017f22e2-79b0-7cc3-c8c4-dc0c0c07398f
              assert= true $ result:err? $ calcit.std.uuid/parse-uuid |bad
            :tags $ #{} :unit
        'uuid->string $ %{} 'CodeEntry
          :doc "|Return the canonical 36-character lowercase UUID string from a nominal Uuid."
          :code $ quote $ defn uuid->string (u) (:value u)
          :schema $ quote $ Fn Uuid (-> String)
        'uuid-hyphen-pos? $ %{} 'CodeEntry
          :doc "|Internal predicate checking canonical hyphen indices (8, 13, 18, 23) in a 36-character UUID."
          :code $ quote $ defn uuid-hyphen-pos? (idx)
            or (&= idx 8) (&= idx 13) (&= idx 18) (&= idx 23)
          :schema $ quote $ Fn Number (-> Bool)
          :tags $ #{} :internal
        'uuid-v4! $ %{} 'CodeEntry
          :doc "|Generate a canonical lowercase RFC 9562 UUIDv4 string backed by 16 cryptographically secure random bytes (Native, JS, and WASI 0.3)."
          :code $ quote $ defn uuid-v4! ()
            match (secure-random-bytes 16)
              (:err err)
                raise $ str "|uuid-v4! failed to read secure random bytes: " err
              (:ok bytes)
                match (uuid-v4-from-bytes bytes)
                  (:ok u) u
                  (:err err) (raise err)
          :schema $ quote $ Fn (-> String) (:features :io)
          :tests $ [] $ %{} 'TestEntry (:name |generates-valid-v4)
            :code $ quote $ let
                u1 $ calcit.std.uuid/uuid-v4!
                u2 $ calcit.std.uuid/uuid-v4!
              assert= 36 $ &str:count u1
              assert= true $ calcit.std.uuid/valid-uuid? u1
              assert= true $ calcit.std.uuid/valid-uuid? u2
              assert=
                Some $ assert-type 4 UInt8
                calcit.std.uuid/uuid-version u1
              assert=
                Some $ assert-type 4 UInt8
                calcit.std.uuid/uuid-version u2
              assert= false $ = u1 u2
            :tags $ #{} :clock
        'uuid-v4-from-bytes $ %{} 'CodeEntry
          :doc "|Deterministically construct a canonical lowercase RFC 9562 UUIDv4 string from 16 raw bytes, masking version 4 (0100) and variant 10xx."
          :code $ quote $ defn uuid-v4-from-bytes (bytes)
            if
              not= (.len bytes) 16
              Result :err $ str "|uuid-v4-from-bytes expected 16 bytes, got " $ .len bytes
              let
                  hex $ buffer->hex bytes
                  p1 $ &str:slice hex 0 8
                  p2 $ &str:slice hex 8 12
                  p3 $ &str:concat |4 $ &str:slice hex 13 16
                  var-ch $ variant10-nibble $ &str:slice hex 16 17
                  p4 $ &str:concat var-ch $ &str:slice hex 17 20
                  p5 $ &str:slice hex 20 32
                Result :ok $ str p1 |- p2 |- p3 |- p4 |- p5
          :schema $ quote $ Fn Buffer
            -> $ Result String String
          :tests $ [] $ %{} 'TestEntry (:name |rfc9562-v4-vectors-and-errors)
            :code $ quote $ do
              assert= (Result :ok |919108f7-52d1-4320-9bac-f847db4148a8)
                calcit.std.uuid/uuid-v4-from-bytes $ &buffer 145 145 8 247 82 209 51 32 91 172 248 71 219 65 72 168
              assert= (Result :ok |00000000-0000-4000-8000-000000000000)
                calcit.std.uuid/uuid-v4-from-bytes $ &buffer 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
              assert= (Result :ok |ffffffff-ffff-4fff-bfff-ffffffffffff)
                calcit.std.uuid/uuid-v4-from-bytes $ &buffer 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255 255
              assert= (Result :ok |01020304-0506-4708-a90a-0b0c0d0e0f10)
                calcit.std.uuid/uuid-v4-from-bytes $ &buffer 1 2 3 4 5 6 247 8 233 10 11 12 13 14 15 16
              assert= true $ result:err? $ calcit.std.uuid/uuid-v4-from-bytes (&buffer)
              assert= true $ result:err? $ calcit.std.uuid/uuid-v4-from-bytes
                &buffer 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15
              assert= true $ result:err? $ calcit.std.uuid/uuid-v4-from-bytes
                &buffer 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17
            :tags $ #{} :unit
        'uuid-v7! $ %{} 'CodeEntry
          :doc "|Generate a canonical lowercase time-ordered RFC 9562 UUIDv7 string using unix-time-ms and 10 cryptographically secure random bytes (Native, JS, and WASI 0.3)."
          :code $ quote $ defn uuid-v7! ()
            let
                ts-ms $ floor $ unix-time-ms
              match (secure-random-bytes 10)
                (:err err)
                  raise $ str "|uuid-v7! failed to read secure random bytes: " err
                (:ok rand-bytes)
                  match (uuid-v7-from-parts ts-ms rand-bytes)
                    (:ok u) u
                    (:err err) (raise err)
          :schema $ quote $ Fn (-> String) (:features :io)
          :tests $ [] $ %{} 'TestEntry (:name |generates-valid-time-ordered-v7)
            :code $ quote $ let
                u1 $ calcit.std.uuid/uuid-v7!
                u2 $ calcit.std.uuid/uuid-v7!
              assert= 36 $ &str:count u1
              assert= true $ calcit.std.uuid/valid-uuid? u1
              assert= true $ calcit.std.uuid/valid-uuid? u2
              assert=
                Some $ assert-type 7 UInt8
                calcit.std.uuid/uuid-version u1
              assert= false $ = u1 u2
              match (calcit.std.uuid/uuid-v7-timestamp-ms u1)
                (:none) (raise "|expected uuid-v7-timestamp-ms to return Some")
                (:some ts1)
                  match (calcit.std.uuid/uuid-v7-timestamp-ms u2)
                    (:none) (raise "|expected uuid-v7-timestamp-ms to return Some")
                    (:some ts2)
                      do
                        assert= true $ >= ts1 1700000000000
                        assert= true $ <= ts1 ts2
            :tags $ #{} :clock
        'uuid-v7-from-parts $ %{} 'CodeEntry
          :doc "|Deterministically construct a canonical lowercase time-ordered RFC 9562 UUIDv7 string from a 48-bit Unix epoch millisecond timestamp (Number or Int64 in 0..281474976710655) and 10 random bytes."
          :code $ quote $ defn uuid-v7-from-parts (ts-ms rand-bytes)
            if
              not= (.len rand-bytes) 10
              Result :err $ str "|uuid-v7-from-parts expected 10 random bytes, got " $ .len rand-bytes
              match (number->int64 ts-ms)
                (:err _)
                  Result :err $ str "|uuid-v7-from-parts expected an exact integer millisecond timestamp in 0..281474976710655, got " ts-ms
                (:ok ts-i64)
                  if
                    or (< ts-i64 0) (> ts-i64 281474976710655)
                    Result :err $ str "|uuid-v7-from-parts timestamp out of 48-bit range 0..281474976710655: " ts-i64
                    let
                        ts-hex $ format-ts48-hex ts-i64
                        r-hex $ buffer->hex rand-bytes
                        p1 $ &str:slice ts-hex 0 8
                        p2 $ &str:slice ts-hex 8 12
                        p3 $ &str:concat |7 $ &str:slice r-hex 1 4
                        var-ch $ variant10-nibble $ &str:slice r-hex 4 5
                        p4 $ &str:concat var-ch $ &str:slice r-hex 5 8
                        p5 $ &str:slice r-hex 8 20
                      Result :ok $ str p1 |- p2 |- p3 |- p4 |- p5
          :schema $ quote $ Fn Number Buffer
            -> $ Result String String
          :tests $ [] $ %{} 'TestEntry (:name |rfc9562-v7-vectors-ordering-and-errors)
            :code $ quote $ let
                rfc-rand $ &buffer 12 195 24 196 220 12 12 7 57 143
                zeros10 $ &buffer 0 0 0 0 0 0 0 0 0 0
                ones10 $ &buffer 255 255 255 255 255 255 255 255 255 255
                ts-i64 $ assert-type 1645557742000 Int64
              assert= (Result :ok |017f22e2-79b0-7cc3-98c4-dc0c0c07398f) (calcit.std.uuid/uuid-v7-from-parts 1645557742000 rfc-rand)
              assert= (Result :ok |017f22e2-79b0-7cc3-98c4-dc0c0c07398f)
                calcit.std.uuid/uuid-v7-from-parts ts-i64 $ &buffer 252 195 216 196 220 12 12 7 57 143
              assert= (Result :ok |00000000-0000-7000-8000-000000000000) (calcit.std.uuid/uuid-v7-from-parts 0 zeros10)
              assert= (Result :ok |ffffffff-ffff-7fff-bfff-ffffffffffff) (calcit.std.uuid/uuid-v7-from-parts 281474976710655 ones10)
              match (calcit.std.uuid/uuid-v7-from-parts 1700000000000 ones10)
                (:err err) (raise err)
                (:ok earlier)
                  match (calcit.std.uuid/uuid-v7-from-parts 1700000000001 zeros10)
                    (:err err) (raise err)
                    (:ok later)
                      do
                        assert= true $ < (.compare earlier later) 0
                        assert= true $ calcit.std.uuid/valid-uuid? earlier
                        assert= true $ calcit.std.uuid/valid-uuid? later
                        assert=
                          Some $ assert-type 7 UInt8
                          calcit.std.uuid/uuid-version earlier
                        assert= (Some 1700000000000) (calcit.std.uuid/uuid-v7-timestamp-ms earlier)
                        assert= (Some 1700000000001) (calcit.std.uuid/uuid-v7-timestamp-ms later)
              assert= true $ result:err? $ calcit.std.uuid/uuid-v7-from-parts -1 zeros10
              assert= true $ result:err? $ calcit.std.uuid/uuid-v7-from-parts 281474976710656 zeros10
              assert= true $ result:err? $ calcit.std.uuid/uuid-v7-from-parts 100.5 zeros10
              assert= true $ result:err? $ calcit.std.uuid/uuid-v7-from-parts 100
                &buffer 1 2 3 4 5 6 7 8 9
              assert= true $ result:err? $ calcit.std.uuid/uuid-v7-from-parts 100
                &buffer 1 2 3 4 5 6 7 8 9 10 11
            :tags $ #{} :unit
        'uuid-v7-timestamp-ms $ %{} 'CodeEntry
          :doc "|Extract the 48-bit Unix epoch millisecond timestamp from a valid RFC 9562 UUIDv7 string, or None for non-v7/invalid inputs."
          :code $ quote $ defn uuid-v7-timestamp-ms (s)
            match (normalize-uuid-shape s)
              (:none) None
              (:some lower)
                match (uuid-version lower)
                  (:none) None
                  (:some ver)
                    if
                      not= ver $ assert-type 7 UInt8
                      , None $ let
                          ts-hex $ &str:concat (&str:slice lower 0 8) (&str:slice lower 9 13)
                        loop
                            i 0
                            acc 0
                          if (&>= i 12) (Some acc)
                            match
                              hex-char->nibble $ &str:slice ts-hex i $ &+ i 1
                              (:some nib)
                                recur (&+ i 1)
                                  &+ (&* acc 16) nib
                              (:none) None
          :schema $ quote $ Fn String
            -> $ Option Number
          :tests $ [] $ %{} 'TestEntry (:name |extract-v7-timestamp)
            :code $ quote $ do
              assert= (Some 1645557742000) (calcit.std.uuid/uuid-v7-timestamp-ms |017f22e2-79b0-7cc3-98c4-dc0c0c07398f)
              assert= (Some 1645557742000) (calcit.std.uuid/uuid-v7-timestamp-ms |017F22E2-79B0-7CC3-98C4-DC0C0C07398F)
              assert= (Some 0) (calcit.std.uuid/uuid-v7-timestamp-ms |00000000-0000-7000-8000-000000000000)
              assert= (Some 281474976710655) (calcit.std.uuid/uuid-v7-timestamp-ms |ffffffff-ffff-7fff-bfff-ffffffffffff)
              assert= None $ calcit.std.uuid/uuid-v7-timestamp-ms |919108f7-52d1-4320-9bac-f847db4148a8
              assert= None $ calcit.std.uuid/uuid-v7-timestamp-ms calcit.std.uuid/nil-uuid
            :tags $ #{} :unit
        'uuid-version $ %{} 'CodeEntry
          :doc "|Extract the RFC 9562 version number (1..8 as UInt8) from a valid standard UUID string. Returns None for Nil/Max UUIDs or invalid strings."
          :code $ quote $ defn uuid-version (s)
            match (normalize-uuid-shape s)
              (:none) None
              (:some lower)
                if
                  or (&= lower nil-uuid) (&= lower max-uuid)
                  , None $ match
                    hex-char->nibble $ &str:slice lower 14 15
                    (:none) None
                    (:some ver)
                      match
                        hex-char->nibble $ &str:slice lower 19 20
                        (:none) None
                        (:some var-nib)
                          if
                            and (&>= ver 1) (&<= ver 8) (&>= var-nib 8) (&<= var-nib 11)
                            match (number->uint8 ver)
                              (:ok u8) (Some u8)
                              (:err _) None
                            , None
          :schema $ quote $ Fn String
            -> $ Option UInt8
          :tests $ [] $ %{} 'TestEntry (:name |rfc9562-versions)
            :code $ quote $ do
              assert=
                Some $ assert-type 4 UInt8
                calcit.std.uuid/uuid-version |919108f7-52d1-4320-9bac-f847db4148a8
              assert=
                Some $ assert-type 4 UInt8
                calcit.std.uuid/uuid-version |919108F7-52D1-4320-ABAC-F847DB4148A8
              assert=
                Some $ assert-type 7 UInt8
                calcit.std.uuid/uuid-version |017f22e2-79b0-7cc3-98c4-dc0c0c07398f
              assert=
                Some $ assert-type 1 UInt8
                calcit.std.uuid/uuid-version |c232ab00-9414-11ec-b3c8-9f6bdeced846
              assert=
                Some $ assert-type 8 UInt8
                calcit.std.uuid/uuid-version |2489e9ad-2ee2-8e00-8ec9-32d5f69181c0
              assert= None $ calcit.std.uuid/uuid-version calcit.std.uuid/nil-uuid
              assert= None $ calcit.std.uuid/uuid-version calcit.std.uuid/max-uuid
              assert= None $ calcit.std.uuid/uuid-version |919108f7-52d1-0320-9bac-f847db4148a8
              assert= None $ calcit.std.uuid/uuid-version |919108f7-52d1-9320-9bac-f847db4148a8
              assert= None $ calcit.std.uuid/uuid-version |919108f7-52d1-4320-cbac-f847db4148a8
              assert= None $ calcit.std.uuid/uuid-version |919108f7-52d1-4320-7bac-f847db4148a8
              assert= None $ calcit.std.uuid/uuid-version |not-a-uuid
            :tags $ #{} :unit
        'valid-uuid? $ %{} 'CodeEntry
          :doc "|Return true if s is a valid RFC 9562 UUID string (versions 1..8 with variant 10xx, or Nil/Max special UUIDs; case-insensitive hex)."
          :code $ quote $ defn valid-uuid? (s)
            match (normalize-uuid-shape s)
              (:none) false
              (:some lower)
                if
                  or (&= lower nil-uuid) (&= lower max-uuid)
                  , true $ .some? $ uuid-version lower
          :schema $ quote $ Fn String (-> Bool)
          :tests $ [] $ %{} 'TestEntry (:name |rfc9562-validation)
            :code $ quote $ do
              assert= true $ calcit.std.uuid/valid-uuid? |919108f7-52d1-4320-9bac-f847db4148a8
              assert= true $ calcit.std.uuid/valid-uuid? |017F22E2-79B0-7CC3-98C4-DC0C0C07398F
              assert= true $ calcit.std.uuid/valid-uuid? calcit.std.uuid/nil-uuid
              assert= true $ calcit.std.uuid/valid-uuid? |FFFFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFFF
              assert= false $ calcit.std.uuid/valid-uuid? |
              assert= false $ calcit.std.uuid/valid-uuid? |017f22e279b07cc398c4dc0c0c07398f
              assert= false $ calcit.std.uuid/valid-uuid? |017f22e2-79b0-7cc3-98c4-dc0c0c07398
              assert= false $ calcit.std.uuid/valid-uuid? |017f22e2-79b0-7cc3-98c4-dc0c0c07398ff
              assert= false $ calcit.std.uuid/valid-uuid? |017f22e2_79b0-7cc3-98c4-dc0c0c07398f
              assert= false $ calcit.std.uuid/valid-uuid? |017f22e2-79b0-7cc3-98c4-dc0c0c07398g
              assert= false $ calcit.std.uuid/valid-uuid? |017f22e2-79b0-0cc3-98c4-dc0c0c07398f
              assert= false $ calcit.std.uuid/valid-uuid? |017f22e2-79b0-9cc3-98c4-dc0c0c07398f
              assert= false $ calcit.std.uuid/valid-uuid? |017f22e2-79b0-7cc3-c8c4-dc0c0c07398f
              assert= false $ calcit.std.uuid/valid-uuid? |ffffffff-ffff-ffff-ffff-fffffffffff0
            :tags $ #{} :unit
        'variant10-nibble $ %{} 'CodeEntry
          :doc "|Internal helper setting the RFC 9562 variant 10xx bits on the high nibble of octet 8."
          :code $ quote $ defn variant10-nibble (ch)
            match (hex-char->nibble ch)
              (:some nib)
                hex-nibble $ bit-or 8 $ bit-and nib 3
              (:none) |8
          :schema $ quote $ Fn String (-> String)
          :tags $ #{} :internal
      :ns $ %{} 'NsEntry $ :code
        quote $ ns calcit.std.uuid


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
    'calcit.std.cirru-edn $ %{} 'FileEntry
      :defs $ {}
        'AstNode $ %{} 'CodeEntry (:doc "|Indexed Cirru syntax node stored in flat arena")
          :code $ quote $ defenum AstNode (:leaf String)
            :list $ List Number
          :examples $ []
          :schema $ quote EnumDef
        'CirruLineFrame $ %{} 'CodeEntry
          :doc "|Active line/paren frame while parsing Cirru indentation and $"
          :code $ quote $ defstruct CirruLineFrame (:depth Number) (:is-dollar Bool)
            :items $ List Number
          :examples $ []
          :schema $ quote StructDef
        'CirruParseResult $ %{} 'CodeEntry
          :doc "|Parsed Cirru AST output storing root list indices and node arena"
          :code $ quote $ defstruct CirruParseResult
            :roots $ List Number
            :nodes $ List calcit.std.cirru-edn/AstNode
          :examples $ []
          :schema $ quote StructDef
        'CirruParseState $ %{} 'CodeEntry (:doc "|Internal parser state for Cirru syntax arena")
          :code $ quote $ defstruct CirruParseState
            :nodes $ List calcit.std.cirru-edn/AstNode
            :stack $ List calcit.std.cirru-edn/CirruLineFrame
            :roots $ List Number
          :examples $ []
          :schema $ quote StructDef
        'CirruTok $ %{} 'CodeEntry (:doc "|Lexical token on a single Cirru line")
          :code $ quote $ defenum CirruTok (:open) (:close) (:dollar) (:atom String)
          :examples $ []
          :schema $ quote EnumDef
        'EdnBuildState $ %{} 'CodeEntry
          :doc "|Arena accumulator while lowering Cirru AST into EdnNode"
          :code $ quote $ defstruct EdnBuildState
            :nodes $ List calcit.std.cirru-edn/EdnNode
          :examples $ []
          :schema $ quote StructDef
        'EdnDoc $ %{} 'CodeEntry (:doc "|Arena-backed parsed Cirru EDN document")
          :code $ quote $ defstruct EdnDoc (:root Number)
            :nodes $ List calcit.std.cirru-edn/EdnNode
          :examples $ []
          :schema $ quote StructDef
        'EdnMapPair $ %{} 'CodeEntry
          :doc "|Key and value EdnNode indices inside an EdnDoc map"
          :code $ quote $ defstruct EdnMapPair (:key Number) (:val Number)
          :examples $ []
          :schema $ quote StructDef
        'EdnNode $ %{} 'CodeEntry
          :doc "|Non-recursive indexed Cirru EDN node referencing child arena indices"
          :code $ quote $ defenum EdnNode (:nil) (:bool Bool) (:number Number) (:tag String) (:string String)
            :vec $ List Number
            :map $ List Number
            :tuple $ List Number
            :set $ List Number
          :examples $ []
          :schema $ quote EnumDef
        'EdnStep $ %{} 'CodeEntry
          :doc "|Result step carrying built EdnNode index and updated EdnBuildState"
          :code $ quote $ defstruct EdnStep (:idx Number) (:st calcit.std.cirru-edn/EdnBuildState)
          :examples $ []
          :schema $ quote StructDef
        'ScanTextStep $ %{} 'CodeEntry (:doc "|Scanned token text and next character cursor")
          :code $ quote $ defstruct ScanTextStep (:text String) (:next Number)
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn CirruParseState AstNode (-> CirruParseState)
        'add-edn-node $ %{} 'CodeEntry
          :doc "|Append an EdnNode to build state returning EdnStep"
          :code $ quote $ defn add-edn-node (st node)
            let
                idx $ &list:count $ :nodes st
                next-st $ assoc st :nodes $ append (:nodes st) node
              EdnStep :idx idx :st next-st
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn CirruParseState (List CirruTok) Number Number Number Number
            -> $ Result CirruParseState String
        'as-bool $ %{} 'CodeEntry (:doc "|Read Bool from EdnNode at idx")
          :code $ quote $ defn as-bool (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:bool v) (Result :ok v)
              _ $ Result :err "|Expected Bool in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result Bool String
        'as-number $ %{} 'CodeEntry (:doc "|Read Number from EdnNode at idx")
          :code $ quote $ defn as-number (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:number v) (Result :ok v)
              _ $ Result :err "|Expected Number in Cirru EDN"
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result (Option String) String
        'as-string $ %{} 'CodeEntry (:doc "|Read String from EdnNode at idx")
          :code $ quote $ defn as-string (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:string s) (Result :ok s)
              _ $ Result :err "|Expected String in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result String String
        'as-tag $ %{} 'CodeEntry
          :doc "|Read Tag string (without leading ':' or quote) from EdnNode at idx"
          :code $ quote $ defn as-tag (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:tag t) (Result :ok t)
              _ $ Result :err "|Expected Tag in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result String String
        'as-tuple $ %{} 'CodeEntry (:doc "|Read Tuple child indices from EdnNode at idx")
          :code $ quote $ defn as-tuple (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:tuple xs) (Result :ok xs)
              _ $ Result :err "|Expected :: Tuple in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result (List Number) String
        'as-vec $ %{} 'CodeEntry (:doc "|Read Vector child indices from EdnNode at idx")
          :code $ quote $ defn as-vec (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:vec xs) (Result :ok xs)
              _ $ Result :err "|Expected [] Vector in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result (List Number) String
        'cat $ %{} 'CodeEntry (:doc "|Concatenate a list of strings")
          :code $ quote $ defn cat (xs)
            foldl xs | $ fn (acc item) (&str:concat acc item)
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn CirruParseState Number (-> CirruParseState)
        'count-leading-spaces $ %{} 'CodeEntry (:doc "|Count leading ASCII space characters in a line")
          :code $ quote $ defn count-leading-spaces (line idx n)
            if (&>= idx n) n $ if
              &=
                &str:slice line idx $ &+ idx 1
                , "| "
              recur line (&+ idx 1) n
              , idx
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn (List AstNode) (List Number) EdnBuildState Number
            -> $ Result EdnStep String
        'fmt-bool $ %{} 'CodeEntry (:doc "|Format Bool literal as Cirru EDN token")
          :code $ quote $ defn fmt-bool (b) (if b |true |false)
          :examples $ []
          :schema $ quote $ Fn Bool (-> String)
        'fmt-map-entries $ %{} 'CodeEntry
          :doc "|Format rendered key/val entry strings into a single-line Cirru EDN map literal"
          :code $ quote $ defn fmt-map-entries (entries)
            if
              &= (&list:count entries) 0
              , |{} $ &str:concat "|{} " $ join-spaces entries
          :examples $ []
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
                wrapped $ format-cirru-edn n true
              &str:slice wrapped 4 $ &- (&str:count wrapped) 1
          :examples $ []
          :schema $ quote $ Fn Number (-> String)
        'fmt-opt-str $ %{} 'CodeEntry
          :doc "|Format Option String as nil or Cirru EDN string token"
          :code $ quote $ defn fmt-opt-str (o)
            match o
              (:none) |nil
              (:some s) (fmt-str s)
          :examples $ []
          :schema $ quote $ Fn (Option String) (-> String)
        'fmt-str $ %{} 'CodeEntry (:doc "|Format String as exact native Cirru EDN token")
          :code $ quote $ defn fmt-str (s)
            let
                wrapped $ format-cirru-edn s true
              &str:slice wrapped 4 $ &- (&str:count wrapped) 1
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn String (-> String)
        'join-spaces $ %{} 'CodeEntry
          :doc "|Join a list of non-empty strings with single spaces"
          :code $ quote $ defn join-spaces (xs)
            foldl xs | $ fn (acc item)
              if (&= acc |) item $ &str:concat (&str:concat acc "| ") item
          :examples $ []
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
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn EdnDoc (List Number) Number Number String
            -> $ Option Number
        'map-pairs $ %{} 'CodeEntry (:doc "|Extract list of EdnMapPair from EdnNode :map")
          :code $ quote $ defn map-pairs (doc map-idx)
            match
              &list:nth (:nodes doc) map-idx
              (:map flat)
                Result :ok $ map-pairs-loop flat 0 (&list:count flat) ([])
              _ $ Result :err "|Expected {} Map in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result (List EdnMapPair) String
        'map-pairs-loop $ %{} 'CodeEntry (:doc "|Build EdnMapPair list from flat map list")
          :code $ quote $ defn map-pairs-loop (flat idx total acc)
            if
              &>= (&+ idx 1) total
              , acc $ recur flat (&+ idx 2) total $ append acc
                EdnMapPair :key (&list:nth flat idx) :val $ &list:nth flat $ &+ idx 1
          :examples $ []
          :schema $ quote $ Fn (List Number) Number Number (List EdnMapPair)
            -> $ List EdnMapPair
        'node-at $ %{} 'CodeEntry (:doc "|Fetch EdnNode at index")
          :code $ quote $ defn node-at (doc idx)
            &list:nth (:nodes doc) idx
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number (-> EdnNode)
        'parse-cirru-ast $ %{} 'CodeEntry (:doc "|Parse Cirru source text into CirruParseResult")
          :code $ quote $ defn parse-cirru-ast (text)
            let
                lines $ split-cr-lines text 0 0 (&str:count text) ([])
                init-st $ CirruParseState :nodes ([]) :stack ([]) :roots $ []
              parse-cirru-ast-lines lines 0 (&list:count lines) init-st
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
                assert= true $ result:err? $ calcit.std.cirru-edn/parse-cirru-edn-doc "|\"unclosed"
                assert= true $ result:err? $ calcit.std.cirru-edn/parse-cirru-edn-doc |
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn String Number Number (List CirruTok)
            -> $ Result (List CirruTok) String
      :ns $ %{} 'NsEntry
        :doc "|Pure Static Core Cirru EDN parser and leaf formatter for WASI components"
        :code $ quote $ ns calcit.std.cirru-edn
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
          :doc "|Create Date object from ISO year, week, and weekday. Args: year, week (1-53), day (0-6, 0=Sunday, 1=Monday, ..., 6=Saturday). Example: (from-ywd 2024 1 1)"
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
          :doc "|Append content followed by a trailing newline (\\n) to end of file, creating the file if it does not exist. Args: file path, content string. Example: (append-file! \"log.txt\" \"New log entry\")"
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
          :examples $ []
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
          :examples $ []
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
          :doc "|通过 native 模块递归列出文件路径（仅文件、不含目录），返回 List<String>，失败抛错；若需跨后端 Result<List<FsPath>, String> 且包含目录项，请直接使用 Calcit core (.walk-dir (fs:path path))。"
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
            %{} 'TestEntry (:expect-trap |walk_dir_calcit_ffi_v1) (:name |missing-path-throws)
              :code $ quote $ calcit.std.fs/walk-dir |tests/fixtures/read-contracts/missing.txt
              :tags $ #{} :filesystem :unit
        'walk-dir! $ %{} 'CodeEntry
          :doc "|已弃用的兼容入口，请改用 walk-dir（仅文件）或 Calcit core (.walk-dir (fs:path path))（含目录且返回 Result）；遍历失败仍抛错。"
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
          :doc "|转发至 Calcit core 的 (.write-text! (fs:path name) content)，成功返回 Unit，失败抛出异常；新代码请直接使用 (.write-text! (fs:path path) content) 获取显式 Result<Unit, String>。"
          :code $ quote $ defn write-file! (name content)
            match
              .write-text! (fs:path name) content
              (:ok _) &unit
              (:err message) (raise message)
          :examples $ []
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
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.fs
          :require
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
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns calcit.std.hash
          :require
            calcit.std.$meta :refer $ calcit-dirname
            calcit.std.util :refer $ get-dylib-path decode-string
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
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Option Number
          :tags $ #{} :internal
        'join-path $ %{} 'CodeEntry
          :doc "|Join multiple path segments into a complete path, handling separators automatically. Example: (join-path ([] \"/home\" \"user\" \"documents\" \"file.txt\"))"
          :code $ quote $ defn join-path (xs)
            decode-string $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |join_path & xs
          :examples $ [] $ quote
            join-path $ [] |/home |user |documents |file.txt
          :schema $ quote $ Fn (List String) (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |checked-join)
            :code $ quote $ assert= |a/b/c.txt
              calcit.std.path/join-path $ [] |a |b |c.txt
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
        'path-extname $ %{} 'CodeEntry
          :doc "|Return the file extension including the leading dot (e.g. \".txt\"), or \"\" when absent. Pure Static Core across Native, JS, and WASM."
          :code $ quote $ defn path-extname (p)
            match (find-ext-dot-index p)
              (:some idx)
                &str:slice p idx $ &str:count p
              (:none) |
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
        'ProcessResult $ %{} 'CodeEntry
          :doc "|Structured synchronous process execution result with exit-code (Number; -1 when terminated by signal without an exit code), success? (Bool), stdout (String), and stderr (String)."
          :code $ quote $ defstruct ProcessResult (:exit-code Number) (:stderr String) (:stdout String) (:success? Bool)
          :examples $ []
          :schema $ quote StructDef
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
          :doc "|Execute a command from a List<String> with optional working directory (defaults to ./). Returns Result<ProcessResult, String>: non-zero exit status returns Result :ok with :success? false and :exit-code; empty command, spawn failure, or non-UTF-8 output returns Result :err."
          :code $ quote $ defn execute-result! (command dir)
            match
              &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_std) |execute_command_result (.unwrap-or dir |./) command
              (:ok raw)
                match (try-decode-map-as raw ProcessResult)
                  (:ok result) (Result :ok result)
                  (:err message)
                    raise $ str "|FFI result decode failed: " message
              (:err raw)
                Result :err $ decode-string raw
              _ $ raise "|FFI result decode failed: unexpected execute_command_result variant"
          :examples $ [] $ quote
            calcit.std.process/execute-result! ([] |echo |hi) None
          :schema $ quote $ Fn (List String) (Option String)
            -> $ Result ProcessResult String
            :features :js-ffi
          :tests $ []
            %{} 'TestEntry (:name |zero-exit-structured-result)
              :code $ quote $ assert=
                Result :ok $ calcit.std.process/ProcessResult :exit-code 0 :success? true :stdout "|hi\n" :stderr |
                calcit.std.process/execute-result! ([] |echo |hi) None
              :tags $ #{} :unit
            %{} 'TestEntry (:name |nonzero-exit-preserves-code-and-streams)
              :code $ quote $ assert=
                Result :ok $ calcit.std.process/ProcessResult :exit-code 7 :success? false :stdout |out :stderr |err
                calcit.std.process/execute-result! ([] |sh |-c "|printf out; printf err >&2; exit 7") None
              :tags $ #{} :unit
            %{} 'TestEntry (:name |custom-cwd-and-operational-errors)
              :code $ quote $ let
                  cwd-res $ calcit.std.process/execute-result! ([] |sh |-c "|test -f native-capabilities.md") (Some |docs)
                  empty-res $ calcit.std.process/execute-result! ([]) None
                  missing-res $ calcit.std.process/execute-result! ([] |/nonexistent-calcit-std-bin-xyz) None
                assert=
                  Result :ok $ calcit.std.process/ProcessResult :exit-code 0 :success? true :stdout | :stderr |
                  , cwd-res
                assert= true $ match empty-res
                  (:err _) true
                  (:ok _) false
                assert= true $ match missing-res
                  (:err _) true
                  (:ok _) false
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
            calcit.std.util :refer $ get-dylib-path decode-string decode-string-list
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
        'approx-eq? $ %{} 'CodeEntry
          :doc "|Return true when numbers a and b differ by at most eps (|a - b| <= eps). Pure Static Core across Native, JS, and WASM."
          :code $ quote $ defn approx-eq? (a b eps)
            &<=
              abs $ &- a b
              , eps
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn (List Number) Number Number String (-> String)
        'clamp $ %{} 'CodeEntry
          :doc "|Clamp number x into the inclusive range [lo, hi]."
          :code $ quote $ defn clamp (x lo hi)
            cond
                &< x lo
                , lo
              (&> x hi) hi
              true x
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn Number (-> String)
        'in-range? $ %{} 'CodeEntry
          :doc "|Return true when number x lies within the inclusive range [lo, hi]."
          :code $ quote $ defn in-range? (x lo hi)
            and (&>= x lo) (&<= x hi)
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
            assert= |a/b $ join-path $ [] |a |b
            assert= |a $ join-path $ [] |a
            assert= |a/b/c $ join-path $ [] |a |b |c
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
            %{} 'TestEntry (:expect-trap "|FFI result decode failed") (:name |rejects-string)
              :code $ quote $ decode-bool |true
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
            %{} 'TestEntry (:expect-trap "|FFI result decode failed") (:name |rejects-string)
              :code $ quote $ decode-number |3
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
            %{} 'TestEntry (:expect-trap "|FFI result decode failed") (:name |rejects-number)
              :code $ quote $ decode-string 1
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
            %{} 'TestEntry (:expect-trap "|FFI result decode failed") (:name |rejects-mixed-list)
              :code $ quote $ decode-string-list ([] |a 1)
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
            %{} 'TestEntry (:expect-trap "|FFI result decode failed") (:name |rejects-string-value)
              :code $ quote $ decode-tag-number-map
                {} $ :a |one
              :tags $ #{} :unit
        'decode-unit $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defmacro decode-unit (raw)
            quasiquote $ match
              try-decode-map-as ~raw $ Option Unit
              (:ok _) &unit
              (:err message)
                raise $ str "|FFI result decode failed: " message
          :examples $ []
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

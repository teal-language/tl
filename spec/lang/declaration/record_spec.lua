local util = require("spec.util")

local function array_or_tuple(i, arr, not_arr)
   if i == 2 or i == 5 then
      return string.format("{%s}\n", arr)
   elseif i == 3 or i == 6 then
      return string.format("{%s, %s}\n", arr, arr)
   else
      return (not_arr or "") .. "\n"
   end
end

local function array_tuple_neither(i, arr, tuple, neither)
   if i == 2 or i == 5 then
      return (arr or "") .. "\n"
   elseif i == 3 or i == 6 then
      return (tuple or "") .. "\n"
   else
      return (neither or "") .. "\n"
   end
end

for i, name in ipairs({"records", "arrayrecords", "tuplerecords", "interfaces", "arrayinterfaces", "tupleinterfaces"}) do
   local statement = select(i, "record", "record", "record", "interface", "interface", "interface")
   describe("#" .. name, function()
      it("can be declared with 'local type'", util.check([[
         local type Point = ]]..statement..[[ ]]..array_or_tuple(i, "Point")..[[
            x: number
            y: number
         end

         local p: Point = {}
         p.x = 12
         p.y = 12
      ]]))

      it("can be declared with 'local "..statement.."'", util.check([[
         local ]]..statement..[[ Point ]]..array_or_tuple(i, "Point")..[[
            x: number
            y: number
         end

         local p: Point = {}
         p.x = 12
         p.y = 12
      ]]))

      it("produces a nice error when declared with bare 'local'", util.check_syntax_error([[
         local Point = ]]..statement..[[ ]]..array_or_tuple(i, "Point")..[[
            x: number
            y: number
         end

         local p: Point = {}
         p.x = 12
         p.y = 12
      ]], {
         { y = 1, msg = "syntax error: this syntax is no longer valid; use 'local "..statement.." Point'" },
      }))

      it("produces a nice error when attempting to nest in a table", util.check_syntax_error([[
         local t = {
            Point = ]]..statement..[[ ]]..array_or_tuple(i, "Point")..[[
               x: number
               y: number
            end
         }
      ]], {
         { y = 2, msg = (statement == "interface"
                         and "syntax error: cannot declare interface inside a table; use a statement"
                         or  "syntax error: this syntax is no longer valid; declare nested record inside a record") },
      }))

      it("accepts "..statement.." as soft keyword", util.check([[
         local ]]..statement..[[ = 2
         local t = {
            ]]..statement..[[ = ]]..statement..[[,
         }
      ]]))

      it("can be declared with 'global type'", util.check([[
         global type Point = ]]..statement..[[ ]]..array_or_tuple(i, "Point")..[[
            x: number
            y: number
         end

         local p: Point = {}
         p.x = 12
         p.y = 12
      ]]))

      it("can be declared with 'global "..statement.."'", util.check([[
         global ]]..statement..[[ Point ]]..array_or_tuple(i, "Point")..[[
            x: number
            y: number
         end

         local p: Point = {}
         p.x = 12
         p.y = 12
      ]]))

      if statement == "interface" then
         it("can have self-references", util.check([[
            local interface SLAXML
               parse: function(self: SLAXML, xml: string, anotherself: SLAXML)
            end

            local myxml = io.open('my.xml'):read('*all')
            local slaxml: SLAXML = {}
            slaxml:parse(myxml, slaxml)
         ]]))
      else
         it("can have self-references", util.check([[
            local ]]..statement..[[ SLAXML ]]..array_or_tuple(i, "SLAXML")..[[
               parse: function(self: SLAXML, xml: string, anotherself: SLAXML)
            end

            local myxml = io.open('my.xml'):read('*all')
            SLAXML:parse(myxml, SLAXML)
         ]]))
      end

      it("can have circular type dependencies", util.check([[
         local type R = ]]..statement..[[ ]]..array_or_tuple(i, "S")..[[
            foo: S
         end

         local type S = ]]..statement..[[ ]]..array_or_tuple(i, "R")..[[
            foo: R
         end

         local function id(r: R): R
            return r
         end
      ]]))

      it("recursive types don't trip up the resolver", util.check([[
         local type EmptyString = enum "" end
         local ]]..statement..[[ ltn12 ]]..array_or_tuple(i, "ltn12")..[[
            type FancySource = function<T>(): T|EmptyString, string|FancySource<T>
         end
         return ltn12
      ]]))

      it("can overload functions", util.check([[
         global type love_graphics = ]]..statement..[[ ]]..array_or_tuple(i, "love_graphics")..[[
            print: function(text: string, x: number, y: number, r?: number, sx?: number, sy?: number, ox?: number, oy?: number, kx?: number, ky?: number)
            print: function(coloredtext: {any}, x: number, y: number, r?: number, sx?: number, sy?: number, ox?: number, oy?: number, kx?: number, ky?: number)
         end

         global type love = ]]..statement..[[ ]]..array_or_tuple(i, "love")..[[
            graphics: love_graphics
         end
      ]] .. (statement ~= "interface" and [[
         global function main()
            love.graphics.print("Hello world", 100, 100)
         end
      ]] or "")))

      it("cannot overload other things", util.check_syntax_error([[
         global type love_graphics = ]]..statement..[[ ]]..array_or_tuple(i, "love_graphics")..[[
            print: number
            print: string
         end
      ]], {
         { msg = "attempt to redeclare field 'print' (only functions can be overloaded)" }
      }))

      it("enum check in overloaded function", util.check_type_error([[
         local enum E
            "a"
            "b"
            "c"
         end
         local type R = ]]..statement..[[ ]]..array_or_tuple(i, "number")..[[
            f: function(enums: {E})
            f: function(tuple: {string, number})
         end
         local r: R
         r.f({"a", "b", "x"})
      ]], {
         { y = 11, msg = "argument 1: string \"x\" is not a member of E" }
      }))

      it("can report an error on unknown types in polymorphic definitions", util.check_type_error([[
         -- this reports an error
         local type R = ]]..statement..[[ ]]..array_or_tuple(i, "R")..[[
            u: function(): UnknownType
            u: function(): string
         end

         local function f(r: R): R
            return r
         end
      ]], {
         { y = 3, msg = "unknown type UnknownType"},
      }))

      it("can report an error on unknown types in polymorphic definitions in any order", util.check_type_error([[
         -- this reports an error
         local type R = ]]..statement..[[ ]]..array_or_tuple(i, "R")..[[
            u: function(): string
            u: function(): UnknownType
         end

         local function f(r: R): R
            return r
         end
      ]], {
         { y = 4, msg = "unknown type UnknownType"},
      }))

      it("can produce an intersection type for polymorphic functions", util.check([[
         local type requests = ]]..statement..[[ ]]..array_or_tuple(i, "requests")..[[

            type RequestOpts = ]]..statement..[[
               {string}
               url: string
            end

            type Response = ]]..statement..[[ ]]..array_or_tuple(i, "Response")..[[
               status_code: number
            end

            get: function(string): Response
            get: function(string, RequestOpts): Response
            get: function(RequestOpts): Response
         end

         local r: requests = {}
         local resp = r.get("hello")
      ]]))

      it("can check the arity of polymorphic functions", util.check_type_error([[
         local type requests = ]]..statement..[[ ]]..array_or_tuple(i, "requests")..[[

            type RequestOpts = ]]..statement..[[ --
               {string}
               url: string
            end

            type Response = ]]..statement..[[ ]]..array_or_tuple(i, "Response")..[[
               status_code: number
            end

            get: function(string): Response
            get: function(string, RequestOpts): Response
            get: function(RequestOpts): Response
         end

         local r: requests = {}
         local resp = r.get("hello", 123, 123)
      ]], {
        { y = 18, x = 28, msg = "wrong number of arguments (given 3, expects 1 or 2)" }
      }))

      it("can be nested", function()
         util.mock_io(finally, {
            ["req.d.tl"] = [[
               local type requests = record

                  type RequestOpts = ]]..statement..[[ --
                     {string}
                     url: string
                  end

                  type Response = ]]..statement..[[ ]]..array_or_tuple(i, "Response")..[[
                     status_code: number
                  end

                  get: function(string): Response
                  get: function(string, RequestOpts): Response
                  get: function(RequestOpts): Response
               end

               return requests
            ]],
         })
         util.run_check_type_error([[
            local req = require("req")

            local r = req.get("http://example.com")
            print(r.status_code)
            print(r.status_coda)
         ]], {
            { msg = (statement == "interface")
                    and "invalid key 'status_coda' in 'r' of interface type Response"
                    or  "invalid key 'status_coda' in record 'r' of type Response"
            }
         })
      end)

      it("can be nested with shorthand syntax", function()
         util.mock_io(finally, {
            ["req.d.tl"] = [[
               local type requests = record

                  ]]..statement..[[ RequestOpts
                     {string}
                     url: string
                  end

                  ]]..statement..[[ Response ]]..array_or_tuple(i, "Response")..[[
                     status_code: number
                  end

                  get: function(string): Response
                  get: function(string, RequestOpts): Response
                  get: function(RequestOpts): Response
               end

               return requests
            ]],
         })
         util.run_check_type_error([[
            local req = require("req")

            local r = req.get("http://example.com")
            print(r.status_code)
            print(r.status_coda)
         ]], {
            { msg = (statement == "interface")
                    and "invalid key 'status_coda' in 'r' of interface type Response"
                    or  "invalid key 'status_coda' in record 'r' of type Response"
            }
         })
      end)

      it(statement.." and enum and not reserved words", util.check([[
         local type foo = ]]..statement..[[ ]]..array_or_tuple(i, "foo")..[[
            ]]..statement..[[: string
            enum: number
         end

         local f: foo = {}

         f.]]..statement..[[ = "hello"
         f.enum = 123
      ]]))

      it("can have nested generic " .. name, util.check([[
         local type Foo = ]]..statement..[[ ]]..array_or_tuple(i, "Foo")..[[
            type Bar = ]]..statement..[[<T> ]]..array_or_tuple(i, "Bar<T>")..[[
               x: T
            end
            example: Bar<string>
         end

         local f: Foo = {}

         f.example = { x = "hello" }
      ]]))

      it("cannot use base type as a type variable", util.check_type_error([[
         local ]]..statement..[[ Foo<integer>
         end
      ]], {
         { y = 1, msg = "cannot use base type name 'integer' as a type variable" },
      }))

      it("can have nested enums", util.check([[
         local type foo = ]]..statement..[[ ]]..array_or_tuple(i, "foo")..[[
            enum Direction
               "north"
               "south"
               "east"
               "west"
            end

            d: Direction
         end

         local f: foo = {}

         local dir: foo.Direction = "north"
         f.d = dir
      ]]))

      it("can have nested generic " .. name .. " with shorthand syntax", util.check([[
         local type foo = ]]..statement..[[ ]]..array_or_tuple(i, "foo")..[[
            ]]..statement..[[ bar<T> ]]..array_or_tuple(i, "bar<T>")..[[
               x: T
            end
            example: bar<string>
         end

         local f: foo = {}

         f.example = { x = "hello" }
      ]]))

      it("can mix nested "..statement.." syntax", util.check([[
         local type foo = ]]..statement..[[ ]]..array_or_tuple(i, "foo")..[[
            ]]..statement..[[ mid<T> ]]..array_or_tuple(i, "mid<T>")..[[
               type bar = ]]..statement..[[ ]]..array_or_tuple(i, "bar")..[[
                  x: T
               end
               z: bar
            end
            example: mid<string>
         end

         local f: foo = {}

         f.example = { z = { x = "hello" } }
      ]]))

      it("can have " .. name .. " in arrayrecords", util.check([[
         local ]]..statement..[[ bar ]]..array_or_tuple(i, "bar")..[[
         end
         local ]]..statement..[[ foo
            { bar }
         end
         local f : foo = { {  } }
      ]]))

      it("nested " .. name .. " in " .. name, util.check_type_error([[
         local ]]..statement..[[ foo ]]..array_or_tuple(i, "foo")..[[
            ]]..statement..[[ bar ]]..array_or_tuple(i, "bar")..[[
            end
         end
         local f : foo = { {  } }
      ]], {
         ({
            { msg = "in local declaration: f: got {{}} (inferred at foo.tl:5:26), expected foo" }, -- records
            nil, -- arrayrecords
            nil, -- tuplerecords
            { msg = "in local declaration: f: got {{}} (inferred at foo.tl:5:26), expected foo" }, -- interfaces
            nil, -- interfaces with arrays
            nil, -- interfaces with tuples
         })[i]
      }))

      it("can have nested enums in " .. name, util.check_type_error([[
         local ]]..statement..[[ foo ]]..array_or_tuple(i, "bar")..[[
            enum bar
               "baz"
            end
         end
         local f : foo = { "baz" }
      ]], {
         ({
            { msg = "in local declaration: f: got {string \"baz\"} (inferred at foo.tl:6:26), expected foo" }, -- records
            nil, -- arrayrecords
            nil, -- tuplerecords
            { msg = "in local declaration: f: got {string \"baz\"} (inferred at foo.tl:6:26), expected foo" }, -- interfaces
            nil, -- interfaces with arrays
            nil, -- interfaces with tuples
         })[i]
      }))

      it("only records can have record methods", util.check_type_error([[
         local ]]..statement..[[ Foo ]]..array_or_tuple(i, "Foo")..[[
         end

         function Foo:example(data: string)
            print(data)
         end
      ]], {
         ({
            nil,
            nil,
            nil,
            { msg = "interfaces are abstract" },
            { msg = "interfaces are abstract" },
            { msg = "interfaces are abstract" },
         })[i]
      }))

      it("only records can have record functions", util.check_type_error([[
         local ]]..statement..[[ Foo ]]..array_or_tuple(i, "Foo")..[[
         end

         function Foo.example(data: string)
            print(data)
         end
      ]], {
         ({
            nil,
            nil,
            nil,
            { msg = "interfaces are abstract" },
            { msg = "interfaces are abstract" },
            { msg = "interfaces are abstract" },
         })[i]
      }))

      it("functions can be implemented in instances", util.check([[
         local ]]..statement..[[ Foo ]]..array_or_tuple(i, "Foo")..[[
            example: function(string)
         end

         local my_f: Foo = {}

         function my_f.example(data: string)
            print(data)
         end
      ]]))

      it("methods can be implemented in instances", util.check([[
         local ]]..statement..[[ Foo ]]..array_or_tuple(i, "Foo")..[[
            example: function(Foo, string)
         end

         local my_f: Foo = {}

         function my_f:example(data: string)
            print(data)
         end
      ]]))

      it("with implement generic functions", util.check_type_error([[
         local type Foo = ]]..statement..[[ ]]..array_or_tuple(i, "Foo")..[[
            type bar = function<T>(T)
            example: bar<string>
         end

         function Foo.example(data: string)
            print(data)
         end
      ]], {
         ({
            nil,
            nil,
            nil,
            { msg = "interfaces are abstract" },
            { msg = "interfaces are abstract" },
            { msg = "interfaces are abstract" },
         })[i]
      }))

      it("can use where with generic types", util.check([[
         local type Success = ]]..statement..[[<T> ]]..array_tuple_neither(i, "is {integer}", "is {integer, integer}", "")..[[
            where self.error == false

            error: boolean
            value: T
         end

         local type Failure = ]]..statement..[[<T> ]]..array_tuple_neither(i, "is {integer}", "is {integer, integer}", "")..[[
            where self.error == true

            error: boolean
            value: T
         end

         local function ok<T>(value: T): Success<T>
            return {
               error = false,
               value = value,
            }
         end

         local function fail<T>(value: T): Failure<T>
            return {
               error = true,
               value = value,
            }
         end

         local type Maybe<T> = Success<T> | Failure<T>

         local function call_me<T>(maybe: Maybe<T>)
            if maybe is Success<T> then
               print("hello, " .. tostring(maybe.value))
            end
         end

         call_me(ok(8675309))
         call_me(fail(911))
      ]]))

      if statement == "record" then
         it("does not produce an esoteric type error (#167)", util.check_type_error([[
            local type foo = ]]..statement..[[ ]]..array_or_tuple(i, "foo")..[[
               type bar = function<T>(T)
               example: bar<string>
            end

            foo.example = function(data: string)
               print(data)
            end as bar<string>
         ]], {
            -- this is expected, because bar is local to foo
            { y = 8, x = 20, msg = "unknown type bar<string>" },
         }))
      else
         it("does not produce an esoteric type error (#167)", util.check_type_error([[
            local type foo = ]]..statement..[[ ]]..array_or_tuple(i, "foo")..[[
               type bar = function<T>(T)
               example: bar<string>
            end

            local f: foo = {}
            f.example = function(data: string)
               print(data)
            end as bar<string>
         ]], {
            -- this is expected, because bar is local to foo
            { y = 9, x = 20, msg = "unknown type bar<string>" },
         }))
      end

      it("can cast generic member using full path of type name", util.check([[
         local type foo = ]]..statement..[[ ]]..array_or_tuple(i, "foo")..[[
            type bar = function<T>(T)
            example: bar<string>
         end

         local f: foo = {}
         f.example = function(data: string)
            print(data)
         end as foo.bar<string>
      ]]))

      it("can export types as nested " .. name, function()
         util.mock_io(finally, {
            ["req.d.tl"] = [[
               local record requests

                  type RequestOpts = ]]..statement..[[
                     {string}
                     url: string
                  end

                  type Response = ]]..statement..[[ ]]..array_or_tuple(i, "Response")..[[
                     status_code: number
                  end

                  get: function(string): Response
                  get: function(string, RequestOpts): Response
                  get: function(RequestOpts): Response
               end

               return requests
            ]],
         })
         return util.check([[
            local req = require("req")

            local function f(): req.Response
               return req.get("http://example.com")
            end

            print(f().status_code)
         ]])()
      end)

      it("can reexport types as nested " .. name, function()
         util.mock_io(finally, {
            ["inner.tl"] = [[
               local record inner
                  ]]..statement..[[ SubType<K> ]]..array_or_tuple(i, "integer")..[[
                     item: K
                  end
               end

               return inner
            ]],
            ["outer.tl"] = [[
               local core = require("inner")

               local record mod
                  f: string
                  type SubType<K> = core.SubType<K>
               end

               return mod
            ]],
         })
         util.run_check_type_error([[
            local mod = require("outer")

            print(mod.f)
            local v: mod.SubType<integer> = {
               item = "hello"
            }
         ]], {
            { msg = 'in record field: item: got string "hello", expected integer' }
         })
      end)

      it("resolves aliasing of nested " .. name .. " (see #400)", util.check([[
         local ]]..statement..[[ Foo ]]..array_or_tuple(i, "Foo")..[[
            ]]..statement..[[ Bar ]]..array_or_tuple(i, "Bar")..[[
            end
         end
         local function func(_f: Foo.Bar) end

         local tab = { Foo = Foo }

         local x: tab.Foo.Bar
         func(x)
      ]]))

      it("resolves nested type aliases (see #416)", util.check([[
         local type A = number
         local ]]..statement..[[ Foo ]]..array_or_tuple(i, "Foo")..[[
            type B = A
         end

         local foo: Foo.B
         print(foo)
      ]]))

      it("resolves nested type aliases to other aliases (see #527)", util.check([[
         local ]]..statement..[[ M
            type Type1 = number
            type Type2 = Type1
         end

         local function map<E>(arr: {E}): {E: number}
         end

         local arr: {M.Type2} = {}
         local var: {M.Type2: number} = map(arr)
      ]]))

      it("can use nested type aliases as types (see #416)", util.check_type_error([[
         local ]]..statement..[[ F1 ]]..array_or_tuple(i, "F1")..[[
            ]]..statement..[[ A ]]..array_or_tuple(i, "A")..[[
               x: number
            end
            type C1 = A
            ]]..statement..[[ F2 ]]..array_or_tuple(i, "F2")..[[
               type C2 = C1
               ]]..statement..[[ F3 ]]..array_or_tuple(i, "F3")..[[
                  type C3 = C2
               end
            end
         end

         -- Let's use nested type aliases as types

         local foo: F1.F2.F3.C3 = {}
         foo.x = 123          -- correctly works
         foo.x = "hello"      -- correctly fails, with "got string, expected number"
      ]], {
         { y = 18, msg = 'got string "hello", expected number' },
      }))

      if statement == "record" then
         it("cannot use nested type aliases as values (see #416)", util.check_type_error([[
            local ]]..statement..[[ F1 ]]..array_or_tuple(i, "F1")..[[
               ]]..statement..[[ A ]]..array_or_tuple(i, "C1")..[[
                  x: number
               end
               type C1 = A
               ]]..statement..[[ F2 ]]..array_or_tuple(i, "C2")..[[
                  type C2 = C1
                  ]]..statement..[[ F3 ]]..array_or_tuple(i, "C3")..[[
                     type C3 = C2
                  end
               end
            end

            -- Let's use nested type aliases as prototypes

            F1.C1.x = 2

            local proto = F1.F2.F3.C3

            proto.x = 2
         ]], {
            { y = 16, msg = "cannot use a type definition as a concrete value" },
            { y = 18, msg = "cannot use a type definition as a concrete value" },
            { y = 20, msg = "cannot use a type definition as a concrete value" },
         }))
      else
         it("cannot use nested type aliases as values (see #416)", util.check_type_error([[
            local ]]..statement..[[ F1 ]]..array_or_tuple(i, "F1")..[[
               ]]..statement..[[ A ]]..array_or_tuple(i, "C1")..[[
                  x: number
               end
               type C1 = A
               ]]..statement..[[ F2 ]]..array_or_tuple(i, "C2")..[[
                  type C2 = C1
                  ]]..statement..[[ F3 ]]..array_or_tuple(i, "C3")..[[
                     type C3 = C2
                  end
               end
            end

            -- Let's use nested type aliases as prototypes

            F1.C1.x = 2

            local proto = F1.F2.F3.C3

            proto.x = 2
         ]], {
            { y = 16, msg = "interfaces are abstract" },
            { y = 18, msg = "interfaces are abstract" },
         }))
      end

      it("can resolve generics partially (see #417)", util.check_types([[
         local ]]..statement..[[ fun ]]..array_or_tuple(i, "fun")..[[
             ]]..statement..[[ iterator<T> ]]..array_or_tuple(i, "iterator<T>")..[[
                 reduce: function<R>(iterator<T>, (function(R, T): R), R): R
             end
             iter: function<T>({T}): iterator<T>
         end

         local f: fun

         local sum = f.iter({ 1, 2, 3, 4 }):reduce(function(a:integer,x:integer): integer
             return a + x
         end, 0)
      ]], {
         { y = 10, x = 16, type = "integer" },
      }))

      it("can have circular type dependencies on nested types", util.check([[
         local type R = ]]..statement..[[ ]]..array_or_tuple(i, "S")..[[
            type R2 = ]]..statement..[[ ]]..array_or_tuple(i, "S.S2")..[[
               foo: S.S2
            end

            foo: S
         end

         local type S = ]]..statement..[[ ]]..array_or_tuple(i, "R")..[[
            type S2 = ]]..statement..[[ ]]..array_or_tuple(i, "R.R2")..[[
               foo: R.R2
            end

            foo: R
         end

         local function id(r: R): R
            return r
         end
      ]]))

      it("can detect errors in type dependencies on nested types", util.check_type_error([[
         local ]]..statement..[[ R ]]..array_or_tuple(i, "R")..[[
            ]]..statement..[[ R2 ]]..array_or_tuple(i, "R2")..[[
               foo: S.S3
            end

            foo: S
         end

         local ]]..statement..[[ S ]]..array_or_tuple(i, "S")..[[
            ]]..statement..[[ S2 ]]..array_or_tuple(i, "S2")..[[
               foo: R.R2
            end

            foo: R
         end

         local function id(r: R): R
            return r
         end
      ]], {
         { y = 3, msg = "unknown type S.S3" }
      }))

      it("can contain reserved words/arbitrary strings with ['table key syntax']", util.check([[
         local ]]..statement..[[ A ]]..array_or_tuple(i, "A")..[=[
            start: number
            ["end"]: number
            [" "]: string
            ['123']: table
            [ [[  "hi"  ]] ]: table
         end
      ]=]))

      it("can be declared as userdata", util.check([[
         local type foo = ]]..statement..[[ ]]..array_or_tuple(i, "foo")..[[
            userdata
            x: number
            y: number
         end
      ]]))

      it("can be declared as userdata with 'is'", util.check([[
         local type foo = ]]..statement..[[ ]]..array_or_tuple(i, "foo")..[[
            is userdata
            x: number
            y: number
         end
      ]]))

      it("cannot be declared as userdata twice", util.check_syntax_error([[
         local type foo = ]]..statement..[[ ]]..array_or_tuple(i, "foo")..[[
            userdata
            userdata
            x: number
            y: number
         end
      ]], {
         { msg = "duplicated 'userdata' declaration" },
      }))

      it("cannot be declared as userdata with 'is' twice", util.check_syntax_error([[
         local type foo = ]]..statement..[[ ]]..array_or_tuple(i, "foo")..[[
            is userdata, userdata
            x: number
            y: number
         end
      ]], {
         { msg = "duplicated 'userdata' declaration" },
      }))

      it("untyped attributes are not accepted (#381)", util.check_syntax_error([[
         local ]]..statement..[[ kons ]]..array_or_tuple(i, "kons")..[[
            any_identifier other_sequence
            aaa bbb
         end
         local k: kons = {}
         print(k)
      ]], {
         { msg = "syntax error: expected ':' for an attribute" },
         { msg = "syntax error: expected ':' for an attribute" },
         { msg = "syntax error: expected ':' for an attribute" },
         { msg = "syntax error: expected ':' for an attribute" },
      }))

      it("catches redeclaration of literal keys", util.check_type_error([[
         local ]]..statement..[[ Foo ]]..array_or_tuple(i, "Foo")..[[
            foo: string
            bar: boolean
         end
         local x: Foo = {
            foo = "hello",
            bar = true,
            foo = "wat",
         }
      ]], {
         { y = 8, msg = "redeclared key foo" }
      }))

      it("catches redeclaration of literal keys, bracket syntax", util.check_type_error([[
         local ]]..statement..[[ Foo ]]..array_or_tuple(i, "Foo")..[[
            foo: string
            bar: boolean
         end
         local x: Foo = {
            ["foo"] = "hello",
            ["bar"] = true,
            ["foo"] = "wat",
         }
      ]], {
         { y = 8, msg = "redeclared key foo" }
      }))

      if statement ~= "interface" then
         it("can use itself in a constructor (regression test for #422)", util.check([[
            local ]]..statement..[[ Foo ]]..array_or_tuple(i, "number")..[[
            end

            function Foo:new(): Foo
               return setmetatable({} as Foo, self as metatable<Foo>)
            end

            local foo = Foo:new()
         ]]))

         it("can use itself in a constructor with dot notation (regression test for #422)", util.check([[
            local ]]..statement..[[ Foo ]]..array_or_tuple(i, "number")..[[
            end

            function Foo.new(): Foo
               return setmetatable({}, Foo as metatable<Foo>)
            end

            local foo = Foo.new()
         ]]))
      end

      it("creation of userdata records should be disallowed (#460)", util.check_type_error([[
         local ]]..statement..[[ Foo ]]..array_or_tuple(i, "number")..[[
            userdata
            a: number
         end
         local foo: Foo = {}
         foo = { a = 1 }
         local function f(foo: Foo) end
         f({})
         f({ a = 2 })
         local bar: Foo
         foo = bar
         f(bar)
      ]], {
         { y = 5, msg = "in local declaration: foo: got {}, expected Foo" },
         { y = 6, msg = "in assignment: record is not a userdata" },
         { y = 8, msg = "argument 1: got {}, expected Foo" },
         { y = 9, msg = "argument 1: record is not a userdata" },
         nil
      }))

      it("reports error on unknown interfaces", util.check_type_error([[
         local ]]..statement..[[ Foo ]]..array_tuple_neither(i, "is {number}, Bongo, Bingo", "is {number, number}, Bongo, Bingo", "is Bongo, Bingo")..[[
            userdata
            a: number
         end
      ]], {
         { y = 1, msg = "unknown type Bongo" },
         { y = 1, msg = "unknown type Bingo" },
      }))

      it("reports error on builtin types used as interfaces (#1152)", util.check_type_error([[
         local ]]..statement..[[ Foo ]]..array_tuple_neither(i, "is {number}, number", "is {number, number}, number", "is number")..[[
            a: number
         end
      ]], {
         { y = 1, msg = "number is not an interface" },
      }))

      it("reports error on each builtin type listed as an interface (#1152)", util.check_type_error([[
         local ]]..statement..[[ Foo ]]..array_tuple_neither(i, "is {number}, string, boolean, integer", "is {number, number}, string, boolean, integer", "is string, boolean, integer")..[[
            a: number
         end
      ]], {
         { y = 1, msg = "string is not an interface" },
         { y = 1, msg = "boolean is not an interface" },
         { y = 1, msg = "integer is not an interface" },
      }))

      it("accepts user-declared interfaces (#1152)", util.check([[
         local interface Bar
         end

         local ]]..statement..[[ Foo ]]..array_tuple_neither(i, "is {number}, Bar", "is {number, number}, Bar", "is Bar")..[[
            a: number
         end

         local x: any
         print(x is Foo)
      ]]))

      it("reports error on type variables in the interface list (#1152)", util.check_type_error([[
         local ]]..statement..[[ Foo<T> ]]..array_tuple_neither(i, "is {number}, T", "is {number, number}, T", "is T")..[[
            a: number
         end
      ]], {
         { y = 1, msg = "T is not an interface" },
      }))

      it("reports error on other builtin types in the interface list (#1152)", util.check_type_error([[
         local ]]..statement..[[ Foo ]]..array_tuple_neither(i, "is {number}, self", "is {number, number}, self", "is self")..[[
            a: number
         end
      ]], {
         { y = 1, msg = "self is not an interface" },
      }))

      it("does not reject 'any' and 'thread' in the interface list (#1152)", util.check([[
         local ]]..statement..[[ Foo ]]..array_tuple_neither(i, "is {number}, any, thread", "is {number, number}, any, thread", "is any, thread")..[[
            a: number
         end
      ]]))


      it("reports error on unexpected generics", util.check_type_error([[
         local ]]..statement..[[ Foo ]]..array_tuple_neither(i, "is {number}", "is {number, number}", "")..[[
         end

         local x: Foo<integer>
      ]], {
         { y = 4, x = 19, msg = "unexpected type argument" },
      }))

      it("reports error on unexpected generics", util.check_type_error([[
         local ]]..statement..[[ Foo<K> ]]..array_tuple_neither(i, "is {number}", "is {number, number}", "")..[[
         end

         local x: Foo<integer, string>
      ]], {
         { y = 4, x = 19, msg = "mismatch in number of type arguments" },
      }))

      it("reports on type variables that shadow other variables (#764)", util.check_warnings([[
         local record Foos
         end

         local record test
             record Foo<Foos>
                 userdata
                 bar : function(self:Foo<Foos>):(string)
                 bar2: function<Foos>(self:Foo<Foos>):(string)
             end
         end

         local x: test.Foo<number>
         x:bar()
         x:bar2()
      ]], {
         { y = 5, x = 25, tag = "redeclaration", msg = "type argument shadows previous declaration of 'Foos'" },
         { y = 8, x = 33, tag = "redeclaration", msg = "type argument shadows previous declaration of 'Foos'" },
         { y = 1, x = 23, tag = "unused", msg = "unused type Foos" },
      }))
   end)
end

describe("arrayrecord", function()
   it("can be declared with is", util.check([[
      local record R1
         is {string}

         x: number
      end

      local v: R1 = { x = 10 }
      v[1] = "hello"
   ]]))

   it("assigning to array produces no warnings", util.check_warnings([[
      local record R1
         {string}

         x: number
      end

      local v: R1 = { x = 10 }
      v[1] = "hello"

      local a: {string} = v
      print(a)
   ]], {}))
end)

describe("tuplerecord", function()
   it("can be declared with is", util.check([[
      local record R1
         is {string, boolean}

         x: number
      end

      local v: R1 = { x = 10 }
      v[1] = "hello"
      v[2] = true
   ]]))

   it("assigning to tuple produces no warnings", util.check_warnings([[
      local record R1
         {string, boolean}

         x: number
      end

      local v: R1 = { x = 10 }
      v[1] = "hello"
      v[2] = true

      local a: {string, boolean} = v
      print(a)
   ]], {}))

   it("assigning incorrect type produces type errors", util.check_type_error([[
      local record R1
         {string, boolean}

         x: number
      end

      local v: R1 = { x = 10 }
      v[1] = false
      v[2] = "world"
   ]], {
      {y = 8, x = 14, msg = 'in assignment: got boolean, expected string'},
      {y = 9, x = 14, msg = 'in assignment: got string "world", expected boolean'}
   }))

   it("assigning outside of tuple bounds produces errors", util.check_type_error([[
      local record R1
         {string, boolean}

         x: number
      end

      local v: R1 = { x = 10 }
      v[0] = "hello"
      v[100] = true
   ]], {
      {y = 8, x = 9, msg = 'index 0 out of range for tuple record R1'},
      {y = 9, x = 9, msg = 'index 100 out of range for tuple record R1'}
   }))
end)

describe("abstract check", function()
   it("for nested interface", util.check_type_error([[
      local record F1
         interface F2
            z: number
         end
      end

      F1.F2.z = 9
   ]], {
      { y = 7, x = 9, msg = "interfaces are abstract", }
   }))

   it("for record definitions inside interfaces", util.check_syntax_error([[
      local interface X
         record Y
            z: number
         end
      end
   ]], {
      { y = 2, x = 10, msg = "interfaces cannot contain record definitions", }
   }))
end)

describe("loop check", function()
   it("nested interfaces extending outer interface", util.check([[
      local interface X
         interface A is X
         end
      end
   ]]))
end)

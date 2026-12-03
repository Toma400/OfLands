import std/strutils
import std/sequtils
import parsetoml
# useful exports
import questionable
export questionable

type NoData* = object
const
  DEFAULT_PATH* = "tiled/"

type
  cmstring* = object # comment string (string with added comments metadata)
    value*    : string
    comments* : seq[string]
  cmstr* = cmstring # alias
proc len*  (cmstr: cmstring)                 : int    = return len(cmstr.comments)
proc `+=`* (cmstr: var cmstring, cm: string)          = add(cmstr.comments, cm)
proc `*!`* (value: string)                   : cmstr  = return cmstring(value: value, comments: newSeq[string]())
proc `$`*  (cmstr: cmstring)                 : string = return cmstr.value
proc `[]`* (cmstr: cmstring, index: int)     : string =
    if uint(index) < uint(len(cmstr)): return cmstr.comments[uint(index)]
    else:                              return ""

proc getStrFromElem* (toml_elem: TomlValueRef): string =
    # empty elem returns ""
    for entry in toml_elem.getElems():
        result = result & $entry.getInt() & ", "
    if len(result) > 1:
      if result[^2..^1] == ", ": result[^2..^1] = "" # cuts the last `, `

proc getFileName* (s: string): string =
    return split(s, {'/', '\\'})[^1]

proc optionalData* [T](source: var T, value: T | NoData, default_fallback: T) =
    # might be good to have .toml/.xml specific system bc it has unique handling of keys/values
    # but the idea is basically checking against it, and falling on fallback if not found
    # non 'optional' thingie would be good too so that each value is declared via proc like in Espirit
    if value of not NoData: source = value
    else:                   source = default_fallback

import std/strutils
import parsetoml

type NoData* = object
const
  DEFAULT_PATH* = "tiled/"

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

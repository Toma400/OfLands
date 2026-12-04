import std/xmlparser
import std/xmltree
import std/tables
import std/strtabs
import std/strformat
import std/strutils
import questionable
import parseutils
import parsecommon
import parseolm
import parsetmx
import parsetoml

# TODO
# - ensure ROADS do not get out of bounds numbers (probably make some lazy skipper for that)

#### TEMPORARY QUICK CONVERTING ####
let til_map = parseTMX("../maps/tamriel.tmx")
let ol_map  = parseOLM("../maps/tamriel.olm")
# let c = comp(til_map, ol_map)
# echo c.text
# for i, v in til_map.locations:
#   if i notin ol_map.locations:
#     echo "Missing:" & v.name
#   elif v != ol_map.locations[i]:
#     echo "==================="
#     echo v
#     echo "-------------------"
#     echo ol_map.locations[i]
#     echo ">>>>>>>>>>>>>>>>>>>"
exportOLM(til_map)
# exportOLM(ol_map)
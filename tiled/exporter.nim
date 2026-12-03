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

# type
#   # MapProperties = object
#   #   compatibility  : string #?
#   #   factions_count : ?int
#   #   start_coords   : ?string
#   #   start_date     : ?string
#     # "factions_count" #? how to get OLM files to work with it
#     # "start_coords" # OPTIONAL
#     # "start_date" # OPTIONAL
#   # IntermediateMap = object
#   #   size: tuple[width, height: int]
#   #   properties: tuple[
#   #       #factions_count : ?int
#   #       start_coords : string, # "" if no field in OLM/TMX file
#   #       start_date   : string, # "" if no field in OLM/TMX file
#   #   ]
#   #   name : string
#     # tileset_images : tuple[
#     #     terrain,
#     #     locations,
#     #     resources,
#     #     factions,
#     #     system
#     #     : string # type
#     # ]
#     # TSX-exclusive --- translating firstgid??
#     # tsx_paths: tuple[
#     #   locations : tuple[id, path: string],
#     #   roads     : tuple[id, path: string] # are they needed??
#     # ]

# const
#   DEFAULT_PATH = "tiled/"
  # CORRECT_VALS : Table[FileType, tuple[setting, val: string]]= { # used to verify TMX/TSX/OLM files *and* provide correct data for new one
  #     TMXfile = (
  #       "orientation": "orthogonal",
  #       "renderorder": "right-down",
  #       "tilewidth": "32",
  #       "tileheight": "32",
  #       "infinite": "0"
  #     )
  # }

# TODO
# - ensure ROADS do not get out of bounds numbers (probably make some lazy skipper for that)

#### TEMPORARY QUICK CONVERTING ####
let til_map = parseTMX("../maps/tamriel.tmx")
let ol_map  = parseOLM("../maps/tamriel.olm")
let c = comp(til_map, ol_map)
echo c.text
# for i, v in til_map.resources:
#   if i notin ol_map.resources:
#     echo "Missing:" & v.name
#   elif v != ol_map.resources[i]:
#     echo "==================="
#     echo v
#     echo "-------------------"
#     echo ol_map.resources[i]
#     echo ">>>>>>>>>>>>>>>>>>>"
exportOLM(til_map)

# TODO:
  # - importOLM parsing of .oll
  # - IntermediateMap having .oll path available and using it for export
  # - making OL recognise it no longer uses .oldata

# proc getCoord(v, w: int): string =
#     let x = int(v/w)
#     let y = v - x*w
#     return fmt"X: {x}, Y: {y}"

# let c = comp(til_map, ol_map)
# echo c.text
# for i, v in til_map.layers.roads:
#   if ol_map.layers.roads[i] != v:
#     echo fmt"i: {getCoord(i, til_map.size.width)}, v1: {v}, v2: {ol_map.layers.roads[i]}"
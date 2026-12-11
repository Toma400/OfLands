import tiled/parsecommon
import tiled/parseolm
import tiled/parsetmx
import std/strformat
import std/strutils
import std/os

# TODO
# - ensure ROADS do not get out of bounds numbers (probably make some lazy skipper for that)

#### TEMPORARY QUICK CONVERTING ####
try:
    if paramCount() == 0:
      while true:
          echo "Enter file that you want to import and be used for export"
          let path    = readLine(stdin)
          if ".tmx" in path:
              exportOLM(parseTMX(fmt"maps/{path}"))
              echo "Map parsed and exported correctly!"
          elif ".olm" in path:
              exportOLM(parseOLM(fmt"maps/{path}"))
              echo "Map parsed and exported correctly!"
          else: echo "Incorrect format. Try again!"
          # # let ol_map  = parseOLM("maps/tamriel.olm")
          # # let c = comp(til_map, ol_map)
          # # echo c.text
          # # for i, v in til_map.locations:
          # #   if i notin ol_map.locations:
          # #     echo "Missing:" & v.name
          # #   elif v != ol_map.locations[i]:
          # #     echo "==================="
          # #     echo v
          # #     echo "-------------------"
          # #     echo ol_map.locations[i]
          # #     echo ">>>>>>>>>>>>>>>>>>>"
          # exportOLM(til_map)
          # # exportOLM(ol_map)
    else: # ran from script
      let path = paramStr(1)
      if ".tmx" in path:
          exportOLM(parseTMX(fmt"maps/{path}"))
          echo "Map parsed and exported correctly!"
      elif ".olm" in path:
          exportOLM(parseOLM(fmt"maps/{path}"))
          echo "Map parsed and exported correctly!"
      quit(QuitSuccess)
except Exception as e:
    echo e.msg
    if paramCount() > 1: quit(QuitFailure)
discard readLine(stdin)
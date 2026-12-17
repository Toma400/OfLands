import std/private/osfiles
import std/private/osdirs
import std/strformat
import std/strutils
import std/sequtils
import std/tables
import std/os
# OL files
import tiled/parsecommon
import tiled/parseolm
import tiled/parsetmx
# libs
import parsecfg
import nigui

let cfg = loadConfig("tiled/exporter.ini")
var pth = if existsDir(getSectionValue(cfg, "", "imp_path")): getSectionValue(cfg, "", "imp_path") else: "tiled"

var tiled_files = map(toSeq(walkFiles(fmt"{pth}/*.tmx")), proc (c: string): string = replace(c, ".tmx", ""))
var used_map : IntermediateMap # map used
var err      : string          # parsing error

# TODO
# - ensure ROADS do not get out of bounds numbers (probably make some lazy skipper for that)

# try:
#     if paramCount() == 0:
#       while true:
#           echo "Enter file that you want to import and be used for export"
#           let path    = readLine(stdin)
#           if ".tmx" in path:
#               exportOLM(parseTMX(fmt"maps/{path}"))
#               echo "Map parsed and exported correctly!"
#           elif ".olm" in path:
#               exportOLM(parseOLM(fmt"maps/{path}"))
#               echo "Map parsed and exported correctly!"
#           else: echo "Incorrect format. Try again!"
#           # # let ol_map  = parseOLM("maps/tamriel.olm")
#           # # let c = comp(til_map, ol_map)
#           # # echo c.text
#           # # for i, v in til_map.locations:
#           # #   if i notin ol_map.locations:
#           # #     echo "Missing:" & v.name
#           # #   elif v != ol_map.locations[i]:
#           # #     echo "==================="
#           # #     echo v
#           # #     echo "-------------------"
#           # #     echo ol_map.locations[i]
#           # #     echo ">>>>>>>>>>>>>>>>>>>"
#           # exportOLM(til_map)
#           # # exportOLM(ol_map)
#     else: # ran from script
#       let path = paramStr(1)
#       if ".tmx" in path:
#           exportOLM(parseTMX(fmt"maps/{path}"))
#           echo "Map parsed and exported correctly!"
#       elif ".olm" in path:
#           exportOLM(parseOLM(fmt"maps/{path}"))
#           echo "Map parsed and exported correctly!"
#       quit(QuitSuccess)
# except Exception as e:
#     echo e.msg
#     if paramCount() > 1: quit(QuitFailure)
# discard readLine(stdin)

# app run
app.init()
var window = newWindow("Of Lands Map Exporter")
window.iconPath = "ol.png"

# containers
var lc_main = newLayoutContainer(Layout_Vertical)
var lc_path = newLayoutContainer(Layout_Horizontal)

# comboboxes
var cb_tfiles = newComboBox(tiled_files)

# button
var bt_import = newButton("Import file")
var bt_export = newButton("Export file")

var lb_export = newLabel("") # export success (or not)
var lb_intro  = newLabel("""

""")

var lb_path    = newLabel("- Not editable in this version -\nEdit `exporter.ini` file in `tiled` directory to change folder used")
var ct_discard = newControl() # control to just separate ^ from v
var tb_path    = newTextBox(pth)

bt_export.enabled = false
tb_path.editable  = false # not editable in this version

# procs
cb_tfiles.onChange = proc (event: ComboBoxChangeEvent) =
    # resets
    bt_export.enabled = false
    lb_export.text    = ""

bt_import.onClick = proc (event: ClickEvent) =
    try:
      used_map = parseTMX(fmt"{cb_tfiles.value}.tmx")
      bt_export.enabled = true
    except Exception as e:
      err = e.msg
    lb_export.text = "" # resets

bt_export.onClick = proc (event: ClickEvent) =
    exportOLM(used_map)
    lb_export.text = "Export successful!" # should be gated behind the above returning positive later

block data:
  lc_path.frame     = newFrame("Search path")
  lb_path.width     = 333
  ct_discard.height = 10
block registeringTemporarilyMessyNiguiStuff:
  block pathContainer:
    lc_path.add(lb_path)
    lc_path.add(ct_discard)
    lc_path.add(tb_path)
  lc_main.add(lc_path) # layout addition
  block looseStuff:
    lc_main.add(cb_tfiles)
    lc_main.add(bt_import)
    lc_main.add(bt_export)
    lc_main.add(lb_export)

window.add(lc_main)

window.show()
app.run()
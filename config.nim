import std/private/osfiles
import std/private/osdirs
import std/httpclient
import std/browsers
import std/strformat
import std/sequtils
import std/strutils
import std/parsecfg
import std/osproc
import std/tables
import std/math
import parsetoml
import system
import nigui
import pixie
import os

import core/kingdom
import game

# TODO
# - "new Faction" with name TextArea

type CHARTYPE = enum
    LETTER, NUMBER, MIXED, ELSE
proc charType(st: string): CHARTYPE =
    var lt, nmb, e : int
    for ch in st:
      if isDigit(ch):          nmb += 1 # pure number
      elif isAlphaNumeric(ch): lt += 1  # pure letter
      else:                    e += 1   # non-typical
    if e > 0: return ELSE
    elif lt > 0:
        if nmb > 0: return MIXED
        else: return LETTER
    elif nmb > 0: return NUMBER # no lt
    else: return ELSE # ""
proc ord(st: string): int = return ord(st[0]) # ord with str->char converter

proc versionStandardise(v: string): tuple[major, minor, fix: int] =
    # standardises non-standard versioning into n.n.n format (n = number, x = letter)
    # versioning options available:
    # - n (0)         = 0.0.0
    # - n.n (0.1)     = 0.1.0
    # - n.x (0.b)     = 0.1.0
    # - n.nx (0.1b)   = 0.1.1
    # - n.n.x (0.1.b) = 0.1.1
    # - n.n.n (0.1.1) = 0.1.1
    let vs = split(v, ".")
    case len(vs):
      of 1:
          if charType(vs[0]) == NUMBER: return (parseInt(vs[0]), 0, 0)
      of 2:
          if charType(vs[0]) == NUMBER: # prerequisite
            case charType(vs[1]):
              of NUMBER: return (parseInt(vs[0]), parseInt(vs[1]), 0)
              of LETTER: return (parseInt(vs[0]), ord(vs[1]) - 65, 0)
              of MIXED:
                  var mr_ver = ""
                  for ch in vs[1]:
                    if charType($ch) == NUMBER: mr_ver = fmt"{mr_ver}{ch}" # expanding minor version
                    else: # letter found, end of versioning
                      return (parseInt(vs[0]), parseInt(mr_ver), ord(ch) - 65)
              else: discard # flows to end (error) return
      of 3:
          if charType(vs[0]) == NUMBER: # prerequisite
            if charType(vs[1]) == NUMBER: # follow up prerequisite
              case charType(vs[2]):
                of NUMBER: return (parseInt(vs[0]), parseInt(vs[1]), parseInt(vs[2]))
                of LETTER: return (parseInt(vs[0]), parseInt(vs[1]), ord(vs[2]) - 65)
                else: discard # flows to end (error) return
      else: return (-1, -1, -1) # 3+ dots is incorrect (so 4+ elements)
    return (-1, -1, -1) # in case of any errors

proc isOutdated(local, compared: string): bool =
    # error returns as 'false', silent failure similarly to GET != 200
    # -1s indicate standardisation error
    let lc_numbers = versionStandardise(local)
    let cp_numbers = versionStandardise(compared)
    if lc_numbers.major == -1 or cp_numbers.major == -1: return false # err
    else: # both correctly standardised
        if   lc_numbers.major < cp_numbers.major: return true  # too low, outdated
        elif lc_numbers.major > cp_numbers.major: return false # too high (indev?), newer
        else: # equal, forward with comparisons
          if   lc_numbers.minor < cp_numbers.minor: return true  # too low, outdated
          elif lc_numbers.minor > cp_numbers.minor: return false # too high (indev?), newer:
          else: # equal, forward with comparisons
            if   lc_numbers.fix < cp_numbers.fix: return true  # too low, outdated
            else:                                 return false # too high (indev?) or equal

proc facToSeq(ot: OrderedTable[int, Kingdom]): seq[string] =
    for i, k in ot.pairs():
        result.add(k.name)

proc setDescr(ta: TextArea, k: Kingdom, m: Map) =
    ta.text = ""
    ta.addLine(fmt"Culture: {getCultureShown(m, m.cultures[k.culture]).name}")
    ta.addLine(fmt"Locations: {len(k.locations)}")
    if k.descr != "":
        ta.addLine(k.descr)
        ta.addLine("")
    if len(k.settlems) > 0:
        ta.addLine("List of settlements:")
        for s in k.settlems:
            ta.addLine("- " & s.name)

proc setBanner(src: common.Image, kingdom_nb: int, file_index: int) =
    var img_out = newImage(32, 32)
    let
      kd_map_id = kingdom_nb - 1
      row_tiles = (src.width/32).int
      x_start = if kingdom_nb mod row_tiles != 0: (kingdom_nb mod row_tiles) - 1  else: row_tiles - 1
      y_start = if kingdom_nb mod row_tiles != 0: floorDiv(kingdom_nb, row_tiles) else: floorDiv(kingdom_nb, row_tiles) - 1
    let # coordinates
      xc_start = x_start*32
      yc_start = y_start*32
      xc_end   = xc_start+32-1 # minus to accomodate that range counts xc_start/yc_start, so needs last position excluded (for programming 0...n-1 indexing system)
      yc_end   = yc_start+32-1
    for x in xc_start..xc_end:
      for y in yc_start..yc_end:
        if not inside(src, x, y):
            return # return early, skip writing file
        img_out[x - xc_start, y - yc_start] = src[x, y] # write on 0..32 the contents of `src`
    img_out = resize(img_out, 64, 64)
    createDir("_temp")
    writeFile(img_out, fmt"_temp/banner_{file_index}_used.png")

proc setMapInfo(map: Map, sl, kcl, scl: var Label) =
    sl.text  = fmt"| Map size: {map.data.size[0]}, {map.data.size[1]}"
    kcl.text = fmt"| Kingdoms: {len(map.kingdoms)}"
    var scount = 0
    for _, k in map.kingdoms.pairs:
      for s in k.settlems: scount += 1
    scl.text = fmt"| Settlements: {scount}"

let maps   = toSeq(walkFiles("maps/*.olm"))
if existsDir("_temp"):
    removeDir("_temp")

# data
var cfg    = loadConfig("oflands.ini")
let ver    = getSectionValue(cfg, "", "version") # version of the game (local files)
let map_nm = getSectionValue(cfg, "", "map")
var map_dt = newMap(olm_file       = map_nm,
                    player_kingdom = (nb: 0,
                                      nm: getSectionValue(cfg, "", "kingdom")),
                    )

var banners = if existsFile(fmt"tilesets/{map_dt.data.tfacs}"): readImage(fmt"tilesets/{map_dt.data.tfacs}") else: nil
var ban_tab : OrderedTable[int, nigui.Image]
var ban_ix  = 0
var update  = false # default status for update notification

# version check & comparison
block versionCheck:
    var client = newHttpClient()
    let verref = client.get("https://raw.githubusercontent.com/Toma400/OfLands/refs/heads/town/oflands.ini")
    if verref.status == "200 OK":
        let vercomp = getSectionValue(loadConfig(verref.bodyStream), "", "ref_version")
        update = isOutdated(ver, vercomp) # err counts as 'false'

# app run
app.init()
var window = newWindow("Of Lands Configurator")
window.iconPath = "ol.png"

# containers
var main   = newLayoutContainer(Layout_Vertical)
var ct_map = newLayoutContainer(Layout_Horizontal)
var ct_sub = newLayoutContainer(Layout_Horizontal) # settings + update bar
var ct_mst = newLayoutContainer(Layout_Horizontal) # <-/
var ct_upd = newLayoutContainer(Layout_Horizontal) # <-/
var ct_mex = newLayoutContainer(Layout_Horizontal)
var ct_fac = newLayoutContainer(Layout_Horizontal)
var ct_fav = newLayoutContainer(Layout_Vertical)
var ct_fin = newLayoutContainer(Layout_Horizontal)

# labels
var map_label = newLabel("Map used: ")
var map_size  = newLabel("") # size
var map_kd_ct = newLabel("") # kingdom count
var map_st_ct = newLabel("") # settlement count
var lbl_ver   = newLabel("") # update info

# comboboxes
var cb_maps = newComboBox(maps)
var cb_facs = newComboBox(facToSeq(map_dt.kingdoms))

# checkboxes
var ch_curs = newCheckBox("Enable custom cursor")
var ch_road = newCheckBox("Enable roads (can slow down the game)")

# textareas
var ta_facs = newTextArea("")

# buttons
var bt_upd  = newButton("Update the game")
var bt_save = newButton("Save settings")
var bt_svrn = newButton("Save and start the game")

# registers
block registerMapLayer:
    ct_map.add(map_label)
    ct_map.add(cb_maps)
    ct_map.add(map_size)
    ct_map.add(map_kd_ct)
    ct_map.add(map_st_ct)
    # settings
    ct_map.frame  = newFrame("Map picker")
    ct_map.yAlign = YAlign_Center
block registerMapSettings:
    ct_mst.add(ch_curs)
    # settings
    ct_mst.frame  = newFrame("Game settings")
    ct_mst.yAlign = YAlign_Center
block registerUpdate:
    ct_upd.add(lbl_ver)
    ct_upd.add(bt_upd)
    # settings
    ct_upd.frame  = newFrame("Update")
    ct_upd.yAlign = YAlign_Center
block registerMapExperimentalSettings:
    ct_mex.add(ch_road)
    # settings
    ct_mex.frame  = newFrame("Experimental settings")
    ct_mex.yAlign = YAlign_Center
block registerFactionLayer:
    ct_fac.add(ct_fav)
    ct_fav.add(cb_facs)
    ct_fac.add(ta_facs)
    # settings
    ct_fac.frame  = newFrame("Faction picker")
    ct_fac.yAlign = YAlign_Top
block registerFinalLayer:
    ct_fin.add(bt_save)
    ct_fin.add(bt_svrn)
    # settings
    ct_fin.xAlign = XAlign_Right
block registerLayers:
    main.add(ct_map)
    main.add(ct_fac)
    block settingsUpdatesBar:
      ct_sub.add(ct_mst)
      ct_sub.add(ct_upd)
      main.add(ct_sub)
    main.add(ct_mex)
    main.add(ct_fin)
window.add(main)

# initial values configuration
cb_maps.index    = find(maps, fmt"maps\{map_nm}")
cb_facs.index    = if parseInt(getSectionValue(cfg, "", "player")) <= len(cb_facs.options): parseInt(getSectionValue(cfg, "", "player")) - 1 else: 0
ch_road.checked  = getSectionValue(cfg, "", "roads")  == "true"
ch_curs.checked  = getSectionValue(cfg, "", "cursor") == "true"
ta_facs.editable = false
ta_facs.height   = 100
ct_fav.height    = 100
setDescr(ta_facs, map_dt.kingdoms[cb_facs.index + 1], map_dt)
if banners != nil: # checks if banner tileset exists
    setBanner(banners, cb_facs.index + 1, ban_ix)
if existsFile(fmt"_temp/banner_{ban_ix}_used.png"):
    ban_tab[ban_ix] = newImage()
    ban_tab[ban_ix].loadFromFile(fmt"_temp/banner_{ban_ix}_used.png")
setMapInfo(map_dt, map_size, map_kd_ct, map_st_ct)

# update notification
let upd_note = if update: "New update available!" else: "Game up to date!"
lbl_ver.text = fmt"Of Lands version: {ver} | {upd_note}   "
bt_upd.enabled = update # disables if update not available

proc saveConfig() =
    setSectionKey(cfg, "", "map",    multiReplace(cb_maps.value, [("maps/", ""), (r"maps\", "")]))
    setSectionKey(cfg, "", "player", $(cb_facs.index + 1))
    setSectionKey(cfg, "", "cursor", $ch_curs.checked)
    setSectionKey(cfg, "", "roads",  $ch_road.checked)
    writeConfig(cfg, "oflands.ini")

cb_maps.onChange = proc (event: ComboBoxChangeEvent) =
    map_dt = newMap(olm_file       = multiReplace(cb_maps.value, [("maps/", ""), (r"maps\", "")]),
                    player_kingdom = (nb: 0,
                                      nm: getSectionValue(cfg, "", "kingdom")),
                    )
    cb_facs.options = facToSeq(map_dt.kingdoms)
    banners = if existsFile(fmt"tilesets/{map_dt.data.tfacs}"): readImage(fmt"tilesets/{map_dt.data.tfacs}") else: nil
    setMapInfo(map_dt, map_size, map_kd_ct, map_st_ct)

cb_facs.onChange = proc (event: ComboBoxChangeEvent) =
    setDescr(ta_facs, map_dt.kingdoms[cb_facs.index + 1], map_dt)
    if banners != nil: # checks if banner tileset exists
        ban_ix += 1
        setBanner(banners, cb_facs.index + 1, ban_ix)
        if existsFile(fmt"_temp/banner_{ban_ix}_used.png"):
            ban_tab[ban_ix] = newImage()
            ban_tab[ban_ix].loadFromFile(fmt"_temp/banner_{ban_ix}_used.png")
        else: ban_ix -= 1
        forceRedraw(ct_fav)

ct_fav.onDraw = proc (event: DrawEvent) =
    let canvas = event.control.canvas
    if ban_ix in ban_tab:
        canvas.drawImage(ban_tab[ban_ix], x=45,
                                          y=30)

bt_upd.onClick = proc (event: ClickEvent) =
    openDefaultBrowser("https://github.com/Toma400/OfLands/releases")

bt_save.onClick = proc (event: ClickEvent) =
    saveConfig()
    quit()

bt_svrn.onClick = proc (event: ClickEvent) =
    saveConfig()
    if existsFile("Of Lands.exe"):
      discard execCmd("Of Lands.exe")

# window.onCloseClick = proc(event: CloseClickEvent) =
#     # cleaning after finishing
#     if existsDir("_temp"):
#         removeDir("_temp")
#     window.dispose()

window.show()
app.run()
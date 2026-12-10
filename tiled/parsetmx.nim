##########################################
# PARSETMX
# Procedures used for .tmx/.tsx file
# parsing and export
##########################################
import std/xmlparser
import std/xmltree
import std/strutils
import std/sequtils
import std/tables
import parsecommon
import parseutils

type
  tilesetStandardNames = enum
    tTERRAIN   = "Landscape"
    tLOCATIONS = "Locations"
    tRESOURCES = "Resources"
    tFACTIONS  = "Factions"
    tSYSTEM    = "System"
    # optionals
    toROADS    = "Roads"
  layerStandardNames = enum
    lTERRAIN   = "Landscape"
    lLOCATIONS = "Locations"
    lROADS     = "Roads"
    lFACTIONS  = "Settlements"

proc getTMXLayerData (str_elem: string, offset: int): seq[int] =
    # offset is used because Tiled doesn't use layer-specific IDs and instead each layer has range it uses
    for ch in split(str_elem, ","):
      let v = parseInt(strip(ch)) - offset + 1
      add(result, if v > 0: v else: 0) # lack of tile is still 0, so protects from offsetting empty cell

proc parseStorageData (str: string): OrderedTable[int, cmstring] =
    for line in split(str, "\n"):
      var spl = split(line, ":") # ID+comment [0], count [1]
      if len(spl) == 2: # ensures it contains valid items
        # `0 | septim : 0-10`
        # ------------ analysed
        let x = split(spl[0], "|", 2) # splits off ID from comment
        var cms : cmstring
        if len(x) == 2: cms += strip(x[1]) # adds comment before the main value
        # `0 | septim : 0-10`
        #               ---- analysed
        cms.value = strip(spl[1])
        result[parseInt(strip(x[0]))] = cms

proc parseProductionData (str: string): OrderedTable[cmstring, array[2, int]] =
    for line in split(str, "\n"):
      var spl = split(line, ":")  # separates ID+comment [0] from production values [1]
      if len(spl) == 2: # ensures it contains valid items
        # `0 | coin : 7 / 30 / sunday earnings`
        # ---------- analysed
        let x = split(spl[0], "|", 2) # splits off ID from comment
        var cms = *!strip(x[0])
        if len(x) == 2: cms += strip(x[1]) # if comment exists, adds to cmstr
        # `0 | coin : 7 / 30 / sunday earnings`
        #             ------------------------ analysed
        let y = split(spl[1], "/", 3) # splits off values AND comment if exists
        case len(y):
          of 1: result[cms] = [parseInt(strip(y[0])), 1]                     # | defaults value to `1`
          of 2: result[cms] = [parseInt(strip(y[0])), parseInt(strip(y[1]))] # | uses both values
          of 3:
              cms += strip(y[2])                                             # | adds secondary comment
              result[cms] = [parseInt(strip(y[0])), parseInt(strip(y[1]))]   # | and performs regular assignments
          else: discard # other values can't happen (maxsplit ensures that)

proc parseResourcesData (str: string): OrderedTable[tuple[x, y: int], OrderedTable[int, cmstring]] =
    var itable : OrderedTable[int, cmstring]
    var coords : tuple[x, y: int] # pointer to coords
    # ^ if not set, defaults to (0, 0) which may be problematic if you make settlement on those coords? but that's super edge case
    for line in split(str, "\n"):
      if startsWith(line, "[") and "]" in line: # header
          var coord_str : cmstring # cmstr used for future usage of district system
          for char in line:
              if char == '[': discard # skip opening
              elif char == ']': break # end of entry (any further text is skipped, later on should be included as cmstring comment)
              else: coord_str.value &= char
          let coord_arr = split(coord_str.value, ",")
          if len(coord_arr) == 2:
              coords = (x: parseInt(strip(coord_arr[0])), y: parseInt(strip(coord_arr[1])))
              clear(itable) # resets the table
      elif ":" in line: # item entry (requires [coords] but if not set, will default to (0, 0)? which will not be loaded by game)
          let spl = split(line, ":", 2)
          let idc = split(spl[0], "|", 2)
          if len(spl) == 2:
              var count = *!strip(spl[1])
              if len(idc) == 2:
                  count += strip(idc[1]) # comment addition
              itable[parseInt(strip(idc[0]))] = count # registering item in intermediary table
              result[coords] = itable # registering all items in the coordinates (overwrites on each item with expanding table)

proc parseCulturesData (str: string): OrderedTable[string, DataCulture] =
    var clt_used : string # currently "worked on" culture's ID
    var sh_loc   : seq[int] # shared locations
    var sh_bld   : seq[int] # shared buildings
    var sh_ent   : seq[int] # shared entities

    for line in split(str, "\n"):
      let pure = strip(line) # allows for any identation for easier visual setup
      if startsWith(pure, "[") and "]" in pure: # header
          var clt_str : string
          var dc_used : DataCulture
          for char in pure:
              if char == '[': discard # skip opening
              elif char == ']': break # end of entry (any further text is skipped)
              else: clt_str &= char
          let clt_arr  = split(clt_str, ":", 2) # splits ID by inheritance syntax
          case len(clt_arr):
            of 1:
                clt_used     = toLowerAscii(clt_arr[0]).replace(" ", "_").replace("^", "") # unifies for TOML key system
                dc_used.show = "^" notin clt_arr[0]
                dc_used.name = clt_arr[0].replace("^", "")
                # adding shared items
                dc_used.av_loc = sh_loc
                dc_used.av_bld = sh_bld
                dc_used.av_ent = sh_ent
            of 2: # parent assigned
                clt_used       = toLowerAscii(clt_arr[1]).replace(" ", "_").replace("^", "") # unifies for TOML key system
                dc_used.show   = "^" notin clt_arr[1]
                dc_used.name   = clt_arr[1].replace("^", "")
                dc_used.parent = toLowerAscii(clt_arr[0]).replace(" ", "_").some # '^' should not be used for parenting
                # inheritances
                dc_used.av_loc = result[!dc_used.parent].av_loc
                dc_used.av_bld = result[!dc_used.parent].av_bld
                dc_used.av_ent = result[!dc_used.parent].av_ent
            else: discard # unreachable
          result[clt_used] = dc_used #| adds the object, from now on field edit should be directly on result[key]

      elif startsWith(pure, "+L"): # adds location
        var loc_pointer : string
        for ch in strip(pure.replace("+L", "")):
            if isDigit(ch): loc_pointer &= ch # adds to the full integer
            else: break                       # ends the check
        if clt_used in result: addUnique(result[clt_used].av_loc, parseInt(loc_pointer)) # checks if culture was subscribed
        else:                  addUnique(sh_loc,                  parseInt(loc_pointer))
      elif startsWith(pure, "-L"): # removes location
        var loc_pointer : string
        for ch in strip(pure.replace("-L", "")):
            if isDigit(ch): loc_pointer &= ch # adds to the full integer
            else: break                       # ends the check
        if clt_used in result: delete(result[clt_used].av_loc, find(result[clt_used].av_loc, parseInt(loc_pointer))) # no point of -X feature for shared

      elif startsWith(pure, "+B"): # adds building
        var bld_pointer : string
        for ch in strip(pure.replace("+B", "")):
            if isDigit(ch): bld_pointer &= ch # adds to the full integer
            else: break                       # ends the check
        if clt_used in result: addUnique(result[clt_used].av_bld, parseInt(bld_pointer)) # checks if culture was subscribed
        else:                  addUnique(sh_bld,                  parseInt(bld_pointer))
      elif startsWith(pure, "-B"): # removes building
        var bld_pointer : string
        for ch in strip(pure.replace("-B", "")):
            if isDigit(ch): bld_pointer &= ch # adds to the full integer
            else: break                       # ends the check
        if clt_used in result: delete(result[clt_used].av_bld, find(result[clt_used].av_bld, parseInt(bld_pointer))) # no point of -X feature for shared

      elif startsWith(pure, "+E"): # adds entity
        var ent_pointer : string
        for ch in strip(pure.replace("+E", "")):
            if isDigit(ch): ent_pointer &= ch # adds to the full integer
            else: break                       # ends the check
        if clt_used in result: addUnique(result[clt_used].av_ent, parseInt(ent_pointer)) # checks if culture was subscribed
        else:                  addUnique(sh_ent,                  parseInt(ent_pointer))
      elif startsWith(pure, "-E"): # removes entity
        var ent_pointer : string
        for ch in strip(pure.replace("-E", "")):
            if isDigit(ch): ent_pointer &= ch # adds to the full integer
            else: break                       # ends the check
        if clt_used in result: delete(result[clt_used].av_ent, find(result[clt_used].av_ent, parseInt(ent_pointer))) # no point of -X feature for shared

proc parseTMX* (file: string) : IntermediateMap =
    let xmlFile = loadXML(file)
    var map_properties : XmlNode
    var tileset_files  : seq[XmlNode]
    var layers         : seq[XmlNode]
    var id_offset      : Table[layerStandardNames, int]
    for mdata in xmlFile.items():
      case tag(mdata):
        of "properties": map_properties = mdata
        of "tileset":    add(tileset_files, mdata)
        of "layer":      add(layers, mdata)
        # "imagelayer" skipped, junk data?

    for property in map_properties.items():
      case attr(property, "name"):
        of "start_coords":   result.properties.start_coords   = attr(property, "value") # evaluates to "" if tag doesn't exist/empty/no 'value' attr
        of "start_date":     result.properties.start_date     = attr(property, "value") # evaluates to "" if tag doesn't exist/empty/no 'value' attr
        of "factions_count": result.properties.factions_count = parseInt(attr(property, "value"))
    for tileset in tileset_files.items():
        let tsx_path = attr(tileset, "source")
        let tsxFile  = loadXML(file.replace(getFileName(file), tsx_path))
        let tsxImg   = attr(child(tsxFile, "image"), "source")
        try:
          # this performs following tasks:
          # - getting filename from .tsx, since Tiled puts this data within tileset file, not map file
          # - provides backwards path fill to `data_paths` field
          # - based on .tsx's tileset name, it goes back to .tmx's entry and provides offset (ensuring that it's correct tileset from that)
          # - parses data in tileset (currently: tRESOURCES only)
          case parseEnum[tilesetStandardNames](attr(tsxFile, "name")):
            of tTERRAIN:
                result.tileset_images.terrain   = getFileName(tsxImg)
                result.data_paths.TSX_terrain   = tsx_path
                id_offset[lTERRAIN]             = parseInt(attr(tileset, "firstgid"))
                for tdata in tsxFile.items():
                  if tag(tdata) == "tile": # terrain
                    var ter_obj : DataTerrain
                    for field in child(tdata, "properties").items():
                      case attr(field, "name"):
                        of "name":           ter_obj.name           = attr(field, "value")
                        of "tbase":          ter_obj.tbase          = attr(field, "value")
                        of "mv_cost":        ter_obj.mv_cost        = parseInt(attr(field, "value"))
                        of "winter_tile":    ter_obj.winter_tile    = parseInt(attr(field, "value")).some
                        of "winter_mv_cost": ter_obj.winter_mv_cost = parseInt(attr(field, "value")).some
                    result.terrain[parseInt(attr(tdata, "id"))] = ter_obj

            of tLOCATIONS:
                result.tileset_images.locations = getFileName(tsxImg)
                result.data_paths.TSX_locations = tsx_path
                id_offset[lLOCATIONS]           = parseInt(attr(tileset, "firstgid"))
                for ldata in tsxFile.items():
                  if tag(ldata) == "tile": # location
                    var loc_obj : DataLocation
                    for field in child(ldata, "properties").items():
                      case attr(field, "name"):
                        of "name":         loc_obj.name         = attr(field, "value")
                        of "bcond":        loc_obj.bcond        = attr(field, "value")
                        of "storage_size": loc_obj.storage_size = parseInt(attr(field, "value"))
                        of "storage":
                            let prtxt = attr(field, "value")
                            if prtxt != "": loc_obj.storage = parseStorageData(prtxt)            # | one-line string
                            else:           loc_obj.storage = parseStorageData(innerText(field)) # | multi-line string
                        of "production":
                            let prtxt = attr(field, "value")
                            if prtxt != "": loc_obj.production = parseProductionData(prtxt)            # | one-line string
                            else:           loc_obj.production = parseProductionData(innerText(field)) # | multi-line string
                    result.locations[parseInt(attr(ldata, "id"))] = loc_obj

            of tRESOURCES:
                result.tileset_images.resources = getFileName(tsxImg)
                result.data_paths.TSX_resources = tsx_path
                # no offset
                for idata in tsxFile.items():
                  if tag(idata) == "tile": # resource
                    var res_obj : DataResource
                    for field in child(idata, "properties").items():
                        case attr(field, "name"):
                          of "name":    res_obj.name    = attr(field, "value")
                          of "fuel":    res_obj.fuel    = parseInt(attr(field, "value"))
                          of "quality": res_obj.quality = parseInt(attr(field, "value"))
                          of "weight":  res_obj.weight  = parseInt(attr(field, "value"))
                    result.resources[parseInt(attr(idata, "id"))] = res_obj

            of tFACTIONS:
                result.tileset_images.factions  = getFileName(tsxImg)
                result.data_paths.TSX_factions  = tsx_path
                id_offset[lFACTIONS]            = parseInt(attr(tileset, "firstgid"))
                for fdata in tsxFile.items():
                  if tag(fdata) == "tile": # faction?
                    let tile_id = parseInt(attr(fdata, "id"))
                    if tile_id < result.properties.factions_count: # faction items
                      var fac_obj : DataFaction
                      for field in child(fdata, "properties").items():
                          case attr(field, "name"):
                            of "name":    fac_obj.name    = attr(field, "value")
                            of "culture": fac_obj.culture = strip(attr(field, "value")).some
                            of "start_coords":
                                let coords = split(attr(field, "value"), ",", 2)
                                if len(coords) == 2:
                                  fac_obj.start_coordinates = [parseInt(strip(coords[0])), parseInt(strip(coords[1]))].some
                      result.factions[tile_id + 1] = fac_obj

                    else: # settlement items
                      var set_obj : DataSettlement
                      for field in child(fdata, "properties").items():
                          case attr(field, "name"):
                            of "name":           set_obj.name      = attr(field, "value")
                            of "tier":           set_obj.tier      = attr(field, "value")
                            of "kingdom":        set_obj.kingdom   = parseInt(attr(field, "value"))
                            of "tile_resources": set_obj.resources = parseResourcesData(innerText(field))
                            # since ^ requires coordinates _and_ resources, skips the one-line data as not suitable enough for parsing
                      if set_obj.name != "" and set_obj.tier != "" and set_obj.kingdom != 0:
                          result.settlements[parseInt(attr(fdata, "id"))] = set_obj

                  elif tag(fdata) == "properties": # cultures parsing
                    for prop in fdata.items():
                      case attr(prop, "name"):
                        of "cultures": result.cultures = parseCulturesData(innerText(prop))

            of tSYSTEM:    result.tileset_images.system    = getFileName(tsxImg)
            # optionals (only ID offset)
            of toROADS:    id_offset[lROADS] = parseInt(attr(tileset, "firstgid"))
        except ValueError: discard # skips any additional tilesets added
    for layer in layers.items():
        try:
          case parseEnum[layerStandardNames](attr(layer, "name")):
            of lTERRAIN:   result.layers.terrain   = getTMXLayerData(child(layer, "data").innerText, if lTERRAIN   in id_offset: id_offset[lTERRAIN]   else: 0)
            of lLOCATIONS: result.layers.locations = getTMXLayerData(child(layer, "data").innerText, if lLOCATIONS in id_offset: id_offset[lLOCATIONS] else: 0)
            of lROADS:     result.layers.roads     = getTMXLayerData(child(layer, "data").innerText, if lROADS     in id_offset: id_offset[lROADS]     else: 0)
            of lFACTIONS:  result.layers.factions  = getTMXLayerData(child(layer, "data").innerText, if lFACTIONS  in id_offset: id_offset[lFACTIONS]  else: 0)
        except ValueError: discard # skips any additional layers added
    result.name = getFileName(file).replace(".tmx", "")
    result.size = (
        width  : parseInt(attr(xmlFile, "width")),
        height : parseInt(attr(xmlFile, "height"))
    )

proc exportTMX* (imap: IntermediateMap) =
    # include `compatibility = CURRENT_VER`
    # will also need considering the offset for layers
    # -exportSettings- obj to hold paths? if it's .olm import, then it'd have those saves but available to overwrite?
    # TODO: I KNOW! It will only happen when overwriting, in which case final file would be imported first, overwritten by new data
    #       (keeping the paths from original) and exported, but into correct paths
    # this however might make it harder for version migrations because it'd mean you need both formats to be coherently imported
    # which would mean we need loose data reading for it to not throw errs
    discard

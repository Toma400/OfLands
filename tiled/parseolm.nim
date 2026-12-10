##########################################
# PARSEOLM
# Procedures used for .olm file parsing
# and export
##########################################
import std/strformat
import std/strutils
import std/sequtils
import std/options
import parsecommon
import parseutils
import parsetoml

#--------------------------------------------------------------------------------------
# OLM requests: please move the big layers out of .olm file, so that it's not cluttered
#               the way it is; ideally, the layers should be separate entirely

proc getOLMLayerData (toml_elem: TomlValueRef, modifier: int = 0): seq[int] =
    # modifier used so that OLM format can sync with TMX's
    for h in toml_elem.getElems():
        for w in h.getElems():
            result.add(w.getInt() + modifier)

proc parseStorageData (st_table: TomlTableRef): OrderedTable[int, cmstring] =
    for rs_id, str in st_table:
      result[parseInt(rs_id)] = *!str.getStr() # comments are not reachable with `parsetoml`, meaning .olm import is lossy

proc parseProductionData (pd_table: TomlTableRef): OrderedTable[cmstring, array[2, int]] =
    # `{ "0 | honey" = [32, 1, 1], "1 | wax" = [67, 7, 1] }`
    #       ------idcm ----------arr
    for idcm, arr in pd_table:
      var cmstr : cmstring
      let spl   = split(idcm, " | ")
      if len(spl) == 2:
        let cms = split(spl[1], " / ", 2) # spl[0] is production ID, so irrelevant (skipped)
        for cm in cms:
          cmstr += cm # adds comments
      let parr = arr.getElems()
      if len(parr) == 3: # the only correct count, [item ID, days, count]
        cmstr.value = $parr[0].getInt() # item ID
        result[cmstr] = [
            parr[1].getInt(), # days
            parr[2].getInt()  # count
        ]

proc parseResourcesData (rs_table: TomlTableRef): OrderedTable[tuple[x, y: int], OrderedTable[int, cmstring]] =
    for coord_str, v in rs_table:
      let coord_arr = split(coord_str, "__", 2)
      if len(coord_arr) == 2: # correct coordinates
        let coord = (x: parseInt(coord_arr[0]), y: parseInt(coord_arr[1]))
        var items : OrderedTable[int, cmstring]
        for rs_id, rs_count in rs_table[coord_str].getTable():
            items[parseInt(rs_id)] = *!rs_count.getStr()
        result[coord] = items

proc layerExport (lyr: seq[int], width: int, modifier: int = 0): string =
    var needle = 0
    for tile in lyr:
      if needle == 0: result &= "\n    ["
      result &= fmt"{tile + modifier}"
      needle += 1
      if needle < width:    result &= ","
      elif needle == width: result &= ",],"; needle = 0
    result = fmt"""[{result}
    ]""".dedent()

proc parseOLM* (file: string) : IntermediateMap =
    let OLMFile = parseFile(file)
    block properties:
        result.properties.start_coords = OLMFile["start_coordinates"].getStrFromElem()
        result.properties.start_date   = OLMFile["start_date"].getStrFromElem()
        # factions count is done later in parsing (.olf parsing)
    block dataPaths:
        result.data_paths.OLM_terrain   = OLMFile["data_terrain"].getStr("")
        result.data_paths.OLM_resources = OLMFile["data_resources"].getStr("")
        result.data_paths.OLM_locations = OLMFile["data_locations"].getStr("")
        result.data_paths.OLM_cultures  = OLMFile["data_cultures"].getStr("")
        result.data_paths.OLM_factions  = OLMFile["data_factions"].getStr("")
    result.tileset_images = (
        terrain   : OLMFile["tileset_terrain"].getStr(),
        locations : OLMFile["tileset_locations"].getStr(),
        resources : OLMFile["tileset_resources"].getStr(),
        factions  : OLMFile["tileset_factions"].getStr(),
        system    : OLMFile["tileset_system"].getStr(),
    )
    block layers:
        result.layers.terrain   = getOLMLayerData(OLMFile["terrain"], 1)   # <- this ideally should be moved out of .olm
        result.layers.locations = getOLMLayerData(OLMFile["locations"], 1) # <- this ideally should be moved out of .olm
        result.layers.roads     = getOLMLayerData(OLMFile["roads"], 1)     # <- this ideally should be moved out of .olm
        # faction layer is set up further down (.olf parsing)
    result.name = getFileName(file).replace(".olm", "")
    result.size = ( # TODO: needs error handling if empty
        width  : len(OLMFile["terrain"].getElems()[0]),
        height : len(OLMFile["terrain"].getElems())
    )
    if result.data_paths.OLM_terrain != "": # TERRAIN GATHERING
        let OLTFile = parseFile(replace(file, getFileName(file), result.data_paths.OLM_terrain))
        if "tile" in OLTFile:
          for ter in OLTFile["tile"].getTable().keys(): # ter == ter ID (str)
            var ter_obj : DataTerrain
            for k, v in OLTFile["tile"][ter].getTable():
              case k:
                of "name":           ter_obj.name           = v.getStr()
                of "tbase":          ter_obj.tbase          = v.getStr()
                of "mv_cost":        ter_obj.mv_cost        = v.getInt()
                of "winter_tile":    ter_obj.winter_tile    = v.getInt().some
                of "winter_mv_cost": ter_obj.winter_mv_cost = v.getInt().some
            result.terrain[parseInt(ter)] = ter_obj

    if result.data_paths.OLM_resources != "": # RESOURCE GATHERING
        let OLRFile = parseFile(replace(file, getFileName(file), result.data_paths.OLM_resources))
        if "resource" in OLRFile:
          for res in OLRFile["resource"].getTable().keys(): # res == item ID (str)
            var res_obj : DataResource
            for k, v in OLRFile["resource"][res].getTable():
              case k:
                of "name":    res_obj.name    = v.getStr()
                of "weight":  res_obj.weight  = v.getInt()
                of "quality": res_obj.quality = v.getInt()
                of "fuel":    res_obj.fuel    = v.getInt()
            result.resources[parseInt(res)] = res_obj

    if result.data_paths.OLM_locations != "": # LOCATION GATHERING
        let OLLFile = parseFile(replace(file, getFileName(file), result.data_paths.OLM_locations))
        if "tile" in OLLFile:
          for loc in OLLFile["tile"].getTable().keys(): # loc == loc ID (str)
            var loc_obj : DataLocation
            for k, v in OLLFile["tile"][loc].getTable():
              case k:
                of "name":         loc_obj.name         = v.getStr()
                of "bcond":        loc_obj.bcond        = v.getStr()
                of "storage_size": loc_obj.storage_size = v.getInt()
                of "storage":      loc_obj.storage      = parseStorageData(v.getTable())
                of "production":   loc_obj.production   = parseProductionData(v.getTable())
            result.locations[parseInt(loc)] = loc_obj

    if result.data_paths.OLM_cultures != "": # CULTURES GATHERING
        let OLCFile = parseFile(replace(file, getFileName(file), result.data_paths.OLM_cultures))
        if "culture" in OLCFile: # culture parsing
          for clt in OLCFile["culture"].getTable().keys(): # clt == clt ID (str)
            var clt_obj : DataCulture

            clt_obj.show = true # defaults to 'true' if key not found

            for k, v in OLCFile["culture"][clt].getTable:
              case k:
                of "name":   clt_obj.name   = v.getStr()
                of "parent": clt_obj.parent = v.getStr().some
                of "showed": clt_obj.show   = v.getBool()
                of "av_locs": v.getElems().apply(proc (l: TomlValueRef) = add(clt_obj.av_loc, l.getInt()))
                of "av_blds": v.getElems().apply(proc (l: TomlValueRef) = add(clt_obj.av_bld, l.getInt()))
                of "av_ents": v.getElems().apply(proc (l: TomlValueRef) = add(clt_obj.av_ent, l.getInt()))
            result.cultures[clt] = clt_obj

    if result.data_paths.OLM_factions != "": # FACTION GATHERING
        let OLFFile = parseFile(replace(file, getFileName(file), result.data_paths.OLM_factions))
        if "map" in OLFFile: # map parsing
          if "settlements" in OLFFile["map"].getTable():
            result.layers.factions = getOLMLayerData(OLFFile["map"]["settlements"], 1)

        if "kingdom" in OLFFile: # faction parsing
          var fac_len = 0
          for fac in OLFFile["kingdom"].getTable().keys(): # fac == fac ID (str)
            var fac_obj : DataFaction
            for k, v in OLFFile["kingdom"][fac].getTable():
              case k:
                of "name":    fac_obj.name    = v.getStr()
                of "culture": fac_obj.culture = v.getStr().some
                of "start_coordinates":
                  let arr = v.getElems()
                  fac_obj.start_coordinates = [arr[0].getInt(), arr[1].getInt()].some
            result.factions[parseInt(fac)] = fac_obj
            fac_len += 1
          result.properties.factions_count = fac_len # setting up the properties

        if "settlement" in OLFFile: # settlement parsing
          for set in OLFFile["settlement"].getTable().keys(): # set == set ID (str)
            var set_obj : DataSettlement
            for k, v in OLFFile["settlement"][set].getTable():
              case k:
                of "name":      set_obj.name      = v.getStr()
                of "tier":      set_obj.tier      = v.getStr()
                of "kingdom":   set_obj.kingdom   = v.getInt()
                of "resources": set_obj.resources = parseResourcesData(v.getTable())
            result.settlements[parseInt(set)] = set_obj

proc exportOLM* (imap: IntermediateMap, proj_name: string = imap.name) =
    # include `compatibility = CURRENT_VER
    # modifiers are reverse to `parseOLM` modifiers
    # -exportSettings- obj to hold paths? if it's .olm import, then it'd have those saves but available to overwrite?
    # TODO: I KNOW! It will only happen when overwriting, in which case final file would be imported first, overwritten by new data
    #       (keeping the paths from original) and exported, but into correct paths
    # this however might make it harder for version migrations because it'd mean you need both formats to be coherently imported
    # which would mean we need loose data reading for it to not throw errs
    # PATHS
    let path_olt = if imap.data_paths.OLM_terrain   != "": imap.data_paths.OLM_terrain   else: fmt"{proj_name}.olt"
    let path_oll = if imap.data_paths.OLM_locations != "": imap.data_paths.OLM_locations else: fmt"{proj_name}.oll"
    let path_olr = if imap.data_paths.OLM_resources != "": imap.data_paths.OLM_resources else: fmt"{proj_name}.olr"
    let path_olc = if imap.data_paths.OLM_cultures  != "": imap.data_paths.OLM_cultures  else: fmt"{proj_name}.olc"
    let path_olf = if imap.data_paths.OLM_factions  != "": imap.data_paths.OLM_factions  else: fmt"{proj_name}.olf"

    let olm_str = fmt"""
    build_version     = "TODO"

    start_coordinates = [{imap.properties.start_coords}]
    start_date        = [{imap.properties.start_date}]
    tileset_terrain   = "{imap.tileset_images.terrain}"
    tileset_locations = "{imap.tileset_images.locations}"
    tileset_resources = "{imap.tileset_images.resources}"
    tileset_factions  = "{imap.tileset_images.factions}"
    tileset_system    = "{imap.tileset_images.system}"
    data_terrain      = "{path_olt}"
    data_locations    = "{path_oll}"
    data_resources    = "{path_olr}"
    data_cultures     = "{path_olc}"
    data_factions     = "{path_olf}"

    terrain = {layerExport(imap.layers.terrain, imap.size.width, -1)}
    locations = {layerExport(imap.layers.locations, imap.size.width, -1)}
    roads = {layerExport(imap.layers.roads, imap.size.width, -1)}
    """.dedent()
    # | TERRAIN FILE |
    var olt_str = "" # empty, so it gets items iterated
    for id, ter in imap.terrain:
        var optionals : string
        if isSome(ter.winter_tile):    optionals &= &"\nwinter_tile    = {!ter.winter_tile}"    # else defaults to empty string anyway
        if isSome(ter.winter_mv_cost): optionals &= &"\nwinter_mv_cost = {!ter.winter_mv_cost}" # else defaults to empty string anyway
        olt_str &= fmt"""
        [tile.{id}]
        mv_cost        = {ter.mv_cost}
        name           = "{ter.name}"
        tbase          = "{ter.tbase}"{optionals}
        """.unindent()
    # | LOCATIONS FILE |
    var oll_str = "" # empty, so it gets items iterated
    for id, loc in imap.locations:
        oll_str &= fmt"""
        [tile.{id}]
        name         = "{loc.name}"
        bcond        = "{loc.bcond}"
        storage_size = {loc.storage_size}
        """.unindent()
        if len(loc.production) > 0: # production items
          var items : string
          var prodc = 0
          for i, k in loc.production:
            var id_cm = $prodc # constructing the string | production ID (not item ID!)
            if len(i) > 0: id_cm &= fmt" | {i[0]}"     # | main comment
            if len(i) > 1: id_cm &= fmt" / {i[1]}"     # | subcomment
            items &= &"\"{id_cm}\" = [{$i}, {k[0]}, {k[1]}], "
            prodc += 1 # ups the production ID
          if len(items) > 0: items = items[.. ^3] # removes trailing `,` if not empty
          oll_str &= "production   = { " & items & " }\n"
        if len(loc.storage) > 0: # storage items
          # header
          oll_str &= fmt"""
          [tile.{id}.storage]
          """.unindent()
          for i, k in loc.storage: # items
            let cm = if len(k) > 0: fmt" # {k[0]}" else: ""
            oll_str &= fmt"""
            {i} = "{$k}"{cm}
            """.unindent()
    # | RESOURCES FILE |
    var olr_str = "" # empty, so it gets items iterated
    for id, item in imap.resources:
        olr_str &= fmt"""
        [resource.{id}]
        name    = "{item.name}"
        index   = {id}
        quality = {item.quality}
        fuel    = {item.fuel}
        weight  = {item.weight}
        """.unindent()
    # | CULTURES FILE |
    var olc_str = "" # empty, so it gets items iterated
    for id, cul in imap.cultures:
        var optionals : string
        if isSome(cul.parent): optionals &= &"\nparent  = \"{!cul.parent}\""
        if cul.show == false:  optionals &= &"\nshowed  = false"
        for av_category, av_olc_key in {cul.av_loc: "av_locs", cul.av_bld: "av_blds", cul.av_ent: "av_ents"}.toTable:
          if len(av_category) > 0:
              optionals &= &"\n{av_olc_key} = ["
              for av_item in av_category: add(optionals, fmt"{av_item}, ")
              optionals[^2..^1] = "]" # replaces last ", " with closing bracket
        olc_str &= fmt"""
        [culture.{id}]
        name    = "{cul.name}"{optionals}
        """.unindent()
    # | FACTIONS FILE |
    var olf_str = "" # empty, so it gets items iterated
    for id, fac in imap.factions:
        var optionals : string
        if isSome(fac.culture):           optionals &= &"\nculture           = \"{!fac.culture}\""
        if isSome(fac.start_coordinates): optionals &= &"\nstart_coordinates = {!fac.start_coordinates}" # else defaults to empty string anyway
        olf_str &= fmt"""
        [kingdom.{id}]
        name              = "{fac.name}"{optionals}
        """.unindent()
    for id, set in imap.settlements:
        olf_str &= fmt"""
        [settlement.{id}]
        kingdom = {set.kingdom}
        name    = "{set.name}"
        tier    = "{set.tier}"
        """.unindent()
        for coord, res_table in set.resources:
            olf_str &= fmt"""
            [settlement.{id}.resources.{coord.x}__{coord.y}]
            """.unindent()
            for res_id, cmstr in res_table:
                var cm = if len(cmstr) > 0: fmt" # {cmstr[0]}" else: ""
                olf_str &= fmt"""
                {res_id} = "{cmstr}"{cm}
                """.unindent()
    olf_str &= fmt"""
    [map]
    settlements = {layerExport(imap.layers.factions, imap.size.width, -1)}
    """.unindent()
    writeFile(fmt"maps/{path_olt}", olt_str)
    writeFile(fmt"maps/{path_olr}", olr_str)
    writeFile(fmt"maps/{path_oll}", oll_str)
    writeFile(fmt"maps/{path_olc}", olc_str)
    writeFile(fmt"maps/{path_olf}", olf_str)
    writeFile(fmt"maps/{proj_name}.olm", olm_str)

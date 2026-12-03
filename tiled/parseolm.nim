##########################################
# PARSEOLM
# Procedures used for .olm file parsing
# and export
##########################################
import std/strformat
import std/strutils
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

proc layerExport (lyr: seq[int], width: int, modifier: int = 0): string =
    var needle = 0
    for tile in lyr:
      if needle == 0: result &= "\n["
      result &= fmt"{tile + modifier}"
      needle += 1
      if needle < width:    result &= ","
      elif needle == width: result &= "],"; needle = 0
    result = fmt"""[{result}
    ]""".dedent()

proc parseOLM* (file: string) : IntermediateMap =
    let OLMFile = parseFile(file)
    result.properties = (
        start_coords : OLMFile["start_coordinates"].getStrFromElem(),
        start_date   : OLMFile["start_date"].getStrFromElem()
    )
    block dataPaths: # TODO: how much of use it is with export using proj name anyway?
        result.data_paths.OLM_resources = OLMFile["data_resources"].getStr("")
    result.tileset_images = (
        terrain   : OLMFile["tileset_terrain"].getStr(),
        locations : OLMFile["tileset_locations"].getStr(),
        resources : OLMFile["tileset_resources"].getStr(),
        factions  : OLMFile["tileset_factions"].getStr(),
        system    : OLMFile["tileset_system"].getStr(),
    )
    result.layers = (
        terrain   : getOLMLayerData(OLMFile["terrain"], 1),   # <- this ideally should be moved out of .olm
        locations : getOLMLayerData(OLMFile["locations"], 1), # <- this ideally should be moved out of .olm
        roads     : getOLMLayerData(OLMFile["roads"], 1)      # <- this ideally should be moved out of .olm
    )
    result.name = getFileName(file).replace(".olm", "")
    result.size = ( # TODO: needs error handling if empty
        width  : len(OLMFile["terrain"].getElems()[0]),
        height : len(OLMFile["terrain"].getElems())
    )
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

proc exportOLM* (imap: IntermediateMap, proj_name: string = imap.name) =
    # include `compatibility = CURRENT_VER
    # modifiers are reverse to `parseOLM` modifiers
    # -exportSettings- obj to hold paths? if it's .olm import, then it'd have those saves but available to overwrite?
    # TODO: I KNOW! It will only happen when overwriting, in which case final file would be imported first, overwritten by new data
    #       (keeping the paths from original) and exported, but into correct paths
    # this however might make it harder for version migrations because it'd mean you need both formats to be coherently imported
    # which would mean we need loose data reading for it to not throw errs
    # PATHS
    let path_olr = if imap.data_paths.OLM_resources != "": imap.data_paths.OLM_resources else: fmt"{proj_name}.olr"

    let olm_str = fmt"""
    build_version     = TODO

    start_coordinates = [{imap.properties.start_coords}]
    start_date        = [{imap.properties.start_date}]
    factions          = TODO
    tileset_terrain   = "{imap.tileset_images.terrain}"
    tileset_locations = "{imap.tileset_images.locations}"
    tileset_resources = "{imap.tileset_images.resources}"
    tileset_factions  = "{imap.tileset_images.factions}"
    tileset_system    = "{imap.tileset_images.system}"
    data_terrain      = TODO
    data_resources    = "{path_olr}"
    data_locations    = TODO

    terrain = {layerExport(imap.layers.terrain, imap.size.width, -1)}
    locations = {layerExport(imap.layers.locations, imap.size.width, -1)}
    roads = {layerExport(imap.layers.roads, imap.size.width, -1)}
    """.dedent()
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

    writeFile(fmt"../maps/{proj_name}.olr", olr_str)
    writeFile(fmt"../maps/{proj_name}.oll", oll_str)
    discard

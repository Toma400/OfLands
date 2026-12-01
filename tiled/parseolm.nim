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

proc exportOLM* (imap: IntermediateMap, proj_name: string = fmt"{imap.name}.olm") =
    # include `compatibility = CURRENT_VER
    # modifiers are reverse to `parseOLM` modifiers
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
    data_resources    = TODO
    data_locations    = TODO

    terrain = {layerExport(imap.layers.terrain, imap.size.width, -1)}
    locations = {layerExport(imap.layers.locations, imap.size.width, -1)}
    roads = {layerExport(imap.layers.roads, imap.size.width, -1)}
    """.dedent()
    discard

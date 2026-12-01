import std/strutils
import parsecommon
import parseutils
import parsetoml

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
    result.name = getFileName(file).replace(".olm", "")
    result.size = ( # TODO: needs error handling if empty
        width  : len(OLMFile["terrain"].getElems()[0]),
        height : len(OLMFile["terrain"].getElems())
    )

proc exportOLM* (imap: IntermediateMap) =
    # include `compatibility = CURRENT_VER`
    discard

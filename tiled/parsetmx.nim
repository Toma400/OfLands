##########################################
# PARSETMX
# Procedures used for .tmx/.tsx file
# parsing and export
##########################################
import std/xmlparser
import std/xmltree
import std/strutils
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

proc getTMXLayerData (str_elem: string, offset: int): seq[int] =
    # offset is used because Tiled doesn't use layer-specific IDs and instead each layer has range it uses
    for ch in split(str_elem, ","):
      let v = parseInt(strip(ch)) - offset + 1
      add(result, if v > 0: v else: 0) # lack of tile is still 0, so protects from offsetting empty cell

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
        of "start_coords": result.properties.start_coords = attr(property, "value") # evaluates to "" if tag doesn't exist/empty/no 'value' attr
        of "start_date":   result.properties.start_date   = attr(property, "value") # evaluates to "" if tag doesn't exist/empty/no 'value' attr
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
            of tTERRAIN:   result.tileset_images.terrain   = getFileName(tsxImg); id_offset[lTERRAIN] = parseInt(attr(tileset, "firstgid"))
            of tLOCATIONS: result.tileset_images.locations = getFileName(tsxImg); id_offset[lLOCATIONS] = parseInt(attr(tileset, "firstgid"))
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
            of tFACTIONS:  result.tileset_images.factions  = getFileName(tsxImg)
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
    discard

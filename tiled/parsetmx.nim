import std/xmlparser
import std/xmltree
import std/strutils
import parsecommon
import parseutils

type
  tilesetStandardNames = enum
    TERRAIN   = "Landscape"
    LOCATIONS = "Locations"
    RESOURCES = "Resources"
    FACTIONS  = "Factions"
    SYSTEM    = "System"

proc parseTMX* (file: string) : IntermediateMap =
    let xmlFile = loadXML(file)
    var map_properties : XmlNode
    var tileset_files  : seq[XmlNode]
    var layers         : seq[XmlNode]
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
        case parseEnum[tilesetStandardNames](attr(tsxFile, "name")):
          of TERRAIN:   result.tileset_images.terrain   = getFileName(tsxImg)
          of LOCATIONS: result.tileset_images.locations = getFileName(tsxImg)
          of RESOURCES: result.tileset_images.resources = getFileName(tsxImg)
          of FACTIONS:  result.tileset_images.factions  = getFileName(tsxImg)
          of SYSTEM:    result.tileset_images.system    = getFileName(tsxImg)
      except ValueError: discard # skips any additional tilesets added
    result.name = getFileName(file).replace(".tmx", "")
    result.size = (
        width  : parseInt(attr(xmlFile, "width")),
        height : parseInt(attr(xmlFile, "height"))
    )

proc exportTMX* (imap: IntermediateMap) =
    # include `compatibility = CURRENT_VER`
    discard

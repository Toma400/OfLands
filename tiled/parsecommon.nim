##########################################
# PARSECOMMON
# Exporter's shared objects/procs
##########################################
import std/strformat
import std/strutils

const
  TiledMetaData = (
    orientation : "orthogonal",
    renderorder : "right-down",
    tilewidth   : "32",
    tileheight  : "32",
    infinite    : "0",
    # next layer ID
    # next object ID
    # Tiled version etc.
    encoding    : "csv",
  ) # all data that is not inherently shared, but is needed for proper .tmx export
type
  IntermediateMap* = object
    name*: string
    size*: tuple[width, height: int]
    properties*: tuple[
        #factions_count : ?int
        start_coords : string, # "" if no field in OLM/TMX file
        start_date   : string, # "" if no field in OLM/TMX file
    ]
    tileset_images*: tuple[
        terrain,
        locations,
        resources,
        factions,
        system
        : string
    ]
#     errors: seq[string] # missing items should be guardrailed and noted here
#
# proc err* (im: var IntermediateMap, msg: string) =
#     add(errors, msg)

proc newProject* (size : tuple[width, height: int],
                  name : string): IntermediateMap =
    result.size = size
    result.name = name
    result.properties = ( # SHOULD BE SELECTED EVENTUALLY
        start_coords : "",
        start_date   : "",
    )

proc comp* (im1, im2: IntermediateMap): tuple[check: bool, text: string] =
    let nm = im1.name           == im2.name
    let sz = im1.size           == im2.size
    let pr = im1.properties     == im2.properties
    let im = im1.tileset_images == im2.tileset_images
    result.text = fmt"""
    Name       : {nm}
    Size       : {sz}
    Properties : {pr}
    Tilesets   : {im}
    """.dedent()
    result.check = nm and sz and pr and im
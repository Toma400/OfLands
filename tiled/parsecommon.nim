##########################################
# PARSECOMMON
# Exporter's shared objects/procs
##########################################
import std/strformat
import std/strutils
import std/tables
import parseutils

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
  DataResource* = object
    name*    : string
    quality* : int
    fuel*    : int
    weight*  : int
  DataLocation* = object
    name*, bcond* : string
    storage_size* : int
    storage*      : OrderedTable[int, cmstring]
    production*   : OrderedTable[cmstring, array[2, int]]
  DataTerrain* = object
    name*           : string
    tbase*          : string
    mv_cost*        : int
    winter_tile*    : ?int
    winter_mv_cost* : ?int
  DataCulture* = object
    name*   : string
    parent* : ?string
    show*   : bool
    av_loc* : seq[int]
    av_bld* : seq[int]
    av_ent* : seq[int]
  DataFaction* = object
    name*              : string
    culture*           : ?string
    start_coordinates* : ?array[2, int]
  DataSettlement* = object
    name*      : string
    tier*      : string
    kingdom*   : int
    resources* : OrderedTable[tuple[x, y: int], OrderedTable[int, cmstring]]
  IntermediateMap* = object
    name*: string
    size*: tuple[width, height: int]
    properties*: tuple[
        factions_count : int,
        start_coords   : string, # -int, int-      | "" if no field in OLM/TMX file
        start_date     : string, # -int, int, int- | "" if no field in OLM/TMX file
    ]
    terrain*:     OrderedTable[int, DataTerrain]    # ID, Terrain object
    resources*:   OrderedTable[int, DataResource]   # ID, Resource object
    locations*:   OrderedTable[int, DataLocation]   # ID, Location object
    cultures*:    OrderedTable[string, DataCulture] # ID, Culture object
    factions*:    OrderedTable[int, DataFaction]    # ID, Faction object
    settlements*: OrderedTable[int, DataSettlement] # ID, Settlement object
    tileset_images*: tuple[
        terrain,
        locations,
        resources,
        factions,
        system
        : string
    ]
    layers*: tuple[ # please use TMX's IDing (0 for no tile), OLM import/export have modifier allowing resync
        factions,
        terrain,
        locations,
        roads
        : seq[int]
    ]
    data_paths*: tuple[
        OLM_terrain,
        OLM_resources,
        OLM_locations,
        OLM_cultures,
        OLM_factions,
        TSX_terrain,
        TSX_resources,
        TSX_locations,
        TSX_factions
        : string
    ]
#     errors: seq[string] # missing items should be guardrailed and noted here
#
# proc err* (im: var IntermediateMap, msg: string) =
#     add(errors, msg)

proc newProject* (size : tuple[width, height: int],
                  name : string): IntermediateMap =
    # TODO: paths for tileset images _OR_ explicit creation of tileset
    result.size = size
    result.name = name
    result.properties = ( # SHOULD BE SELECTED EVENTUALLY
        factions_count : 0,
        start_coords   : "",
        start_date     : "",
    )
    # TODO: for l in result.layers: l = newSeq[int](size.width * size.height) # default 0 value is exactly what we want

proc comp* (im1, im2: IntermediateMap): tuple[check: bool, text: string] =
    let nm = im1.name           == im2.name
    let sz = im1.size           == im2.size
    let pr = im1.properties     == im2.properties
    let tr = im1.terrain        == im2.terrain
    let rs = im1.resources      == im2.resources
    let lc = im1.locations      == im2.locations
    let ct = im1.cultures       == im2.cultures
    let fc = im1.factions       == im2.factions
    let st = im1.settlements    == im2.settlements
    let im = im1.tileset_images == im2.tileset_images
    let ly = im1.layers         == im2.layers
    result.text = fmt"""
    Name        : {nm}
    Size        : {sz}
    Properties  : {pr}
    Terrain     : {tr}
    Locations   : {lc}
    Cultures    : {ct}
    Resources   : {rs}
    Factions    : {fc}
    Settlements : {st}
    Tilesets    : {im}
    Layers      : {ly}
    """.dedent()
    result.check = nm and sz and pr and im and ly and rs and lc and tr and fc and st and ct
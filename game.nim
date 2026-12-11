import std/algorithm
import std/strformat
import std/strutils
import std/sequtils
import std/random
import std/tables
import std/files
import std/paths
import std/math
import parsetoml
import questionable
# nico specifics
import nico
# OL imports
import core/render/colours
import core/settlement
import core/resources
import core/location
import core/cultures
import core/kingdom
import core/logging
import core/common
import core/entity
import core/files
import map
randomize()

const TL* = 32 # tile width/length
const MV* = 30 # map view size (default = 30)

type
  GameMode* = enum # modes used by session to filter through actions (e.g. for I/O to not focus on tile if you are now doing building)
    INIT            # init mode     | evoked when player does not have any settlements nor entities (before game) / todo: check current usage
    EXPLORE         # default mode  | clicking on tile focuses on it and allow management if tile belongs to you) / todo: check current usage
    ROUTE           # route mode    | clicking adds route node / todo: check current usage
    TRAVEL          # travel mode   | clicking directs entity to particular cell / todo: check current usage
    TRADE           # trade mode    | clicking sets destination for trade / todo: check current usage
    BUILDING        # building mode | clicking adds a construction plan / todo: check current usage
  MapMode* = enum # modes used by session to showcase different view on map
    TERRAIN         # terrain mode | standard visualisation of everything
    FACTIONS        # faction mode | shows reaches of faction control by banners (todo: also colouring) on settlements/locs (todo: also for areas?)
  MapData* = object
    tterrain* : string                            # terrain tileset name
    tlocs*    : string                            # location tileset name
    tfacs*    : string                            # faction tileset name
    tres*     : string                            # resource tileset name
    tsys*     : string                            # system tileset name
    tdefs*    : OrderedTable[int, TilePrefab]     # tile definitions | index, TilePrefab object     | meant to be static reference/preset without edits
    ldefs*    : OrderedTable[int, LocationPrefab] # loc definitions  | index, LocationPrefab object | meant to be static reference/preset without edits
    rdefs*    : OrderedTable[int, Resource]       # res definitions  | index, Resource object       | meant to be static reference/preset without edits
    mapping*  : OrderedTable[(int, int), Tile]    # tile mapping     | (coords), Tile               | meant to be mutable (data can change)
    size*     : (int, int)                        # size             | (width, length)
  Map* = object
    data*     : MapData
    move*     : (int, int)                               # cell move from (0,0)
    cultures* : OrderedTable[string, Culture]            # cultures registered in game
    kingdoms* : OrderedTable[int, Kingdom]               # kingdoms used in game, searchable by index (should start from 1 upwards)
    locs*     : OrderedTable[tuple[x, y: int], Location] # Locations for production/cost reference
    time*     : tuple[year, month, day, hour: int]
  Session* = object # game object, to store session data
    focus* : (int, int) # coordinates of tile that is currently highlighed | (-1, -1) are default (no tile)
    fobj*  : tuple[state : int, # object pointer (-1 = no focus; 1 - loc; 2 - stile)
                   loc   : Option[Location],
                   stile : Option[SettlementTile]]
    gmode* : GameMode
    mmode* : MapMode
    tick*  : int        # serves as a counter of each frame (used for some events)
    bdb*   : int        # todo: temporary building helper

proc isPxWithinMap* (map: Map, px_coord: (int, int)): bool =
    # does not calculate move - only if particular pixel is within 30x30 bonds (calculate moved px when calling)
    if px_coord[0] > MV*TL or
       px_coord[1] > MV*TL:
        return false
    return true

proc isTileWithinMap* (map: Map, t_coord: (int, int)): bool =
    return isPxWithinMap(map, ((t_coord[0]-map.move[0])*TL,    (t_coord[1]-map.move[1])*TL)) and
           isPxWithinMap(map, ((t_coord[0]-map.move[0])*TL+TL, (t_coord[1]-map.move[1])*TL+TL))

proc getCellCoords* (map: Map, px_coord: (int, int)): (int, int) =
    # yields coordinates of cell from pixel coordinates (adjusting to map move)
    if not isPxWithinMap(map, px_coord):
        return (-1, -1) # outside of cell window
    return (floor(px_coord[0]/TL).int + map.move[0],
            floor(px_coord[1]/TL).int + map.move[1])

proc addSettlement* (map            : var Map,
                     tiles_occupied :     seq[tuple[x, y: int]],
                     k              : var Kingdom,
                     name           :     string,
                     tier           :     string,
                     init_resources :     Table[tuple[x, y: int], OrderedTable[int, int]]) =
    # helper proc, different from `map` one so it doesn't put settlement only on one tile
    var stiles = newSeq[SettlementTile]()
    for tile in tiles_occupied:
        let tile_read_only = map.data.mapping[tile]
        if not hasObject(tile_read_only) and canSettlementExist(tile_read_only): # checks if tile is occupied + if settlement can be put
            add(stiles, newSettlementTile(tile))
    if stiles.len > 0:
        for stile in stiles: # binds SettlementTile to Tile
            map.data.mapping[stile.coords].settile = stile.some
        let sm = newSettlement(name, stiles, k.number, TIER_STR[tier]) # makes Settlement objeect
        # parsing of resources (requires Settlement/SettlementTile setup)
        for tile in sm.tiles:
          if tile.coords in init_resources:
            for res_id, res_am in init_resources[tile.coords]: # iterates over resources to add
                addResources(tile, map.data.rdefs[res_id], MAP_GEN, res_am)
        k.settlems.add(sm) # binds Settlement to Kingdom

proc addLocation* (m: var Map, t: var Tile, lp: LocationPrefab, ix: int): bool =
    # proc for adding non-owned location
    if not hasObject(t) and canExist(t, lp):
        t.location = newLocation(lp, ix, 0).some
        for it_ix, pool in lp.res_pool: # adds resources to unowned location
            addResources(!(t.location), m.data.rdefs[it_ix], MAP_GEN, rand(pool.low..pool.high))
        return true
    return false
    # OWNED variant needs setting up location's `owner` field, as well as adding coords backlink to kingdom's `locations`

proc addLocation* (rdefs: OrderedTable[int, Resource], ls: var OrderedTable[tuple[x, y: int], Location], t: var Tile, lp: LocationPrefab, ix: int): bool =
    # TEMPORARY for more readable `parseOLM` use bc it doesn't have -Map-, but has rdefs
    # proc for adding non-owned location
    if not hasObject(t) and canExist(t, lp):
        t.location = newLocation(lp, ix, 0).some
        for it_ix, pool in lp.res_pool: # adds resources to unowned location
            addResources(!(t.location), rdefs[it_ix], MAP_GEN, rand(pool.low..pool.high))
        ls[t.coords] = !(t.location)
        return true
    t.location = Location.none # ???
    return false
    # OWNED variant needs setting up location's `owner` field, as well as adding coords backlink to kingdom's `locations`

proc productionPhase* (m: var Map) =
    for _, l in m.locs:
      if l.owner != 0: # disables production for unowned locations
          for p_id, r in l.prod:
            # ^ p_id is production ID, signifying particular resource/counter operation
            # null pointer safeguard, we can afford this being built here (makes it flexible for any post-gen production additions?)
            if p_id notin l.prod_ct:
                l.prod_ct[p_id] = 0
            # below:
            # - stops production if storage full (= keeps counter from resetting/quicker to get to next production)
            # - checks if production is active (`prod_rs` field)
            if l.prod_rs[r.res] and addResourceCheck(l, m.data.rdefs[r.res]):
                l.prod_ct[p_id] += 1 # ups the turn counter
                # if the production counter is reached, perform production
                if l.prod_ct[p_id] >= r.turns:
                    l.prod_ct[p_id] = 0
                    addResources(l, m.data.rdefs[r.res], MAP_GEN, r.count)

proc getCultureParents* (m: Map, culture_checked: Culture): seq[Culture] =
    # returns sequence of parent cultures, in order placing origin at [^1]
    var cch = culture_checked # overwritable each iteration
    while true:
      if cch.parent != "":
        add(result, m.cultures[cch.parent])
        cch = m.cultures[cch.parent] # next iteration checking the parent
      else: break

proc getCultureShown* (m: Map, culture_checked: Culture): Culture =
    if culture_checked.showable or len(getCultureParents(m, culture_checked)) == 0: return culture_checked # immediate return if lowest child is showable/parent
    for c in getCultureParents(m, culture_checked).reversed:
        if c.showable: return c # final parent has .showable as true by default

proc parseOLM (olm: TomlValueRef, ls: var OrderedTable[tuple[x, y: int], Location]): MapData =
    # - olm : .olm file parsed by `newMap` into TomlValueRef object
    # check keys before we proceed
    for k in ["tileset_terrain", "tileset_locations", "tileset_factions", "tileset_system", "data_terrain", "data_locations", "terrain"]:
        if olm.hasKey(k) == false: raise newException(Exception, fmt"Map file doesn't have all required keys! Key missing: {k}")

    result.tterrain = olm["tileset_terrain"].getStr()
    result.tlocs    = olm["tileset_locations"].getStr()
    result.tfacs    = olm["tileset_factions"].getStr()
    result.tres     = olm["tileset_resources"].getStr()
    result.tsys     = olm["tileset_system"].getStr()
    var tdefs_path  = olm["data_terrain"].getStr()
    var ldefs_path  = olm["data_locations"].getStr()
    var rdefs_path  = olm["data_resources"].getStr()
    # before files are used, we ensure they exist
    for f in [result.tterrain, result.tlocs, result.tsys]:
        if not fileExists(Path(fmt"tilesets/{f}")): raise newException(Exception, fmt"Map file directs to missing tileset file: {f}")
    for f in [rdefs_path, ldefs_path, tdefs_path]:
        if not fileExists(Path(fmt"maps/{f}")): raise newException(Exception, fmt"Map file directs to missing data file: {f}")
    result.tdefs = parseTerrainFile(tdefs_path)
    result.ldefs = parseLocationFile(ldefs_path)
    result.rdefs = parseResourcesFile(rdefs_path)
    # road mapping
    var roads_mapping: Table[tuple[x, y: int], int]
    proc getRoad (mapping: Table[tuple[x, y: int], int], coord: tuple[x, y: int]): int =
        if coord in mapping: return mapping[coord]
        else:                return 0
    if olm.hasKey("roads"):
        for y, row in olm["roads"].getElems().pairs:
            for x, ix in row.getElems().pairs():
                # ix = road index; x/y = coordinates
                if ix.getInt() > 0: roads_mapping[(x, y)] = ix.getInt()
    # tile mapping
    for y, row in olm["terrain"].getElems().pairs:
        for x, ix in row.getElems().pairs:
            # ix = tile index; x/y = coordinates
            result.mapping[(x, y)] = newTile(result.tdefs, ix.getInt(), (x, y), getRoad(roads_mapping, (x, y)))
            if result.size[1] == 0: # sets itself only once
                result.size[0] += 1
        result.size[1] += 1
    # tile mapping (locations)
    for y, row in olm["locations"].getElems().pairs:
        for x, ix in row.getElems().pairs:
            # ix = tile index; x/y = coordinates
            if ix.getInt() != -1: # no location
                let loc_ix = ix.getInt()
                log |: fmt"Generating location. ID: {loc_ix}. Coordinates: {x}, {y}" # TODO: DEBUG
                try:
                    discard addLocation(result.rdefs, ls, result.mapping[(x, y)], result.ldefs[loc_ix], loc_ix)
                    # potentially the above could use bool to `none` the .location, instead of including
                    # that in the proc itself (which makes it more bound to this specific place in code
                    # and limits extendability of the proc)
                except Exception as e:
                    log |: fmt"Encountered issue with generation. Printing error: {e.msg}"

                # OLD, likely to-remove code:
                # result.mapping[(x, y)].location = newLocation(result.ldefs, ix.getInt()).some # todo: rest is using default 0, because this is probably how it should be?
                #                                                                 # try to find out how to potentially edit this? but unaffiliation makes sense
                # if not canExist(result.mapping[(x, y)], !result.mapping[(x, y)].location): # if conditions are not met, location is axed to default
                #     result.mapping[(x, y)].location = Location.none
                # # also todo: make Tile have 'waterTile/landTile' that determines location placement, and location be `type` that determines
                # #            if placement is valid for particular type (e.g. `waterType` would only go to `waterTile` etc.)

proc parseSettlements (distribution: TomlValueRef): OrderedTable[int, seq[tuple [x, y: int]]] =
    # parses .olf's 'settlements' value, does not create settlements alone
    for y, row in distribution.getElems().pairs:
        for x, ix in row.getElems().pairs:
            # ix = settlement index; x/y = coordinates
            if ix.getInt() != -1: # no settlement
                if ix.getInt() in result:
                    result[ix.getInt()].add((x, y))
                else: result[ix.getInt()] = @[(x, y)]

proc parseLocations (distribution: TomlValueRef, map: var Map, ktable: var OrderedTable[int, Kingdom], factions: seq[int]) =
    # todo: kinda redundant with `parseSettlements`, so eventually could be merged for more efficient parsing?
    # though it helps separating process of assigning ownership
    for y, row in distribution.getElems().pairs:
        for x, ix in row.getElems().pairs:
            let fix = ix.getInt() # faction index
            if fix != -1: # no settlement
              if fix + 1 in factions and (x, y) in map.locs: # +1 because map uses 0..n-1, while factions start at 1
                  map.locs[(x, y)].owner = fix + 1       # assigning ownership to location
                  add(ktable[fix + 1].locations, (x, y)) # adding coords to the faction object
                  # ^
                  # `map` could be used if `parseFactions` operated on editing Map instead of returning
                  # with current system `map` is not updated until the end of proc, meaning there's no kingdom keys to reach
                  # but it could be migrated to pointer system, would just need assignments done on Map and no return

proc parseFactions* (ffile: string, map: var Map, player_k_nb: int, player_k_nm: string): OrderedTable[int, Kingdom] =
    # parses .olf file and creates table of kingdoms
    # if player number doesn't match existing kingdom, default one (`def`) is made
    let def = newKingdom(name   = player_k_nm,
                         number = player_k_nb)
    # ---
    if ffile == "" or not fileExists(Path(fmt"maps/{ffile}")):
        result[player_k_nb] = def
        return result
    else:
        let olf = parseFile(fmt"maps/{ffile}")
        if olf.hasKey("kingdom"):
            for index in olf["kingdom"].getTable.keys():
                let ix    = parseInt(index)
                let kdata = olf["kingdom"][index]
                # data
                let knm = if kdata.hasKey("name"):        kdata["name"].getStr()        else: ""
                let kds = if kdata.hasKey("description"): kdata["description"].getStr() else: ""
                let cul = if kdata.hasKey("culture"):     kdata["culture"].getStr()     else: DEF_CULT_ID
                var kst = (0, 0) # default
                if kdata.hasKey("start_coordinates"):
                    let coords = kdata["start_coordinates"].getElems()
                    if len(coords) == 2:
                        kst = (coords[0].getInt(), coords[1].getInt())

                result[ix] = newKingdom(name    = knm,
                                        culture = cul,
                                        number  = ix,
                                        start   = kst,
                                        descr   = kds)

            if olf.hasKey("map") and olf.hasKey("settlement"):
                if olf["map"].hasKey("settlements"):
                    parseLocations(olf["map"]["settlements"], map, result, toSeq(keys(result)))

                    let settlement_library = parseSettlements(olf["map"]["settlements"])
                    for index in olf["settlement"].getTable.keys():
                        let ix = parseInt(index)
                        if ix in settlement_library: # skips the settlement if not found on map
                            log |: fmt"Analysing settlement of index: {index}"
                            let sdata = olf["settlement"][index]
                            # check for values a) existing b) not having no value
                            if sdata["tier"].getStr("") != "" and sdata["kingdom"].getInt(0) != 0:
                                # data setup
                                let knb = sdata["kingdom"].getInt()
                                let snm = if sdata.hasKey("name"): sdata["name"].getStr() else: "" # the only optional value
                                let str = sdata["tier"].getStr()

                                log |: fmt"Parsing resources for settlement: {snm} (ID: {index})"
                                var res_pool : Table[tuple[x, y: int], OrderedTable[int, int]]
                                if sdata.hasKey("resources"):
                                    let res_read = sdata["resources"].getTable()
                                    for uc in res_read.keys(): # uc = unparsed coordinate
                                      let pre_pc = uc.split("__")
                                      if len(pre_pc) == 2: # X, Y
                                          var rp : OrderedTable[int, int]  # resource pool | OrderedTable sets them in order .olf adds them (predictability)
                                          let rx = parseInt(pre_pc[0])
                                          let ry = parseInt(pre_pc[1])
                                          let rt = res_read[uc].getTable() # resource table : Table[string->int, TomlValueRef->int]
                                          for ri, ra in rt:
                                              let rat = parseCountRange(ra.getStr()) # range tuple
                                              let rap = rand(rat.low..rat.high)      # picks number in range (single number has range n..n)
                                              rp[parseInt(ri)] = rap
                                              log |: fmt"Resource {ri} (count: {rap}) for tile ({rx}, {ry}) correctly added!"
                                          res_pool[(rx, ry)] = rp

                                var tiles_occupied = newSeq[tuple[x, y: int]]()
                                for tile_coords in settlement_library[ix]:
                                    add(tiles_occupied, tile_coords)
                                addSettlement(map, tiles_occupied, result[knb], snm, str, res_pool)

            if player_k_nb in result:
                return result
        # # "else" for no 'kingdom' key or player not being registered is handled below
    result[player_k_nb] = def

    # TODO! SCAN FOR CITIES COULD FIRST GATHER CITIES TOGETHER, as in:
    # let table = emptyTable[int, seq[tuple (x, y: int)]]
    # for x in map:
    #   for y in map[x]:
    #      if (x, y).hasSettlement: table[].add((x, y))
    #
    # Tiled would export it to TOML like this:
    # [settlement.1]
    # data = ...
    #
    # and later we would get properties from tileset by going from table:
    # for i, coords in table:
    #     var seq = newSeq[SettlementTile]()
    #     for c in coords.len:
    #        seq.add(newSettlement(c)
    #     registerSettlement(data = data, coords = seq)

proc getInitialCoords (olm: TomlValueRef, p_kingdom: Kingdom): (int, int) =
    if p_kingdom.start != (0, 0):
        return p_kingdom.start
    elif olm.hasKey("start_coordinates"):
        let coords = olm["start_coordinates"].getElems()
        if len(coords) == 2:
            return (coords[0].getInt(), coords[1].getInt())
    return (0, 0)

proc newMap* (olm_file: string, player_kingdom: tuple[nb: int, nm: string]): Map =
    # - olm_file  : .olm file containing tileset and tile data
    # - map_index : int | index 0 is for GUI/menu
    log |: fmt"Parsing map file: {olm_file} | Player ID: {player_kingdom.nb} ({player_kingdom.nm})" # TODO: .nm here is wrong before .olm parsing
    let olm         = parseFile(fmt"maps/{olm_file}")
    let pix         = if player_kingdom.nb > 0: player_kingdom.nb else: 1 # checks for positive number

    result.data     = parseOLM(olm, result.locs)
    result.cultures = parseCultures(getCultureFile(olm))
    result.kingdoms = parseFactions(getFactionFile(olm), result, pix, player_kingdom.nm)
    result.move     = getInitialCoords(olm, result.kingdoms[pix])
    result.time     = parseDate(olm)
    if result.time.year < 1 or result.time.month < 1 or result.time.day < 1:
        raise newException(Exception, fmt"Game has incorrect date set. Date needs every value (year/month/day) be positive number!")
    if len(result.data.mapping) < MV*MV: # temporary measure, we will eventually need to just center the map and adjust it to size in -drawMap-
        raise newException(Exception, fmt"Map file has too little tiles!")

proc moveMap* (map: var Map, shift: (int, int), dt: float32) =
    # moves the starting coordinates if the boundaries are not outside 0..map_size range
    if map.move[0] + MV + shift[0] <= map.data.size[0] and
       map.move[1] + MV + shift[1] <= map.data.size[1] and
       map.move[0] + shift[0] >= 0 and
       map.move[1] + shift[1] >= 0:
        map.move[0] += shift[0]
        map.move[1] += shift[1]

# proc newLocation* (map: var Map, affiliation: int = 0) =
#     # creates location and puts it on particular tile # todo? make variant without `map` needed that is by auto unaffiliated?
#     # what is this even used with?? no usages found tbh
#     let loc = newLocation(affiliation)
#     if affiliation != 0:
#         map.kingdoms[affiliation].locations.add(loc)

proc highlightTile* (map: Map, tcoord: (int, int)) =
    rect(x1 = TL * (tcoord[0]-map.move[0])  , y1 = TL * (tcoord[1]-map.move[1]),
         x2 = TL * (tcoord[0]+1-map.move[0]), y2 = TL * (tcoord[1]+1-map.move[1]))

proc newSession* (): Session =
    log |: "Initialising new session..."
    result.focus = (-1, -1)
    result.gmode = EXPLORE
    result.mmode = TERRAIN
    result.tick  = 1
    result.bdb   = -1 # no selection (default)
    result.fobj  = (-1, # no focus (per -1, -1 above)
                    Location.none,
                    SettlementTile.none)
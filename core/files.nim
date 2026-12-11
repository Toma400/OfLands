### MODULE THAT SHOULD HAVE ALL PARSING
#################################################
# FILES
# Module for all parsing
#################################################
import std/private/oscommon
import std/strformat
import std/strutils
import std/sequtils
import parsetoml
import resources
import cultures
import location
import logging
import common
import ../map

const START_HOUR = 10 # game starts at daytime

var MAP_GEN*  = -1 # var used for resource draining (`addResources` procs)

proc parseDate* (olm: TomlValueRef): tuple[year, month, day, hour: int] =
    if olm.hasKey("start_date"):
        let dates = olm["start_date"].getElems()
        if len(dates) >= 3:
            return (year: dates[0].getInt(), month: dates[1].getInt(), day: dates[2].getInt(), hour: START_HOUR)
        elif len(dates) == 2:
            return (year: dates[0].getInt(), month: dates[1].getInt(), day: 1,                 hour: START_HOUR)
        elif len(dates) == 1:
            return (year: dates[0].getInt(), month: 1,                 day: 1,                 hour: START_HOUR)
    return (year: 1, month: 1, day: 1, hour: START_HOUR)

proc parseCountRange* (cr: string): tuple[low, high: int] =
    let crp = cr.split("-")
    case len(crp):
      of 1: return (parseInt(crp[0].strip()), parseInt(crp[0].strip()))
      of 2: return (parseInt(crp[0].strip()), parseInt(crp[1].strip()))
      else: log |: fmt"Incorrect count range: {cr}"; return (0, 0)

#################################################
# FILES
#################################################
proc parseTerrainFile* (olt_path: string): OrderedTable[int, TilePrefab] =
    # parses .olt file and returns tile definitions in an OrderedTable
    log |: fmt"Parsing terrain file: {olt_path}"
    let oldata = parseFile(fmt"maps/{olt_path}")
    for cat in oldata.getTable.keys():
        if cat == "tile":
            for tile_key in oldata["tile"].getTable.keys():
                log |: fmt"Analysing tile: {tile_key}" # TODO: should be DEBUG type
                # optional values
                let winter_ix = if "winter_tile"    in oldata["tile"][tile_key]: oldata["tile"][tile_key]["winter_tile"].getInt()    else: -1
                let winter_mv = if "winter_mv_cost" in oldata["tile"][tile_key]: oldata["tile"][tile_key]["winter_mv_cost"].getInt() else: -1
                let tl_name   = if "name"           in oldata["tile"][tile_key]: oldata["tile"][tile_key]["name"].getStr()           else: ""
                # initialises prefab, using default values if key not found
                result[parseInt(tile_key)] = newTilePrefab(
                                                           tname   = tl_name,
                                                           mv_cost = oldata["tile"][tile_key]["mv_cost"].getInt(),
                                                           tbase   = oldata["tile"][tile_key]["tbase"].getStr(),
                                                           w_ix    = winter_ix,
                                                           w_mv    = winter_mv,
                                                           #road_ac = (false, false, false, false)         # TODO | temporary
                                                           )

#################################################
# RESOURCES
#################################################
proc parseResourcesFile* (olr_path: string): OrderedTable[int, Resource] =
    log |: fmt"Parsing resource file: {olr_path}"
    let olr = parseFile(fmt"maps/{olr_path}") # gets TomlValueRef
    if existsKey(olr, "resource"):
        for res_id in olr["resource"].getTable.keys():
            log |: fmt"Analysing resource: {res_id}" # TODO: should be DEBUG type
            let ix = parseInt(res_id)
            result[ix] = newResource(
                                     name   = olr["resource"][res_id]["name"].getStr(""),   # REQUIRED (in practice optional)
                                     index  = ix,
                                     weight = olr["resource"][res_id]["weight"].getInt(),   # REQUIRED
                                     qual   = olr["resource"][res_id]["quality"].getInt(0), # OPTIONAL
                                     fuel   = olr["resource"][res_id]["fuel"].getInt(0)     # OPTIONAL
                                     )

#################################################
# LOCATIONS
#################################################
proc parseLocationFile* (oll_path: string): OrderedTable[int, LocationPrefab] =
    # parses .oll file and returns tile definitions in an OrderedTable
    log |: fmt"Parsing location file: {oll_path}"
    let oll = parseFile(fmt"maps/{oll_path}")
    for cat in oll.getTable.keys():
        if cat == "tile":
            for tile_key in oll["tile"].getTable.keys():
                # optional values
                let lc_scap = if "storage_size" in oll["tile"][tile_key]: oll["tile"][tile_key]["storage_size"].getInt() else: 0
                # not optional value, but useful for debugging
                let lc_name = if "name"         in oll["tile"][tile_key]: oll["tile"][tile_key]["name"].getStr()         else: ""

                var lc_loot : OrderedTable[int, tuple[low, high: int]]
                if "storage" in oll["tile"][tile_key]:
                    log |: fmt"Parsing loot table for location: {tile_key} ({lc_name})..."
                    for res_id, res_val in oll["tile"][tile_key]["storage"].getTable():
                        lc_loot[parseInt(res_id)] = parseCountRange(res_val.getStr())

                var lc_prod : Production
                if "production" in oll["tile"][tile_key]:
                    log |: fmt"Parsing production table for location: {tile_key} ({lc_name})..."
                    for prod_id, prod_data in oll["tile"][tile_key]["production"].getTable():
                        let prod_id_parsed = parseInt(prod_id.split(" | ")[0])
                        let prod_data_seq  = getElems(prod_data)
                        lc_prod[prod_id_parsed] = (res   : prod_data_seq[0].getInt(), # resource ID
                                                   turns : prod_data_seq[1].getInt(), # turns needed to produce
                                                   count : prod_data_seq[2].getInt()) # resource count produced
                # initialises prefab, using default values if key not found
                result[parseInt(tile_key)] = newLocationPrefab(
                                                               lname   = oll["tile"][tile_key]["name"].getStr(),
                                                               bcond   = oll["tile"][tile_key]["bcond"].getStr(),
                                                               res_cap = lc_scap,
                                                               loot    = lc_loot,
                                                               prod    = lc_prod,
                                                               )

#################################################
# CULTURES
#################################################
proc getCultureFile* (olm: TomlValueRef): string =
    if olm.hasKey("data_cultures"):
        return olm["data_cultures"].getStr()
    return "" # aka "no file provided, use default"

proc parseCultures* (olc_path: string): OrderedTable[string, Culture] =
    # parses .olc file and returns tile definitions in an OrderedTable
    log |: fmt"Parsing cultures file: {olc_path}"
    result[DEF_CULT_ID]      = noCulture() # fallback culture

    if not fileExists(fmt"maps/{olc_path}"):
        log |: "Cultures file doesn't exist, returning default table."
        return

    let olc = parseFile(fmt"maps/{olc_path}")
    if "culture" in olc:
      for ix, clt in olc["culture"].getTable(): # 'name', 'parent'
          if "name" notin clt: # check for required keys
              log |: fmt"Culture of ID {ix} doesn't have all required keys. Skipping"[ERROR]
          # optionals
          let pt = if "parent"  in clt: clt["parent"].getStr()  else: ""   # | parent (defaults to none)
          let sh = if "showed"  in clt: clt["showed"].getBool() else: true # | show switch (used only for child culture)
          let al = if "av_locs" in clt: clt["av_locs"].getElems().map(proc (l: TomlValueRef): int = l.getInt()) else: newSeq[int]()
          let ab = if "av_blds" in clt: clt["av_blds"].getElems().map(proc (l: TomlValueRef): int = l.getInt()) else: newSeq[int]()
          let ae = if "av_ents" in clt: clt["av_ents"].getElems().map(proc (l: TomlValueRef): int = l.getInt()) else: newSeq[int]()
          # required items
          let nm = clt["name"].getStr()

          log |: fmt"Registering culture: {ix} ({nm})"
          if pt == "":
            result[ix] = newCulture(ix, nm, al, ab, ae)
          else:
            if pt in result:
              result[ix] = childCulture(result[pt], ix, nm, al, ab, ae, sh)
            else: log |: fmt"Couldn't find culture {ix} parent: {pt}. Skipping registration"[ERROR]

    # if "_" was set in .olc file to include buildings/entities/locations, overwrites the naming
    result[DEF_CULT_ID].name = "Undefined" # setting player-facing name

#################################################
# FACTIONS
#################################################
proc getFactionFile* (olm: TomlValueRef): string =
    if olm.hasKey("data_factions"):
        return olm["data_factions"].getStr()
    return "" # aka "no file provided, start with only player"
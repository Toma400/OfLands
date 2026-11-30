##########################################
# PARSECOMMON
# Exporter's shared objects/procs
##########################################

type
  IntermediateMap* = object
    name*: string
    size*: tuple[width, height: int]
    properties*: tuple[
        #factions_count : ?int
        start_coords : string, # "" if no field in OLM/TMX file
        start_date   : string, # "" if no field in OLM/TMX file
    ]
    errors: seq[string] # missing items should be guardrailed and noted here

proc err* (im: var IntermediateMap, msg: string) =
    add(errors, msg)

proc newProject* (size : tuple[width, height: int],
                  name : string): IntermediateMap =
    result.size = size
    result.name = name
    result.properties: ( # SHOULD BE SELECTED EVENTUALLY
        start_coords : "",
        start_date   : "",
    )

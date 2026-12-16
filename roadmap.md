# Roadmap
This list here is non-exhaustive, but also non-declarative planning for features.

Ideas for versioning:
- 0.1.x - basic features, implementation of surface systems/objects
- 0.2.x - game-breaking, technical revamps
- 0.3.x - actual gameplay introduction

### 0.1.3
- **theme**: "cultures"
- mvp
  - order resources by index instead of order of inputting
  - GUI
    - resource/entity list should be reworked to imitate listbox more closely (arrows)
    - ```py
      SettlementTile/Location = object
        res_s : seq[int]
      # ^ prod_rs + res_stored, only IDs, with duplicates removed
      # bonus points of the above? the order of seq *is* your view order
      # so you can sort it easily during addition/post addition, unlike Table types you iterate over currently
      lbox  : tuple[low: int, high: int] # listbox range, should be at max 0..len(res_s)-1
      var mv # for context, remember you have variable that spaces out elements by adding their height to it
      # visualisation
      draw("-------", y)
      if lbox.low > 0: drawButton(" ^ ", y, var mv) # one that pushes listbox up | should add its height to `mv`
      for item_ix in res_s[lbox.low..lbox.high]:
        resourceCard(y, var mv) # each resource card adds its height to `mv`
      if lbox.high < len(res_s): drawButton(" V ", y, var mv) # one that pushes listbox down | should add its height to `mv`
      draw("-------", y+mv)
      ```
    - the above can make all OrderedTable storing resources/production easily movable to
      just Table format, since the order would be decided on seq level
    - introduce tabs feature (invisible/off, but prepared for 0.1.4 is possible)
  - Configurator enabling possibility to start as new faction (use of `Lord Britain` lol,
    but also yielding you settler entity to place as easier test)
  - Tiled Exporter
    - object allowing for easy .olm/.tmx -> object -> .olm/.tmx translations
    - export and import options
    - empty project setup
    - GUI
      - path (defaults to `tiled` folder)
      - .tmx files list, option to convert to .olm (standard export)
      - .olm files from `maps` folder, option to import them into .tmx
      - new project setup
        - map resolution (in tiles size), 32px tiles' size is used automatically
        - necessary values
        - optional tileset images to use
- scope creep
  - file system changes
    - `system`-like files separated out of map file? and/or overwriteable, but not
      provided by map and kept as purely gamefile
    - entities tileset/file instead of current in-game handling
  - settlements: settlement tile can be named? to signify districts etc.
    - `tile_resources` could be probably repurposed even for multiple elements, e.g.
      metadata with buildings too, and resources only after particular syntax?
    - ```
      EXAMPLE:
      
      [X, Y] District Name | commentary
      ..commentary1
      > Buildings
      ..commentary2
      building : metadata
      > Resources
      ..commentary3
      resource : count-range
      ```
    - Idea on how to convert this into current system with little key swaps - it could
      include commentary as well
    - ```toml
      [settlement.385]
      kingdom = 19
      name    = "Elinhir"
      tier    = "city"
      [settlement.385."310__162"] # commentary from [] block??
      # commentary1 caught?
      district_name = "Orange Road"
      [settlement.385."310__162".buildings]
      # commentary2 caught?
      fields = "data"
      [settlement.385."310__162".resources]
      # commentary3 caught?
      0 = "120-150" # septim
      10 = "9-12" # coal
      20 = "10-12" # meat
      23 = "4-7" # bread
      ```
  - technicals
    - exporter: separate Tamriel map from pack, so no-map version can be uploaded upon release
      - laptop: provide "vanilla" map for release
    - map versioning? for now simple == equaling, later on could work like IoA dependency
      - should be checked by Configurator to only list compatible maps
      - when loading by game, the error would be logged? maybe it could have pre-processing
        stage where it would ask for confirmation with proceeding? so user would be warned?
    - ensuring proper parsing of `files.nim elements`
      - optional/required should be properly set up, so they are actually following their
        rules from modding doc

### 0.1.4
- **theme**: "entity movement"
- pre-planning
  - Of Lands' doc, edited and adjusted to new goals, having split off technical section
  - rewritten map making guide in .pdf format and easier structure to follow
- mvp
  - entities' rework, separate tileset/.ole file so it's no longer under system files
  - entities' movement
    - system for 'planning' the move and calculating cost/turn count
    - per-tile differences in speed
  - claimage of unowned locations
  - GUI
    - turn on tabs, switching context from tile overview to entity list
    - have 'entity focus' that would use `ptr Entity | None` that would mean selection
      of entity and change GUI to have unique "entity management"
    - add entity movement menu/mode for planning it
  - ability to hire entities? in settlements and/or inns
- scope creep
  - ensure faction owned locations show on FACTION map mode differently?

### 0.1.5
- **theme**: "entity-settlement interaction"
- mvp
  - adding possibility to view storage if owned entity stands on loc/settlement of
    another faction (no management menu should be possible still)
  - entity storage
  - ability for entity to take resources from same-faction tile
  - ability for entity to drop resources onto same-faction tile
- scope creep
  - automation `to consider how achievable for 0.1.x, freely move to 0.1.5 also if needed`
    - system for 'planning' the automated routes
    - automating the movement?
    - automating the pickup?
    - automating the drop?
    - handling the errors (e.g. no resources to take, reaching cap on delivery place)
    - blocking non-same-faction interaction (trade will be established later, but would
      include not obvious "agreed" exchange, but haggling/requests of resources, which
      could be denied)

### 0.1.6
- **theme**: buildings
- buildings system for settlements (separate tab)
  - production systems related
- overhaul of settlements to accommodate different look depending on culture
- culture pools
  - entities to hire in settlements
  - locations to be built by builders
  - settlement buildings to be constructed
- entities hiring in cities?
  - requires location producing food (<- really?)
  - would test the pipeline of (automating) delivery > hiring from resources produced
  - would test ability to increase delivery by increasingly more entities involved
- builders able to create locations
  - "building site" stage so that you can "store" resources for the building to get made?
    (so that builders can build stuff they can't store resources for as one entity)
  - buildable locations pool decided on entity level, not culture? would make future
    entity subscription per culture more important

### 0.1.7
- **theme**: "consumption / resource usage"
- food/fuel/money consumption
  - categorisation of items so they can be picked from diverse pool
    - showcase of category in item list? so you can see drain value and what items are
      drained
    - ID pointer from map properties to the coin item (by default 0?); used as a tax
      for settlements and payment? for military entities
  - settlement consumption (food/fuel)
    - button for prioritised item from category
    - for now, no penalty for reaching bottom
  - entity consumption
    - entity having health bar/food needs, restored upon eating food periodically
    - management system of automatically feasting if below particular level?
    - degrading health with starvation? slower movement? perishing upon reaching 0 hp?
    - question: should food be restored w/o cost in cities, or with lesser cost?
      - management system prioritising city feast over "below level" one? (to save food)
    - lack of payment could queue but lower the morale? (what morale would be used for
      outside of army?)

### 0.2.x.
- loading bar (0.2.0)
- tile system rework?? think this through and _fully_ finalise design doc/planning
  before that to have clear road forward (0.2.0)
  - regions introduced?
  - production modifiers affecting time-rate/count-rate by reducing or disabling it
  (e.g. winter disabling wheat farming?)
    - special GUI markers for various reasons, and special production icon to indicate
      slowed down/auto-disabled production
- importable .olm/.olr/.olf? (0.2.1 - after all map-specific pieces are done)
  - cheatsheet generator for resources/factions in Tiled?
- resolution adjustability (0.2.2)
- road performance improvements (0.2.3)
- ... (0.2.4+)

### 0.3.x.?
- culture contextuality (locations/settlements/entities per culture?)
- [settlement buildings/system drawing them correctly]
  - limits on buildings per tier
  - settlement tier advancing?
  - resource requirements (possible to achieve with pre-made locations? and if entity
    system has builders at this point, they could also setup locations)
  - storage = upping the storage cap

### General todo
- **REWORKS**
  - Tile system being separated onto "background" and "top" (e.g. forest layer and grass
    layer)
    - this allows for huge versatility of designs, e.g. forests in combinations that would
      normally require ton of additional tile copies
    - mix-matching region/region objects could also exist for borders
    - deforestation etc. could likely be done through "upper tile" context
  - custom format
    - make example files/blank map
    - make .olf/.olm/etc. importable
    - make files more optional/have fallback
    - ^ above only makes sense if Tile system is reworked/agreed on
  - adjustable resolution?
- **CODE**
  - Roads
    - improvement to performance
      - use of threadpools 
      - data check by chunks, with smart system going outwards from chunk player spawn in
    - checks for placement and potential routes (roads should not always go in
      all 8 directions, see mountains or bridges?)
  - GUI
    - fix Nico's GUI text size
    - **create proper theme with custom colours**
  - Entities moving
    - make list of entities on particular tile and let player select entity
    - when selected, let player move the entity and show the "path" with cost per tile
      (and summed up)
      - make movement "accumulate" travel points and let this reset only after
        travel is done (meaning if you change route during travel, it would keep
        the progress)
  - Locations
    - make locations' ownership binding possible on factions' file (also via Tiled)
      - colours could be inherited from banners, randomised, or custom - in the last
        case however we would need to make them work with palette registry *and* make
        a way for OL to know what index to point at (see [#6 GH's issue](https://github.com/Toma400/OfLands/issues/6#issuecomment-3616103920)
        that has similar concern re: colours)
  - Settlements
    - list of resources in the particular tile/settlement, with amounts
  - [Emscripten pipeline to support Linux/MacOS?](https://github.com/treeform/nim_emscripten_tutorial)
  - Factions
    - button to special mode where it would show faction alignment through colours
      - colours would need to be a part of palette somehow
  - Other
    - fix palette issue
    - check optionality of data (both in Tiled exporter and OL's importer)
- **TILESETS**
  - more regular textured tiles (actual meadow, trees v2, grass?, singular tree?) 
  - mountains & cliffs
    - hill type following these?
  - more vanilla regions
  - split off PTR map at that point (and include PTR regions then!)
- **TILED INTEGRATION & TOOLING**
  - plugin for specific shifting
    - single ID shift (e.g. 5 -> 30)
      - useful for changes like moving that dumb rock
    - mass ID shift (.toml file with `A -> B` pairs)
      - will be super useful for future landmass tileset?
  - deAI current plugin for god's sake
    - fix negative moves 

### 0.1.x
- Locations (only the ones that can easily have no assignment, e.g. forts)
  - A way to build empty forts to showcase structure & tie them to permanent map data
    - Route mode should be turned into architecture mode?
  - ...if we set kingdom struct, we may go with assignments even, dunno
  - TODO: Make something to indicate their type (e.g. if it's fort or something else) and how
    this reflects further relation (e.g. how ruined fort is connected to fort)
    - probably should work like `deforestation` does for landscape (`repair` data?)
  - showcase? make a way for in-game placement of location on map
- Settlements system added
  - There should be a button "create settlement" that is enabled:
    - when you don't have any settlements as a kingdom
    - when you highlighted settler
  - ...depending on option above, you'd be able to pick any area, or one that settler
    stands on?
  - optionally, you could be introduced to settler entity first and do initial settlement
    via settler (so the system is more coherent)
- Save-wise (later) it would make sense to keep names of tilesets in Map struct
- Making sure .oldata tiles can be skipped or not have a name

### 0.2.x
- More tiles
  - Natural
    - rivers
  - Features
    - bridges
- Expanding tile data (.oldata) with more base info?

### 0.?
- Being able to dump Map object into file and load it afterwards (savegame)
- Scaling up? (60x60 tiles, 15x15 map view, x2 scale (the same system that showcases
  tile highlight))
- Fog of war, with certain distances enabled by owned settlements, locations and entities
- Customisable roads so map can have unique types (e.g. railroads, desert roads etc.)
  - ability to limit building of the road to particular tiles? (e.g. desert roads only
    on sand)
  - some entities being limited with their movement to go only through particular tiles?
    (trains going only through railroads)
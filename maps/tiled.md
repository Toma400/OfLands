# Tiled integration
Of Lands supports making maps with Tiled software. The bespoke JavaScript plugin can be used to export maps into Of Lands' native data formats (`olm`, `olt`, `oll`, `olc`, `olf`, `olr`).

Table of contents:
- [Setting up layer and tilesets](#setting-up-layers-and-tilesets)
  - [Landscape and locations](#----landscape-and-locations----)
  - [Resources](#----resources----)
  - [Roads](#----roads----)
  - [Factions and settlements](#----factions-and-settlements----)
    - [Cultures](#----cultures----)
- [Tilesets metadata](#tilesets-metadata)
  - [Landscape](#----landscape----)
  - [Resources](#----resource----)
  - [Locations](#----location----)
  - [Settlements](#----settlement----)
  - [Factions](#----faction----)
- [Additional map metadata](#additional-map-metadata)
  - [Starting coordinates](#----starting-coordinates----)
  - [Starting date](#----starting-date----)
- [Mapmaking](#mapmaking)
- [Non-Tiled moddability](#non-tiled-moddability)
  - [GUI colours](#----gui-colours----)

### Setting up layers and tilesets
Of Lands functions upon multiple layers and tilesets, although not every single one
of them are essential.

<!--
#### --- Prerequisites ---
There are some necessary data that you need to include since version 0.1.2 to your map
when making it. Head to `Map > Properties` and add the `compatibility` field, with string
type. Then, put exact version number you aim your map to be compatible with - it should
follow exactly the official numbering pattern (e.g. `0.1.2`).  
In the future, the compatibility field may be expanded with more functionalities, but
for the time being it is made in most primitive way to check for exact match. This way
the game ensures the map was properly exported with all required data.
-->

#### --- Landscape and locations ---
Landscape and location layers and tilesets are required for the game to start. They are
the base building blocks for .olm files.

To create landscape and location layers, simply make tile layers called `Landscape` and
`Locations`, respectively.  
Initialise tilesets with the same names. When putting tiles of respective tileset,
you will be able to export this data to OL files.

Simply creating tilesets and layers and putting tiles on the map isn't enough for the OL map
system to properly export. See the Tileset Metadata section later in this document, 
specifically the Landscape and Location portions, for what is additionally needed.

#### --- Resources ---
Resources are defined in `Resources` tileset. Each tile will then be analysed by the game
to create registry of items, used by the map. Required data can be found the the Tileset 
Metadata section, specifically the Resource portion.

#### --- Roads ---
To make roads, create a layer named `Roads`. The layer is optional, so
not having it in the Tiled map won't cause any issues during export.  
Next, use tileset that will have indexes `1` and `2` available (so, second and third
tile). Index 1 (second tile) is dirt road, while index 2 (third tile) is stone road.  
You can use some placeholder icons to visualise roads placed.

#### --- Factions and settlements ---
Factions are registered in two steps: first, you should state the amount of registered
kingdoms in map properties. Head to `Map > Map Properties` in menu, and add property
`factions_count` (of integer type) - the number stated there will make game check for
this number of factions on the faction tileset.

Next step is making the tileset, shared between faction registry and settlement one. It
should be named `Factions` and contain at least amount of tiles equal to faction count
set above.  
Faction registry works by checking amount of tiles equal to this count - iterating
over tiles' data and art respectively, for faction's information and icon visible in-game.

Any tiles past that count can be used freely for settlement markers - they do not need
to have any art, as the marker only matters by its ID placed on map and data stored on
tile. Therefore it is important to also create `Settlements` layer, where settlement
markers can be put.  
This is a good opportunity to use placeholder icons for the settlement marker, as it can
help you with indicating what a particular marker represents. It is crucial to
include all required properties (which can be found in Tileset Metadata, the Settlements portion) for the
settlement marker for it to be recognised as a settlement and registered by the game.

Faction number required by settlement is faction's index + 1 (so, it starts from
number 1 (being index 0 on tileset)).  
A faction is only recognised by the game if it owns at least one settlement.

#### --- Cultures ---
Cultures are set up from faction/settlement tileset. Go into `Tileset > Tilset Properties`
and add the string property `cultures`. Open it in extended mode.
Here you can register new cultures and add locations, buildings and entities to its pool.
```toml
# Culture string that do not start with [, +/-L, +/-B, +/- E is seen as comment
# All parsed items usually also allow you for inline comments
# this example will use classic '#' for proper visualising but it's totally optional

# Before you register any culture, you can set up default locations/buildings/entities
# that will be added to all entries
# Adding uses +L (for locations), +B (for buildings) and +E (for entities)
# with number/ID of added item; everything past that number is treated as comment
+L 100 # location of ID 100 is added to the shared pool

# You can remove items by doing -L/-B/-E; if they weren't registered, they will be skipped
-L 100 |# removed location 100 from pool
-L 50  |# location 50 wasn't in pool, so removal fails silently

# Setting up culture registry works upon putting name of the culture in [] brackets
# Name you put here is player-facing name, but upon export it will be parsed into ID
# (lowercased and with whitespace replaced with _)
[Culture1] # any text after brackets is treated as comment
+L 33 # adding location under culture's registry will add it to the culture pool

# There's also concept of child culture - the child culture inherits all traits of its
# parent and can then add things upon it or modify them (in programming it'd be inheritance
# system found in class system)
[Culture1:Culture2] # in this example, culture2 will have L33 in location pool already
+L 52 # and this adds location to culture2
# the final location pools will be:
# - culture1 - [33]
# - culture2 - [33, 52]

# the whole system works obviously for all types of items (L/B/E) and with -/+ system
# allowing you to remove inherited items too

# last but not least, you can use identation if it helps you to visualise things
# []/+/- is checked on first non-whitespace letter, so whitespace is autoremoved for checks
    [Culture2:Culture3] # child cultures can also have their own child cultures

    # ^ in culture's name (usually at the end) indicates "invisible" culture
    [Culture2:Culture4^]
    # invisible culture uses all mechanics/pools, but is not shown to player
    # in the example here, culture shown to player will be Culture2, not Culture4
```
There's also special culture that is useful to include in your file if you have any
"shared" items and factions without culture - if you put `[_]`, registering culture "_",
it will allow all factions that haven't been subscribed to particular culture to use
shared pool.

### Tilesets metadata
Making tilesets, you can use Tiled's metadata feature to export .oldata and .olf files.
Depending on tileset type, it will require you to have different metadata to allow 
.oldata/.olf to be created.

#### --- Landscape ---
- `name` _: string_ - name of the tile
- `lbase` _: string_ - base the tile uses; dictates things like motility or building conditions;
            can use following values:
  - `land` - contains primarily landmass
  - `water` - contains primarily water
  - `lava` - for lava streams or lakes
  - `void` - for special uses
- `mv_cost` _: integer_ - cost of movement through the tile; for reference:
  - `15` is default movement across normal tile (takes normal entity 1 turn)
  - movement cost with road is calculated separately by decreasing the base cost
- winter data - if you want to have winter variant of the tile, there's optional data you can add:
  - `winter_tile` - index of tile to be used for winter appearance (if doesn't exist,
                    defaults to regular appearance)
  - `winter_mv_cost` - cost of movement (if doesn't exist, the `winter_tile`'s movement
                       is used (so if this value doesn't exist, it's value of `mv_cost`))

#### --- Resource ---
Resources in-game are recognised by their numerical IDs. Tiled exporter starts with the
number 0.
- `name` _: string_ - name of the resource
- `weight` _: string_ - storage capacity taken by resource
- `qual` _: int_ - quality (optional); if not applicable, use 0
- `fuel` _: int_ - fuel value (optional); if not applicable, use 0

#### --- Location ---
- `name` _: string_ - name of the location
- `bcond` _: string_ - condition for location to be placed (also on premade map); can use following values:
  - `land`  - can be placed on land tiles
  - `water` - can be placed on water tiles
  - `submerged` - can be placed on both land and water tiles
  - `air`   - can be placed on tiles that do not obstruct sky (most of them)
  - `all`   - can be anywhere
- `storage_size` - size of the storage (optional)
- `production` - produced goods (optional, works only if storage_size > 0)
  - syntax similar to [settlement's `tile_resources`](#----settlement----), but
    it doesn't take coordinates _and_ has different value syntax
  - value syntax is: `daycount / resource count`, where `/ resource count`
    defaults to 1 if not provided; daycount is more important as it basically
    tells the game if the location produces resource everyday (1 or lower)
    or if it requires multiple days to yield resource
  - each line is separate production pool, meaning you can have two production
    systems for the same resource (as shown below for coins)
  - any additional `/` marks the comment, but only first additional comment is
    translated into .oldata file (exporter combines ID comment and counter
    comments, so you can use it to signify production item and additional
    circumstances like done below)
  - example syntax:
```toml
0 | coin = 1 / 10
0 | coin = 7 / 100 / earns 100 coins each seven days (Sunday higher earnings)
```
- `storage` - contents appearing in unowned locations
  - working in similar way to [settlement's `tile_resources`](#----settlement----), but
    without taking coordinates and affecting only unowned places
  - since it's meant to be "loot list" more than preparation storage, it's recommended
    for these values to be ranges starting from 0

#### --- Settlement ---
- `kingdom` _: integer_ - faction number the settlement belongs to (must be positive)
- `name` _: string_ - name of the settlement (optional)
- `tier` _: string_ - tier of the settlement, one of following:
  - `village`
  - `town`
  - `city`
  - `polis`
  - `castle` - special; fortified settlement or castle/chapel
  - `tent` - special; tent village
- `tile_resources` _: string_ - resources stored in each settlement's tile (optional)
  - Of Lands analyses the list by order provided, meaning you can troubleshoot issues
    by expectation of following that logic
  - although this field is of string type, it relies on extended writing mode (three
    dots)
  - you can mimic this behaviour by including "\n" symbol whenever new line should
    be (extended mode puts them automatically)
  - the formatting of the file reminds one of TOML, but with some differences
    - `[X, Y]` indicates coordinate and is required for registration of resources
    - resources use `ID : count` syntax and are added to the tile used above them
    - you can make resource comment by putting `| comment` in between ID and colon
    - any line without brackets or colon is ignored/can be used as comment/separator
    - count can be either static (single number) or range (two numbers separated by `-`);
      in second case, the final number of resources will be randomly selected from
      between both values (including)
    - whitespaces are ignored and can be used to prettify the formatting
    - coordinates without resources listed are ignored (so can be used as future reminder)
    - resource registry example:
```yaml
[15, 70]
0 | money : 100
1 | wood  : 0-10
ore section (ignored line)
11 | iron : 5
12 | gold : 5
```

#### --- Faction ---
- `name` _: string_ - name of the faction
- `culture` _: string_ - ID of culture faction belongs to (if not used, `Undefined` culture is used)
- `description` _: string_ - description of what the faction is (optional)
- `start_coords` _: string, string_ - two coordinates indicating starting position when
                                      playing this particular faction (optional);
                                      see also relevant note on `0, 0` coords [here](#----starting-coordinates----)

### Additional map metadata 
In addition to the above, you can also set some data to the map itself. You can enter
it by clicking on `Map > Map Properties`.

#### --- Starting coordinates ---
You can set map's starting coordinates by adding `start_coords` property. The property
should be string, but contain `int, int` data (e.g. `128, 128`) as it will be transferred
in such form to .olm file.  
Mind you, faction starting coordinates take priority over map ones. If no property is
set, default value is `0, 0`.

**NOTE**: Do not set value `0, 0` if you add this property - for some reason Of Lands'
file parser has issues with collection of pure zeroes. Mark it as `1, 1`, or just do
not add property since the default will set you at this exact area.

#### --- Starting date ---
Default date map is set with is 1st January, of year 1. If you want to set it to different
value, create `start_date` property. It should be string type, but contain `int, int, int`
value (e.g. `300, 10, 1`). The date format goes in order of year, month and day. You can
set less values (e.g. just year) but keep in mind any values past three will be skipped.  
Also be careful to not set month or day values that would be impossible in regular
calendar, as it can result in crashing the game.

### Mapmaking
If you have your files correctly set up, you should have these following map layers:
- Roads _(optional)_
- Locations
- Settlements
- Landscape

The order is not required, but works pretty well, especially if you adjust transparency
so that you don't have too much visual noise going on.

Putting landscape and locations is as simple as it gets - just use tileset of the same
name on the respective map layer. Remember location not suitable for landscape tile will
not be added (e.g. fortress requiring land won't be added to water layer).

Placing village/town/city is a bit more tricky. Put item respective of the settlement
from `factions` tileset on settlement layer. If you want for location to be owned, use
the faction item (from those grouped before settlements) and place it on the settlement
layer too - if you keep the order of layers from above, it will be placed below the
location icon.

### Non-Tiled moddability
While most things are editable through Tiled directly, some of more miscellaneous aspects
of the game need direct changes to files.

#### --- GUI colours ---
To edit colours of GUI (that are not set in `gui.png` tileset), open (or create, if the
file doesn't exist) `gui.toml` file in `gui` folder.  
Next, write or edit any of following keys to set their values:
- `text` - colour of regular game text
- `warn` - colour of warnings and GUI elements related
- `main` - colour of GUI elements (buttons etc.) when idle
- `active` - colour of GUI elements (buttons etc.) when clicked
- `outline` - outline of GUI elements (buttons etc.) when idle
- `hover_ol` - outline of GUI elements (buttons etc.) when hovered
- `text_flt` - text on GUI elements (buttons etc.), flat
- `text_ins` - text on GUI elements (buttons etc.), inset
- `text_ots` - text on GUI elements (buttons etc.), outset
- `text_dis` - text on GUI elements (buttons etc.), disabled

Key values are meant to be array of three `uint8` (numbers of range 0-255) values, 
representing respective RGB value.  
Example: `[128, 128, 128]`  
**Important note**: using `[0, 0, 0]` will produce crash due to Of Lands' file parser
bug, so in this case it's recommended to use values such as `1, 1, 1`

If respective key is not filled, the default value will be used. Default values can
be seen in [this file](/core/render/colours.nim), under `basePalette.COLS` table.

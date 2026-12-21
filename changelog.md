# Changelog
Versions:
- 0.1.x
  - [0.1.3](#0.1.3)
  - [0.1.2](#0.1.2)
  - [0.1.1](#0.1.1) 
  - [0.1.0](#0.1.0)

### 0.1.3
- introduced cultures feature
  - managed by optional `.olc` file, exportable from Tiled
  - factions can be bound to culture, or will use default `Undefined` if not specified
  - cultures can be nested to indicate flowing inherited traits
  - cultures have pools for built locations, buildings and hired entities
  - allows shared pools and fallback culture
- configurator
  - added information about culture and count of locations
- exporter
  - created initial app allowing for .tmx import and .olm export
    - technically .olm can be imported too, but it's not available in the app yet
- file changes
  - `.oldata` format was withdrawn in favour of separate, more coherent `.oll` and `.olt`
    ones (now stored along other map files)
- fixes
  - [#15: Missing SSL .dll files](https://github.com/Toma400/OfLands/issues/15) (backfilled
    0.1.1/0.1.2 website archives to fix previous versions too)

### 0.1.2
- Locations are able to produce resources now (based on .oldata files)
  - production pools let multiple resources be created in varied rate
  - after reaching storage capacity, the production stops until freed
  - only owned locations can produce resources
  - resource production can be disabled with button
- Resources
  - looking at resource list is now gated behind ownership of location/settlement
- GUI
  - clicking on GUI doesn't cancel cell overview anymore
  - day phase identifier added, indicating what time is it visually
  - resource list improvements
    - production switch has been added
    - formatting has been changed to follow vertical alignment
    - produced items are now prioritised in order
    - storage horizontal lines are now showing consistently

### 0.1.1
- Configurator recognises Of Lands version and informs you if it's outdated regarding
  latest released one
- Settlements
  - Resources can be stored on settlement tile and viewed
- Locations
  - Resources can be stored on location tile and viewed
  - Unowned locations can have loot pool to generate randomly resources with
- Resources
  - Reworked their system to use numerical ID **| mapbreaking**
    - `ID` field is now out of use
    - change for more uniform/bug-free format that doesn't affect translations
  - Have weight field, so they can't overflow tile storage cap
- Time
  - Moved starting hour from 1 to 10 and prepared day 6-hours phases system
- Technical
  - Added logging system

### 0.1.0
- Created minimal .olm/.oldata system with its parsers
- Made base game structure with ability to interpret `.olm` and `.oldata` files
  - This includes loading maps of any size (bigger than 30x30)
- Wrote `tiled.js`, Tiled plugin to export its maps into `.olm` format
  - It also supports custom properties that are exported into `.oldata` file
- Made map used by game and grid visibility configurable through `.ini` file
- Created GUI
  - Custom cursor replacing mouse
  - Clicking on tile highlights it and showcases zoom-in and information about it
    in the sidebar
  - Map modes switch view on map between terrain and faction overlay
  - Buttons can have customised colour theme
- Added time system, showcased on GUI
  - Winter is also seen on tiles that can change their appearance as the season comes
- Added location system, including rendering of locations put on map
  - Made rendering of locations (with ones from premade map being `faction=0`) with
    their info shown when tile is highlighted
  - Locations are automatically removed from premade maps if they don't follow proper
    conditions for building
- Added entities system
- Added basic factions system recognised and stored by the map
  - Locations, settlements and entities affiliated are marked accurately
  - Factions can be initialised with custom `.olf` file and joined by using Configurator
  - Factions have their unique banners
- Added settlement system
  - Settlements have unique icon, depending on their tier and location
  - Settlements can be initialised with custom `.olf` file
- Created resources system
  - Resources can be registered by `.olr` file
  - Technically they are storeable in settlements, there's no system to make them
    stored there however
- Added road system
- Added turn system, advancing game time
- Added initial starting mode, which requires you to drop settler on some 
  walkable tile (if you don't have settlement)
- Included Configurator to serve as placeholder starting tool before proper "new game"
  menu is made
- Game and Configurator have icons both in-game and embed into executable
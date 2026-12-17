import zipfile
import shutil
import os

FILES = [
    "gui/font.png",
    "gui/font.png.dat",
    "gui/grid.png",
    "gui/gui.png",
    "gui/gui.toml",
    "logs/.gitignore", # ideally could be removed in favour of pure folder addition, but `mkdir` somehow doesn't work
    # TODO: removed so players can't break their game! "maps/default.olm",    # those to be replaced later
    # TODO: removed so players can't break their game! "maps/default2.olm",
    "maps/tamriel.olm",        # temporary TES stuff
    "maps/tamriel.olf",        # temporary TES stuff
    "maps/tamriel.olr",        # temporary TES stuff
    "maps/tamriel.oll",        # temporary TES stuff
    "maps/tamriel.olt",        # temporary TES stuff
    "maps/tamriel.olc",        # temporary TES stuff
    # "maps/tamriel.ole",        # temporary TES stuff
    # "maps/summerset.olm",
    "maps/tiled.js",
    "maps/tiled.md",
    #"music",                   # pure folder!?
    # INCLUDE `tamriel` soundtrack when music works!
    "tiled/exporter.ini",
    "tilesets/land.png",
    "tilesets/locs.png",
    "tilesets/ptr_locs.png",      # temporary TES stuff
    "tilesets/factions_ptr.png",  # temporary TES stuff
    "tilesets/resources_ptr.png", # temporary TES stuff
    "tilesets/entities_ptr.png",  # temporary TES stuff
    "tilesets/system.png",
    "Of Lands.exe",
    "Of Lands Configurator.exe",  # probably temporary
    "Of Lands Map Exporter.exe",
    "oflands.ini",
    "ol.ico",
    "ol.png",
    "cacert.pem",            # required for Configurator
    "libcrypto-1_1-x64.dll", # required for Configurator
    "libssl-1_1-x64.dll",    # required for Configurator
    "SDL2.dll",
    "SDL2_image.dll",
]
TILED_BACKUP = [
    # tilesets registered
    "maps/Settlements.tsx",
    "maps/PTR Locations.tsx",
    "maps/Of Lands (Main).tsx",
    "maps/Roads.tsx",
    "maps/Resources.tsx",
    "maps/Entities.tsx",
    # project files
    "maps/tamriel.tiled-project",
    "maps/tamriel.tiled-session",
    "maps/tamriel.tmx"
]

os.system("compile.bat")

shutil.copy("oflands.ini", "../oflands.ini")

with zipfile.ZipFile("../OfLands.zip", mode="w") as archive:
    for f in FILES:
        if os.path.exists(f"../{f}"): # skip if doesn't exist
            with archive.open(f, "w") as fw:
                with open(f"../{f}", "rb") as fr:
                    fw.write(fr.read())
    # archive.mkdir("logs") # see: https://docs.python.org/3/library/zipfile.html#zipfile.ZipFile.mkdir

with zipfile.ZipFile("../OfLands_TILED_BACKUP.zip", mode="w") as archive:
    for f in TILED_BACKUP:
        if os.path.exists(f"../{f}"): # skip if doesn't exist
            with archive.open(f, "w") as fw:
                with open(f"../{f}", "rb") as fr:
                    fw.write(fr.read())
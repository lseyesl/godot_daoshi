param([string]$Root = "prototypes/gui_deng_town", [string]$Work = ".local/recast/environment")
New-Item -ItemType Directory -Force "$Work/lab", "$Work/input", "$Work/models" | Out-Null
"config_version=5" | Set-Content "$Work/lab/project.godot"
foreach ($item in "scenes/buildings","scenes/parts","scenes/temple_parts","scenes/interiors","scripts/world/masters/baked","scripts/bridge_study/trees","scripts/street_profile.gd","scripts/world/street_profile.gd","terrain/terraces.gd","terrain/plan.gd","addons/procedural_paths/street.gd") {
    $parent = Split-Path "$Work/lab/$item" -Parent
    New-Item -ItemType Directory -Force $parent | Out-Null
    Copy-Item "$Root/$item" -Destination $parent -Recurse -Force
}
foreach ($pack in "town-kit","east-bank-kit","ruined-temple-kit","temple-hillside","paper-effigy-apparition","river-light-apparition") {
    Copy-Item "$Root/assets/$pack.glb" "$Work/input"
}
foreach ($item in "scripts/world/town_brush.png","scripts/world/masters/ink.gdshader","scripts/world/masters/grove_wind.gdshaderinc","addons/procedural_trees/ink_sprig.svg","scripts/world/ridge_brush.gdshader") {
    New-Item -ItemType Directory -Force (Split-Path "$Work/lab/$item" -Parent) | Out-Null
    Copy-Item "$Root/$item" "$Work/lab/$item"
}
Copy-Item "$Root/addons/ambient_wildlife" -Destination "$Work/lab/addons" -Recurse -Force

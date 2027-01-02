# NOCTERNA — Moss and Mist • v0.6.2

A small, original Godot visual experiment for the first-person fantasy RPG concept:
early-2000s-inspired geometry, textured surfaces and distinct realm atmospheres,
rendered without intentionally reducing the 3D resolution.

## Run the demo

1. Switch to the moss-v0.6.2 branch in GitHub Desktop or extract its ZIP.
2. Open Godot 4.8 (the version used to test this prototype).
3. In the Project Manager, click **Import**, select the extracted
   `project.godot`, and open the project.
4. Press F6 only if the lookdev scene is open, or press **F5** from anywhere to run.

No plugins, external accounts, assets or network access are required.

## Moss and Mist

Press **1** then **H** to approach the old gate in Verdant. The path bends
between the two towers. Try **2** then **H** for the bare trees in Umbral.
Use **T** to reach midnight and **Y** for rain. The paving darkens and catches
light as it gets wet. The gate mist thins as you walk into the open hills.

Press **1** then **B** to see Veilwater. The water now follows curved sheets
over a rock lip. Look for wildflowers on the near shore and ferns under the
trees. The pool is shallow, and the cliffs use simplified collision.

## Woodland Light

* **H** in any realm takes you to the tree-lined gate. Compare the gold branches
  of Verdant with bare Umbral trees or blossom canopies in Somnari.
* **1**, then **7**, takes you to the lantern bridge. Press **T** until midnight
  to see the river against the stars. The bridge retains a flat walking surface.
* **1**, then **B**, takes you to Veilwater. Choose clear skies with **Y** and
  noon with **T** to see the rainbow above the spray. **P** pauses the clock.
* **F1** hides the panel for screenshots. **F3** toggles the frame counter.

The three forest silhouettes use original cutout maps generated at startup.
Meshes and textures are shared across streamed tiles. Distant scenery uses
layered sky silhouettes, while the close hillside material responds to slope.
The new crags at the falls use simplified collision shapes. Decorations
including flowers and exposed roots have no separate collision.

## The High Passes

Take the east gate of the capital or the west lane between the southern fields.
Each road climbs through an old gate and a grove of branching trees.
Press **U** for the observatory entrance or **O** for the theatre gate.

| Realm | U • Observatory | O • Amphitheatre |
| --- | --- | --- |
| Verdant | Starfall Heights | Copperstage |
| Umbral | The Night Lens | Ashen Chorus |
| Somnari | Kite Summit | The Plum Bowl |
| Celestial | Zenith | Auric Steps |
| Silent | Polaris | Snowdrift |
| Abyssal | The Pupil | Echo Maw |

In Verdant, press **B** for Veilwater falls beside the northeast pass.
Try **7** and advance time with **T** until midnight for violet river reflections.
The new stone uses world coordinates so mortar courses keep their scale on
long walls and short arches. Generated 128 px ground, stone and bark maps,
layered silhouettes and coloured night fog keep the low-poly look at full resolution.
The bottom of the pool is walkable. The observatory and theatre are landmarks.
The limits remain 2 km across in each realm.

## The Great Roads

Press **Tab** to see your location on the atlas. Click a destination in the list
or use the keys below. Distances are straight-line metres to settlement centres.
You arrive at the near gate facing into town. Tab or Escape closes the map.
**R** returns to the starter village. Use **T** until noon for a daylight tour.

| Realm | I • North | L • East | K • South | J • West |
| --- | --- | --- | --- | --- |
| Verdant | Crownmere | Bellfair | Barley Cross | Millwater |
| Umbral | Vesperhold | Cinder Exchange | Thornfield | Black Quay |
| Somnari | Moon Stair | Paper Garden | Plum Terrace | Mirror Run |
| Celestial | Helion | The Orrery | Laurel Fields | Glasswater |
| Silent | Winterfast | Hearthring | Pale Acres | Rimehaven |
| Abyssal | The Carapace | Molt Basin | Spore Orchard | Veinmouth |

For a walking tour, head north from spawn through the starter settlement toward
the capital. Verdant's route crosses the river and runs past the windmill and
watchtower. For the other roads, turn around at spawn and walk 52 metres south
to the crossroads. Turn east for the ring market or west for the canal bridges.
Continuing south takes you past crop rows and mills. Two ruins in the northwest
and southeast are marked with mint circles. They can only be reached on foot.

Gold awnings and two lamps mark walk-in ground floors at the new sites.
The other doors are closed. These buildings and stalls are scenery with collision
and shelter. They do not yet have NPCs, commerce, or quests.

Each 2 × 2 km realm gains 362 buildings across seven districts. The six regional
plans and crossroads repeat across realms, with realm-specific building styles,
names, colours, heights and capital monuments. The outer hills remain wilderness.

| District | Buildings | Walk-in |
| --- | ---: | ---: |
| Northern capital | 92 | 16 |
| Eastern market | 60 | 15 |
| Southern farms | 34 | 12 |
| Western canals | 64 | 16 |
| Observatory | 46 | 10 |
| Amphitheatre | 46 | 12 |
| Crossroads | 20 | 8 |

### Controls
 
A full day lasts 12 minutes. Weather cycles through clear skies, rain and storms. Storms include occasional lightning and thunder.

- **T** jumps to the next quarter day. **Y** cycles the weather.
- **P** pauses automatic time and weather changes. Effects continue. **M** toggles weather sound.
- Enter the inn or smithy to hide rain and soften its sound. Houses in realms 2–6 also shelter you.
- **1–6** or the on-screen buttons: travel to another realm. R returns to its arrival point.
- **Right mouse button**: capture the cursor to look around; **Esc** releases it.
- **WASD**, while captured: walk the terrain; hold **Shift** to sprint and press **Space** to jump.
- **R**: reset the viewpoint.
- **F1** hides the controls and realm panel. **F3** toggles an independent frame rate counter.
- **F11**: toggle fullscreen at the monitor's resolution.
- **Extra retro artifacts**: optional subtle clip-position snapping and 24-level
  material color quantization. Off by default for clean native-resolution rendering.

## Explore Verdant
 
Press **1** then **R** to return to the Verdant village. At the fountain turn left for Twin Moons Inn or right for Ash & Iron. Look northwest for the keep. Walk straight through either shop entrance. Only the ground floors are open. The cottages and keep are exterior models. See [architecture notes](ARCHITECTURE.md) for the other realms.

Follow the dirt road north through the arch and across the stone bridge.
Press **7** for the bridge approach, **8** for the watchtower south of the
forest, **9** for the northern ruins and **R** to go home. These are playtest
shortcuts. The river is wadeable. Look west of the forest road for a grotto.
The gateway, ruins and tower are scenery. Use the number keys for travel. There are no quests yet.

The map covers 2 km × 2 km. In world/verdant.gd each tile is 80 m wide.
The player starts in tile (0,0). Crossing a tile border changes the active
square of up to 49 tiles. Each new tile gets its own seed from its coordinates.
This keeps trunk positions stable even when you return from another direction.
Heightmap collision uses the terrain samples. Plants are batched by shape using
MultiMesh. Small rocks and bushes are decorative. Starter buildings, the crossroads and ruins stay loaded. Only a nearby regional
town loads. A worker prepares surrounding terrain data. The main thread installs
tiles and builds towns. Expect some distant scenery to fill in after fast travel
and a possible brief hitch as a new town appears.

## Visual direction

Each key loads its own landscape and settlement. Terrain extends 2 km across, with six regional towns beyond each starter village. The 28 original non-Verdant homes have furnished ground floors. The landmarks are scenery.

- **2 Belfry Row** — paired Gothic spires, pointed windows and reading rooms.
- **3 Lantern Reach** — layered eaves, lanterns, gates and a pagoda.
- **4 The Sun Court** — domes, colonnades and floating islets above the valley.
- **5 Frosthaven** — snowy longhouses, ice ridges and a timber hall.
- **6 The Hollow Choir** — ribbed dwellings, luminous pods and a suspended eye.

Keys 7–9 only work in Verdant. Weather and time carry across worlds. Terrain reloads on each crossing. No per-realm progress is saved.

| Profile | Direction |
| --- | --- |
| Verdant | Warm sunset, pastoral village |
| Umbral | Cool twilight and mystery |
| Somnari | Purple dreamlike sky and animated aurora |
| Celestial | Pale sunlit clouds / temple mood |
| Silent | Cold, misty, desaturated |
| Abyssal | Blue-green alien atmosphere |

The default is Godot's GL Compatibility renderer for a modest hardware target.
The scene is rendered at the window's normal 3D resolution, not 240p/480p
upscaling. Textures are deliberately small with mipmaps. Soft filtering on landscape materials keeps distant texture detail stable.
Fullscreen on a 4K display lets you try native 4K; no 4K performance claim is
made. The shader artifacts are optional aesthetic treatments, not hardware
emulation. Texture painting, model creation, and lighting iteration remain
important to NOCTERNA's art direction.

## Use the look in a Godot game scene

Copy the `visuals` directory into the root of the existing Godot project, preserving
the directory structure so the `res://visuals/...` paths remain valid. The
`visuals/demo` folder is the example only. Add a WorldEnvironment, DirectionalLight3D
and a Node to a scene; attach `realm_renderer.gd` to that Node, then configure it
from your scene controller:

```gdscript
@onready var realm: NocternaRealmRenderer = $RealmRenderer

func _ready() -> void:
    realm.setup($WorldEnvironment, $DirectionalLight3D)
    realm.apply(preload("res://visuals/presets/verdant.tres"))
    # Assign an existing texture to a MeshInstance3D.
    var painted := load("res://art/stone.png") as Texture2D
    $MeshInstance3D.material_override = realm.surface(
        painted, Color.WHITE, &"architecture", Vector2.ONE
    )
```

The `stone.png` path is illustrative: replace it with a texture from your own
project. Use `&"terrain"`, `&"foliage"` and `&"architecture"` to select a preset tint
group. The same material may be reused on many meshes. Edit the preset resources
in Godot's Inspector; call `realm.apply(preset)` when the world mood changes.
If the target already has an Environment resource, setup duplicates it before
applying this system's settings, rather than modifying the original scene asset.

The core is in `realm_look.gd`, `realm_renderer.gd`, `shaders/` and `presets/`.
The demonstration scene builds trees, architecture and rolling terrain from
original procedural meshes and textures. Open player/player.tscn and select Player
to tune movement and sensitivity in the Inspector. Set Bob Height to zero for a steady view.
The capsule slides along walls and follows the ground mesh. The inn and smithy have walk-in ground floors.

## Verification and known limitations

Headless startup and smoke testing passed in Godot 4.8. The integration test
checks all six realm selections, the fog settings, the HUD, camera, generated
scene, registered materials and optional retro toggle. To repeat from a shell:

```sh
godot --headless --editor --import --path . --quit
godot --headless --path . --script res://tests/smoke.gd
godot --headless --path . --script res://tests/landscape.gd
godot --headless --path . --script res://tests/player.gd
godot --headless --path . --script res://tests/verdant.gd
godot --headless --path . --script res://tests/climate.gd
godot --headless --path . --script res://tests/realms.gd
godot --headless --path . --script res://tests/streaming.gd
godot --headless --path . --script res://tests/routes.gd
godot --headless --path . --script res://tests/atlas.gd
godot --headless --path . --script res://tests/towns.gd
```

The workspace had no working graphical display. Shader appearance and GPU
compilation, frame rate, shadows and 4K behavior still need testing on your PC.

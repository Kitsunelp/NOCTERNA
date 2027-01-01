# NOCTERNA — Six Realms v0.5.1

A small, original Godot visual experiment for the first-person fantasy RPG concept:
early-2000s-inspired geometry, textured surfaces and distinct realm atmospheres,
rendered without intentionally reducing the 3D resolution.

## Run the demo

1. Switch to the realms-v0.5.1 branch in GitHub Desktop or extract its ZIP.
2. Open Godot 4.8 (the version used to test this prototype).
3. In the Project Manager, click **Import**, select the extracted
   `project.godot`, and open the project.
4. Press F6 only if the lookdev scene is open, or press **F5** from anywhere to run.

No plugins, external accounts, assets or network access are required.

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

Follow the dirt road north through the arch and across the timber bridge.
Press **7** for the bridge approach, **8** for the watchtower south of the
forest, **9** for the northern ruins and **R** to go home. These are playtest
shortcuts. The river is wadeable. Look west of the forest road for a grotto.
The gateway, ruins and tower are scenery. Use the number keys for travel. There are no quests yet.

The map covers 2 km × 2 km. In world/verdant.gd each tile is 80 m wide.
The player starts in tile (0,0). Crossing a tile border changes the active
square of up to 49 tiles. Each new tile gets its own seed from its coordinates.
This keeps trunk positions stable even when you return from another direction.
The ground mesh also supplies collision. Plants are batched by shape using
MultiMesh. Small rocks and bushes are decorative. The village and landmark
structures stay loaded. Tile creation runs on the main thread and may cause
brief pauses. Distant tiles fill in over several frames after fast travel.

## Visual direction

Each key loads its own landscape and settlement. Terrain extends 2 km across, with most structures near the arrival road. The 28 new homes have furnished ground floors. The landmarks are scenery.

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
upscaling. Textures are deliberately small and nearest-filtered with mipmaps.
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
godot --headless --path . --script res://tests/player.gd
godot --headless --path . --script res://tests/verdant.gd
godot --headless --path . --script res://tests/climate.gd
godot --headless --path . --script res://tests/realms.gd
```

The workspace had no working graphical display. Shader appearance and GPU
compilation, frame rate, shadows and 4K behavior still need testing on your PC.
This is a Godot visual prototype even though the original NOCTERNA design brief
listed Unreal Engine 5 as its preferred eventual engine. The profiles are
a design-direction experiment, not a commitment to change engines.

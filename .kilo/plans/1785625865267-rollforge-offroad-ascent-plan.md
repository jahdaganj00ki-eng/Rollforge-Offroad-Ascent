# Rollforge - Offroad Ascent — Implementation Plan

## Project Summary
- **Title:** Rollforge - Offroad Ascent
- **Internal project name / folder:** `rollforge_offroad_ascent`
- **Engine:** Godot 4.4+ (typed GDScript)
- **Genre:** 2D physics-based hill-climb racing
- **Platform:** Windows
- **Key mechanics:** RigidBody2D vehicle, RayCast2D wheel sensors, procedural Polygon2D terrain, PhantomCamera2D follow, checkpoint-based respawn (no fuel mechanism)

---

## 1. Project & Folder Structure

```
rollforge_offroad_ascent/
├── project.godot
├── default_env.tres
├── .gitignore
├── .gitattributes
├── README.md
│
├── assets/
│   ├── sprites/
│   │   ├── vehicle_chassis.png
│   │   ├── wheel.png
│   │   └── terrain_texture.png
│   ├── audio/
│   │   ├── engine_loop.wav
│   │   └── checkpoint_activate.wav
│   └── fonts/
│       └── game_font.ttf
│
├── scenes/
│   ├── main/
│   │   └── main.tscn
│   ├── game/
│   │   └── game.tscn
│   ├── vehicle/
│   │   └── vehicle.tscn
│   ├── terrain/
│   │   └── terrain_chunk.tscn
│   ├── checkpoint/
│   │   └── checkpoint.tscn
│   ├── ui/
│   │   └── game_ui.tscn
│   └── menu/
│       └── main_menu.tscn
│
├── scripts/
│   ├── main/
│   │   └── main.gd
│   ├── game/
│   │   └── game_manager.gd
│   ├── vehicle/
│   │   ├── vehicle_body.gd
│   │   └── wheel_sensor.gd
│   ├── terrain/
│   │   ├── terrain_generator.gd
│   │   └── terrain_chunk.gd
│   ├── checkpoint/
│   │   └── checkpoint_area.gd
│   ├── camera/
│   │   └── camera_controller.gd
│   ├── ui/
│   │   └── game_ui.gd
│   └── menu/
│       └── main_menu.gd
│
├── autoload/
│   ├── global_signals.gd
│   └── game_state.gd
│
├── resources/
│   ├── themes/
│   │   └── game_theme.tres
│   ├── physics/
│   │   └── vehicle_physics.tres
│   └── input/
│       └── input_actions.md (documentation only)
│
└── export_presets.cfg
```

---

## 2. Scene List with Node Hierarchies

### 2.1 `main.tscn` — Application Entry Point
```
Main (Node2D)
├── UILayer (CanvasLayer)
│   └── MainMenu (Control)
│       ├── VBoxContainer
│       │   ├── TitleLabel (Label)               "Rollforge - Offroad Ascent"
│       │   ├── PlayButton (Button)              "Play"
│       │   ├── SettingsButton (Button)          "Settings"
│       │   └── QuitButton (Button)              "Quit"
│       └── VersionLabel (Label)
```

### 2.2 `game.tscn` — Core Gameplay Root
```
Game (Node2D)
├── TerrainContainer (Node2D)
│   └── ... (dynamically spawned TerrainChunk instances)
├── Vehicle (instance of vehicle.tscn)
├── CameraController (PhantomCamera2D)
│   └── Camera2D
├── CheckpointSpawner (Node2D)
│   └── ... (dynamically placed Checkpoint instances)
├── SpawnPoint (Marker2D)
└── GameUI (CanvasLayer, instance of game_ui.tscn)
```

### 2.3 `vehicle.tscn` — Player Vehicle
```
Vehicle (RigidBody2D)
├── ChassisSprite (Sprite2D)
├── CollisionShape2D (CollisionPolygon2D or RectangleShape2D)
├── WheelRear (Node2D)
│   └── WheelSensor (RayCast2D)
├── WheelFront (Node2D)
│   └── WheelSensor (RayCast2D)
├── CenterOfMass (Marker2D)
└── CrashDetector (Area2D)
    └── CollisionShape2D
```

### 2.4 `terrain_chunk.tscn` — Prozedurales Terrain-Segment
```
TerrainChunk (StaticBody2D)
├── TerrainPolygon (Polygon2D)
├── CollisionPolygon2D
└── VisibleOnScreenNotifier2D
```

### 2.5 `checkpoint.tscn` — Checkpoint
```
Checkpoint (Area2D)
├── CollisionShape2D
├── RespawnPosition (Marker2D)
├── FlagSprite (Sprite2D)          # visueller Indikator
└── AnimationPlayer                # Aktivierungs-Animation
```

### 2.6 `game_ui.tscn` — In-Game HUD
```
GameUI (CanvasLayer)
├── ScoreLabel (Label)             "Distance: 0 m"
├── SpeedLabel (Label)             "0 km/h"
├── RespawnOverlay (ColorRect)     # kurzer Fade beim Respawn
└── CheckpointActiveLabel (Label)  # "Checkpoint!" flash
```

### 2.7 `main_menu.tscn` — Hauptmenü (optional, für Meilenstein 1)
```
MainMenu (Control)
├── Panel
│   ├── VBoxContainer
│   │   ├── TitleLabel (Label)
│   │   ├── PlayButton (Button)
│   │   ├── SettingsButton (Button)
│   │   └── QuitButton (Button)
```

---

## 3. Script List with Responsibilities

### Autoload Scripts

| Script | Path | Responsibility |
|--------|------|----------------|
| `GlobalSignals` | `autoload/global_signals.gd` | Zentrale Signal-Definitionen (checkpoint_activated, vehicle_crashed, vehicle_respawned, score_updated, game_started, game_restarted). Bubbled zwischen losen Systemen. |
| `GameState` | `autoload/game_state.gd` | Hält aktuellen Score, letzten aktiven Checkpoint, globale Spielzustände (menu/playing/respawning). |

### Vehicle Scripts

| Script | Path | Responsibility |
|--------|------|----------------|
| `VehicleBody` | `scripts/vehicle/vehicle_body.gd` | RigidBody2D-Steuerung: Gas/Bremse via apply_force / apply_torque, liest Rad-Kontakt-Daten, berechnet Motor- und Bremskräfte. Detektiert Überschlag via `up`-Dot-Produkt. Leitet Engine-Sound. Start- und Checkpoint-Respawn via `reset_to_position()`. |
| `WheelSensor` | `scripts/vehicle/wheel_sensor.gd` | Pro Rad ein RayCast2D nach unten. Misst suspHöhe, Federkraft, Dämpfung. Berechnet Traktion (lateral force) bei Kontakt. Gibt `ground_contact` und `grip_normal` an VehicleBody zurück. |

### Terrain Scripts

| Script | Path | Responsibility |
|--------|------|----------------|
| `TerrainGenerator` | `scripts/terrain/terrain_generator.gd` | Erzeugt Heightmap über Perlin Noise + cos-Überlagerung + Ramp-Funktion (zunehmende Schwierigkeit). Spawnt TerrainChunks vor dem Fahrzeug, löscht sie hinter dem Fahrzeug. Platziert Checkpoints in bestimmen Abständen. |
| `TerrainChunk` | `scripts/terrain/terrain_chunk.gd` | Ein Segment des Terrains. Erzeugt Polygon2D und CollisionPolygon2D aus Heightmap-Array. Signalisiert Entfernung via GrunkOnScreenNotifier2D. |

### Checkpoint Scripts

| Script | Path | Responsibility |
|--------|------|---------------|
| `CheckpointArea` | `scripts/checkpoint/checkpoint_area.gd` | Area2D, die `body_entered` auf Vehicle detektiert. Setzt sich selbst als aktuelnen Respawn-Punkt in `GameState`. Emittiert `checkpoint_activated`. Kann nur einmal aktiviert werden. |

### Game & UI Scripts

| Script | Path | Responsibility |
|--------|------|---------------|
| `GameManager` | `scripts/game/game_manager.gd` | Orchestriert Spiel-Login: Start, Respawn-Flow, Terrain-Reset. Reagiert auf GlobalSignals: `vehicle_crashed` → Respawn-Sequenz starten; `checkpoint_activated` → UI-Animation triggern. |
| `CameraController` | `scripts/camera/camera_controller.gd` | PhantomCamera2D mit horizontalem Look-Ahead (Offset aus Geschwindigkeit), Smoothing, Zoom-Dynamik. Follow-Target: Fahrzeug. |
| `GameUI` | `scripts/ui/game_ui.gd` | Zeigt Distanz (in Metern, basierend auf X-Position abzüglich Start-X), Geschwindigkeit (km/h). Respawn-Overlay (kurzer Fade-In/Out). Checkpoint-Flash. Wird via GlobalSignals aktualisiert. |
| `MainMenu` | `scripts/menu/main_menu.gd` | Start- und Quit-Button. Szene-Wechsel zu Game. |
| `main.gd` | `scripts/main/main.gd` | Nur Szenen-Management: lädt Spiel- und Menü-Szene. Minimale Logik. |

---

## 4. Signal Map

### `GlobalSignals` (Autoload)
```gdscript
signal game_started()
signal distance_updated(distance: float)
signal checkpoint_activated(checkpoint_node: CheckpointArea)
signal vehicle_crashed()
signal vehicle_respawning()
signal vehicle_respawned()
```

### Signal Flow

```
VehicleBody: detected_rollover
    ↓
GameManager: vehicle_crashed.emit()
    ↓
GameManager: vehicle_respawning.emit()
    ↓  (nach Respawn-Logik)
VehicleBody: apply_respawn_at(target_position, target_rotation)
    ↓
GameManager: vehicle_resumed.emit()
    ↓
GameUI: Blend-Overlay ausblenden


Checkpoint: body_entered(vehicle)
    ↓
CheckpointArea: checkpoint_activated.emit()
    ↓
GameState: last_checkpoint_respawn_position = respawn_position
GlobalSignals: checkpoint_activated.emit(checkpoint)
    ↓
GameUI: "Checkpoint!" flash
```

### Vehicle-Internal Signals (nicht über Autoload)

```
VehicleBody ↔ WheelSensor:  Keine Signale nötig: VehicleBody ruft Methoden direkt auf.
VehicleBody → CrashDetector: Area2D body_entered/area_entered → VehicleBody._on_crash_detected()
```

---

## 5. Respawn Logic (Exact)

### 5.1 Trigger Condition

**Crash Detection (in VehicleBody.gd):**
1. **Rollover:** `abs(global_transform.y.dot(Vector2.UP)) < 0.3` über mind. 1.5s kumuluv (Cooldown-Debounce via Timer). Dies detektiert Überschlag.
2. **Hard crash:** `linear_velocity.length() - last_safe_velocity.length() > crash_threshold` innerhalb eines einzelnen Frames und Kontakt mit Hindernis oberhalb einer Mindestgeschwindigkeit.
3. **Fallen:** Fahrzeug fällt unter terrain_lowest_y + 200 (Off-Screen).

Bei jedem der drei Fälle emittiert VehicleBody intern das Signal → GlobalSignals.vehicle_crashed → GameManager startet Spawn.

### 5.2 Respawn Target Determination

```python
def get_respawn_target():
    if GameState.last_checkpoint_active:
        return GameState.last_checkpoint_respawn_position, GameState.last_checkpoint_rotation
    else:
        return SpawnPoint.global_position  # Start-Marker2D in game.tscn
```

### 5.3 Reset Procedure (VehicleBody.apply_respawn_at)

```gdscript
func apply_respawn_at(position: Vector2, rotation: float) -> void:
    # 1. RigidBody-Physik einfrieren
    freeze = true
    
    # 2. Position & Rotation hart setzen
    global_position = position
    rotation = rotation
    
    # 3. Alle Geschwindigkeiten nullen
    linear_velocity = Vector2.ZERO
    angular_velocity = 0.0
    constant_force = Vector2.ZERO
    constant_torque = 0.0
    
    # 4. Warten auf Physik-Frame
    await get_tree().physics_frame
    await get_tree().physics_frame  # doppelt für Stailität
    
    # 5. Freeze aufheben
    freeze = false
    
    # 6. Signal: Fahrzeug ist wieder aktiv
    GlobalSignals.vehicle_resumed.emit()
```

**Wichtig:**
- Kein `set_deferred`, da `freeze = true` bereits Thread-sicher ist.
- Kein `sleeping = true`, dann könnte das Fahrzeug beim Aufwachen springen.
- Zwei Physics-Frames warten gibt Position stabil.
- Bei `freeze = false` wird der Körper neu in die Siumulation aufgenommen.

### 5.4 Respawn Flow (GameManager)

```
1. GlobalSignals.vehicle_respawning.emit()
   → UI blendet Overlay ein (0.3 Sek. Fade-in)
2. Respawn-Position ermitteln
3. VehicleBody.apply_respawn_at(position, rotation) aufrufen
4. await vehicle_resumed signal
   → UI blendet Oulver aus (0.3-Fade-out)
   → Gas/Bremse-Akzeptieren wieder freigeben
```

---

## 6. Score / Distance Persistence on Respawn

**Entscheidung: Distanz/Score bleibt nach Respawn ERHALTEN.**

**Begründung:**
- Hill-Climb-Racing-Spiele messen die kumulierte Maximale-Distanz oder die insgesamt zurückgelegte Strecke. Ein Zurücksetzen würde den Spielerfortschritt aus Null zurück werfen und Frustration erzeugen, da das Terrain ständig derselbe wäre.
- Respawn ist eine **Fortsetzung nach Rückschlag**, kein Reset.
- Die Distanz wird als `current_distance = max(vehicle.global_position.x - start_x, 0)` berechnet. Diese steigt monoton mit der X-Position. Da der Respawn zum letzten Checkpoint erfolgt, und die Distanz monoton ist, bleibt die erreichte Distant erhalten. Der Spieler verliert nur den Fortschritt seit dem letzten Checkpoint.
- Spätere Erweiterungen (Highscore-Tabelle) können dann zusätzlich "Fahrzeit" und "Fahrzeugzustand" speichern, die Distanz selbst ist aber primär.

**Score- / Distanz-Berechnung:**
```gdscript
distance = max(vehicle.global_position.x - GameState.start_x, 0.0)
distance_display = floor(distance / 10.0)  # pixel to meter, arbitrary scale
```

---

## 7. Implementation Order (Milestones)

### M1: Godot Project Base & Input Map
- `project.godot` mit Projektname `rollforge_offroad_ascent`, Title `Rollforge - Offroad Ascent`
- Input Map: `move_forward_keyboard`, `move_backward_keyboard`, `move_forward_controller`, `move_backward_controller`, `ui_accept`, `ui_cancel`
- Autoload-Registrierung: `GlobalSignals`, `GameState`
- `GameState.gd`: Basis-Singleton mit reset-Funktion
- Ordnerstruktur anlegen

### M2: Procedural Terrain Generator
- `TerrainGenerator.gd` + `TerrainChunk.gd`
- Heightmap aus Perlin + cos + Noise
- Chunk-Spawner- und Cleaner-Logik
- Polygon2D + CollisionPolygon2D-Erzeugung
- Debug-Visualisierung: einfache Farbe, kein Textur

### M3: Vehicle Physics (RigidBody2D)
- `vehicle.tscn` mit RigidBody2D, 2 RayCast2D-Rädern
- `VehicleBody.gd`: Gas/Bremse via apply_force, Radkontakt-Query
- `WheelSensor.gd`: Feder/Dämpfer (apply_force an radkontaktpunkt), Lateral-Grip
- Manuelles Tuning: vehicle_physics.tres mit Federsteife, Dämpfung, Grip, Geschwindigkeitskurve, Drehmoment

### M4: Rollover / Crash Detection & Respawn
- `VehicleBody.gd`: Rollover-Erkennung (up-Dot-Produkte), Fail-Timer, Hard-Crash-Erkennung
- `GameManager.gd`: Einfache Respawn-Logik (nur zum Startpunkt)
- `apply_respawn_at()` in VehicleBody
- Test: Manuell Überschläge provozieren, Respawn verifiy

### M5: Checkpoint System
- `CheckpointArea.gd`: Area2D-Detektion mit `body_entered`
- GameState speichert letzten Checkpoint
- TerrainGenerator platziert Checkpoints in konst. Abständen
- Respawn vom Checkpoint verifieyren

### M6: Camera Controller
- `CameraController.gd`: PhantomCamera2D mit smooth Follow
- Look-Ahead abhängig liner_velocity.x
- Zoom dynamisch (0.9 bis 1.4)
- Test: Kamera folgt Fahrzeug smooth

### M7: Core UI
- `GameUI.gd` + `GameUI.tscn`: Distanz, Geschwindigkeits-Anzeige
- Menu in Main: Play-Button, Settings, Quit
- Respawn-Overlay (Fade In/Out)
- GlobalSignals: `distance_updated`, `checkpoint_activated`, `vehicle_crashing`

### M8: Terrain Difficulty Progression & Game Loop
- Schwierigkeits-Funktion: am Start flach, später steilere Hügel
- Endlos-Generation
- Distanz-Speicherung (ist schon monoton, kein Persistenz nötig)

### M9: Polish & Audio (optional, nach MVP)
- Engine-Sound (Loop, pitch by Geschwindigkeit)
- Checkpoint-Aktivierungs-Sound
- Partikel bei Reifenkontakt
- Menü-Animationen

### M10: Export & Testing
- Export für Windows Desktop (.exe)
- Test-Session: Steuerung, Checkpoint, Überschlag, Respawn am Checkpoint, Respawn am Start
- Bugfix-Iteration

---

## 8. Risks & Common Godot Gotches

### Physik-Tuning
- **Risiko:** RigidBody2D-Tuning ist zeitintensiv. Parameter (Schweefeder, Dämpfer, Reibung) hängen vom Fahrzeug-Maßstab und Physik-Tick (default 60 Hz) ab.
- **Vermeidung:** Kleine Parameter-Schritt-Testscheiben absolvieren. Test-Sub-Physik-Engine mit konstanten Fressen.

### Rad-Implementierung ohne WheelJoint2D
- **Risiko:** Eigene Feder via RayCast2D + `apply_central_force` + `apply_torque` erzeugt Instabilen wenn Dämpfung oder Federsteifer falsch parametriert.
- **Vermeidung:** Dämpfungs-Wert initial konservativ (0.7–0.9-critical Damping). Federsteuer sukzessive erhöhen.

### Respawn-Physik
- **Risiko:** RigidBody2D retainiert inneren Zustand (Impuls, angulares Momentum) nach `freeze = true`; beim Aufwachen kann der Körper short flackern oder schweben, weil die Physik-Engine einen Sprunghaften Positions-Wechsel nicht erwartet.
- **Vermeidung:** Zwei `physics_process`-Frames warten nach Position-Reset (wie in 5.3). Kein `sleeping = true` verwenden während Respawn. Nach `freeze = false`:
  ```gdscript
  linear_velocity = Vector2.ZERO
  angular_velocity = 0.0
  constant_force = Vector2.ZERO
  constant_torque = 0.0
  ```

### Terrain Polygons & Collision
- **Risiko:** Prozedur Erstellen von Polygon2D und CollisionPolygon2D mit vielen Punkten → performance bei vielen Chunks → Godot-Kollisionsdetection aufwendig.
- **Vermeidung:** Resample auf <= 64 Punkte pro Chunk (Screen-Breite). Chunk-Länge 800px bis 1200px. Max. 5-6 aktive Chunks.

### Checkpoint area Konflikt mit mehrfachen Auslösern
- **Risiko:** Checkpoint ` body_entered` kann mehrfach feuern, wenn alle RigidBodys (z.B. Hinter- und Vorder) den Sensor betreten.
- **Vermeidung:** Nach erstem Kontakt `set_deferred("monitoring", false)` + `checkpoint_active = true`-Flag, das im `CheckpointArea` gehalten wird. Zweite Signal-Ereignisderignoriert.

### Typed GDScript in Godot 4.4
- **Risiko:** `@onready var child: ChildType` auf `Area2D` → das ist `Node` und kann `null` sein, bis `_ready`. In typed GDScript: `@onready var child: CharacterBody2D = $Path` ist notwendig, aber könnte None erzeugen, wenn falsche Node-Klasse.
- **Vermeidung:** Immer nachliest `as`-Cast in `_ready()` für Safety: `child = get_node("Path") as SomeType`.

### PhantomCamera2D Z-Index
- **Risiko:** Board-Kamera rendert nicht, wenn `dock_mode` falsch. Godot 4.4 PhantomCamera2D hat eine integrierte Look-Ahead. Überkomplex.
- **Vermeidung:** Einfacher Lerp-basierter Look-Ahead auf position.x, statt vollständiger PhantomCamera-Features. Minimal PTZ-Tick.

### Input Map-Binding
- **Risiko:** Fest codierte Tasten (z.B. `A`, `D`) können kein Controller bedienen.
- **Vermeidung:** `InputEvents("grease") und `BREAK") in Input Map definieren. Joytick-Axis `JoyAxis` mapped. That bindings in wiehten Teil von Input Map.

---

## Open Decisions (During Implementation)

1. **Gravity Scale** Trainer: Standard `Project settings: physics/gravity: 980` entspricht 9.8 m/s². Vehicle scale: 1:10 Meter → micro-Körper braucht anderen Gravity -> `gravity_scale` anpassen oder Physik-Engine-Gravity anpassen (2D).
2. **Maximale Distanz für End-Boss:** Ein "Level Bound" (z.B. maxK= 5000 units) oder unendlich?
3. **Wheel-Size Verhältigung:** Durchmesser 0.6–1.0, senkt auf Tuning an.
4. **Spätere Erweiterungen:** Coins: spawnen wie Checkpoints, CoinArea2D, collect, `CoinManager` Autoload, UI-Kredit. Upgrades: Dictionary-Basiertes `Upgrade`-Resource, Appetit auf Fahrzeugparameter. Mehr Fahrzeuge: `VehicleStats` Resource-Template mit Parametern wie MaxPower, BrakeForce, RideHöhe, ChassieSize → `vehicle_physics_factory.gd`.

---

## Project Settings (project.godot)

```ini
[application]
config/name="Rollforge - Offroad Ascent"

[autoload]
GlobalSignals="*res://autoload/global_signals.gd"
GameState="*res://autoload/game_state.gd"

[physics]
2d/default_gravity=980

[rendering]
viewport/width=1920
viewport/height=1080

[input]
move_forward_keyboard={
"deadzone": 0.5,
"events": [
    Object(InputEventKey, "keycode=87"),
    Object(InputEventKey, "keycode=16777232"),
]
}
move_backward_keyboard={
"deadzone": 0.5,
"events": [
    Object(InputEventKey, "keycode=83"),
    Object(InputEventKey, "keycode=16777234")
]
}
move_forward_controller={
"deadzone": 0.3,
"events": [
    Object(InputEventJoypadMotion, "axis=1, axis_value=-1.0")
]
}
move_backward_controller={
"deadzone": 0.3,
"events": [
    Object(InputEventJoypadMotion, "axis=1, axis_value=1.0")
]
}
```
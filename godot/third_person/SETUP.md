# Third-Person Kamera (Godot 4, Multiplayer-ready)

Dieses Modul bringt eine Third-Person-Kamera in dein bestehendes Multiplayer-Projekt.

**Wichtig:** Die Kamera wird **nicht** über das Netzwerk synchronisiert. Jeder Client aktiviert sie nur für seinen eigenen Spieler (`is_multiplayer_authority()`).

## Dateien

| Datei | Zweck |
|---|---|
| `third_person_camera_rig.gd` | Kamera-Rig mit SpringArm, Maus-Look, lokaler Aktivierung |
| `throw_aim.gd` | Hilfsklasse: Zielen über Kamera, Spawn vom Hand-Marker |
| `examples/player_integration_example.gd` | Beispiel, wie du es in deinen Player einbaust |

---

## Schritt 1: Dateien ins Godot-Projekt kopieren

Kopiere den Ordner `godot/third_person/` in dein Projekt, z. B. nach:

```text
res://scripts/third_person/
```

Godot erkennt die Dateien automatisch. Falls `class_name` meckert: einmal Editor neu laden oder Projekt neu scannen.

---

## Schritt 2: Player-Scene aufbauen

Öffne deine **Player-Scene** (z. B. `player.tscn`) und baue die Hierarchie so:

```text
Player (CharacterBody3D)        ← dein bestehender Player
├── Model                       ← dein Character-Mesh
│   └── ThrowPoint (Marker3D)   ← NEU: an die Hand positionieren
├── CollisionShape3D
├── ThirdPersonCameraRig (Node3D)   ← NEU
│   └── SpringArm3D                 ← wird automatisch erstellt, wenn leer
│       └── Camera3D
└── ... (dein restliches Setup)
```

### Im Editor

1. Rechtsklick auf `Player` → **Add Child Node** → `Node3D`
2. Node umbenennen in `ThirdPersonCameraRig`
3. Am Node **Attach Script** → `third_person_camera_rig.gd` zuweisen
4. Rechtsklick auf `Model` → **Add Child Node** → `Marker3D` → `ThrowPoint` nennen
5. `ThrowPoint` in der 3D-Ansicht an die Hand ziehen (für spätere Würfe)

> SpringArm3D und Camera3D kannst du auch manuell anlegen — das Script erstellt sie sonst automatisch in `_ready()`.

---

## Schritt 3: Alte FPS-Kamera entfernen / deaktivieren

Falls dein Template noch eine First-Person-Kamera hat:

1. Alte `Camera3D` am Player **löschen** oder `Current = off`
2. Scripts deaktivieren, die die Kamera ans Gesicht/Kopf hängen (z. B. `CamFaceLink`)
3. Prüfen, ob irgendwo noch `camera.current = true` auf der alten Kamera gesetzt wird

---

## Schritt 4: Multiplayer Authority beim Spawn setzen

Dein Template macht das vermutlich schon. Falls nicht, beim Spawnen:

```gdscript
func spawn_player(peer_id: int) -> void:
	var player := player_scene.instantiate()
	player.name = str(peer_id)
	player.set_multiplayer_authority(peer_id)
	add_child(player, true)
```

Ohne das weiß der Client nicht, welcher Player „seiner" ist — dann bleibt die Kamera aus.

---

## Schritt 5: Input nur für den lokalen Spieler

In deinem **bestehenden** `player.gd` überall, wo Input oder Bewegung verarbeitet wird:

```gdscript
func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return
	# ... deine Bewegung ...
```

Die Kamera übernimmt Maus-Look selbst — du musst dafür nichts extra schreiben.

---

## Schritt 6: MultiplayerSynchronizer prüfen

Falls du einen `MultiplayerSynchronizer` am Player hast:

**Synchronisieren:**
- Position / Rotation des Players
- HP, Munition, Status

**NICHT synchronisieren:**
- `ThirdPersonCameraRig`
- `SpringArm3D`
- `Camera3D`

Die Kamera läuft rein lokal pro Client.

---

## Schritt 7: Würfe / Schüsse (Bananen-Beispiel)

### Input Action anlegen

`Project → Project Settings → Input Map`:

- Action `throw` → z. B. linke Maustaste

### Im Player-Script

```gdscript
@onready var camera_rig: ThirdPersonCameraRig = $ThirdPersonCameraRig
@onready var throw_point: Marker3D = $Model/ThrowPoint

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return
	if event.is_action_pressed("throw"):
		_request_throw()

func _request_throw() -> void:
	var data := ThrowAim.compute(camera_rig, throw_point)
	if data.direction == Vector3.ZERO or data.blocked:
		return
	throw_banana_rpc.rpc(data.spawn_position, data.direction)

@rpc("any_peer", "call_local", "reliable")
func throw_banana_rpc(spawn_position: Vector3, direction: Vector3) -> void:
	var banana := banana_scene.instantiate()
	banana.global_position = spawn_position
	if banana.has_method("launch"):
		banana.launch(direction)
	get_tree().current_scene.add_child(banana)
```

**Logik:**
- **Zielen** → Kamera (`ThrowAim.compute`)
- **Spawn** → `ThrowPoint` am Model
- **Netzwerk** → nur `spawn_position` + `direction` per RPC

---

## Export-Einstellungen (optional)

Am `ThirdPersonCameraRig` im Inspector:

| Property | Standard | Beschreibung |
|---|---|---|
| `mouse_sensitivity` | `0.003` | Mausgeschwindigkeit |
| `shoulder_height` | `1.6` | Kamera-Höhe |
| `spring_length` | `4.0` | Abstand hinter dem Spieler |
| `fov` | `70.0` | Sichtfeld |
| `pitch_min` / `pitch_max` | `-1.2` / `1.0` | Nach oben/unten begrenzen |
| `spring_collision_mask` | `1` | Wände für Kamera-Kollision |

---

## Testen

### Solo
1. Szene mit Player starten (F6)
2. Kamera sollte hinter dem Charakter sein
3. Maus dreht die Sicht
4. `Esc` oder `ui_cancel` gibt Maus frei / captured sie wieder

### Multiplayer (2 Instanzen)
1. Zwei Spieler verbinden
2. Jeder sieht **seine eigene** Third-Person-Cam
3. Der andere Spieler hat **keine** sichtbare Kamera in der Welt
4. Würfe kommen aus der Hand, fliegen in Kamera-Richtung

---

## Troubleshooting

| Problem | Lösung |
|---|---|
| `update_model_visuals` not found in base self | `super.update_model_visuals()` entfernen — siehe Abschnitt unten |
| Schwarzer Bildschirm | `set_multiplayer_authority(peer_id)` beim Spawn prüfen |
| Keine Kamera-Bewegung | `is_multiplayer_authority()` muss `true` sein für lokalen Player |
| Immer noch FPS | Alte Kamera löschen / `current = false` |
| Kamera in Wänden | `spring_collision_mask` auf dein Level-Layer setzen |
| Bananen aus der Luft | `ThrowPoint` an die Hand im Model setzen |
| Remote-Spieler steuerbar | Input-Checks mit `is_multiplayer_authority()` fehlen |

---

## Fix: `update_model_visuals` (not found in base self)

Dieser Fehler kommt fast immer von `super.update_model_visuals()`.
Die Parent-Klasse `CharacterBody3D` hat diese Methode **nicht**.

### 1. Alte Version löschen / ersetzen

Entferne in deinem Player-Script:

```gdscript
super.update_model_visuals()           # RAUS
cam_holder.camera.clear_current()      # RAUS (macht das Camera-Rig)
```

### 2. Diese Version reinkopieren

```gdscript
@onready var model: Node3D = $Model

func _ready() -> void:
	update_model_visuals()

func update_model_visuals() -> void:
	var is_local := is_multiplayer_authority()

	if model:
		model.visible = true

	var fps_arms := get_node_or_null("FPSArms")
	if fps_arms:
		fps_arms.visible = false

	var fps_weapon := get_node_or_null("FPSWeapon")
	if fps_weapon:
		fps_weapon.visible = false

	var name_label := get_node_or_null("NameLabel") as Node3D
	if name_label:
		name_label.visible = not is_local
```

### 3. Node-Namen anpassen

Falls deine Nodes anders heißen, Pfade ändern:

| Beispiel im Script | Dein Node |
|---|---|
| `$Model` | dein Character-Mesh |
| `FPSArms` | erste-Person-Arme (falls vorhanden) |
| `FPSWeapon` | FPS-Waffen-Viewmodel (falls vorhanden) |
| `NameLabel` | Namensschild (optional) |

Nodes die du nicht hast, einfach ignorieren — `get_node_or_null` crasht nicht.

### 4. Wo aufrufen?

- In `_ready()` einmal: `update_model_visuals()`
- Nicht in `_physics_process` jedes Frame (unnötig)
- Kamera **nicht** hier steuern — das macht `ThirdPersonCameraRig`

---

## API Kurzreferenz

### `ThirdPersonCameraRig`

```gdscript
camera_rig.get_camera() -> Camera3D
camera_rig.get_aim_target(max_distance) -> Dictionary
camera_rig.is_local_player() -> bool
```

### `ThrowAim`

```gdscript
ThrowAim.compute(camera_rig, throw_point) -> Dictionary
# Returns: spawn_position, direction, aim_point, blocked, camera_hit
```

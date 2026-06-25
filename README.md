# Vegans-Falling

Godot 4 Multiplayer-Projekt.

## Third-Person Kamera

Multiplayer-ready Third-Person-Kamera-Modul für Godot 4:

- **Setup-Anleitung:** [godot/third_person/SETUP.md](godot/third_person/SETUP.md)
- **Kamera-Script:** [godot/third_person/third_person_camera_rig.gd](godot/third_person/third_person_camera_rig.gd)
- **Wurf-Hilfe:** [godot/third_person/throw_aim.gd](godot/third_person/throw_aim.gd)
- **Beispiel-Integration:** [godot/third_person/examples/player_integration_example.gd](godot/third_person/examples/player_integration_example.gd)

### Quick Start

1. Ordner `godot/third_person/` ins Godot-Projekt kopieren
2. Am Player einen `ThirdPersonCameraRig`-Node mit `third_person_camera_rig.gd` anlegen
3. `Marker3D` namens `ThrowPoint` an die Hand des Models setzen
4. Alte FPS-Kamera entfernen
5. Beim Spawn `set_multiplayer_authority(peer_id)` sicherstellen

Details und Troubleshooting: [SETUP.md](godot/third_person/SETUP.md)

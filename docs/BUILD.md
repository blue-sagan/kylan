# Build and run

1. Build the Rust GDExtension from PowerShell:

   `& "$env:USERPROFILE\\.cargo\\bin\\cargo.exe" build --manifest-path C:\\KYLAN\\rust\\Cargo.toml`

2. Open the Godot project at `C:\\KYLAN\\godot\\project.godot`.

3. The project loads `kylan.gdextension` from the Godot project root. The Windows debug library is expected at `C:\\KYLAN\\rust\\target\\debug\\kylan_game.dll`.

4. Run the main scene to launch the initial test environment.

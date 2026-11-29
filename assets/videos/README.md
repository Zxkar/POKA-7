# POKA - 7 Video Assets Drop-in Folder

Drop your Gemini / Veo generated `.mp4` files directly into this directory:

1. `bat_loop_bg.mp4`
   - Seamless 5–8s ambient background loop (cyberpunk neon green Bat maneuvering on pure `#050505` black).
   - Automatically loaded by `BatAmbientBackground` (`setLooping(true)`, `setVolume(0)`, screen-blended & reactive to `BatState`).

2. `bat_transition.mp4`
   - 2–3s login-to-dashboard power-up & flight transition video.
   - Automatically played by `BatFlightTransition` upon successful login (`CONNECT` → Dashboard).

Until these `.mp4` files are placed here, the app automatically falls back to a synchronized procedural `CustomPainter` neon Bat animation with zero errors.

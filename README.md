# Fruit Merge

A physics-based 2D merge puzzle game built with Godot 4.5. Drop fruits strategically to combine matching pairs into larger varieties. Watch out for the danger line!

![Game Icon](icon.jpg)

---

## How to Play

- **Aim**: Move the mouse or slide your finger left and right to guide the active fruit.
- **Drop**: Click or tap the screen to drop the fruit into the jar.
- **Merge**: When two identical fruits collide, they combine to evolve into the next level.
- **Watermelon Explosion**: Evolving two Watermelons (Level 9) triggers a golden particle explosion, awards 100 points, and clears them from the board.
- **Game Over**: If any fruit rests above the red warning line at the top for more than 2 seconds, the game ends.

---

## Features

- **2D Physics Engine**: Realistic mass and collision scaling for each fruit level.
- **Procedural Sound Engine**: Synthesizes chiptune background music (bassline + melody) and sound effects (drops, merges, gameover, and clicks) programmatically at runtime without external audio assets.
- **Fluid Screen Transitions**: Full-screen page layouts with side-sliding transitions for the Settings and About menus.
- **Ambient Menu Backgrounds**: Semi-transparent, slow-falling background fruits that drift and rotate across the main menus.
- **Persistent Settings & Scores**: Tracks high scores and local audio preferences automatically (`user://settings.save` and `user://highscore.save`).

---

## Getting Started

### Prerequisites

You need the Godot Engine 4.5. If you are using the Flatpak version on Linux, run:

```bash
flatpak install flathub org.godotengine.Godot
```

### Running the Game

To launch the project directly from the terminal, execute:

```bash
flatpak run org.godotengine.Godot --path /path/to/fruit-merge
```

To open the project in the editor:

```bash
flatpak run org.godotengine.Godot --path /path/to/fruit-merge --editor
```

---

## License

This project is licensed under the MIT License.

## Credits

Developed by **Tharun Birla** - [GitHub Repository](https://github.com/tharunbirla/fruit-merge)

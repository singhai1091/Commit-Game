# COMMIT — Godot project (prototype v0.1, tested on Godot 4.7.2)

Playable prototype: Campus + Early Career stages (age 21–28), 15 events + 3 delayed consequences.

## Run it

1. Install **Godot 4.7.2** (standard version, not .NET) from godotengine.org.
2. Download this repo (GitHub → Code → Download ZIP) and unzip it.
3. Open Godot → **Import** → select `game/project.godot` → **Import & Edit**.
4. Press **F5** (or the ▶ Run button).

## What's in it

| Path | Purpose |
| --- | --- |
| `scripts/game_state.gd` | Meters, flags, commits, push snapshots, stash, clones |
| `scripts/event_manager.gd` | Loads events and picks the next one (delayed → stashed → regular) |
| `scripts/main.gd` | The screen: `life --help` menu, global commands, console, death/clone, ending |
| `data/events.json` | All story content; add events here without touching code |

## Rules implemented

- 2 events per year; yearly drift (salary, stress, skills going stale).
- `life.branch` previews effects as arrows; `life.commit` (and custom commands such as `life.hotfix`) decides.
- `life.stash` postpones: the event returns next year; stashing it again logs a regret.
- `life.pull` / `life.fetch` show advice without spending a turn.
- `life.push` saves a snapshot. Health 0 = death → `life.clone` restores the last push (3 clones), unpushed decisions are lost.
- Other meters at 0 trigger a crisis and reset to 10.

## Testing without clicking

```bash
godot --headless --path game -- --autoplay            # plays a full life, prints the log
godot --headless --path game -- --autoplay --fragile  # low health: tests death and life.clone
```

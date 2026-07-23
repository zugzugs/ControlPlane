# ControlPlane

ControlPlane is a dependency-free crowd-control and interrupt coordinator for **World of Warcraft: The Burning Crusade Classic Anniversary** (Interface 20505).

## Features

- Live capability list for all nine TBC classes
- Creature-aware control filtering
- Click-to-assign raid markers
- Leader/assistant assignment synchronization
- Combat-log cooldown tracking
- Early crowd-control break warnings
- Group-chat assignment summaries

## Installation

Copy this directory to:

`World of Warcraft/_anniversary_/Interface/AddOns/ControlPlane`

Restart WoW or reload the UI, then type `/cp`.

## Commands

- `/cp` — toggle the window
- `/cp lock` — lock or unlock it
- `/cp clear` — clear assignments
- `/cp announce` — announce assignments
- `/cp reset` — reset position and scale
- `/cp help` — show commands

## Limitations

WoW does not expose other players' talents or spellbooks, so talent-only abilities require manual confirmation. Cooldowns are inferred from combat-log casts.


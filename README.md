# AltNotes

A small World of Warcraft addon that keeps a note and a to-do list for each of your characters, so you remember what you were doing when you come back to an alt.

> **Status:** early version. It passes automated tests against a simulated WoW API but has not been tried in the game yet. Bug reports are welcome.

## Features

- One free-text note and one to-do list per character
- Opens at login if that character has a note or unfinished to-dos (can be turned off)
- Read and edit the notes of all your characters from any of them
- Notes are tied to the character, so they survive a rename

## Install

1. Download this repository (**Code > Download ZIP**) and extract it.
2. Rename the folder to `AltNotes` and move it to `World of Warcraft\_retail_\Interface\AddOns`.
3. Restart the game.

Made for retail WoW. Classic is not supported yet.

## Use

| Command | What it does |
|---|---|
| `/altnotes` | Open or close the window |
| `/altnotes add <text>` | Add a to-do for the current character |

You can also open it from the addon menu next to the minimap. A character appears in the list once you have logged in to it with AltNotes enabled.

## Tests

With Lua 5.1 installed, run this from the repository folder:

```
lua5.1 tests/run.lua
```

## License

[MIT](LICENSE)

# Character Battler

A course project on object-oriented programming (C# / .NET): a system of characters and a turn-based
text game, a catalog of characters with portraits, and a structured text editor. It has a console interface and
a Windows window. The code follows SOLID and uses the design patterns of the course (the patterns are marked in
comments and described in `Docs/`).

## Download and run
Take the latest archive from **Releases** (`CharacterBattler-<version>-win-x64.zip`), unzip it and start:

| File | Start |
|---|---|
| `CharacterBattler.exe` | the window: the **Catalog** tab and the **Game** tab |
| `CharacterBattler.Cli.exe` | the console program (see the modes below) |

Nothing has to be installed. Requirements: Windows 10/11, 64-bit.

Arguments of both programs:

| Argument | Meaning |
|---|---|
| `--offline` | use the built-in sample characters instead of the web service |
| `--chars` (console only) | the characters and the game |
| `--text` (console only) | the structured text editor |

Without `--chars` / `--text` the console program asks for the mode.

### The most used commands (type `help` and `commands` in the program)
| Area | Commands |
|---|---|
| Text editor | `pwd`, `print`, `add`, `rm`, `up`, `cd`, `cp`, `undo`, `save`, `load`, `saves`, `help` |
| Characters | `create char\|item\|ability`, `add item\|ability`, `act attack\|heal\|ability`, `ls`, `sheet` |
| Remote catalog | `remote ls\|show\|import`, `remote portrait <id>`, `remote portraits`, `remote cache [clear]` |
| Game | `game roster\|start\|status\|history\|attack\|defend\|heal\|ability\|stop\|save\|load\|continue\|results` |
| Data | `saves`, `autosave [on\|off]`, `storage` |

The game is saved automatically (the slot `autosave`). At the next start the program offers to continue from the
last save.

### Where the data are kept
| System | Folder |
|---|---|
| Windows | `%LOCALAPPDATA%\CharacterBattler` |
| Linux | `~/.local/share/CharacterBattler` |

It contains `saves.json` (with a backup `saves.json.bak`) and the folder `images` with the cached portraits.
The variable `CHARACTER_BATTLER_DATA` changes the folder.

## Build from source

### Requirements
| What | Why |
|---|---|
| Windows 10/11 | the window is a WPF application |
| [.NET SDK 8](https://dotnet.microsoft.com/download) (the same major version as `TargetFramework` in the projects) | build and tests |
| Git | to clone the repository |
| PowerShell 5.1 or newer | the packing script (it is part of Windows) |
| Visual Studio 2022 with the workload ".NET desktop development" | optional; everything can be built with `dotnet` |
| Internet | the first `publish` downloads the runtime pack; the catalog uses the web service (not needed with `--offline`) |
| [Node.js](https://nodejs.org) LTS | only for the web editor (see below) |

The product has no third-party packages: only the libraries of .NET. The tests use NuGet packages `xunit`,
`xunit.runner.visualstudio`, `Microsoft.NET.Test.Sdk` and `Moq` (they are restored automatically).

### Steps
```
git clone https://github.com/<user>/<repository>.git
cd <repository>
dotnet test -c Release                 # 700+ unit tests
powershell -ExecutionPolicy Bypass -File scripts\publish.ps1 -Version 1.0.0
```
The result is in `artifacts\`: the zip with the two programs and `SHA256SUMS.txt`.
To run without packing: open the solution in Visual Studio, set `OOPproject.Gui` (window) or `SOLID` (console) as
the startup project and press F5. The console program in Visual Studio takes its arguments from
Properties, Debug, Application arguments (for example `--chars --offline`).

The program can also be built for Linux (console only):
`dotnet publish SOLID -c Release -r linux-x64 --self-contained true -p:PublishSingleFile=true`.

### Web editor (`NestedListEditor`, TypeScript)
```
cd NestedListEditor
npm install
npm test          # model tests
npm run compile   # compiles the TypeScript and the styles into dist/
npm run serve     # opens dist/ on a local server (http://localhost:8080)
```
Development mode with a rebuild on every change: `npm run dev`. If `npm` is not recognized, install Node.js LTS and
restart the terminal. In PowerShell with a blocked policy use `npm.cmd`.

## Structure of the repository
| Project | Layer | Content |
|---|---|---|
| `Gui` | presentation | WPF window: catalog and game |
| `SOLID` | presentation | console program, command line (`Cli`, strategies, autosave) |
| `GameSystem.Core` | business logic | characters, abilities, items, the catalog and the rules of damage |
| `GameSystem.Engine` | business logic | battle, turns, history |
| `OOPTextProject` | business logic | the structured text system |
| `Infra` | persistence | display and input abstractions, saves (JSON), picture cache, web API client |
| `GameSystem.ConsoleApp` | demo | a small demonstration of the character classes |
| `Patterns` | demo | the patterns of the course (Abstract Factory, Composite, Strategy) |
| `ProjectTests` | tests | unit tests (xUnit, Moq) |
| `NestedListEditor` | web | the editor of nested lists |
| `Docs` | documents | the design document and the notes on the patterns |

## Troubleshooting
| Problem | What to do |
|---|---|
| Windows SmartScreen: "Windows protected your PC" | the files are not signed: More info, then Run anyway |
| An antivirus removes the file | single-file programs are sometimes flagged by mistake; check the SHA-256 from the release |
| The catalog is empty or says that the server is unavailable | the service genshin.jmp.blue is down; start with `--offline` |
| Portraits are letters on colour, not pictures | the picture is not available or is in WebP (needs the Windows WebP codec); the cache stays usable |
| The script is blocked | start it as `powershell -ExecutionPolicy Bypass -File scripts\publish.ps1` |
| Slow first start of the window | a single-file program unpacks its native libraries once; later starts are faster |
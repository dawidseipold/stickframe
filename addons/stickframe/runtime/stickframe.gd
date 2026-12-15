class_name Stickframe
extends RefCounted
## Runtime entry point shared by everything a game uses. No editor APIs here:
## the game exports with only core/ and runtime/ (docs/ARCHITECTURE.md).
## SFSpritePlayer, SFLiveFighter and SFEventBus join this folder in later issues (#26, #29).

## Plugin version, kept in sync with plugin.cfg.
const VERSION: String = "0.1.0"

# jailsystem

Multi-Framework Jail System for FiveM (ESX / QBCore / Qbox / Standalone),
automatic framework detection, persistence via **oxmysql/MariaDB**.

## Dependencies (Required, start in this order)
ensure oxmysql
ensure ox_lib
ensure jailsystem
textWithout `oxmysql` and `ox_lib` the resource will not start (FXServer dependency check).
If that happens, a message will appear in the **Server Console** on startup.

## Installation

1. Copy the `jailsystem` folder into `resources/`.
2. Add it to your `server.cfg` as shown above.
3. Database access must already be configured via `oxmysql` (`set mysql_connection_string ...`).
   The `jailsystem` table is created automatically on first start.
4. If you want to use **Standalone** mode or grant admin access in addition to framework groups,
   add the following ACE permission:
add_ace group.admin jailsystem.admin allow
text5. Customize `config.lua` (locations, language, admin groups, etc.)

## Database

Table `jailsystem` (table name can be changed in `Config.DatabaseTable`):

| Column       | Type              | Description                          |
|--------------|-------------------|--------------------------------------|
| `identifier` | VARCHAR(64), PK   | Player's license identifier          |
| `name`       | VARCHAR(64)       | Last known name                      |
| `remaining`  | INT               | Remaining jail time in seconds       |
| `reason`     | VARCHAR(255)      | Reason for imprisonment              |
| `jailed_by`  | VARCHAR(64)       | Name of the admin who jailed them    |
| `jailed_at`  | INT               | Unix timestamp of the jailing        |

The table is created automatically via `CREATE TABLE IF NOT EXISTS` when the resource starts.

## Behavior

- When jailing: Teleport to a random location from `Config.JailLocations`, notify with reason + time
- Every 60 seconds: Notify with remaining minutes
- When time expires or `/unjail` is used: Teleport to `Config.ReleaseLocation` and notify the player
- Jail time persists through server restarts and player reconnects (database persistence)

## Commands

| Command                        | Permission | Description                     |
|--------------------------------|------------|---------------------------------|
| `/jail [id] [minutes] [reason]`| Admin      | Jails an online player          |
| `/unjail [id or identifier]`   | Admin      | Releases a player               |
| `/jailtime`                    | Everyone   | Shows your own remaining time   |

Admin permission check order:
ESX group → QBCore/Qbox permission level → ACE permission `jailsystem.admin`
(At least one must be true.)

## Radial Menu (ox_lib)

Admins automatically see a **"Jail System"** radial item when standing near another player (≈ 3 meters).  
Submenu options: **Jail** / **Release**.

Uses `lib.registerRadial` / `lib.addRadialItem` from `ox_lib`.  
If your version of `ox_lib` does not support these functions, the radial menu disables itself automatically (with a warning in the console). The `/jail` and `/unjail` commands continue to work normally.

## Guard NPC (Early Release / Bribery)

A guard ped spawns at every location defined in `Config.GuardLocations`.

You can add your own locations as `vector4(x, y, z, heading)`:

```lua
Config.GuardLocations = {
 vector4(1654.71, 2572.78, 45.56, 120.0),
 vector4(1768.0, 2497.0, 45.74, 300.0),
}
If Config.GuardLocations is empty (default), the script automatically places one guard per entry in Config.JailLocations (offset by 2.5m with ground snapping). This ensures guards always appear exactly where inmates are teleported — even when using custom MLOs like Gabz Prison.
Jailed players see a TextUI when near a guard (Config.GuardInteractDistance):
"[E] - Talk to the guard"
They can choose one of two options via the ox_lib context menu:

Request early release
Config.AskReleaseChance% chance of success (immediate release).
On failure: Config.AskCooldown minutes cooldown.
Bribe the guard (Config.BribeCost$ is deducted on attempt)
Config.BribeChance% chance the guard accepts.
On refusal: Config.BribeCooldown minutes cooldown.
On acceptance: Starts a lib.skillCheck minigame using the stages defined in Config.BribeSkillCheck (default: medium, medium, hard, hard, medium).
Success = immediate release.
Failure = Config.BribeCooldown minutes cooldown (money is lost in both cases).

Debug Command
/jailguard (client-side, usable by anyone)
Removes all currently spawned guards and immediately tries to respawn them.
Outputs detailed information to the F8 console:

Your current position
Number of guard locations
Model loading status
CreatePed success/failure

Useful for testing without restarting the server.
[NOTE] Money removal uses Bridge.RemoveMoney:

ESX → removeMoney
QBCore/Qbox → Functions.RemoveMoney('cash', amount)

In Standalone mode (no framework detected), no money is removed. Bribery still works but without any cost check.
On every bribery attempt (success or failure), the police is automatically alerted if one of the following dispatch systems is detected (can be disabled with Config.DispatchOnBribe):

ps-dispatch
emergencydispatch
roadphone

Detection is done safely via GetResourceState + pcall.
If none of these resources are running, only a console message is shown — everything else continues to work normally.
Job filters are configured in Config.DispatchJobs (default: {'police'}).
Maximum Jail Time
If Config.MaxJailTime is set to a value greater than 0 and an admin tries to jail someone for longer than allowed, the jailing attempt fails completely (no automatic reduction).
The admin receives the message:
"Jailing failed: Limit exceeded (X minutes)."
This limit applies to:

/jail command
Radial menu
JailPlayer export

Luaexports['jailsystem']:JailPlayer(targetSrc, minutes, reason, jailedByName)
exports['jailsystem']:UnjailPlayer(targetSrc)
exports['jailsystem']:IsJailed(targetSrc)
exports['jailsystem']:GetRemainingTime(targetSrc)
Troubleshooting
The script prints helpful messages in the server and client console at important points:

[jailsystem] Framework detected: ... — on resource start
[jailsystem] X inmate(s) loaded from database. — on resource start
[jailsystem] /jail executed by ... — every time the command is used
[jailsystem] DB.Init error: ... — if the database table could not be created
[jailsystem] setJailed received. — client-side when the teleport event arrives
[jailsystem] Error: No valid coordinates ... — if teleport fails

If you run /jail but none of these messages appear, there is most likely a command conflict with another resource (e.g. another admin menu that also registers /jail).
In that case, change the command name in Config.Commands.jail.
# Assault on Precinct 6-7: Roblox edition

A 3D take on the browser game for Roblox. You still fight through the precinct side-on, and online co-op works with as many players as the server holds.

## Open it

**Quickest:** open `AssaultOnPrecinct67.rbxlx` in Roblox Studio (File > Open from File), then press **Play**.

The level, goons and uniforms are all built by scripts when the game starts. That means the Workspace looks empty in edit mode until you press Play.

**With Rojo** (if you'd rather edit the `.luau` files in VS Code):

```
rojo serve            # then Connect from the Rojo plugin in Studio
rojo build -o AssaultOnPrecinct67.rbxlx   # rebuild the place file
```

## The 6-7 sound

Roblox can't play a WAV straight from a place file, so the voice clip needs one extra step:

1. Go to https://create.roblox.com, open **Creations > Audio**, and upload `assets/six-seven.wav`.
2. Copy the new asset id.
3. In Studio, open `ReplicatedStorage > Precinct67 > Config` (or `src/shared/Config.luau`) and set it:

   ```lua
   Config.SIX_SEVEN_SOUND_ID = "rbxassetid://YOUR_ID_HERE"
   ```

Until you do that, the goons still do the 6-7 move and a pink "6-7!" pops up over their heads; there's just no voice. The clip plays at 1.15x speed, the same as the browser game. You can set a looping music track the same way with `Config.MUSIC_ID`.

## Controls

| | Keyboard / mouse | Gamepad | Touch |
|---|---|---|---|
| Move | WASD | Left stick | Thumbstick |
| Punch (3-hit combo) | J or left click | X | PUNCH |
| Kick (jump kick in the air) | K or right click | B | KICK |
| Special (costs a little health) | L or F | Y | SPECIAL |
| Jump | Space | A | Jump |
| Free camera on/off | C | | |

## What carried over

- **Officers:** PC SUTTON (custodian helmet; harder hitting) and PC SHEARER (bowler with Sillitoe check and a bun; faster), picked after the title and story cards. Players keep their own Roblox avatar, with a hi-vis vest and hat added. Hats and hair accessories come off so the headgear fits.
- **Goons:** hoodies, trackies (they kick), and big lads in replica football shirts with a 6 or 7 on the back. Goons keep doing the 6-7. Hit one mid-move for **BUSTED!** and a bonus.
- **Boss:** SILLY SAUSAGE in the hot dog costume. "WE'RE ALL TRYING TO FIND THE SIX WHO SEVEN THIS!" He calls in backup at two-thirds and one-third health. Only the special knocks him down.
- **Pickups:** breakable bins, evidence boxes and filing cabinets drop a brew, chip barm, confiscated vape or evidence phone.
- **Level:** outside the station with the Battenburg patrol car and blue lamp, then reception, CID and the custody suite. All the signs are there: OPENING HOURS 6AM - 7PM, OLD BILL BITEZ (CHEESE £6, BLT £7), the clock stuck at 6:07, the charity appeal (target £67,000), OP SIX SEVEN, DAYS SINCE LAST 6-7: 0, the sign-up sheets, the lift (MAX LOAD 6.7 TONNES), and the Silly Sausage WANTED poster (HEIGHT: 6'7").
- **Rounds:** clearing the precinct starts round 2, NIGHT SHIFT, with tougher goons. Extra players add extra goons, and Silly Sausage gets more health.

## How it's built

| File | What it does |
|---|---|
| `src/shared/Config.luau` | Stats, waves, props, story text, sound ids. Start here for tweaks. |
| `src/server/Main.server.luau` | Waves, goon AI, combat, pickups and rounds. The server decides every hit. |
| `src/server/Level.luau` | Builds the precinct from parts, with signs drawn using SurfaceGuis. |
| `src/server/Rig.luau` | Builds the goon and Silly Sausage bodies and dresses players as officers. |
| `src/client/Client.client.luau` | Title, story and select screens, HUD, side-on camera, controls. |
| `src/client/Anim.luau` | Poses characters from code, so there are no animation assets to upload. |

Health doesn't regenerate on its own (`StarterCharacterScripts > Health` replaces the default script). You heal with food and drink, like the arcade original.

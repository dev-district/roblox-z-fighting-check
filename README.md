<div align="center">

<a href="https://devdistrict.xyz"><img src="https://raw.githubusercontent.com/dev-district/awesome-roblox-skills/main/assets/dev-district-logo.png" width="420" alt="Dev District" /></a>

# Roblox Z-Fighting Check

</div>

Roblox Z-Fighting Check is a map quality skill for Roblox games, by [Dev District](https://devdistrict.xyz).

Z-fighting is the flickering, striped glitch where two surfaces sit in the same plane and fight for the same depth: trim flush against a wall, a sign flat on a building, a floor inlay at exactly floor height. It looks broken to players and it hides at some camera angles while screaming at others.

Give this skill to your AI assistant after your map is built. It checks every model four different ways and fixes every fight with real offsets, then re-verifies.

## How it works

1. Inventories every visible model in the map. No sampling, no assuming copies are fine.
2. Pass 1, geometry scan: runs `scripts/zfight_scan.luau` in Studio to flag coplanar faces, near-coplanar faces closer than 0.02 studs, flush decals and signs, and embedded trim. MeshParts and unions the scan cannot read are reported as unverified, never as clean.
3. Pass 2, visual sweep: every side of every model, close up, watching for flicker, shimmer, and striped patches at seams.
4. Pass 3, stress test: gameplay distance up to 150+ studs, grazing angles, player height, and the game's real lighting.
5. Pass 4, fix and re-verify: offsets overlay surfaces 0.02 to 0.05 studs proud, insets under-surfaces, breaks shared planes, deletes hidden duplicates, then re-runs the scan and sweep on everything touched, neighbours included.
6. Hands you a report: models inventoried, flags found, fixes applied, unverified items and how they were cleared, pass or fail.

## Use it

Copy `SKILL.md` into your AI assistant skill folder, or paste it into a chat with your game open in Studio, and ask for a Z-fighting check on your map.

## Credit

Made by Dev District. Tools for Roblox creators.
Website: https://devdistrict.xyz
Discord: https://discord.gg/vb6ccYmbEn

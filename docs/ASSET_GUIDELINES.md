# UNKNOWN — Asset Guidelines
Version: 1.0 | Status: Foundation baseline

## 1. Visual direction
Realistic, cinematic underground research facility. Prioritize readable silhouettes, believable scale, restrained color, strong composition, layered lighting, environmental storytelling, and controlled visual noise.

The target is a Roblox-appropriate realistic style, not a direct attempt to reproduce a high-end PC engine scene without regard for platform limits.

## 2. Asset categories
- Environment: modular walls, floors, ceilings, doors, frames, corridors.
- Furniture: desks, cabinets, beds, chairs, storage.
- Props: keycards, batteries, fuses, documents, tools, terminals.
- Characters: player rigs, NPCs, monster.
- Decals: labels, warning signs, stains, damage.
- Effects: particles, smoke, sparks, controlled volumetric-style atmosphere.
- Audio: ambience, machinery, footsteps, interactions, creature sounds.

## 3. Naming convention
`CATEGORY_SUBJECT_VARIANT`

Examples:
- ENV_LAB_WALL_A
- ENV_LAB_DOOR_A
- ENV_CONTAINMENT_ROOM_A
- PROP_FLASHLIGHT_A
- PROP_KEYCARD_A
- PROP_FUSE_A
- FURN_RESEARCH_DESK_A
- CHR_PLAYER_BASE
- MON_ENTITY_01

Use consistent Blender collection names and object names.

## 4. Blender authoring standards
- Use a consistent real-world scale and metric units.
- Apply transforms before export where appropriate.
- Set origins intentionally for pivots and interactions.
- Keep topology clean and remove hidden geometry where possible.
- UV unwrap assets and avoid unintended overlap.
- Use PBR material maps appropriately.
- Separate moving parts when they need independent animation.
- Create simplified collision geometry when detailed render meshes are unsuitable.
- Keep source `.blend` files organized and editable.
- Avoid excessive modifiers and unapplied complexity in final export copies.

## 5. Asset tiers
- Tier A — Hero assets: monster, signature machinery, major doors.
- Tier B — Interactive assets: terminals, keycards, tools, control panels.
- Tier C — Environment kit: walls, floors, ceilings, furniture.
- Tier D — Background dressing: distant clutter and low-priority details.

Spend geometry and texture budget according to camera distance, interaction, and visual importance.

## 6. Texture starting points
Suggested starting ranges, to be validated in Roblox:
- Hero assets: 1024–2048 px where justified.
- Interactive assets: 512–1024 px.
- Environment assets: 512–1024 px, reuse tiling materials where appropriate.
- Background assets: lower resolution where visually acceptable.

Do not interpret these as fixed platform limits. Profile memory and visual quality in Studio.

## 7. Export and import
1. Save the editable Blender source.
2. Create an export collection/copy.
3. Apply and verify transforms.
4. Verify scale, normals, pivots, material assignments, and object names.
5. Export FBX or GLB according to asset needs.
6. Import into Roblox Studio.
7. Validate MeshPart scale, collision, material, texture, and orientation.
8. Test in actual lighting and at gameplay camera distance.
9. Record asset version and Roblox asset ID if uploaded.

## 8. Lighting and materials
- Use material variation to prevent sterile repetition.
- Reserve high-contrast lighting for navigational and narrative emphasis.
- Avoid making every corridor uniformly dark; players must still navigate.
- Use dynamic lights selectively.
- Avoid excessive transparency and particle density.
- Test visual readability on lower-quality settings.

## 9. Asset acceptance checklist
- Correct scale and orientation.
- Correct pivot.
- No unintended holes or inverted normals.
- UVs and textures validated.
- Collision works.
- No unnecessary geometry.
- No missing material/texture references.
- Reasonable memory/performance cost.
- Naming follows convention.
- Tested in Roblox Studio.

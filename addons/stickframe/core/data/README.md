# data

Versioned data resources shared by editor and runtime (docs/DATA_FORMATS.md). Load them with `SFData.load_resource()` so old files are upgraded.

Every resource, its fields and its version history: [docs/DATA_FORMATS.md](../../../../docs/DATA_FORMATS.md). Groups:
- Characters and bodies: `SFCharacter`, `SFBodyParams`, `SFBakeProfile` (how its clips bake).
- Weapons: `SFWeapon`, `SFWeaponPart`, `SFWeaponStretch`.
- Clips: `SFAnimation`, `SFKey`, `SFPose`, `SFMarker`, `SFContact`, `SFTravel` (a walk or run between keys), `SFEffect`; recipes `SFRecipe` + `SFRecipeStep` (transitions tester).
- Events: `SFEventType`, `SFEventParam`.
- Scenes and cameras: `SFScene`, `SFActor`, `SFCameraData`, `SFCameraKey`, `SFCameraTarget`, `SFCameraShake`, `SFShot`, `SFTimeSpan`, `SFFilter`, `SFShutter`, `SFCinematic` (a rendered scene).
- Base and loading: `SFVersionedResource` (`format_version`, migrations), `SFData`.

Layout and rules: [docs/ARCHITECTURE.md](../../../../docs/ARCHITECTURE.md).

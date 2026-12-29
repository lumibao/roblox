# ANIMATION

How the characters move, what is real and what is a stand-in, and how to replace
any of it with hand-keyframed animation if you want to.

The honest summary: **everything here is procedural.** There are no uploaded
animation assets, no DCC files, and no keyframe sequences in the place file. Every
pose is computed from joint angles in Lua, every frame, from the character's state.

---

## 1. Why procedural

Uploaded animations are Roblox assets with ids, and an asset id in a source file
is a promise the build cannot keep: it can fail moderation, be deleted, or belong
to somebody else. The museum's rule everywhere else is "no id, no lie", so the
same rule applies to the body:

- nothing to upload, nothing to break;
- the walk cycle can react to speed, slope and weather without a blend tree;
- the companion can be posed with the same maths, on the client, for free.

The cost is honesty at the other end: this is a convincing procedural rig, not a
hand-animated cinematic. It will not give you a shoulder that drops on the exhale.

## 2. The player — `PoseController.lua`

On spawn the controller:

1. disables the default `Animate` LocalScript (its cheerful idle is wrong here),
2. stops any track the `Animator` already started,
3. caches every `Motor6D` in the R15 rig and its original `C0`.

Then, every frame, it writes `Motor6D.Transform` for the joints it cares about:

| Joint | What it does |
| --- | --- |
| `Waist` | lean, breathing, counter-rotation against the hips while walking |
| `Neck` | head tilt, look-at, the small nod that sells eye contact |
| `LeftHip` / `RightHip` | the gait's swing |
| `LeftKnee` / `RightKnee` | extension on the way through, so the leg is not a stick |
| `LeftShoulder` / `RightShoulder` | arm swing opposed to the legs |
| `LeftElbow` / `RightElbow` | lag behind the shoulder, which is what makes arms read as arms |

### States

| State | Trigger | What it looks like |
| --- | --- | --- |
| `idle` | not moving | breathing, a slow weight shift, hands not quite still |
| `walk` | `MoveDirection.Magnitude × WalkSpeed > 1.2` | a full gait with counter-rotation |
| `run` | `WalkSpeed > 20` | same cycle, deeper and faster |
| `sit` | `Humanoid.Sit` | knees folded, hands on thighs, head down a little |
| `hold` | companion prompt | right arm out and level, left arm relaxed, body turned in |
| `hug` | companion prompt | both arms forward and up, spine leaned in, head tilted |
| `look` | a companion within range | `Neck` turns toward her, clamped to ±55° yaw, ±18° pitch |

Poses are held in a shared `blend` table and eased with
`current + (goal − current) × min(1, rate × dt)`, so nothing snaps between two
frames even if the state changes mid-stride.

## 3. The companion — `CompanionController.lua`

She is built at runtime on the client from eight parts — root, upper torso, head,
hair, two arms, two legs — joined by six `Motor6D`s:

```
Waist          root  → upper torso
Neck           upper → head
Left/RightShoulder   upper → arm
Left/RightHip  root  → leg
```

Movement is a lerp toward a follow offset (`dt × 4.2`), so she catches up without
teleporting, and if you get more than 60 studs away she resets beside you rather than
walking the length of the map.

She is **client-only**: one player's companion is not replicated to anyone else.
That is a deliberate choice for a single-player anniversary piece, and it is the
single biggest cost saving in the whole file.

## 4. Facial expression

Not faked. Roblox faces are decals, and a decal needs an uploaded id, so by default
the character keeps whatever face the player's avatar already has. What this build
does instead is *act* with the head and neck: tilts, held eye contact, a small
withdrawal on the look-away. If you want real expressions later:

1. upload the faces you want as decals,
2. add them to `Config.Faces = { happy = "rbxassetid://…", … }`,
3. in `PoseController`, swap the `Character.Head.face.Texture` on a state change.

The slot for it does not exist yet on purpose — an empty slot that lies is worse
than no slot at all.

## 5. The camera

Cinematic work is in `CameraRig.lua`, driven by marker parts, not by animations:

- `CameraRig.Play(shots, options)` flies a list of `{ from, look, duration, fov, ease }`;
- every shot gets a slow push toward its subject (`+2.2` studs along the view
  vector, eased) and a handheld float (`Config.Camera.FloatIntensity`);
- SPACE, RETURN, click or tap skips the whole sequence;
- movement is locked for the duration and restored to `WalkSpeed = 14` after.

There are eighteen district shots (`CAM_<district>_A/B`) plus the museum's twelve,
and a three-shot garden finale.

## 6. Replacing this with real animation

If you would rather keyframe it by hand:

1. animate the R15 rig in Studio (Animation Editor), export each clip;
2. upload them and put the ids in one table (`Config.Animations = { walk = "…" }`);
3. in `PoseController.Attach`, replace the `Animate` disable with
   `Humanoid:LoadAnimation` calls and a `Humanoid.StateChanged` switch;
4. delete the `Motor6D.Transform` writers — they will fight the tracks otherwise.

Nothing else in the project needs to know. The companion would still be
procedural, because she is not a `Humanoid`.

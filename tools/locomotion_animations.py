"""Authored R15 locomotion cycles used by the place and standalone exports.

Each cycle includes the torso, upper/lower legs, feet and counter-swinging arms.
These are stylized procedural pose studies, not motion-captured animation. Their
appearance and foot contact must be evaluated on actual rigs in Roblox Studio.
"""
import math

# name, cycle seconds, hip swing, arm swing, knee bend, trunk lean, body roll
GAITS = (
    ('Player_Walk', .72, .43, .32, .52, -.035, .035),
    ('Player_Run', .48, .70, .57, .85, -.15, .045),
    ('Hatsuki_Walk', .76, .38, .27, .45, -.025, .028),
    ('Hatsuki_Run', .52, .64, .50, .75, -.12, .038),
)

def locomotion_specs():
    result = {}
    for name, duration, hip, arm, knee, lean, roll in GAITS:
        frames = []
        for index in range(9):
            phase = 2 * math.pi * index / 8
            swing = math.sin(phase)
            # The trailing leg bends during recovery; ankles counter the shin.
            left_knee = -knee * max(0, -swing)
            right_knee = -knee * max(0, swing)
            sway = roll * math.cos(phase)
            pose = {
                'LowerTorso': (0, -.045 * swing, sway),
                'UpperTorso': (lean, .07 * swing, -sway * .7),
                'Head': (-lean * .25, -.035 * swing, -sway * .3),
                'LeftUpperLeg': (hip * swing, 0, .015),
                'RightUpperLeg': (-hip * swing, 0, -.015),
                'LeftLowerLeg': (left_knee, 0, 0),
                'RightLowerLeg': (right_knee, 0, 0),
                'LeftFoot': (-left_knee * .36 - hip * swing * .12, 0, 0),
                'RightFoot': (-right_knee * .36 + hip * swing * .12, 0, 0),
                'LeftUpperArm': (-arm * swing, 0, -.075),
                'RightUpperArm': (arm * swing, 0, .075),
                'LeftLowerArm': (.12 + max(0, -swing) * .16, 0, 0),
                'RightLowerArm': (.12 + max(0, swing) * .16, 0, 0),
            }
            if index == 8:
                pose = dict(frames[0][1])  # exactly seamless loop endpoints
            frames.append((duration * index / 8, pose))
        result[name] = (name, True, 1, frames)
    return result

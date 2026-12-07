#!/usr/bin/env python3
"""Offline checks for the authored gait sequences; not visual animation tests."""
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path
from locomotion_animations import locomotion_specs
from rbxlx_core import DomFactory, create_keyframe_sequence_node

ROOT = Path(__file__).resolve().parents[1]

def keyframes(name):
    tree = ET.parse(ROOT / 'assets/animations' / (name + '.rbxmx'))
    seq = tree.find("./Item[@class='KeyframeSequence']")
    return seq.findall("./Item[@class='Keyframe']")

def pose_frame(frame, name):
    for pose in frame.iter('Item'):
        if pose.get('class') == 'Pose' and pose.findtext("./Properties/string[@name='Name']") == name:
            return tuple(float(x.text) for x in pose.find("./Properties/CoordinateFrame[@name='CFrame']"))
    raise AssertionError(name)

class AnimationAssets(unittest.TestCase):
    def test_gait_names_and_loop_structure(self):
        specs = locomotion_specs()
        self.assertEqual(set(specs), {'Player_Walk', 'Player_Run', 'Hatsuki_Walk', 'Hatsuki_Run'})
        for name, (_, looped, _, frames) in specs.items():
            self.assertTrue(looped)
            self.assertEqual(len(frames), 9)
            self.assertEqual(frames[0][1], frames[-1][1])
            self.assertTrue(all(frames[i][0] < frames[i+1][0] for i in range(8)))
            self.assertEqual(len(keyframes(name)), 9)

    def test_exported_cycles_have_matching_endpoints_and_moving_knees(self):
        for name in locomotion_specs():
            frames = keyframes(name)
            for joint in ('LowerTorso', 'UpperTorso', 'LeftUpperLeg', 'RightUpperLeg', 'LeftLowerLeg', 'RightLowerLeg', 'LeftFoot', 'RightFoot', 'LeftUpperArm', 'RightUpperArm'):
                self.assertEqual(pose_frame(frames[0], joint), pose_frame(frames[-1], joint), (name, joint))
            for joint in ('LeftLowerLeg', 'RightLowerLeg'):
                self.assertGreater(len({pose_frame(frame, joint) for frame in frames}), 1, (name, joint))

    def test_legacy_knee_alias_is_exported(self):
        frames = keyframes('Player_Jump')
        knee = pose_frame(frames[-1], 'LeftLowerLeg')
        self.assertNotAlmostEqual(knee[7], 0.0)

    def test_locomotion_transition_stops_previous_priority(self):
        controller = (ROOT / 'src/StarterPlayer/StarterPlayerScripts/Controllers/AnimationController.lua').read_text(encoding='utf8')
        self.assertIn('AnimationController.StopClipOnModel(char, AnimationController._playerLocomotionState, 0.18)', controller)
        self.assertIn('getSequenceCache(AnimationController._keyframeSequences[clipId]).Duration', controller)

    def test_unknown_pose_names_are_rejected(self):
        with self.assertRaisesRegex(ValueError, 'unknown R15 pose names'):
            create_keyframe_sequence_node(DomFactory(), None, 'Bad', False, 0, [(0, {'TypoJoint': (0, 0, 0)})])

if __name__ == '__main__': unittest.main(verbosity=2)

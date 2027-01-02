#!/usr/bin/env python3
"""Static checks for key polish paths. Not a substitute for Studio testing."""
import unittest
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
class PolishChecks(unittest.TestCase):
    def test_photo_camera_ownership_and_restore(self):
        photo = (ROOT/'src/StarterPlayer/StarterPlayerScripts/Controllers/PhotographyController.lua').read_text()
        movement = (ROOT/'src/StarterPlayer/StarterPlayerScripts/Controllers/PlayerMovementController.lua').read_text()
        self.assertIn('PhotographyController._previousFov = cam.FieldOfView', photo)
        self.assertIn('cam == Workspace.CurrentCamera', photo)
        self.assertIn('PlayerMovementController.SetPhotoCameraActive(false)', photo)
        self.assertIn('not PlayerMovementController._cameraFovOwnedByPhoto', movement)
        self.assertIn('CharacterRemoving:Connect', photo)
        self.assertIn('cam.CameraType ~= Enum.CameraType.Custom', photo)
    def test_photo_capture_and_layout(self):
        photo = (ROOT/'src/StarterPlayer/StarterPlayerScripts/Controllers/PhotographyController.lua').read_text()
        self.assertIn('local capturePending = false', photo)
        self.assertIn('pcall(function() return rf:InvokeServer', photo)
        self.assertIn('barScale.Scale = math.min', photo)
        self.assertIn('Caption = caption', photo)
    def test_dialogue_and_start_failure(self):
        ui = (ROOT/'src/StarterPlayer/StarterPlayerScripts/UI/MasterUIController.lua').read_text()
        self.assertIn('bodyTxt.Text = replyText or lines[lineIdx]', ui)
        self.assertIn('replyText = choice.Reply', ui)
        self.assertIn('if not called or not ok or type(updatedProfile) ~= "table" then', ui)
        self.assertIn('win.Destroying:Connect(function() connection:Disconnect() end)', ui)
    def test_sprint_cleanup(self):
        movement = (ROOT/'src/StarterPlayer/StarterPlayerScripts/Controllers/PlayerMovementController.lua').read_text()
        self.assertIn('Enum.UserInputState.Cancel', movement)
        self.assertIn('AnimationController.SetSprinting(false)', movement)
if __name__ == '__main__': unittest.main(verbosity=2)

#!/usr/bin/env python3
"""Offline catalogue, source metrics and integration checks (not Studio tests)."""
import json
import re
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path
from source_metrics import classify, collect

ROOT = Path(__file__).resolve().parents[1]

def text(path): return (ROOT / path).read_text(encoding='utf8')

class ExpansionChecks(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.sites = json.loads(text('tools/stargazing_sites.json'))
        cls.xml = ET.parse(ROOT / 'Asteria_Final.rbxlx')

    def test_metrics_classifier(self):
        sample = 'local s = "-- not a comment" -- trailing\n-- comment\n--[=[\ninside\n]=]\n\nlocal a = [=[\n-- not comment\n]=]\n'
        self.assertEqual(classify(sample), {'raw': 9, 'blank': 1, 'comment_only': 4, 'code_or_mixed': 4})

    def test_metrics_partition(self):
        c = collect()
        self.assertEqual(c['raw'], c['blank'] + c['comment_only'] + c['code_or_mixed'])
        self.assertEqual(c['nonblank'], c['comment_only'] + c['code_or_mixed'])

    def test_stargazing_catalogue(self):
        self.assertEqual(len(self.sites), 8)
        self.assertEqual(len({s['id'] for s in self.sites}), 8)
        self.assertEqual(len({s['region'] for s in self.sites}), 8)
        world = text('src/ReplicatedStorage/Shared/WorldData.lua')
        for site in self.sites:
            self.assertRegex(world, r'\b' + re.escape(site['region']) + r'\s*=\s*{')
            self.assertEqual(len(site['options']), 3)
            self.assertIn(site['answer'], range(1, 4))
            self.assertTrue(site['clue'] and site['story'] and site['reward'] > 0)

    def test_generated_stargazing_registry(self):
        from stargazing import write_registry
        path = ROOT / 'src/ReplicatedStorage/Shared/StargazingData.lua'
        original = path.read_bytes()
        write_registry()
        self.assertEqual(path.read_bytes(), original)

    def test_station_models_exist_in_place(self):
        names = {p.text for p in self.xml.iter('string') if p.attrib.get('name') == 'Name'}
        self.assertIn('StargazingStations', names)
        for site in self.sites: self.assertIn(site['id'], names)

    def test_new_remote_bindings(self):
        protocol = text('src/ReplicatedStorage/Shared/RemoteProtocol.lua')
        main = text('src/ServerScriptService/MainServer.server.lua')
        for name in ('CastAbility', 'StargazingAction'):
            self.assertIn(f'{name} = "{name}"', protocol)
            self.assertIn('RF.' + name + '.OnServerInvoke', main)
            self.assertIn(f'CheckRateLimit(player, "{name}")', main)

    def test_security_guards_present(self):
        main = text('src/ServerScriptService/MainServer.server.lua')
        quest = text('src/ServerScriptService/Services/QuestAndStoryService.lua')
        star = text('src/ServerScriptService/Services/StargazingService.lua')
        for fragment in ('profile.FountainWishMade', 'WorldData.GetRegionAtPosition(position)', 'Move closer to this character'):
            self.assertIn(fragment, main)
        self.assertIn('isNearPuzzleNode', quest)
        self.assertIn('(root.Position - site.Position).Magnitude > 22', star)
        self.assertIn('profile.UnlockedRegions[site.RegionId]', star)

    def test_companion_wait_guard(self):
        companion = text('src/ServerScriptService/Services/HatsukiServerService.lua')
        self.assertIn('HatsukiServerService._waiting = true', companion)
        self.assertIn('if HatsukiServerService._waiting then return end', companion)

    def test_photo_location_and_wall_guards(self):
        activity = text('src/ServerScriptService/Services/ActivityService.lua')
        self.assertIn('WorldData.GetRegionAtPosition(root.Position)', activity)
        self.assertIn('profile.PhotoRewardedRegions[regionId]', activity)
        self.assertNotIn('lbl.Text = "✦ " .. photo.RegionName', activity)
        self.assertIn('cachedPhotoWalls', activity)

    def test_reset_confirmation_and_spellbook(self):
        ui = text('src/StarterPlayer/StarterPlayerScripts/UI/MasterUIController.lua')
        ability = text('src/ServerScriptService/Services/AbilityService.lua')
        self.assertIn('resetConfirmationUntil', ui)
        self.assertIn('OpenAbilityWindow', ui)
        self.assertIn('Rules.CanCast', ability)
        self.assertIn('Players.PlayerRemoving', ability)

    def test_fishing_sessions_are_bound_to_server_spots(self):
        service = text('src/ServerScriptService/Services/FishingSessionService.lua')
        server = text('src/ServerScriptService/MainServer.server.lua')
        client = text('src/StarterPlayer/StarterPlayerScripts/UI/ActivityModalsUI.lua')
        self.assertIn('FishingSessionService.Handle(player, action, argument)', server)
        self.assertIn('Workspace:GetServerTimeNow()', service)
        self.assertIn('Rules.Judge(now, current.StartsAt', service)
        self.assertIn('sessions[uid] = nil', service)
        self.assertIn('canFishAt(player, current.RegionId)', service)
        self.assertIn('rf:InvokeServer("Reel", result.Id)', client)
        names = {p.text for p in self.xml.iter('string') if p.attrib.get('name') == 'Name'}
        for name in ('GardenFishingDock', 'LunariaCanalSteps', 'MoonveilFishingStone', 'CloudSeaPier', 'HarborFishingEnd', 'MirroriceFishingSpot', 'PromiseFishingShore'):
            self.assertIn(name, names)
            self.assertIn('"' + name + '"', service)

    def test_fishing_atlas_integrations(self):
        activity = text('src/ServerScriptService/Services/ActivityService.lua')
        quest = text('src/ReplicatedStorage/Shared/StoryData.lua')
        ui = text('src/StarterPlayer/StarterPlayerScripts/UI/MasterUIController.lua')
        self.assertIn('if firstInRegion then QuestAndStoryService.RecordProgress(player, "CatchFishRegion"', activity)
        self.assertIn('SQ_SevenWaters', quest)
        self.assertIn('current.CaughtFishRegions', ui)

    def test_all_sources_embedded(self):
        sources = list((ROOT / 'src').rglob('*.lua'))
        embedded = [item for item in self.xml.iter('Item') if item.attrib.get('class') in ('Script', 'LocalScript', 'ModuleScript')]
        self.assertEqual(len(sources), len(embedded))
        # Each script body is the exact source bytes after XML text decoding.
        bodies = [item.find("./Properties/ProtectedString[@name='Source']") for item in embedded]
        self.assertTrue(all(body is not None for body in bodies))
        from collections import Counter
        self.assertEqual(Counter(p.read_text(encoding='utf8') for p in sources), Counter(body.text or '' for body in bodies))

if __name__ == '__main__': unittest.main(verbosity=2)

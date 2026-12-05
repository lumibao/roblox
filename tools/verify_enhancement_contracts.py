#!/usr/bin/env python3
"""Static integration checks; not a substitute for Roblox Studio execution."""
from pathlib import Path
import re
ROOT = Path(__file__).resolve().parents[1]
def read(path): return (ROOT / path).read_text(encoding='utf8')
shared = read('src/ReplicatedStorage/Shared/ProposalData.lua')
ids = re.findall(r'Id = "(MemoryEcho_[A-Za-z]+)"', shared)
assert len(ids) == 8 and len(set(ids)) == 8
server = read('src/ServerScriptService/Services/QuestAndStoryService.lua')
bootstrap = read('src/ServerScriptService/MainServer.server.lua')
client = read('src/StarterPlayer/StarterPlayerScripts/Controllers/ProposalDirector.lua')
memories = read('src/StarterPlayer/StarterPlayerScripts/Controllers/PromiseMemoriesController.lua')
for action in ('BeginProposal', 'ReplayProposal', 'ChooseYes', 'ChooseHoldMe', 'CancelProposal', 'VisitMemoryEcho'):
    assert action in server, action
assert 'RF.ProposalAction.OnServerInvoke' in bootstrap
assert 'CancelProposal' in client and 'CharacterAdded' in client
assert 'VisitMemoryEcho' in memories and 'StateDelta' in memories
assert 'if firstCompletion then proposal.ProposalChoice = choice end' in server
assert 'if firstVisit then' in server and 'Magnitude > 75' in server
assert 'active.Player ~= player' in bootstrap
assert 'SetGraphicsQuality' in read('src/StarterPlayer/StarterPlayerScripts/UI/MasterUIController.lua')
print('Enhancement static contract checks passed (8 memory IDs, proposal lifecycle, settings).')

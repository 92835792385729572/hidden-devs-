local RR = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local InpSeq = require(RR.Modules.Framework.InputSequence)
local BridgeNet = require(RR.Modules.Network.BridgeNet2)

local Core = BridgeNet.ClientBridge("Core")

local attributeModule = require(game.ReplicatedStorage.Modules.Player.Attribute)

local KeyValues = {
	[Enum.KeyCode.Z] = 1,
	[Enum.KeyCode.X] = 2,
	[Enum.KeyCode.C] = 3,
	[Enum.KeyCode.V] = 4,
}

local lastInputTime = 0
local resetTime = 1.5

local plr = game.Players.LocalPlayer
local char = plr.Character or plr.CharacterAdded:Wait()
local humanoid = char.Humanoid

local anims = game:GetService("ReplicatedStorage").Assets.Anims.Handsign

local currentAnim = nil
local currentTrack = nil

local InCombat = false

task.spawn(function()
	for i,v in anims:GetDescendants() do
		if v:IsA("Animation") then
			humanoid:LoadAnimation(v)
		end
	end
end)

RunService.RenderStepped:Connect(function()
	if InpSeq.Current and #InpSeq.Current > 0 then
		if os.clock() - lastInputTime > resetTime then
			InpSeq:Reset()
			local tracks = humanoid:GetPlayingAnimationTracks()
			for _, track in ipairs(tracks) do
				track:AdjustWeight(0, 0.3)
				task.delay(0.3, function()
					track:Stop()
				end)
			end
		end
	end
end)

local sequenceBufferTime = 0.25
local pendingJutsu = nil
local pendingThread = nil

UIS.InputBegan:Connect(function(inp, GPE)
	if GPE then return end

	if inp.KeyCode == Enum.KeyCode.E then
		InCombat = not InCombat
	end

	if InCombat and not attributeModule.Check(plr, "UsingSkill") then
		local key = inp.KeyCode
		local sign = KeyValues[key]
		if not sign then return end
		
		local anim = game.ReplicatedStorage.Assets.Anims.Handsign:FindFirstChild(tostring(sign))
		local track = humanoid:LoadAnimation(anim)
		track:Play()
		currentTrack = track
		
		local sound = game:GetService("ReplicatedStorage").Assets.SFX.handsignSFX
		sound:Play()
		
		lastInputTime = os.clock()

		local jutsu = InpSeq:Add(sign)

		if pendingThread then
			task.cancel(pendingThread)
			pendingThread = nil
			pendingJutsu = nil
		end

		if jutsu then
			pendingJutsu = jutsu
			pendingThread = task.spawn(function()
				local startTime = os.clock()
				while os.clock() - startTime < sequenceBufferTime do
					task.wait()
					if lastInputTime > startTime then
						return
					end
				end
				
				local JutsuSound = RR.Assets.SFX.CastJutsu
				JutsuSound:Play()
				
				print(pendingJutsu)
				local tracks = humanoid:GetPlayingAnimationTracks()
				for _, track in ipairs(tracks) do
					track:AdjustWeight(0, 0.3)
					task.delay(0.3, function()
						track:Stop()
					end)
				end
				Core:Fire({Skill = pendingJutsu, Player = plr}) 
				pendingJutsu = nil
				pendingThread = nil
			end)
		end
	end
end)

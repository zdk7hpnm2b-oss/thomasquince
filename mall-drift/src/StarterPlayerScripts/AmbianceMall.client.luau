--[[
	AmbianceMall (LocalScript, dans StarterPlayerScripts)

	🏬 Les sons qui rendent le mall vivant (sons sous licence Roblox, voir Config.Ambiance) :
	  • le brouhaha d'un grand centre commercial (foule, pas, voix lointaines) quand on est
	    DANS le mall, très bas dehors (parking, garage)
	  • le bruit de l'eau, en 3D, autour de la fontaine de la place centrale
	  • de temps en temps le « ding-dong » des annonces du mall
	Tout passe par le groupe « Effets » (volume réglable dans ⚙️ RÉGLAGES).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local A = Config.Ambiance or {}
local groupe = Config.GroupeSon("Effets")

-- Le mall fait 420 x 320 studs, centré en (0, 0) (voir MallDriftServer)
local DEMI_X, DEMI_Z, HAUT = 212, 162, 60
local function dansLeMall(p: Vector3): boolean
	return math.abs(p.X) < DEMI_X and math.abs(p.Z) < DEMI_Z and p.Y < HAUT
end

-- 1) La foule (2D, en boucle)
local foule: Sound? = nil
if (A.Foule or "") ~= "" then
	local s = Instance.new("Sound")
	s.Name = "AmbianceFoule"
	s.SoundId = A.Foule
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = groupe
	s.Parent = SoundService
	s:Play()
	foule = s
end

-- 2) La fontaine (3D : on l'entend en s'approchant de la place centrale)
task.spawn(function()
	if (A.Fontaine or "") == "" then
		return
	end
	local carte = workspace:WaitForChild("GoldenMall", 60)
	local fontaine = carte and carte:WaitForChild("Fontaine", 30)
	local eau = fontaine and fontaine:WaitForChild("Eau", 30)
	if not (eau and eau:IsA("BasePart")) then
		return
	end
	local s = Instance.new("Sound")
	s.Name = "AmbianceFontaine"
	s.SoundId = A.Fontaine
	s.Looped = true
	s.Volume = 0.7
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 14
	s.RollOffMaxDistance = 110
	s.SoundGroup = groupe
	s.Parent = eau
	s:Play()
end)

-- Volume de la foule selon l'endroit (dans le mall ou dehors), en douceur
local camera = workspace.CurrentCamera
task.spawn(function()
	while true do
		task.wait(0.5)
		camera = workspace.CurrentCamera
		if foule and camera then
			local voulu = if dansLeMall(camera.CFrame.Position) then 0.32 else 0.05
			TweenService:Create(foule, TweenInfo.new(0.6), { Volume = voulu }):Play()
		end
	end
end)

-- 3) Le « ding-dong » des annonces du mall (seulement si on est dans le mall)
task.spawn(function()
	if (A.Annonce or "") == "" then
		return
	end
	local s = Instance.new("Sound")
	s.Name = "AmbianceAnnonce"
	s.SoundId = A.Annonce
	s.Volume = 0.3
	s.SoundGroup = groupe
	s.Parent = SoundService
	local minutes = A.MinutesEntreAnnonces or 3
	while true do
		task.wait(minutes * 60 * (0.8 + math.random() * 0.4))
		if camera and dansLeMall(camera.CFrame.Position) and not joueur:GetAttribute("EnTuto") then
			s:Play()
		end
	end
end)

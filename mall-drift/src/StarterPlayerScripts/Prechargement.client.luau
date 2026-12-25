--[[
	Prechargement (LocalScript, dans StarterPlayerScripts)

	Dès l'arrivée dans le jeu, on demande à Roblox de charger À L'AVANCE les images
	(icônes du menu, textures et images de la carte, du parking du tuto) et les sons.
	Sans ça, les premières secondes sont floues : Roblox affiche d'abord des versions
	basse qualité, puis les vraies images arrivent une par une.
	« ImagesPretes » prévient le tuto (il garde l'écran noir tant que ce n'est pas prêt,
	avec une limite de temps).
]]

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local joueur = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))

local function precharger(liste: { any })
	if #liste > 0 then
		pcall(function()
			ContentProvider:PreloadAsync(liste)
		end)
	end
end

task.spawn(function()
	-- 1) Les icônes du menu et les sons (petite liste : tout de suite)
	local liste: { any } = {}
	local icones: { string } = {}
	for _, valeur in pairs(Config.Icones or {}) do
		if type(valeur) == "number" and valeur > 0 then
			table.insert(icones, "rbxassetid://" .. valeur)
		end
	end
	-- Une icône que ce joueur n'arrive pas à charger (image refusée, en attente de modération…) :
	-- on la note pour afficher l'emoji à la place, et on cache celles déjà posées (pas de carré gris).
	if #icones > 0 then
		pcall(function()
			ContentProvider:PreloadAsync(icones, function(adresse: string, statut: Enum.AssetFetchStatus)
				if statut == Enum.AssetFetchStatus.Failure or statut == Enum.AssetFetchStatus.TimedOut then
					Config.IconesEnEchec[adresse] = true
					warn("[Icônes] image introuvable pour ce joueur :", adresse)
					local gui = joueur:FindFirstChildOfClass("PlayerGui")
					if gui then
						for _, d in ipairs(gui:GetDescendants()) do
							if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Image == adresse then
								d.ImageTransparency = 1
							end
						end
					end
				end
			end)
		end)
	end
	for _, valeur in pairs(Config.Sons or {}) do
		if type(valeur) == "string" and valeur ~= "" then
			-- (un son se précharge via un objet Sound : une adresse seule serait prise pour une image)
			local son = Instance.new("Sound")
			son.SoundId = valeur
			table.insert(liste, son)
		end
	end
	precharger(liste)

	-- 2) Les images de la carte et du parking du tuto (dès qu'ils sont là)
	local aCharger: { Instance } = {}
	for _, nom in ipairs({ "ParkingTuto", "GoldenMall" }) do
		local zone = workspace:WaitForChild(nom, 15)
		if zone then
			for i, d in ipairs(zone:GetDescendants()) do
				if d:IsA("Decal") or d:IsA("Texture") or d:IsA("MeshPart") or d:IsA("SurfaceAppearance")
					or d:IsA("ImageLabel") or d:IsA("ImageButton") or d:IsA("Sky") then
					table.insert(aCharger, d)
				end
				if i % 1000 == 0 then
					task.wait() -- (par paquets : pas d'à-coup)
				end
			end
		end
	end
	local ciel = game:GetService("Lighting"):FindFirstChildOfClass("Sky")
	if ciel then
		table.insert(aCharger, ciel)
	end
	precharger(aCharger)
	joueur:SetAttribute("ImagesPretes", true)
end)

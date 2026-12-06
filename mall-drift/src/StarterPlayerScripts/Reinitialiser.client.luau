--!strict
-- 🔁 Bouton « Réinitialiser le personnage » de Roblox (Échap → R sur PC, menu ☰ sur mobile)
-- Avant : le personnage mourait et réapparaissait… au garage. Maintenant :
--   • hors partie        → retour DIRECT au menu
--   • en ligne (police / fugitif) → le kart est remis en jeu à un endroit sûr, loin de la
--     police, avec quelques secondes de protection (sans perdre de vie)
--   • chrono, drift battle, tuto  → le kart est simplement redressé sur place
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local joueur = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local TYPE = Config.TypeDePlace()

local demande = Instance.new("BindableEvent")
demande.Event:Connect(function()
	local role = joueur:GetAttribute("Role")
	if role == "Police" or role == "Fugitif" then
		local partie = remotes:FindFirstChild("Partie") :: RemoteEvent?
		if partie then
			partie:FireServer({ type = "replacer" })
		end
	elseif role ~= nil or joueur:GetAttribute("EnTuto") then
		joueur:SetAttribute("DemandeRedresser", os.clock())
	elseif joueur:GetAttribute("EnSalle") or joueur:GetAttribute("Arrete") then
		return -- (page d'attente / spectateur : rien à faire)
	else
		joueur:SetAttribute("RetourMenu", "direct")
	end
end)

-- SetCore peut échouer tant que le menu Roblox n'est pas prêt : on réessaie
task.spawn(function()
	for _ = 1, 40 do
		local ok = pcall(function()
			StarterGui:SetCore("ResetButtonCallback", demande)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

-- Mort pour de vrai (tombé hors de la carte…) hors partie : au retour, directement le menu
-- (pas dans les places de jeu, où le kart revient tout seul sur la ligne de départ)
local dejaApparu = joueur.Character ~= nil
joueur.CharacterAdded:Connect(function()
	if not dejaApparu then
		dejaApparu = true -- (la toute première apparition : le menu s'ouvre déjà de lui-même)
		return
	end
	if TYPE ~= "Lobby" and TYPE ~= "ToutEnUn" then
		return
	end
	task.wait(0.6)
	if joueur:GetAttribute("Role") == nil and not joueur:GetAttribute("EnSalle") and not joueur:GetAttribute("EnTuto") then
		joueur:SetAttribute("RetourMenu", "direct")
	end
end)

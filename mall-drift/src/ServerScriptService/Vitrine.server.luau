--[[
	Vitrine  (Script)
	À placer dans : ServerScriptService   — nom conseillé : Vitrine

	🏎️ LA VITRINE DES KARTS : les « ❤️ J'aime » entre joueurs du même serveur.
	  • Un joueur peut aimer le kart d'un autre UNE fois par serveur.
	  • Le compteur ❤️ (attribut « CoeursKart ») dure le temps de la partie.
	  • Pas de pièces à la clé : c'est juste pour le style (pas d'abus possible).
	(Le kart et le niveau de chacun sont publiés par MallDriftServer : attributs
	 « PersoVitrine » et « Niveau ».)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
local Aimer = Instance.new("RemoteEvent")
Aimer.Name = "AimerKart"
Aimer.Parent = remotes

local dejaAime: { [Player]: { [number]: boolean } } = {}

Aimer.OnServerEvent:Connect(function(joueur: Player, cibleId: any)
	if type(cibleId) ~= "number" or cibleId == joueur.UserId then
		return
	end
	local cible = Players:GetPlayerByUserId(cibleId)
	if not cible then
		return
	end
	local liste = dejaAime[joueur]
	if not liste then
		liste = {}
		dejaAime[joueur] = liste
	end
	if liste[cibleId] then
		return
	end
	liste[cibleId] = true
	cible:SetAttribute("CoeursKart", (cible:GetAttribute("CoeursKart") or 0) + 1)
	Aimer:FireClient(cible, { type = "aime", nom = joueur.DisplayName })
	Aimer:FireClient(joueur, { type = "envoye", id = cibleId })
end)

Players.PlayerRemoving:Connect(function(joueur)
	dejaAime[joueur] = nil
end)

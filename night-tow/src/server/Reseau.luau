--!strict
--[[
	Reseau : les messages entre les joueurs et le serveur, avec un contrôle de fréquence.
	Règle : le joueur DEMANDE (un seul mot), le serveur vérifie tout et décide.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Reseau = {}

local evenement = Instance.new("RemoteEvent")
evenement.Name = "Action"
evenement.Parent = ReplicatedStorage

type Compteur = { debut: number, n: number }
local compteurs: { [Player]: Compteur } = {}
local PAR_SECONDE = 6

local actions: { [string]: (Player) -> () } = {}
function Reseau.quand(action: string, faire: (Player) -> ())
	actions[action] = faire
end

-- « info » : un message affiché au joueur (une clé de Textes)
function Reseau.dire(joueur: Player, sorte: string, valeur: any)
	evenement:FireClient(joueur, sorte, valeur)
end

evenement.OnServerEvent:Connect(function(joueur: Player, action: any)
	local maintenant = os.clock()
	local c = compteurs[joueur]
	if not c or maintenant - c.debut > 1 then
		c = { debut = maintenant, n = 0 }
		compteurs[joueur] = c
	end
	c.n += 1
	if c.n > PAR_SECONDE or type(action) ~= "string" then
		return
	end
	local faire = actions[action]
	if faire then
		faire(joueur)
	end
end)
Players.PlayerRemoving:Connect(function(joueur)
	compteurs[joueur] = nil
end)

return Reseau

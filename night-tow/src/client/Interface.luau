--!strict
--[[
	Interface : la vitesse en bas au milieu, et UN SEUL conseil à la fois sous l'objectif
	(en bas, il y a les pouces). Les conseils s'arrêtent après la première livraison.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Textes = require(Partage.Textes)
local Actions = require(script.Parent.Actions)
local Boutique = require(script.Parent.Boutique)
local Conduite = require(script.Parent.Conduite)
local Dessin = require(script.Parent.Dessin)
local Ecran = require(script.Parent.Ecran)

local Interface = {}

local joueur = Players.LocalPlayer
local sorte = if Ecran.TACTILE then "TACTILE" elseif Ecran.MANETTE then "MANETTE" else "CLAVIER"

-- Message court du serveur (« Trop loin », « Voiture livrée ! ») : il passe avant les conseils
local message: string? = nil
local finMessage = 0

local bloque, attente = 0, 0
local function conseil(dt: number): string?
	local modele = Conduite.modele
	if not modele then
		attente += dt
		return if attente > 1.5 then Textes.PREPARATION else nil
	end
	attente = 0
	-- « Coincé ? » : je demande d'avancer et rien ne bouge depuis 2 secondes
	bloque = if Conduite.gaz ~= 0 and math.abs(Conduite.vitesse) < 2 then bloque + dt else 0
	if bloque > 2 then
		return (Textes :: any)["CONSEIL_" .. sorte .. "_REDRESSER"]
	elseif message and os.clock() < finMessage then
		return message
	elseif Boutique.ouvert and joueur:GetAttribute("Livraisons") == 1 then
		return Textes.CONSEIL_AMELIORER
	elseif joueur:GetAttribute("Livraisons") ~= 0 or joueur:GetAttribute("Sauvegarde") == "chargement" or modele:GetAttribute("Treuil") then
		return nil
	elseif Conduite.voiture then
		local chassis = modele.PrimaryPart
		local arrive = chassis and math.abs(chassis.Position.X) < Config.Carte.LivraisonDemiX and chassis.Position.Z > Config.Carte.LivraisonZ1
		return if arrive then Textes.CONSEIL_RALENTIS else Textes.CONSEIL_RETOUR
	elseif Actions.possible then
		return (Textes :: any)["CONSEIL_TREUIL_" .. sorte]
	elseif Actions.pres then
		return Textes.CONSEIL_ARRET
	elseif Conduite.parcouru < 70 then
		return (Textes :: any)["CONSEIL_" .. sorte]
	end
	return nil
end

function Interface.demarrer()
	local bas = Ecran.creer("Compteur", false, 2)
	local vitesse = Dessin.etiquette(bas, 40, true)
	vitesse.AnchorPoint = Vector2.new(0.5, 1)
	vitesse.Position = UDim2.new(0.5, 0, 1, -30)
	vitesse.Size = UDim2.fromOffset(160, 44)
	local unite = Dessin.etiquette(bas, 15, false)
	unite.AnchorPoint = Vector2.new(0.5, 1)
	unite.Position = UDim2.new(0.5, 0, 1, -12)
	unite.Size = UDim2.fromOffset(160, 18)
	unite.Text = string.format("%s  ·  v%d", Textes.KMH, Config.VERSION)

	local haut = Ecran.creer("Conseil", true, 3)
	local bulle = Dessin.bulle(haut, if Ecran.TACTILE then 18 else 23, Color3.new(1, 1, 1))
	bulle.Position = UDim2.new(0.5, 0, 0, if Ecran.TACTILE then 100 else 114)

	task.spawn(function()
		local action = ReplicatedStorage:WaitForChild("Action") :: RemoteEvent
		action.OnClientEvent:Connect(function(quoi: any, valeur: any)
			if quoi == "refus" then
				message = (Textes :: any)[valeur]
			elseif quoi == "livree" then
				message = string.format(Textes.LIVREE, Dessin.milliers(valeur))
			elseif quoi == "ameliore" then
				message = string.format(Textes.AMELIORE, (Textes :: any)[valeur], Economie.niveau(joueur:GetAttribute("Niveau" .. valeur)))
			end
			finMessage = os.clock() + 2.5
		end)
	end)

	while true do
		local dt = task.wait(0.1)
		vitesse.Text = tostring(math.floor(math.abs(Conduite.vitesse) + 0.5))
		local texte = conseil(dt)
		if texte then
			bulle.Text = texte
		end
		-- (le panneau cacherait la bulle : c'est lui qui montre le message)
		Boutique.message = texte
		bulle.Visible = texte ~= nil and not Boutique.ouvert
	end
end

return Interface

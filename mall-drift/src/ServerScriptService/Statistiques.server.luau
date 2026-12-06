--[[
	Statistiques (Script, dans ServerScriptService)

	📊 Envoie au tableau de bord Roblox (Creator Hub > ton expérience > Analytics) :
	  • l'ENTONNOIR DES NOUVEAUX JOUEURS (Onboarding) : arrivée → tuto commencé → tuto fini →
	    1er mode lancé → 1er achat en pièces. On voit où les nouveaux joueurs partent.
	  • l'ÉCONOMIE des pièces 💰 : d'où elles viennent (drift, modes, roue, cadeaux, achats
	    Robux) et où elles partent (couleurs, karts). Pour régler les prix au bon niveau.
	  • quelques ÉVÉNEMENTS : mode lancé (police / fugitif / chrono / battle).

	Les autres scripts envoient leurs infos par ServerStorage.Statistique (BindableEvent).
	Les gains de drift (très nombreux) sont regroupés : 1 envoi par minute et par joueur.
	Tout est protégé (pcall) : si Roblox refuse un envoi, le jeu continue normalement.
]]

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local MONNAIE = "Pieces"

local evenement = Instance.new("BindableEvent")
evenement.Name = "Statistique"
evenement.Parent = ServerStorage

local function essayer(f: () -> ())
	local ok, err = pcall(f)
	if not ok then
		warn("[Statistiques] " .. tostring(err))
	end
end

local function typeTransaction(nom: string): string
	local ok, valeur = pcall(function()
		return (Enum.AnalyticsEconomyTransactionType :: any)[nom].Name
	end)
	return if ok and valeur then valeur else nom
end

-- Étapes déjà envoyées (Roblox ne compte de toute façon chaque étape qu'une fois par joueur)
local etapesFaites: { [Player]: { [number]: boolean } } = {}
local function etape(joueur: Player, n: number, nom: string)
	local faites = etapesFaites[joueur]
	if not faites then
		faites = {}
		etapesFaites[joueur] = faites
	end
	if faites[n] then
		return
	end
	faites[n] = true
	essayer(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(joueur, n, nom)
	end)
end

-- Gains regroupés (drift, modes…) : { [joueur] = { [sku] = { montant, type } } }
local enAttente: { [Player]: { [string]: { montant: number, type: string } } } = {}
local soldes: { [Player]: number } = {}

local function envoyerSource(joueur: Player, montant: number, solde: number, typeT: string, sku: string)
	if montant <= 0 then
		return
	end
	essayer(function()
		AnalyticsService:LogEconomyEvent(joueur, Enum.AnalyticsEconomyFlowType.Source, MONNAIE, montant, solde, typeTransaction(typeT), sku)
	end)
end

local function vider(joueur: Player)
	local attente = enAttente[joueur]
	enAttente[joueur] = nil
	if not attente then
		return
	end
	for sku, info in pairs(attente) do
		envoyerSource(joueur, info.montant, soldes[joueur] or 0, info.type, sku)
	end
end

evenement.Event:Connect(function(action: string, joueur: Player, ...: any)
	if typeof(joueur) ~= "Instance" or not joueur:IsA("Player") or not joueur.Parent then
		return
	end
	local args = { ... }
	if action == "etape" then
		etape(joueur, args[1], args[2])
	elseif action == "solde" then
		soldes[joueur] = args[1]
	elseif action == "source" then
		local montant, solde, typeT, sku = args[1], args[2], args[3], args[4]
		if type(montant) ~= "number" or montant <= 0 then
			return
		end
		soldes[joueur] = solde
		if typeT == "Gameplay" then
			-- (regroupé : envoyé toutes les minutes)
			local attente = enAttente[joueur] or {}
			enAttente[joueur] = attente
			local ligne = attente[sku] or { montant = 0, type = typeT }
			ligne.montant += montant
			attente[sku] = ligne
		else
			envoyerSource(joueur, montant, solde, typeT, sku)
		end
	elseif action == "depense" then
		local montant, solde, typeT, sku = args[1], args[2], args[3], args[4]
		if type(montant) ~= "number" or montant <= 0 then
			return
		end
		soldes[joueur] = solde
		essayer(function()
			AnalyticsService:LogEconomyEvent(joueur, Enum.AnalyticsEconomyFlowType.Sink, MONNAIE, montant, solde, typeTransaction(typeT), sku)
		end)
		etape(joueur, 5, "1er achat en pieces")
	end
end)

-- Mode lancé : l'attribut « Role » est mis par le serveur (Police, Fugitif, Chrono, Battle…)
local function surveiller(joueur: Player)
	joueur:GetAttributeChangedSignal("Role"):Connect(function()
		local role = joueur:GetAttribute("Role")
		if type(role) == "string" then
			etape(joueur, 4, "1er mode lance")
			essayer(function()
				AnalyticsService:LogCustomEvent(joueur, "ModeLance_" .. role)
			end)
		end
	end)
end
Players.PlayerAdded:Connect(surveiller)
for _, j in ipairs(Players:GetPlayers()) do
	surveiller(j)
end
Players.PlayerRemoving:Connect(function(joueur)
	vider(joueur)
	enAttente[joueur] = nil
	soldes[joueur] = nil
	etapesFaites[joueur] = nil
end)

-- Envoi groupé des gains de jeu, toutes les minutes
task.spawn(function()
	while true do
		task.wait(60)
		for joueur in pairs(enAttente) do
			if joueur.Parent then
				vider(joueur)
			else
				enAttente[joueur] = nil
			end
		end
	end
end)

--[[
	ManchesServer  (Script)
	À placer dans : ServerScriptService   — nom conseillé : ManchesServer

	LE MODE EN LIGNE « POLICE CONTRE FUGITIFS »
	  1. ATTENTE : en arrivant, on est LIBRE (garage, personnalisation, balade).
	     Les joueurs qui veulent jouer cliquent sur « LANCER UNE PARTIE » (ils sont
	     « prêts »). Il faut au moins Config.Partie.JoueursMin joueurs prêts
	     (s'il en manque, des BOTS DE TEST complètent : Config.Partie.BotsTest)
	  2. PAGE D'ATTENTE : les joueurs ne roulent pas, ils attendent sur une page
	     (caméra qui survole le mall) avec un compte à rebours
	  3. TIRAGE AU SORT : la moitié des participants devient POLICE, l'autre FUGITIFS
	  4. MANCHE : l'entrée du mall se ferme. Les fugitifs partent au SUD, la police
	     au NORD (à l'opposé). Feux 3, 2, 1, PARTEZ pour tout le monde, mais la
	     police reste bloquée quelques secondes de plus (l'avance des fugitifs).
	     Un policier qui colle un fugitif l'ARRÊTE.
	  5. FIN : la police gagne si tous les fugitifs sont arrêtés, sinon les
	     fugitifs gagnent à la fin du temps. XP pour tout le monde, bonus aux gagnants.
	Pendant une manche, la police du mall (ordinateur) se met en pause.
]]

local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local PathfindingService = game:GetService("PathfindingService")

local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
local AjouterXP = ServerStorage:WaitForChild("AjouterXP", 120) :: BindableEvent
local PlacerKart = ServerStorage:WaitForChild("PlacerKart", 120) :: BindableFunction
local RetirerKart = ServerStorage:WaitForChild("RetirerKart", 120) :: BindableFunction
local carte = workspace:WaitForChild("GoldenMall", 120)
local dossierKarts = workspace:WaitForChild("KartsJoueurs", 120)

local P = Config.Partie or {}
local TYPE = Config.TypeDePlace() -- "ToutEnUn", "Lobby", "PoliceFugitifs", "DriftBattle", "Entrainement"...
local TeleportService = game:GetService("TeleportService")

-- Renvoie des joueurs au lobby (expérience à plusieurs places), le menu s'y ouvrira
local function retourAuLobby(joueurs: { Player }): boolean
	if (Config.Places and Config.Places.Lobby or 0) == 0 or #joueurs == 0 then
		return false
	end
	-- (🔒 joueurs d'une partie privée : retour dans LEUR salon privé, groupe par groupe)
	local groupes: { [string]: { Player } } = {}
	for _, j in ipairs(joueurs) do
		local salon = j:GetAttribute("SalonPrive")
		local cle = if type(salon) == "string" then salon else ""
		groupes[cle] = groupes[cle] or {}
		table.insert(groupes[cle], j)
	end
	local toutOk = true
	for salon, groupe in pairs(groupes) do
		local options = Instance.new("TeleportOptions")
		options:SetTeleportData({ ouvrirMenu = true, salon = if salon ~= "" then salon else nil })
		if salon ~= "" then
			local accesSalon = ServerStorage:FindFirstChild("AccesSalonPrive")
			local okAcces, codeAcces = pcall(function()
				return (accesSalon :: BindableFunction):Invoke(salon)
			end)
			if okAcces and type(codeAcces) == "string" then
				options.ReservedServerAccessCode = codeAcces
			end
		end
		local ok, erreur = pcall(function()
			TeleportService:TeleportAsync(Config.Places.Lobby, groupe, options)
		end)
		if not ok then
			toutOk = false
			warn("[Manches] Retour au lobby impossible : " .. tostring(erreur))
		end
	end
	return toutOk
end
local JOUEURS_MIN = P.JoueursMin or 2
local INTERMISSION = P.Intermission or 20
local DUREE = P.DureeManche or 300
local AVANCE = P.AvanceFugitifs or 8
local DISTANCE_ARRESTATION = P.DistanceArrestation or 8
-- Rien entre les deux karts ? (sinon, un kart SOUS la rampe « attrapait » celui qui monte)
local parametresContact = RaycastParams.new()
parametresContact.FilterType = Enum.RaycastFilterType.Exclude
parametresContact.RespectCanCollide = true
local function rienEntre(a: Vector3, b: Vector3): boolean
	local exclus: { Instance } = { workspace:FindFirstChild("KartsJoueurs") or workspace }
	local bots = workspace:FindFirstChild("BotsManche")
	if bots then
		table.insert(exclus, bots)
	end
	for _, j in ipairs(game:GetService("Players"):GetPlayers()) do
		if j.Character then
			table.insert(exclus, j.Character)
		end
	end
	parametresContact.FilterDescendantsInstances = exclus
	local haut = Vector3.new(0, 0.8, 0)
	return workspace:Raycast(a + haut, b - a, parametresContact) == nil
end
-- Bots de test : SEULEMENT dans Studio. Dans le jeu publié, les parties en ligne
-- se jouent uniquement entre vraies personnes.
local BOTS_TEST = if game:GetService("RunService"):IsStudio() then (P.BotsTest or 0) else 0
local SOL = 1
local HAUTEUR_ETAGE = SOL + 25

local Partie = Instance.new("RemoteEvent")
Partie.Name = "Partie"
Partie.Parent = remotes

local dossierBots = Instance.new("Folder")
dossierBots.Name = "BotsManche"
dossierBots.Parent = workspace

---------------------------------------------------------------------
-- Les équipes (visibles dans le tableau des joueurs)
---------------------------------------------------------------------
local function equipe(nom: string, couleur: BrickColor, auto: boolean): Team
	local t = Instance.new("Team")
	t.Name = nom
	t.TeamColor = couleur
	t.AutoAssignable = auto
	t.Parent = Teams
	return t
end
local EQUIPE_POLICE = equipe("Police", BrickColor.new("Bright blue"), false)
local EQUIPE_FUGITIFS = equipe("Fugitifs", BrickColor.new("Bright orange"), false)
local EQUIPE_VISITEURS = equipe("Visiteurs", BrickColor.new("Institutional white"), true)
local EQUIPE_BATTLE = equipe("Drift Battle", BrickColor.new("Hot pink"), false)

---------------------------------------------------------------------
-- LES SCORES DE DRIFT pendant une manche (classement de fin)
---------------------------------------------------------------------
type Score = { total: number, meilleur: number }
local scoresDrift: { [Player]: Score } = {}
local DriftEnregistre = ServerStorage:WaitForChild("DriftEnregistre", 120) :: BindableEvent
DriftEnregistre.Event:Connect(function(joueur: Player, points: number)
	local sc = scoresDrift[joueur]
	if sc and workspace:GetAttribute("MancheEnCours") and joueur:GetAttribute("Role") ~= nil then
		sc.total += points
		if points > sc.meilleur then
			sc.meilleur = points
		end
	end
end)

-- Le classement des drifts : du plus grand total au plus petit
local function classementDrifts(): { { nom: string, total: number, meilleur: number } }
	local liste = {}
	for joueur, sc in pairs(scoresDrift) do
		if joueur.Parent then
			table.insert(liste, { nom = joueur.DisplayName, total = sc.total, meilleur = sc.meilleur, joueur = joueur })
		end
	end
	table.sort(liste, function(a, b)
		return a.total > b.total
	end)
	return liste
end

---------------------------------------------------------------------
-- Un participant = un vrai joueur OU un bot de test
---------------------------------------------------------------------
type Participant = {
	nom: string,
	joueur: Player?,
	bot: { [string]: any }?,
	role: string?,
	arrete: boolean, -- éliminé (plus de vies)
	vies: number?,
	attente: boolean?, -- vient de perdre une vie : choisit RÉAPPARAÎTRE ou VENGEANCE
	tueur: any?, -- le participant qui lui a fait perdre sa dernière vie
	protegeJusqua: number?,
	cacheDepuis: number?, -- 🫣 caché dans une réserve depuis…
	cacheBloqueJusqua: number?, -- (plus le droit de se cacher avant…)
}
local participantsManche: { Participant } = {} -- (la manche en cours)
local perdreVie: (Participant, Participant) -> ()

local function present(p: Participant): boolean
	if p.joueur then
		return p.joueur.Parent ~= nil
	end
	return p.bot ~= nil and p.bot.modele.Parent ~= nil
end

local function positionDe(p: Participant): Vector3?
	if p.joueur then
		local racine = p.joueur.Character and p.joueur.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		return racine and racine.Position or nil
	end
	return p.bot and p.bot.racine.Position or nil
end

-- Position du KART d'un participant (son centre), ou du personnage s'il est à pied.
-- C'est ce qu'on compare pour les arrestations : dès que les karts se touchent
-- (de face, par derrière ou de côté), c'est gagné.
local function positionKart(p: Participant): Vector3?
	if p.bot then
		local chassis = p.bot.modele:FindFirstChild("Chassis") :: BasePart?
		return if chassis then chassis.Position else p.bot.racine.Position
	end
	local j = p.joueur :: Player
	for _, kart in ipairs(dossierKarts:GetChildren()) do
		if kart:GetAttribute("Proprietaire") == j.UserId and (kart :: Model).PrimaryPart then
			local h = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
			if h and h.SeatPart and h.SeatPart:IsDescendantOf(kart) then
				return ((kart :: Model).PrimaryPart :: BasePart).Position
			end
		end
	end
	return positionDe(p)
end

local function distanceAPlat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Un policier ne peut arrêter qu'au volant de son kart
local function auVolant(p: Participant): boolean
	if p.bot then
		return true
	end
	local j = p.joueur :: Player
	local humanoide = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
	if not humanoide or not humanoide.SeatPart then
		return false
	end
	for _, kart in ipairs(dossierKarts:GetChildren()) do
		if kart:GetAttribute("Proprietaire") == j.UserId and humanoide.SeatPart:IsDescendantOf(kart) then
			return true
		end
	end
	return false
end

---------------------------------------------------------------------
-- LES BOTS DE TEST (un personnage dans un kart, piloté par l'ordinateur)
---------------------------------------------------------------------
local NOMS_BOTS = { "Bot Max", "Bot Léa", "Bot Sam", "Bot Inès", "Bot Tom", "Bot Nina" }
local ANIM_ASSIS = "rbxassetid://2506281703"

-- Des points dans les allées du rez-de-chaussée (pour se balader / fuir)
local POINTS_FUITE = {}
for x = -190, 190, 40 do
	table.insert(POINTS_FUITE, Vector3.new(x, SOL + 3, -137))
	table.insert(POINTS_FUITE, Vector3.new(x, SOL + 3, 137))
	if math.abs(x) > 45 then
		table.insert(POINTS_FUITE, Vector3.new(x, SOL + 3, 0))
	end
end
for _, x in ipairs({ -173, -99, 99, 173 }) do
	for _, z in ipairs({ -90, -50, 50, 90 }) do
		table.insert(POINTS_FUITE, Vector3.new(x, SOL + 3, z))
	end
end
for _, z in ipairs({ -100, -60, 60 }) do
	table.insert(POINTS_FUITE, Vector3.new(0, SOL + 3, z))
end

local function souder(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local function creerBot(nom: string, role: string, cf: CFrame)
	local police = role == "Police"
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = Color3.fromRGB(230, 185, 140)
	description.TorsoColor = if police then Color3.fromRGB(28, 42, 92) else Color3.fromRGB(240, 130, 30)
	description.LeftArmColor = description.TorsoColor
	description.RightArmColor = description.TorsoColor
	description.LeftLegColor = Color3.fromRGB(30, 30, 36)
	description.RightLegColor = Color3.fromRGB(30, 30, 36)
	local ok, modele = pcall(function()
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	end)
	if not ok or not modele then
		return nil
	end
	modele.Name = nom
	local hum = modele:FindFirstChildOfClass("Humanoid") :: Humanoid
	local racine = modele:FindFirstChild("HumanoidRootPart") :: BasePart
	local animate = modele:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HipHeight = 0.7
	hum.WalkSpeed = if police then (P.VitesseBotPolice or 40) else (P.VitesseBotFugitif or 36)
	modele:PivotTo(cf + Vector3.new(0, 2.5, 0))

	-- Le kart sous le bot
	local base = racine.CFrame * CFrame.new(0, -(0.7 + racine.Size.Y / 2) + 0.45, 0.6)
	local function piece(n: string, taille: Vector3, decalage: CFrame, couleur: Color3, matiere: Enum.Material?, forme: Enum.PartType?)
		local p = Instance.new("Part")
		p.Name = n
		p.Size = taille
		p.CFrame = base * decalage
		p.Color = couleur
		p.Material = matiere or Enum.Material.SmoothPlastic
		p.Shape = forme or Enum.PartType.Block
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		souder(racine, p)
		p.Parent = modele
		return p
	end
	piece("Chassis", Vector3.new(4, 0.8, 6), CFrame.new(), if police then Color3.fromRGB(240, 242, 248) else Color3.fromRGB(255, 140, 30))
	for _, cote in ipairs({ -1, 1 }) do
		piece("Roue", Vector3.new(0.8, 1.6, 1.6), CFrame.new(cote * 2.2, 0.2, -2.3), Color3.fromRGB(20, 20, 20), nil, Enum.PartType.Cylinder)
		piece("Roue", Vector3.new(0.7, 1.3, 1.3), CFrame.new(cote * 2.1, 0.05, 2.4), Color3.fromRGB(20, 20, 20), nil, Enum.PartType.Cylinder)
	end
	if police then
		piece("BandeBleue", Vector3.new(4.05, 0.3, 5.6), CFrame.new(0, 0.1, 0), Color3.fromRGB(25, 60, 170))
		piece("MatGyrophare", Vector3.new(0.2, 1.8, 0.2), CFrame.new(0, 1.3, 2.7), Color3.fromRGB(40, 40, 45), Enum.Material.Metal)
		piece("Gyrophare", Vector3.new(2.2, 0.35, 0.6), CFrame.new(0, 2.25, 2.7), Color3.fromRGB(255, 40, 40), Enum.Material.Neon)
	end

	for _, p in ipairs(modele:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CollisionGroup = "Gardes" -- ne bloque pas les karts des joueurs
		end
	end

	-- Repère au-dessus du bot (le SEUL nom affiché : etiqueter ne rajoute rien par-dessus)
	local repere = Instance.new("BillboardGui")
	repere.Name = "RepereEquipe"
	repere.Size = UDim2.new(0, 120, 0, 22) -- (discret, comme les joueurs)
	repere.StudsOffset = Vector3.new(0, 3.6, 0)
	repere.AlwaysOnTop = false -- (pas à travers les murs)
	repere.MaxDistance = 160
	repere.Parent = racine
	local etiquette = Instance.new("TextLabel")
	etiquette.Size = UDim2.fromScale(1, 1)
	etiquette.BackgroundTransparency = 1
	etiquette.TextScaled = true
	etiquette.Font = Enum.Font.GothamBold
	etiquette.TextTransparency = 0.1
	etiquette.Text = (if police then "🤖🚓 " else "🤖🏃 ") .. nom
	etiquette.TextColor3 = if police then Color3.fromRGB(90, 150, 255) else Color3.fromRGB(255, 150, 40)
	local contour = Instance.new("UIStroke")
	contour.Thickness = 1.2
	contour.Transparency = 0.2
	contour.Parent = etiquette
	etiquette.Parent = repere

	modele.Parent = dossierBots
	pcall(function()
		racine:SetNetworkOwner(nil)
	end)
	-- Assis au volant
	local animateur = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animateur.Parent = hum
	local anim = Instance.new("Animation")
	anim.AnimationId = ANIM_ASSIS
	pcall(function()
		local piste = animateur:LoadAnimation(anim)
		piste.Looped = true
		piste:Play()
	end)
	return { modele = modele, hum = hum, racine = racine, chemin = nil, indexChemin = 1, prochainCalcul = 0, cible = nil }
end

local parametresVue = RaycastParams.new()
parametresVue.FilterType = Enum.RaycastFilterType.Exclude
parametresVue.RespectCanCollide = true

local function allerVers(bot, destination: Vector3)
	parametresVue.FilterDescendantsInstances = { dossierBots, dossierKarts }
	local depart = bot.racine.Position
	local direct = workspace:Raycast(depart, destination - depart, parametresVue)
	if direct == nil then
		bot.chemin = nil
		bot.hum:MoveTo(destination)
		return
	end
	if bot.chemin == nil or os.clock() > bot.prochainCalcul then
		bot.prochainCalcul = os.clock() + 0.8
		local chemin = PathfindingService:CreatePath({ AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 6 })
		local ok = pcall(function()
			chemin:ComputeAsync(depart, destination)
		end)
		if ok and chemin.Status == Enum.PathStatus.Success then
			local points = {}
			for _, w in ipairs(chemin:GetWaypoints()) do
				table.insert(points, w.Position)
			end
			bot.chemin = points
			bot.indexChemin = math.min(2, #points)
		else
			bot.chemin = nil
			bot.hum:MoveTo(destination)
			return
		end
	end
	local points = bot.chemin
	if points and points[bot.indexChemin] then
		local p = points[bot.indexChemin]
		if Vector3.new(p.X - depart.X, 0, p.Z - depart.Z).Magnitude < 6 and bot.indexChemin < #points then
			bot.indexChemin += 1
		end
		bot.hum:MoveTo(points[bot.indexChemin])
	end
end

-- Le cerveau d'un bot pendant la manche
local function piloterBot(p: Participant, participants: { Participant })
	local bot = p.bot
	if not bot then
		return
	end
	local pointFuite = POINTS_FUITE[math.random(1, #POINTS_FUITE)]
	while present(p) and not p.arrete and workspace:GetAttribute("MancheEnCours") do
		task.wait(0.15)
		local maPosition = bot.racine.Position
		-- Gyrophare qui clignote
		local gyro = bot.modele:FindFirstChild("Gyrophare") :: BasePart?
		if gyro then
			gyro.Color = if math.floor(os.clock() * 5) % 2 == 0 then Color3.fromRGB(255, 40, 40) else Color3.fromRGB(40, 90, 255)
		end
		-- Le participant adverse le plus proche
		local plusProche, distance = nil, math.huge
		for _, autre in ipairs(participants) do
			local protege = p.role == "Police" and autre.protegeJusqua ~= nil and os.clock() < autre.protegeJusqua
			if autre ~= p and autre.role ~= p.role and present(autre) and not autre.arrete and not autre.attente and not protege then
				local pos = positionDe(autre)
				if pos then
					local d = (pos - maPosition).Magnitude
					if d < distance then
						plusProche, distance = pos, d
					end
				end
			end
		end
		if p.role == "Police" then
			-- Il fonce sur le fugitif le plus proche
			if plusProche then
				allerVers(bot, plusProche)
			end
		else
			-- Le fugitif fuit le policier proche, sinon il se balade dans le mall
			if plusProche and distance < 70 then
				local fuite = maPosition + (maPosition - plusProche).Unit * 45
				fuite = Vector3.new(math.clamp(fuite.X, -190, 190), maPosition.Y, math.clamp(fuite.Z, -140, 140))
				-- on choisit le point des allées le plus proche de la direction de fuite
				local meilleur, meilleurScore = pointFuite, math.huge
				for _, pt in ipairs(POINTS_FUITE) do
					local score = (pt - fuite).Magnitude - (pt - plusProche).Magnitude * 0.5
					if score < meilleurScore then
						meilleur, meilleurScore = pt, score
					end
				end
				pointFuite = meilleur
			elseif (Vector3.new(pointFuite.X - maPosition.X, 0, pointFuite.Z - maPosition.Z)).Magnitude < 8 then
				pointFuite = POINTS_FUITE[math.random(1, #POINTS_FUITE)]
			end
			allerVers(bot, pointFuite)
		end
	end
end

---------------------------------------------------------------------
-- Outils de la manche
---------------------------------------------------------------------
local function apparitionGarage(): CFrame?
	local garage = carte:FindFirstChild("GarageVIP")
	local apparition = garage and garage:FindFirstChild("ApparitionGarage") :: BasePart?
	return apparition and (apparition.CFrame + Vector3.new(0, 4, 0)) or nil
end

local function fermerEntree(fermee: boolean)
	local barriere = carte:FindFirstChild("BarriereManche", true) :: BasePart?
	if barriere then
		barriere.CanCollide = fermee
		barriere.Transparency = if fermee then 0.35 else 1
		local etiquette = barriere:FindFirstChildWhichIsA("TextLabel", true)
		if etiquette then
			etiquette.TextTransparency = if fermee then 0 else 1
		end
	end
end

local function envoyerATous(info)
	Partie:FireAllClients(info)
end

-- La page d'attente : le joueur ne roule pas (le script PartieUI affiche la page)
local function mettreEnSalle(joueur: Player, enSalle: boolean)
	if (joueur:GetAttribute("EnSalle") == true) == enSalle then
		return
	end
	joueur:SetAttribute("EnSalle", enSalle)
	if enSalle then
		RetirerKart:Invoke(joueur)
	end
end

local function remettreAZero(joueur: Player)
	joueur:SetAttribute("Role", nil)
	local hum = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer -- (hors manche : le pseudo revient)
	end
	joueur:SetAttribute("Arrete", nil)
	joueur:SetAttribute("Vies", nil)
	joueur.Team = EQUIPE_VISITEURS
end

-- Où faire partir un bot (comme les joueurs : grille de départ ou passerelle)
local placeBot = 0
local function departBot(role: string): CFrame
	placeBot += 1
	local x = ({ -45, 45, -55, 55 })[(placeBot - 1) % 4 + 1]
	if role == "Police" then
		local pos = Vector3.new(x, SOL + 0.6, -135) -- au nord, face au sud
		return CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1))
	end
	local pos = Vector3.new(x, SOL + 0.6, 135) -- au sud, face au nord
	return CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1))
end

---------------------------------------------------------------------
-- ❤️ LES VIES, RÉAPPARAÎTRE ET ⚡ VENGEANCE
---------------------------------------------------------------------
local function participantDe(joueur: Player): Participant?
	for _, p in ipairs(participantsManche) do
		if p.joueur == joueur then
			return p
		end
	end
	return nil
end

-- Nom coloré au-dessus du kart (bleu = police, orange = fugitif) + rôle lisible par les clients (radar)
local function etiqueter(modele: Instance?, p: Participant)
	if not modele then
		return
	end
	modele:SetAttribute("Role", p.role)
	-- UN SEUL nom par pilote : pendant la manche, le nom Roblox au-dessus de la tête est
	-- caché (sinon : « 🚓 pseudo » sur le kart + le pseudo Roblox juste en dessous)
	local j = p.joueur
	local hum = j and j.Character and j.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local support = (modele :: Model).PrimaryPart or modele:FindFirstChild("HumanoidRootPart") or modele:FindFirstChildWhichIsA("BasePart")
	-- (les karts des joueurs et les bots ont déjà leur étiquette « RepereEquipe » : pas de doublon)
	if not support or modele:FindFirstChild("NomManche", true) or modele:FindFirstChild("RepereEquipe", true) then
		return
	end
	local panneau = Instance.new("BillboardGui")
	panneau.Name = "NomManche"
	panneau.Size = UDim2.fromOffset(120, 20)
	panneau.StudsOffset = Vector3.new(0, 4.5, 0)
	panneau.AlwaysOnTop = false -- (pas à travers les murs)
	panneau.MaxDistance = 160
	panneau.LightInfluence = 0
	panneau.Parent = support
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = if p.role == "Police" then Color3.fromRGB(40, 90, 230) else Color3.fromRGB(240, 130, 30)
	t.BackgroundTransparency = 0.45
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.Text = (if p.role == "Police" then "🚓 " else "🏃 ") .. p.nom
	t.Parent = panneau
	Instance.new("UICorner", t).CornerRadius = UDim.new(0, 8)
end

-- Effet « POUF » : celui qui perd une vie disparaît d'un coup dans un nuage d'étoiles
local function pouf(position: Vector3?)
	if not position then
		return
	end
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.Position = position
	p.Parent = workspace
	local nuage = Instance.new("ParticleEmitter")
	nuage.Color = ColorSequence.new(Color3.fromRGB(240, 240, 250))
	nuage.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 5) })
	nuage.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	nuage.Lifetime = NumberRange.new(0.5, 0.9)
	nuage.Speed = NumberRange.new(8, 16)
	nuage.SpreadAngle = Vector2.new(180, 180)
	nuage.Enabled = false
	nuage.Parent = p
	local etoiles = Instance.new("ParticleEmitter")
	etoiles.LightEmission = 1
	etoiles.Color = ColorSequence.new(Color3.fromRGB(255, 220, 80), Color3.fromRGB(255, 90, 90))
	etoiles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
	etoiles.Lifetime = NumberRange.new(0.4, 0.8)
	etoiles.Speed = NumberRange.new(15, 28)
	etoiles.SpreadAngle = Vector2.new(180, 180)
	etoiles.Enabled = false
	etoiles.Parent = p
	nuage:Emit(30)
	etoiles:Emit(40)
	game:GetService("Debris"):AddItem(p, 2)
end

-- 🛡️ Où réapparaître SANS tomber sur la police : parmi les points des allées, celui qui est
-- le plus loin de tous les policiers (jamais au même endroit à chaque fois, donc impossible
-- de « camper » le point de réapparition), et tourné dos au policier le plus proche.
local function pointSur(p: Participant): CFrame
	if p.role ~= "Fugitif" then
		return departBot(p.role :: string)
	end
	local flics = {}
	for _, autre in ipairs(participantsManche) do
		if autre.role == "Police" and present(autre) and not autre.arrete then
			local pos = positionDe(autre)
			if pos then
				table.insert(flics, pos)
			end
		end
	end
	local meilleurs = {}
	for _, pt in ipairs(POINTS_FUITE) do
		local loin = math.huge
		for _, f in ipairs(flics) do
			loin = math.min(loin, Vector3.new(pt.X - f.X, 0, pt.Z - f.Z).Magnitude)
		end
		table.insert(meilleurs, { pt = pt, loin = loin })
	end
	table.sort(meilleurs, function(a, b)
		return a.loin > b.loin
	end)
	-- (un des 3 meilleurs, au hasard : la police ne peut pas deviner où tu reviens)
	local choix = meilleurs[math.random(1, math.min(3, #meilleurs))]
	local pos = Vector3.new(choix.pt.X, SOL + 1, choix.pt.Z)
	local plusProche, dMin = nil, math.huge
	for _, f in ipairs(flics) do
		local d = (f - pos).Magnitude
		if d < dMin then
			plusProche, dMin = f, d
		end
	end
	local regard = if plusProche then Vector3.new(pos.X - plusProche.X, 0, pos.Z - plusProche.Z) else Vector3.new(0, 0, -1)
	if regard.Magnitude < 0.1 then
		regard = Vector3.new(0, 0, -1)
	end
	return CFrame.lookAt(pos, pos + regard.Unit)
end

-- Bulle de protection visible (les autres voient que tu ne peux pas être arrêté)
local function bulleProtection(modele: Instance?, duree: number)
	if not modele then
		return
	end
	local h = Instance.new("Highlight")
	h.Name = "Protection"
	h.FillColor = Color3.fromRGB(120, 220, 255)
	h.OutlineColor = Color3.fromRGB(255, 255, 255)
	h.FillTransparency = 0.55
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = modele
	task.spawn(function()
		local fin = os.clock() + duree
		while h.Parent and os.clock() < fin do
			-- elle clignote dans la dernière seconde et demie (« attention, ça se termine »)
			if fin - os.clock() < 1.5 then
				h.Enabled = not h.Enabled
				task.wait(0.12)
			else
				task.wait(0.2)
			end
		end
		h:Destroy()
	end)
end

-- Remettre un participant en jeu, à un endroit sûr, avec quelques secondes de protection
local function replacerEnJeu(p: Participant)
	local duree = P.ProtectionReapparition or 5
	p.protegeJusqua = os.clock() + duree
	local cf = pointSur(p)
	if p.joueur and p.joueur.Parent then
		local kart = PlacerKart:Invoke(p.joueur, false, nil, cf)
		etiqueter(kart, p)
		if p.role == "Fugitif" then
			bulleProtection(kart, duree)
		end
	elseif p.bot and p.bot.modele.Parent then
		p.bot.modele:PivotTo(cf)
		if p.role == "Fugitif" then
			bulleProtection(p.bot.modele, duree)
		end
	end
end

-- 🫣 LES CACHETTES : un fugitif dans une réserve (rideau à lanières) ne peut pas être arrêté…
-- mais seulement quelques secondes ! Ensuite l'alarme sonne : il est débusqué (visible de
-- tous à travers les murs) et ne peut plus se cacher pendant 30 s. Ressortir trop tôt = 10 s.
local DUREE_CACHETTE = P.DureeCachette or 8
local function modeleDe(p: Participant): Model?
	if p.bot then
		return p.bot.modele
	end
	local j = p.joueur
	for _, kart in ipairs(dossierKarts:GetChildren()) do
		if j and kart:IsA("Model") and kart:GetAttribute("Proprietaire") == j.UserId then
			return kart
		end
	end
	return nil
end
task.spawn(function()
	local dossierCachettes = carte:WaitForChild("Cachettes", 60)
	if not dossierCachettes then
		return
	end
	local zones: { BasePart } = {}
	for _, z in ipairs(dossierCachettes:GetChildren()) do
		if z:IsA("BasePart") then
			table.insert(zones, z)
		end
	end
	local function dansUneCachette(pos: Vector3): boolean
		for _, z in ipairs(zones) do
			local l = z.CFrame:PointToObjectSpace(pos)
			if math.abs(l.X) < z.Size.X / 2 and math.abs(l.Y) < z.Size.Y / 2 and math.abs(l.Z) < z.Size.Z / 2 then
				return true
			end
		end
		return false
	end
	local function sortir(p: Participant, bloque: number)
		p.cacheDepuis = nil
		p.cacheBloqueJusqua = os.clock() + bloque
		local m = modeleDe(p)
		if m then
			m:SetAttribute("Cache", nil)
		end
	end
	while true do
		task.wait(0.25)
		if workspace:GetAttribute("MancheEnCours") then
			local maintenant = os.clock()
			for _, p in ipairs(participantsManche) do
				if p.role == "Fugitif" and present(p) and not p.arrete and not p.attente then
					local pos = positionKart(p)
					local dedans = pos ~= nil and dansUneCachette(pos)
					if dedans and maintenant >= (p.cacheBloqueJusqua or 0) then
						if not p.cacheDepuis then
							p.cacheDepuis = maintenant
							local m = modeleDe(p)
							if m then
								m:SetAttribute("Cache", true) -- (le radar de la police ne le montre pas)
							end
							if p.joueur then
								Partie:FireClient(p.joueur, { type = "info", texte = ("🫣 Caché ! Personne ne peut t'arrêter… %d secondes maximum !"):format(DUREE_CACHETTE) })
							end
						end
						p.protegeJusqua = math.max(p.protegeJusqua or 0, maintenant + 0.4)
						if maintenant - p.cacheDepuis > DUREE_CACHETTE then
							-- 🚨 Débusqué !
							sortir(p, 30)
							p.protegeJusqua = maintenant
							envoyerATous({ type = "info", texte = ("🚨 %s a été débusqué de sa cachette !"):format(p.nom) })
							local m = modeleDe(p)
							if m then
								local h = Instance.new("Highlight")
								h.FillColor = Color3.fromRGB(255, 50, 50)
								h.FillTransparency = 0.3
								h.OutlineColor = Color3.new(1, 1, 1)
								h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
								h.Parent = m
								game:GetService("Debris"):AddItem(h, 5)
							end
						end
					elseif p.cacheDepuis then
						sortir(p, 10) -- (ressorti tout seul : pas de nouvelle cachette tout de suite)
					end
				elseif p.cacheDepuis then
					sortir(p, 10)
				end
			end
		end
	end
end)

-- Revenir en jeu après avoir perdu une vie
local function reapparaitre(p: Participant)
	if not p.attente or p.arrete or not workspace:GetAttribute("MancheEnCours") then
		return
	end
	p.attente = false
	replacerEnJeu(p)
	if p.joueur and p.joueur.Parent then
		Partie:FireClient(p.joueur, { type = "reapparu", vies = p.vies, protection = P.ProtectionReapparition or 5 })
	end
end

-- Arrêté : le kart reste FIGÉ sur place pendant la cinématique (la caméra du joueur filme
-- l'arrestation), puis il disparaît pendant le fondu au noir. Avant, le joueur était
-- téléporté au garage tout de suite : la cinématique filmait le garage.
local function sortirApresCinematique(j: Player)
	local kart: Model? = nil
	for _, k in ipairs(dossierKarts:GetChildren()) do
		if k:IsA("Model") and k:GetAttribute("Proprietaire") == j.UserId then
			kart = k
		end
	end
	if kart and kart.PrimaryPart then
		kart.PrimaryPart.Anchored = true
	end
	task.delay(3.7, function()
		-- (si le joueur a déjà reçu un nouveau kart entre-temps, on ne touche à rien)
		if not j.Parent or (kart and not kart.Parent) then
			return
		end
		RetirerKart:Invoke(j)
		local cf = apparitionGarage() -- (le personnage attend à l'abri ; sa caméra reste sur la scène)
		task.wait(0.1)
		if cf and j.Character then
			j.Character:PivotTo(cf)
		end
	end)
end

-- Perdre une vie (arrêté par la police, ou victime d'une VENGEANCE)
perdreVie = function(p: Participant, parQui: Participant)
	if p.arrete or p.attente then
		return
	end
	pouf(positionKart(p)) -- (il disparaît tout de suite, dans un nuage)
	p.vies = math.max((p.vies or 1) - 1, 0)
	p.tueur = parQui
	local j = p.joueur
	if j then
		j:SetAttribute("Vies", p.vies)
	end
	if p.vies <= 0 then
		-- Plus de vies : éliminé jusqu'à la fin de la manche
		p.arrete = true
		if j then
			j:SetAttribute("Arrete", true)
			sortirApresCinematique(j)
			Partie:FireClient(j, { type = "arrete", par = parQui.nom })
		elseif p.bot then
			p.bot.modele:Destroy()
		end
		envoyerATous({ type = "info", texte = ("💀 %s n'a plus de vies !"):format(p.nom) })
		return
	end
	-- Il reste des vies : le joueur choisit (réapparaître gratuitement, ou VENGEANCE)
	p.attente = true
	if j then
		sortirApresCinematique(j)
		Partie:FireClient(j, {
			type = "perdu", par = parQui.nom, vies = p.vies, delai = P.DelaiChoix or 12,
			prix = P.PrixVengeance or "R$ 25", produit = P.ProduitVengeance or 0,
		})
		task.delay(P.DelaiChoix or 12, function()
			reapparaitre(p) -- (pas de choix à temps : on revient tout seul)
		end)
	else
		-- Un bot disparaît tout de suite (mis à l'écart, loin de la police) et repart au bout de 3 secondes
		if p.bot and p.bot.modele.Parent then
			p.bot.modele:PivotTo(pointSur(p))
		end
		task.delay(3, function()
			reapparaitre(p)
		end)
	end
end

-- ⚡ VENGEANCE : celui qui t'a fait perdre une vie en perd une à son tour, et tu reviens en jeu
local function vengeance(joueur: Player): boolean
	local p = participantDe(joueur)
	if not p or not p.attente or p.arrete then
		return false
	end
	local cible = p.tueur
	if cible and present(cible) and not cible.arrete and not cible.attente then
		envoyerATous({ type = "vengeance", par = p.nom, cible = cible.nom })
		perdreVie(cible, p)
	end
	reapparaitre(p)
	return true
end

-- Appelé par MallDriftServer quand l'achat Robux « Vengeance » est confirmé
local AppliquerVengeance = Instance.new("BindableFunction")
AppliquerVengeance.Name = "AppliquerVengeance"
AppliquerVengeance.OnInvoke = vengeance
AppliquerVengeance.Parent = ServerStorage

---------------------------------------------------------------------
-- Une manche
---------------------------------------------------------------------
-- 🚔 UNE ARRESTATION : vérifie tout, puis le fugitif perd une vie.
--   tolerance = marge en plus (contact signalé par le policier : son écran est en avance
--   sur le serveur de quelques dixièmes de seconde, surtout à pleine vitesse)
local function tenterArrestation(flic: Participant, fugitif: Participant, tolerance: number): boolean
	if flic.role ~= "Police" or fugitif.role ~= "Fugitif" then
		return false
	end
	if not present(flic) or flic.arrete or flic.attente or not auVolant(flic) then
		return false
	end
	if not present(fugitif) or fugitif.arrete or fugitif.attente or not auVolant(fugitif) then
		return false
	end
	if fugitif.protegeJusqua and os.clock() < fugitif.protegeJusqua then
		return false
	end
	if not workspace:GetAttribute("MancheEnCours") then
		return false
	end
	local posFlic, posFugitif = positionKart(flic), positionKart(fugitif)
	if not posFlic or not posFugitif then
		return false
	end
	if distanceAPlat(posFugitif, posFlic) >= DISTANCE_ARRESTATION + tolerance or math.abs(posFugitif.Y - posFlic.Y) >= 3.5 + tolerance * 0.2 then
		return false
	end
	if not rienEntre(posFlic, posFugitif) then
		return false
	end
	if flic.joueur then
		AjouterXP:Fire(flic.joueur, P.XPArrestation or 100)
	end
	envoyerATous({
		type = "arrestation", policier = flic.nom, fugitif = fugitif.nom,
		policierId = flic.joueur and flic.joueur.UserId or nil, xp = P.XPArrestation or 100,
	})
	perdreVie(fugitif, flic)
	return true
end

local function jouerManche(participants: { Participant })
	-- 1) Tirage au sort
	for i = #participants, 2, -1 do
		local j = math.random(1, i)
		participants[i], participants[j] = participants[j], participants[i]
	end
	participantsManche = participants
	local nombrePolice = math.max(1, math.floor(#participants / 2))
	-- 👥 AMIS DANS LA MÊME ÉQUIPE : les joueurs amis sur Roblox sont regroupés, puis chaque
	-- groupe va dans l'équipe où il tient en entier (sinon on complète au mieux)
	local roleChoisi: { [Participant]: string } = {}
	local amisDe: { [Participant]: { Participant } } = {}
	do
		local parent: { [Participant]: Participant } = {}
		local function racine(p: Participant): Participant
			while parent[p] and parent[p] ~= p do
				p = parent[p]
			end
			return p
		end
		for _, p in ipairs(participants) do
			parent[p] = p
		end
		for i, a in ipairs(participants) do
			for k = i + 1, #participants do
				local b = participants[k]
				if a.joueur and b.joueur then
					local ok, amis = pcall(function()
						return (a.joueur :: Player):IsFriendsWith((b.joueur :: Player).UserId)
					end)
					if ok and amis then
						parent[racine(a)] = racine(b)
						amisDe[a] = amisDe[a] or {}
						amisDe[b] = amisDe[b] or {}
						table.insert(amisDe[a], b)
						table.insert(amisDe[b], a)
					end
				end
			end
		end
		local groupes: { [Participant]: { Participant } } = {}
		local ordre: { { Participant } } = {}
		for _, p in ipairs(participants) do
			local r = racine(p)
			if not groupes[r] then
				groupes[r] = {}
				table.insert(ordre, groupes[r])
			end
			table.insert(groupes[r], p)
		end
		table.sort(ordre, function(x, y)
			return #x > #y
		end)
		local places = { Police = nombrePolice, Fugitif = #participants - nombrePolice }
		for _, groupe in ipairs(ordre) do
			local equipe: string? = nil
			for _, nom in ipairs(if math.random() < 0.5 then { "Police", "Fugitif" } else { "Fugitif", "Police" }) do
				if places[nom] >= #groupe and (not equipe or places[nom] > places[equipe :: string]) then
					equipe = nom
				end
			end
			for _, p in ipairs(groupe) do
				local nom = equipe
				if not nom or places[nom] <= 0 then
					nom = if places.Police >= places.Fugitif then "Police" else "Fugitif"
				end
				roleChoisi[p] = nom
				places[nom] -= 1
			end
		end
	end
	local police, fugitifs = {}, {}
	for i, p in ipairs(participants) do
		p.role = roleChoisi[p] or (if i <= nombrePolice then "Police" else "Fugitif")
		p.arrete = false
		p.vies = P.Vies or 3
		p.attente = false
		p.tueur = nil
		p.protegeJusqua = nil
		table.insert(if p.role == "Police" then police else fugitifs, p)
		if p.joueur then
			p.joueur:SetAttribute("Role", p.role)
			p.joueur:SetAttribute("Arrete", nil)
			p.joueur:SetAttribute("Vies", p.vies)
			p.joueur.Team = if p.role == "Police" then EQUIPE_POLICE else EQUIPE_FUGITIFS
		end
	end
	scoresDrift = {}
	for _, p in ipairs(participants) do
		if p.joueur then
			scoresDrift[p.joueur] = { total = 0, meilleur = 0 }
			Partie:FireClient(p.joueur, { type = "tirage", equipe = p.role, nbPolice = #police, nbFugitifs = #fugitifs })
			-- (message : tes amis sont avec toi)
			local noms = {}
			for _, ami in ipairs(amisDe[p] or {}) do
				if ami.role == p.role then
					table.insert(noms, ami.nom)
				end
			end
			if #noms > 0 then
				local joueurAmi = p.joueur
				task.delay(4.5, function()
					Partie:FireClient(joueurAmi, { type = "info", texte = ("👥 Tu es dans la même équipe que %s"):format(table.concat(noms, ", ")) })
				end)
			end
		end
	end
	task.wait(4) -- le temps de l'animation du tirage

	-- 2) Départ : l'entrée se ferme ; fugitifs au sud, police au nord.
	--    Tout le monde a les feux en même temps (~7 s : survol + 3, 2, 1, PARTEZ),
	--    mais la police reste bloquée AVANCE secondes de plus.
	workspace:SetAttribute("MancheEnCours", true)
	fermerEntree(true)
	local DUREE_DEPART = 7.5
	local debloquePolice = workspace:GetServerTimeNow() + DUREE_DEPART + AVANCE
	local function lancer(p: Participant)
		if p.joueur and p.joueur.Parent then
			mettreEnSalle(p.joueur, false)
			RetirerKart:Invoke(p.joueur)
			local kart = PlacerKart:Invoke(p.joueur, true)
			etiqueter(kart, p)
			if kart and p.role == "Police" then
				kart:SetAttribute("BloqueJusqua", debloquePolice)
			end
		elseif not p.joueur then
			p.bot = creerBot(p.nom, p.role :: string, departBot(p.role :: string))
			if p.bot then
				etiqueter(p.bot.modele, p)
				task.delay(if p.role == "Police" then DUREE_DEPART + AVANCE else DUREE_DEPART, function()
					piloterBot(p, participants)
				end)
			end
		end
	end
	for _, p in ipairs(participants) do
		lancer(p)
	end
	task.delay(DUREE_DEPART, function()
		envoyerATous({ type = "info", texte = ("🏃 Les fugitifs ont %d secondes d'avance !"):format(AVANCE) })
	end)
	task.delay(DUREE_DEPART + AVANCE, function()
		envoyerATous({ type = "info", texte = "🚓 La police est lancée !" })
	end)

	-- 3) La manche
	local fin = os.clock() + DUREE + DUREE_DEPART
	local gagnant = nil
	local prochainEnvoi = 0
	local prochainRadar = os.clock() + DUREE_DEPART + AVANCE + 20
	while not gagnant do
		task.wait(0.05)
		local maintenant = os.clock()

		-- Arrestations vues par le serveur (les bots, et en secours pour les joueurs :
		-- les contacts des joueurs policiers arrivent aussi tout de suite par « contact »)
		for _, flic in ipairs(police) do
			for _, fugitif in ipairs(fugitifs) do
				tenterArrestation(flic, fugitif, 0)
			end
		end

		-- 📡 RADAR : toutes les 20 s, la police voit les fugitifs à travers les murs (3 s)
		if os.clock() >= prochainRadar then
			prochainRadar = os.clock() + 20
			envoyerATous({ type = "radar", duree = 3 })
		end

		local restants, policeEnJeu = 0, 0
		for _, f in ipairs(fugitifs) do
			if present(f) and not f.arrete then
				restants += 1
			end
		end
		for _, f in ipairs(police) do
			if present(f) and not f.arrete then
				policeEnJeu += 1
			end
		end

		if restants == 0 then
			gagnant = "Police"
		elseif policeEnJeu == 0 or maintenant >= fin then
			gagnant = "Fugitifs"
		elseif maintenant >= prochainEnvoi then
			prochainEnvoi = maintenant + 1
			envoyerATous({ type = "etat", etat = "manche", temps = math.max(0, math.ceil(fin - maintenant)), restants = restants, total = #fugitifs })
		end
	end

	-- 4) Fin de la manche : résultats et XP
	participantsManche = {}
	local classement = classementDrifts()
	local roi = classement[1]
	if roi and roi.total > 0 then
		AjouterXP:Fire(roi.joueur, P.XPRoiDuDrift or 150)
	end
	local classementEnvoye = {}
	for i, ligne in ipairs(classement) do
		classementEnvoye[i] = { nom = ligne.nom, total = ligne.total, meilleur = ligne.meilleur }
	end
	envoyerATous({ type = "fin", gagnant = gagnant, xp = P.XPVictoire or 300, classement = classementEnvoye, roi = if roi and roi.total > 0 then roi.nom else nil })
	-- 🏆 LE PODIUM D'ÉQUIPE (2,5 s après la fin) : les gagnants sur la plaque dorée, les perdants en bas,
	-- puis les STATS de la partie, puis le menu (script PodiumServer)
	do
		local lancer = ServerStorage:FindFirstChild("LancerPodium") :: BindableEvent?
		if lancer then
			local roleGagnant = if gagnant == "Police" then "Police" else "Fugitif"
			local gagnants, perdants, spectateurs = {}, {}, {}
			for _, p in ipairs(participants) do
				local e = {
					joueur = p.joueur, nom = p.nom,
					ligne2 = if p.role == roleGagnant then "🏆 VICTOIRE" elseif p.role == "Police" then "🚓 Police" else "🏃 Fugitif",
					couleur = if p.role == "Police" then Color3.fromRGB(26, 58, 138) else Color3.fromRGB(255, 122, 26),
				}
				if p.joueur and not p.joueur.Parent then
					continue
				end
				table.insert(if p.role == roleGagnant then gagnants else perdants, e)
				if p.joueur then
					table.insert(spectateurs, p.joueur)
				end
			end
			local lignes = {}
			for i, ligne in ipairs(classement) do
				table.insert(lignes, {
					texte = ("%d. %s — %d pts (meilleur drift %d)"):format(i, ligne.nom, math.floor(ligne.total), math.floor(ligne.meilleur)),
					id = ligne.joueur and ligne.joueur.UserId or nil,
				})
			end
			local police = gagnant == "Police"
			task.delay(2.5, function()
				lancer:Fire({
					type = "equipe",
					titre = if police then "VICTOIRE DE LA POLICE" else "VICTOIRE DES FUGITIFS", -- (sans emoji devant : TextScaled coupait le début)
					sous = if roi and roi.total > 0 then ("Roi du drift : %s (%d pts)"):format(roi.nom, math.floor(roi.total)) else "",
					banniere = if police then "🚓 LA POLICE GAGNE !" else "🏃 LES FUGITIFS GAGNENT !",
					ecran = "🚓 VS 🏃",
					gagnants = gagnants, perdants = perdants, spectateurs = spectateurs,
					stats = {
						titre = "📊 CLASSEMENT DES DRIFTS",
						lignes = lignes,
						pied = ("+%d XP de participation · +%d XP pour les gagnants"):format(P.XPParticipation or 50, P.XPVictoire or 300),
					},
				})
			end)
		end
	end
	local progresMission = ServerStorage:FindFirstChild("ProgresMission") :: BindableEvent? -- (🎯 missions du jour)
	for _, p in ipairs(participants) do
		if p.joueur and p.joueur.Parent then
			AjouterXP:Fire(p.joueur, P.XPParticipation or 50)
			if progresMission and not p.bot then
				progresMission:Fire(p.joueur, "partie", 1)
			end
			if p.role == (if gagnant == "Police" then "Police" else "Fugitif") then
				AjouterXP:Fire(p.joueur, P.XPVictoire or 300)
			end
		end
	end
	task.wait(6)

	-- 5) Retour au garage (ou au lobby, dans la place Police contre Fugitifs)
	if TYPE == "PoliceFugitifs" then
		local tous = {}
		for _, p in ipairs(participants) do
			if p.joueur and p.joueur.Parent then
				table.insert(tous, p.joueur)
			end
		end
		retourAuLobby(tous)
	end
	workspace:SetAttribute("MancheEnCours", false)
	fermerEntree(false)
	dossierBots:ClearAllChildren()
	for _, p in ipairs(participants) do
		if p.joueur and p.joueur.Parent then
			local j = p.joueur
			RetirerKart:Invoke(j)
			remettreAZero(j)
			j:SetAttribute("EnSalle", nil)
			j:SetAttribute("Pret", false) -- pour rejouer, on reclique sur « LANCER UNE PARTIE »
			task.spawn(function()
				j:LoadCharacter() -- réapparition au garage
			end)
		end
	end
end

---------------------------------------------------------------------
-- La boucle de la partie : attente → intermission → manche → ...
---------------------------------------------------------------------
Players.PlayerAdded:Connect(function(joueur)
	joueur.Team = EQUIPE_VISITEURS
end)
for _, joueur in ipairs(Players:GetPlayers()) do
	joueur.Team = EQUIPE_VISITEURS
end
workspace:SetAttribute("MancheEnCours", false)

-- Le bouton « LANCER UNE PARTIE » (côté joueur) : on devient « prêt » ou non
---------------------------------------------------------------------
-- DRIFT BATTLE (solo, instantané) : on clique dans le menu → petit titre
-- de 2 secondes → 3, 2, 1 → 1 minute pour faire le plus de points de drift.
-- Pas de police. À la fin : score, record, XP, et on continue en entraînement.
---------------------------------------------------------------------
local DUREE_BATTLE = P.DureeBattle or 60
local scoresBattle: { [Player]: Score } = {}

---------------------------------------------------------------------
-- LE CLASSEMENT MONDIAL DU DRIFT BATTLE (tous les joueurs qui ont joué au jeu)
-- Meilleur score de chaque joueur, enregistré par Roblox (OrderedDataStore).
-- Dans Studio sans accès aux services API : classement local de secours.
---------------------------------------------------------------------
local DataStoreService = game:GetService("DataStoreService")
local okDS, tableauRecords = pcall(function()
	return DataStoreService:GetOrderedDataStore("DriftBattle_Records_v1")
end)
if not okDS then
	tableauRecords = nil
end
local recordsLocaux: { [number]: number } = {} -- secours : userId → meilleur score
local cacheNoms: { [number]: string } = {}

local function nomDe(userId: number): string
	if cacheNoms[userId] then
		return cacheNoms[userId]
	end
	local present = Players:GetPlayerByUserId(userId)
	local nom = present and present.DisplayName or nil
	if not nom then
		local ok, resultat = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		nom = if ok and resultat then resultat else ("Joueur " .. userId)
	end
	cacheNoms[userId] = nom
	return nom
end

-- Enregistre le score s'il bat le record du joueur ; renvoie le record
local function enregistrerRecord(joueur: Player, score: number): number
	local id = joueur.UserId
	recordsLocaux[id] = math.max(recordsLocaux[id] or 0, score)
	local record = recordsLocaux[id]
	if tableauRecords then
		local ok, valeur = pcall(function()
			return tableauRecords:UpdateAsync(tostring(id), function(ancien)
				if ancien == nil or score > ancien then
					return score
				end
				return nil -- (on garde l'ancien record)
			end)
		end)
		if ok and type(valeur) == "number" then
			record = math.max(record, valeur)
		elseif ok then
			local ok2, actuel = pcall(function()
				return tableauRecords:GetAsync(tostring(id))
			end)
			if ok2 and type(actuel) == "number" then
				record = math.max(record, actuel)
			end
		end
	end
	return record
end

type Ligne = { rang: number, nom: string, score: number, moi: boolean? }

-- Le top 3 + ta place avec les 2 joueurs juste devant et les 2 juste derrière
local function classementAutour(joueur: Player, record: number): ({ Ligne }, { Ligne }, number)
	local top, autour = {}, {}
	local rang = 1
	if tableauRecords then
		local ok = pcall(function()
			-- Top 3
			local pages = tableauRecords:GetSortedAsync(false, 3)
			for i, entree in ipairs(pages:GetCurrentPage()) do
				table.insert(top, { rang = i, nom = nomDe(tonumber(entree.key) or 0), score = entree.value })
			end
			-- Ta place : on compte les joueurs qui ont un meilleur score que toi
			local plusHauts = {}
			local nombreDevant = 0
			local pagesHaut = tableauRecords:GetSortedAsync(true, 100, record + 1)
			for _ = 1, 50 do -- (jusqu'à 5 000 joueurs devant toi)
				local page = pagesHaut:GetCurrentPage()
				for _, entree in ipairs(page) do
					nombreDevant += 1
					if #plusHauts < 2 then
						table.insert(plusHauts, entree) -- les plus proches juste au-dessus
					end
				end
				if pagesHaut.IsFinished then
					break
				end
				pagesHaut:AdvanceToNextPageAsync()
			end
			rang = nombreDevant + 1
			for i = #plusHauts, 1, -1 do
				local entree = plusHauts[i]
				table.insert(autour, { rang = rang - i, nom = nomDe(tonumber(entree.key) or 0), score = entree.value })
			end
			table.insert(autour, { rang = rang, nom = joueur.DisplayName, score = record, moi = true })
			if record > 0 then
				local pagesBas = tableauRecords:GetSortedAsync(false, 2, nil, record - 1)
				for i, entree in ipairs(pagesBas:GetCurrentPage()) do
					table.insert(autour, { rang = rang + i, nom = nomDe(tonumber(entree.key) or 0), score = entree.value })
				end
			end
		end)
		if ok then
			return top, autour, rang
		end
		top, autour, rang = {}, {}, 1
	end
	-- Classement local de secours
	local liste = {}
	for id, score in pairs(recordsLocaux) do
		table.insert(liste, { id = id, score = score })
	end
	table.sort(liste, function(a, b)
		return a.score > b.score
	end)
	for i, ligne in ipairs(liste) do
		if ligne.id == joueur.UserId then
			rang = i
		end
	end
	for i, ligne in ipairs(liste) do
		local l = { rang = i, nom = nomDe(ligne.id), score = ligne.score, moi = ligne.id == joueur.UserId }
		if i <= 3 then
			table.insert(top, l)
		end
		if math.abs(i - rang) <= 2 then
			table.insert(autour, l)
		end
	end
	return top, autour, rang
end

-- À l'arrivée : on récupère le record du joueur
Players.PlayerAdded:Connect(function(joueur: Player)
	if not tableauRecords then
		return
	end
	local ok, valeur = pcall(function()
		return tableauRecords:GetAsync(tostring(joueur.UserId))
	end)
	if ok and type(valeur) == "number" then
		recordsLocaux[joueur.UserId] = valeur
		joueur:SetAttribute("RecordBattle", valeur)
	end
end)

local function lancerBattle(joueur: Player)
	if joueur:GetAttribute("Role") ~= nil or joueur:GetAttribute("EnSalle") then
		return
	end
	joueur:SetAttribute("Pret", false)
	joueur:SetAttribute("Role", "Battle")
	joueur.Team = EQUIPE_BATTLE
	scoresBattle[joueur] = { total = 0, meilleur = 0 }
	-- Directement sur la ligne de départ (pas de passage par le garage) :
	-- le titre « DRIFT BATTLE » s'affiche pendant le 3, 2, 1
	RetirerKart:Invoke(joueur)
	PlacerKart:Invoke(joueur, true, true) -- départ court : juste 3, 2, 1
	Partie:FireClient(joueur, { type = "battle", duree = DUREE_BATTLE })
	local fin = os.clock() + DUREE_BATTLE + 3.5 -- (titre + 3, 2, 1)
	while os.clock() < fin and joueur.Parent and joueur:GetAttribute("Role") == "Battle" do
		task.wait(0.5)
		local sc = scoresBattle[joueur]
		Partie:FireClient(joueur, {
			type = "etat", etat = "battle",
			temps = math.max(0, math.ceil(fin - os.clock())),
			monScore = sc and sc.total or 0,
			record = joueur:GetAttribute("RecordBattle") or 0,
		})
	end
	local sc = scoresBattle[joueur]
	scoresBattle[joueur] = nil
	if not joueur.Parent or not sc then
		return
	end
	local ancienRecord = joueur:GetAttribute("RecordBattle") or 0
	local nouveauRecord = sc.total > ancienRecord
	AjouterXP:Fire(joueur, (P.XPParticipation or 50) + math.floor(sc.total / 20))
	local progresMission = ServerStorage:FindFirstChild("ProgresMission") :: BindableEvent? -- (🎯 missions du jour)
	if progresMission then
		progresMission:Fire(joueur, "battle", 1)
	end
	-- (la carte du score part AVANT de retirer le kart : sinon « CONDUIRE (F) » clignotait un instant)
	Partie:FireClient(joueur, { type = "finBattle", total = sc.total, meilleur = sc.meilleur, record = math.max(ancienRecord, sc.total), nouveauRecord = nouveauRecord })
	-- Fin du défi : retour au garage, puis le menu s'ouvre (côté joueur)
	joueur:SetAttribute("Role", nil)
	joueur.Team = EQUIPE_VISITEURS
	RetirerKart:Invoke(joueur)
	local cf = apparitionGarage()
	task.delay(0.2, function()
		if cf and joueur.Character then
			joueur.Character:PivotTo(cf)
		end
	end)
	-- Le classement mondial (enregistrement + ta place)
	local record = enregistrerRecord(joueur, sc.total)
	-- Classement de la semaine (ModesServer)
	local semaine = ServerStorage:FindFirstChild("ScoreBattleSemaine") :: BindableEvent?
	if semaine then
		semaine:Fire(joueur, sc.total)
	end
	joueur:SetAttribute("RecordBattle", record)
	local top, autour, rang = classementAutour(joueur, record)
	Partie:FireClient(joueur, { type = "classementMondial", top = top, autour = autour, rang = rang, record = record })
	if TYPE == "DriftBattle" then
		task.delay(9, function() -- (le temps de voir son score et le classement)
			if joueur.Parent then
				retourAuLobby({ joueur })
			end
		end)
	end
end

DriftEnregistre.Event:Connect(function(joueur: Player, points: number)
	local sc = scoresBattle[joueur]
	if sc and joueur:GetAttribute("Role") == "Battle" then
		sc.total += points
		if points > sc.meilleur then
			sc.meilleur = points
		end
	end
end)

---------------------------------------------------------------------
-- La file d'attente (choisie dans le menu) : « Pret » = Police contre Fugitifs
-- (le Drift Battle, lui, se lance tout de suite, en solo)
---------------------------------------------------------------------
-- Contacts signalés par un policier (ce qu'il voit sur son écran, sans retard réseau)
local derniersContacts: { [Player]: number } = {}
local derniersReplacements: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(j)
	derniersContacts[j] = nil
	derniersReplacements[j] = nil
end)
Partie.OnServerEvent:Connect(function(joueur: Player, info)
	if type(info) ~= "table" or info.type ~= "contact" then
		return
	end
	local maintenant = os.clock()
	if maintenant - (derniersContacts[joueur] or 0) < 0.12 then
		return -- (anti-spam)
	end
	derniersContacts[joueur] = maintenant
	local flic = participantDe(joueur)
	if not flic or flic.role ~= "Police" then
		return
	end
	for _, fugitif in ipairs(participantsManche) do
		local bon = (type(info.cibleId) == "number" and fugitif.joueur ~= nil and fugitif.joueur.UserId == info.cibleId)
			or (type(info.cibleBot) == "string" and fugitif.bot ~= nil and fugitif.bot.modele.Name == info.cibleBot)
		if bon then
			-- (marge de 7 studs : le retard réseau à pleine vitesse ; au-delà, c'est refusé)
			tenterArrestation(flic, fugitif, 7)
			return
		end
	end
end)

Partie.OnServerEvent:Connect(function(joueur: Player, info)
	-- Pendant la manche : le choix après avoir perdu une vie
	if type(info) == "table" and info.type == "reapparaitre" then
		local p = participantDe(joueur)
		if p then
			reapparaitre(p)
		end
		return
	elseif type(info) == "table" and info.type == "replacer" then
		-- Bouton « Réinitialiser » de Roblox pendant la manche : on remet le kart en jeu
		-- (coincé, retourné…) SANS mourir. Pas pour échapper à la police : refusé si elle est tout près.
		local p = participantDe(joueur)
		if not p or p.attente or p.arrete or not workspace:GetAttribute("MancheEnCours") then
			return
		end
		local maintenant = os.clock()
		if maintenant - (derniersReplacements[joueur] or 0) < 15 then
			Partie:FireClient(joueur, { type = "info", texte = "⏳ Attends un peu avant de réapparaître encore." })
			return
		end
		if p.role == "Fugitif" then
			local moi = positionDe(p)
			for _, autre in ipairs(participantsManche) do
				local pos = autre.role == "Police" and present(autre) and not autre.arrete and positionDe(autre)
				if moi and pos and (pos - moi).Magnitude < 35 then
					Partie:FireClient(joueur, { type = "info", texte = "🚓 Impossible : la police est trop près !" })
					return
				end
			end
		end
		derniersReplacements[joueur] = maintenant
		replacerEnJeu(p)
		return
	elseif type(info) == "table" and info.type == "vengeance" then
		-- (dans le vrai jeu, ça passe par l'achat Robux ; ici seulement le test gratuit dans Studio)
		if game:GetService("RunService"):IsStudio() and (P.ProduitVengeance or 0) == 0 then
			vengeance(joueur)
		end
		return
	end
	if type(info) ~= "table" or joueur:GetAttribute("Role") ~= nil then
		return -- (pendant sa manche, le joueur ne peut rien changer)
	end
	if info.type == "pret" then
		local avant = joueur:GetAttribute("Pret") == true
		joueur:SetAttribute("Pret", info.valeur == true)
		-- 👥 On prévient ses AMIS présents sur le serveur (pas déjà en file ni en manche)
		if info.valeur == true and not avant then
			task.spawn(function()
				local alerte = remotes:FindFirstChild("Alerte") :: RemoteEvent?
				for _, autre in ipairs(Players:GetPlayers()) do
					if autre ~= joueur and not autre:GetAttribute("Pret") and autre:GetAttribute("Role") == nil then
						local ok, amis = pcall(function()
							return autre:IsFriendsWith(joueur.UserId)
						end)
						if ok and amis and alerte then
							alerte:FireClient(autre, { etat = "message", texte = ("👥 %s cherche une partie EN LIGNE : rejoins-le !"):format(joueur.DisplayName) })
						end
					end
				end
			end)
		end
	elseif info.type == "battle" then
		task.spawn(lancerBattle, joueur)
	elseif info.type == "garage" then
		-- Bouton « GARAGE VIP » du menu : retour au garage
		RetirerKart:Invoke(joueur)
		local garage = carte:FindFirstChild("GarageVIP")
		local apparition = garage and garage:FindFirstChild("ApparitionGarage") :: BasePart?
		task.delay(0.2, function()
			if apparition and joueur.Character then
				joueur.Character:PivotTo(apparition.CFrame + Vector3.new(0, 4, 0))
			end
		end)
	end
end)

local function joueursPrets(attribut: string): { Player }
	local liste = {}
	for _, j in ipairs(Players:GetPlayers()) do
		if j:GetAttribute(attribut) and j.Character then
			table.insert(liste, j)
		end
	end
	return liste
end

-- Combien de bots faut-il pour compléter une partie Police contre Fugitifs ?
local function botsNecessaires(): number
	local n = #joueursPrets("Pret")
	if n == 0 or n >= JOUEURS_MIN then
		return 0
	end
	return math.min(BOTS_TEST, JOUEURS_MIN - n)
end

-- Peut-on lancer une partie Police contre Fugitifs ?
local function modeDisponible(): string?
	local n = #joueursPrets("Pret")
	if n > 0 and n + botsNecessaires() >= JOUEURS_MIN then
		return "police"
	end
	return nil
end

---------------------------------------------------------------------
-- La boucle : attente → page d'attente → manche (police ou battle) → ...
---------------------------------------------------------------------
-- 🔁 Mort / réinitialisé PENDANT une manche : on revient en jeu tout seul, à un endroit sûr
-- (sinon : coincé au garage, sans kart, jusqu'à la fin de la manche)
local function surveillerPerso(joueur: Player)
	joueur.Team = EQUIPE_VISITEURS
	joueur.CharacterAdded:Connect(function()
		task.wait(1)
		local p = participantDe(joueur)
		if p and joueur.Parent and workspace:GetAttribute("MancheEnCours") and not p.arrete and not p.attente then
			replacerEnJeu(p)
		end
	end)
end
Players.PlayerAdded:Connect(surveillerPerso)
for _, joueur in ipairs(Players:GetPlayers()) do
	surveillerPerso(joueur)
end
workspace:SetAttribute("MancheEnCours", false)

-- Place Drift Battle : le défi démarre dès qu'on arrive
if TYPE == "DriftBattle" then
	local function arrivee(joueur: Player)
		task.spawn(function()
			local debut = os.clock()
			while not joueur.Character and os.clock() - debut < 15 do
				task.wait(0.3)
			end
			task.wait(2.5) -- le temps que le profil du joueur soit chargé
			if joueur.Parent then
				lancerBattle(joueur)
			end
		end)
	end
	Players.PlayerAdded:Connect(arrivee)
	for _, j in ipairs(Players:GetPlayers()) do
		arrivee(j)
	end
end

-- Place Police contre Fugitifs : tous les arrivants jouent, on attend le groupe
local attendus = 1
local premiereArrivee: number? = nil
if TYPE == "PoliceFugitifs" then
	local function arrivee(joueur: Player)
		joueur:SetAttribute("Pret", true)
		premiereArrivee = premiereArrivee or os.clock()
		local donnees = joueur:GetJoinData().TeleportData
		if type(donnees) == "table" and type(donnees.attendus) == "number" then
			attendus = math.max(attendus, donnees.attendus)
		end
	end
	Players.PlayerAdded:Connect(arrivee)
	for _, j in ipairs(Players:GetPlayers()) do
		arrivee(j)
	end
end

-- Les manches ne tournent que dans la place « tout en un » et la place Police contre Fugitifs
if TYPE ~= "ToutEnUn" and TYPE ~= "PoliceFugitifs" then
	print(("[Golden Mall] Place « %s » : pas de manches ici."):format(TYPE))
	return
end

task.spawn(function()
	-- Place Police contre Fugitifs : on attend que tout le groupe soit arrivé (15 s max)
	if TYPE == "PoliceFugitifs" then
		while not premiereArrivee do
			task.wait(0.5)
		end
		while #Players:GetPlayers() < attendus and os.clock() - (premiereArrivee :: number) < 15 do
			task.wait(0.5)
		end
	end
	while true do
		-- Attente : chacun est libre (entraînement, garage...)
		while not modeDisponible() do
			for _, j in ipairs(Players:GetPlayers()) do
				mettreEnSalle(j, false)
			end
			envoyerATous({ type = "etat", etat = "attente", joueurs = #joueursPrets("Pret"), min = JOUEURS_MIN })
			task.wait(1)
		end
		local mode = modeDisponible()
		local attribut = "Pret"

		-- Page d'attente : seuls les joueurs de la file vont dessus
		local annule = false
		for t = INTERMISSION, 1, -1 do
			if modeDisponible() ~= mode then
				annule = true
				break
			end
			for _, j in ipairs(Players:GetPlayers()) do
				mettreEnSalle(j, j:GetAttribute(attribut) == true)
			end
			envoyerATous({ type = "etat", etat = "intermission", temps = t, mode = mode, bots = botsNecessaires() })
			task.wait(1)
		end
		if annule then
			for _, j in ipairs(Players:GetPlayers()) do
				mettreEnSalle(j, false)
			end
		else
			local participants: { Participant } = {}
			for _, j in ipairs(joueursPrets("Pret")) do
				table.insert(participants, { nom = j.DisplayName, joueur = j, bot = nil, role = nil, arrete = false })
				mettreEnSalle(j, true)
			end
			for k = 1, botsNecessaires() do
				table.insert(participants, { nom = NOMS_BOTS[(k - 1) % #NOMS_BOTS + 1], joueur = nil, bot = nil, role = nil, arrete = false })
			end
			local ok, erreur = pcall(jouerManche, participants)
			if not ok then
				warn("[Manches] " .. tostring(erreur))
				workspace:SetAttribute("MancheEnCours", false)
				fermerEntree(false)
				dossierBots:ClearAllChildren()
				scoresDrift = {}
				for _, j in ipairs(Players:GetPlayers()) do
					remettreAZero(j)
					mettreEnSalle(j, false)
				end
			end
		end
	end
end)

-- 🚪 « QUITTER LA PARTIE » (bouton du script QuitterPartie) : on sort de la manche
-- ou de la Drift Battle et on revient au menu pour choisir un autre jeu.
-- (le Chrono a son propre « quitter », dans ModesServer)
Partie.OnServerEvent:Connect(function(joueur: Player, info)
	if type(info) ~= "table" or info.type ~= "quitterPartie" then
		return
	end
	local role = joueur:GetAttribute("Role")
	if role == "Battle" then
		joueur:SetAttribute("Role", nil) -- (la boucle de la Battle s'arrête : score, garage, menu)
		return
	end
	if role ~= "Police" and role ~= "Fugitif" then
		return
	end
	local p = participantDe(joueur)
	if p then
		-- La manche le compte comme parti (comme s'il avait quitté le serveur) : pas de récompense
		p.joueur = nil
		p.arrete = true
		p.attente = nil
	end
	joueur:SetAttribute("Pret", false) -- (sinon il était relancé tout seul dans la manche suivante)
	remettreAZero(joueur)
	mettreEnSalle(joueur, false)
	RetirerKart:Invoke(joueur)
	local cf = apparitionGarage()
	task.delay(0.2, function()
		if cf and joueur.Character then
			joueur.Character:PivotTo(cf)
		end
	end)
end)

print(("[Golden Mall] Modes prêts : Police contre Fugitifs en ligne (bots de test : %d) et Drift Battle solo."):format(BOTS_TEST))

--[[ LE GUIDE : une bulle en bas de l'écran explique quoi faire pendant la toute première voiture, puis disparaît.
Avant elle, une petite visite montre le garage au nouveau joueur.
Il affiche aussi, en haut, un message si la sauvegarde ne marche pas. ]]
local C = require(script.Parent:WaitForChild("Config"))
local G = {}
local OR, ROUGE = Color3.fromRGB(255, 202, 66), Color3.fromRGB(196, 52, 48)

-- Le conseil à afficher maintenant : texte, bouton à entourer
function G.conseil(etat, ouvert, tactile, dedans)
	if etat.phase == "trajet" or ouvert == "dialogue" or ouvert == "boutique" then return nil end
	local premiere = etat.lavages == 0
	if not premiere then return nil end -- une seule partie : ensuite, la barre du haut suffit
	if etat.phase == "travail" then
		if etat.client and C.Dedans(etat.etape) and not etat.assis then -- avant de monter dans la voiture
			if not etat.client.parle then return "Va parler à ton client : il a les clés de la voiture" end
			if not etat.kit then return "Prends le kit intérieur, posé derrière ton camion", "echelle" end
			return "Tu as le kit : va à la voiture et entre dedans", "echelle"
		end
		if not etat.client then return nil end
		if not etat.client.parle then
			return if tactile then "Suis les flèches jaunes et touche « Parler »" else "Suis les flèches jaunes et appuie sur T pour parler à ton client"
		end
		local p = etat.progression
		if p >= C.PASSER_DES then
			if etat.rang > 1 then return nil end -- chaque conseil n'est donné qu'au début
			return "Continue jusqu'à 100 % : c'est comme ça qu'on gagne 5 étoiles !"
		end
		if etat.rang == 1 and p < 0.12 then
			return if tactile then "Vise la voiture et garde le doigt sur LAVER" else "Vise la voiture et garde le clic gauche appuyé", "laver"
		elseif dedans then
			return if tactile then "Glisse ton doigt pour regarder partout, devant et derrière" else "Bouge la souris pour regarder partout, devant et derrière"
		elseif etat.rang == 1 and etat.etape ~= 3 and p < 0.35 then
			return "Fais le tour de la voiture, n'oublie aucun côté"
		elseif etat.rang <= 2 and etat.etape ~= 3 and p > 0.2 and not etat.echelle then
			return "Le toit est trop haut ? Sors l'échelle !", "echelle"
		end
		return nil
	end
	if ouvert == "clients" then return "Choisis une voiture, puis clique sur « J'y vais ! »", "partir" end
	return if tactile then "Bienvenue ! Touche « Clients » pour trouver ta première voiture" else "Bienvenue ! Appuie sur T pour trouver ta première voiture", "clients"
end

-- La visite du garage (voir plus bas)
G.ARRET = 3.4 -- secondes par arrêt
G.VISITE = {
	{ texte = "Ton garage : améliore-le jusqu'au garage de fou !", a = Vector3.new(15, 7, -4), b = Vector3.new(12, 6.4, -19), vers = Vector3.new(8, 4.6, -36) },
	{ texte = "Ton ordinateur : ici, tu choisis tes clients", a = Vector3.new(14, 6.6, -19), b = Vector3.new(17, 6.2, -24), vers = Vector3.new(26, 4.4, -36) },
	{ texte = "Ton camion : il t'emmène chez tes clients", a = Vector3.new(12, 7, 35), b = Vector3.new(12.5, 6, 29), vers = Vector3.new(23, 4, 13) },
	{ texte = "Ta maison : agrandis-la jusqu'au palais !", a = Vector3.new(-9, 8, 14), b = Vector3.new(-17, 7, 6), vers = Vector3.new(-34, 6, -16) },
	{ texte = "La prochaine voiture à débloquer : monte de niveau !", a = Vector3.new(4, 7, 16), b = Vector3.new(-2, 6, 15), vers = Vector3.new(-7, 2.5, -3) },
}

-- Le message de sauvegarde
function G.alerte(etat)
	if etat.sauvegarde == "lecture" then
		return "Ta partie n'a pas pu être chargée. Quitte et rejoins le jeu : rien n'est perdu, mais cette partie ne sera pas sauvegardée."
	elseif etat.sauvegarde == "ecriture" then
		return "La sauvegarde a un souci. Reste dans le jeu, on réessaie tout seul..."
	elseif etat.sauvegarde == "studio" then
		return "Test dans Studio : pas de sauvegarde (c'est normal)"
	end
	return nil
end

-- outils = les fonctions de dessin de l'écran ; boutons = ce que le guide peut entourer
function G.creer(gui, outils, boutons, tactile)
	local bulle = outils.cadre(gui, Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -18), UDim2.fromOffset(640, 60), Color3.fromRGB(15, 18, 27), 20, 0.08)
	bulle.Name = "Guide"
	bulle.Visible, bulle.Interactable, bulle.ZIndex = false, false, 20
	outils.contour(bulle, OR, 2.5, 0)
	local texte = outils.texte(bulle, 20, 0, 600, 60, "", 22, Color3.new(1, 1, 1))
	local halos, mains = {}, {}
	for nom, b in boutons do
		local tour = outils.cadre(b, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, 12, 1, 12), OR, 20, 1)
		tour.Interactable = false
		halos[nom] = outils.contour(tour, OR, 5, 1)
		local main = outils.texte(tour, 0, 0, 64, 64, "", 46, Color3.new(1, 1, 1)) -- la main qui montre le bouton
		main.AnchorPoint, main.ZIndex, main.Visible = Vector2.new(0.5, 0.5), 12, false
		mains[nom] = { main = main, b = b }
	end
	local bandeau = outils.cadre(gui, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 4), UDim2.fromOffset(700, 46), ROUGE, 14, 0.05)
	bandeau.Name = "Sauvegarde"
	bandeau.Visible, bandeau.Interactable, bandeau.ZIndex = false, false, 60
	local message = outils.texte(bandeau, 14, 0, 672, 46, "", 17, Color3.new(1, 1, 1))

	-- La flèche qui montre où aller : le kit derrière le camion, puis la voiture
	local joueur = game:GetService("Players").LocalPlayer
	local fleche = Instance.new("BillboardGui")
	fleche.Name, fleche.Size, fleche.AlwaysOnTop, fleche.Enabled = "Fleche", UDim2.fromOffset(70, 80), true, false
	fleche.ResetOnSpawn = false
	fleche.Parent = joueur:WaitForChild("PlayerGui")
	local pointe = outils.cadre(fleche, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(34, 34), OR, 6)
	pointe.Rotation = 45
	outils.contour(pointe, Color3.new(1, 1, 1), 3, 0)

	local cible, depuis = nil, 0
	local telephone = nil
	local guide = {}
	function guide.maj(etat, ouvert, dedans, fusion) -- fusion = le conseil est déjà écrit dans la barre de l'étape
		if guide.tour then return end
		local contenu
		contenu, cible = G.conseil(etat, ouvert, tactile, dedans)
		if telephone and (ouvert or joueur:GetAttribute("Bonus")) then contenu = nil end -- le menu a besoin de toute la place
		if contenu and contenu ~= guide.contenu then
			texte.Text = contenu
			depuis = os.clock()
		end
		guide.contenu = contenu
		bulle.Visible = contenu ~= nil and not fusion
		local alerte = G.alerte(etat)
		if etat.sauvegarde == "studio" and os.clock() - guide.debut > 15 then alerte = nil end
		guide.studio = etat.sauvegarde == "studio"
		if alerte then message.Text = alerte end
		bandeau.Visible = alerte ~= nil
	end
	guide.debut = os.clock()
	function guide.placer(sous) -- sur téléphone, le conseil est en haut : en bas, il y a les pouces
		telephone = sous
		if not sous then return end
		bulle.AnchorPoint, bulle.Size = Vector2.new(0.5, 0), UDim2.fromOffset(500, 60)
		texte.Position, texte.Size, texte.TextSize = UDim2.fromOffset(14, 0), UDim2.fromOffset(472, 60), 20
		bandeau.Position, bandeau.Size = UDim2.new(0.5, 0, 0, sous + 96), UDim2.fromOffset(500, 56)
		message.Size, message.TextSize = UDim2.fromOffset(472, 56), 16
	end
	-- Les flèches jaunes par terre : elles avancent du joueur jusqu'à l'endroit où aller
	local chemin, bras = Instance.new("Folder"), {}
	chemin.Name = "Fleches"
	for i = 1, 16 do
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material = Vector3.new(0.5, 0.1, 1.7), OR, Enum.Material.Neon
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = chemin
		bras[i] = p
	end
	local function tracer(cible3D, y, t)
		local perso = joueur.Character
		local d = perso and cible3D and (cible3D - perso:GetPivot().Position) * Vector3.new(1, 0, 1)
		if not d or d.Magnitude < 7 then
			chemin.Parent = nil
			return
		end
		local ici = perso:GetPivot().Position
		local base = CFrame.lookAt(Vector3.new(ici.X, y, ici.Z), Vector3.new(cible3D.X, y, cible3D.Z))
		for i = 1, 8 do
			local loin = 2.5 + (i - 1) * 3.2 + t * 5 % 3.2
			local montre = loin < d.Magnitude - 3
			for s = 0, 1 do
				local p = bras[i * 2 - s]
				p.Transparency = if montre then 0 else 1
				p.CFrame = base * CFrame.new((s - 0.5) * 1.1, 0, -loin) * CFrame.Angles(0, (s - 0.5) * math.rad(90), 0)
			end
		end
		chemin.Parent = workspace
	end
	-- Pendant la première voiture : vers le client, puis vers la voiture
	local function ouAller(etat, ouvert)
		if not etat or etat.phase ~= "travail" or ouvert or etat.lavages > 0 or etat.rang ~= 1 or not etat.client then return nil end
		local chantier = workspace.Chantiers:FindFirstChild(tostring(joueur.UserId))
		local lavable = chantier and chantier:FindFirstChild("Lavable")
		local sol = lavable and lavable:GetAttribute("sol")
		if not sol then return nil end
		if not etat.client.parle then
			local client = chantier:FindFirstChild("Client")
			local racine = client and client:FindFirstChild("HumanoidRootPart")
			return racine and racine.Position, sol.Position.Y + 0.15
		end
		return if etat.progression < 0.05 and not C.Dedans(etat.etape) then sol.Position else nil, sol.Position.Y + 0.15
	end
	function guide.montrer(oui, kit, t, etat, ouvert)
		local objet
		if oui then
			local id = tostring(joueur.UserId)
			local camion = not kit and workspace.Bases:FindFirstChild("Camion" .. id)
			local chantier = kit and workspace.Chantiers:FindFirstChild(id)
			local lavable = chantier and chantier:FindFirstChild("Lavable")
			objet = if kit then lavable and lavable:FindFirstChild("Vehicule") else camion and camion:FindFirstChild("Kit")
		end
		if objet then
			local lieu = objet:GetPivot().Position
			local perso = joueur.Character
			tracer(if etat and etat.lavages == 0 then lieu else nil, if perso then perso:GetPivot().Position.Y - 2.8 else lieu.Y, t)
		else
			local lieu, y = ouAller(etat, ouvert)
			tracer(lieu, y, t)
		end
		fleche.Enabled = objet ~= nil and objet ~= false
		if fleche.Enabled then
			fleche.Adornee = objet
			fleche.StudsOffsetWorldSpace = Vector3.new(0, (if kit then 6 else 4.5) + math.sin(t * 5) * 0.4, 0)
		end
	end
	function guide.image(t) -- la bulle rebondit quand le conseil change, le bouton à toucher clignote
		if bulle.Visible then
			local e = t - depuis
			local saut = math.abs(math.sin(e * 6)) * 26 * math.exp(-e * 2.4)
			bulle.Position = if telephone then UDim2.new(0.5, 10, 0, telephone + 20 + saut * 0.4) else UDim2.new(0.5, 0, 1, -18 - saut)
		end
		for nom, h in halos do
			local oui = nom == cible
			h.Transparency = if oui then 0.45 + 0.45 * math.sin(t * 6) else 1
			local m = mains[nom]
			m.main.Visible = oui
			if oui then
				local aDroite = m.b.AbsolutePosition.X > workspace.CurrentCamera.ViewportSize.X / 2 -- bouton à droite de l'écran : la main vient de la gauche
				local ecart = (if m.b.Size.X.Offset > 300 then -34 else 34) + 8 * math.sin(t * 7)
				m.main.Text = if aDroite then "👉" else "👈"
				m.main.Position = if aDroite then UDim2.new(0, -ecart, 0.5, 0) else UDim2.new(1, ecart, 0.5, 0)
			end
		end
		if guide.studio and bandeau.Visible and t - guide.debut > 15 then bandeau.Visible = false end
	end

	-- LA VISITE DU GARAGE : cinq arrêts. oeil = où est la caméra (elle glisse de a vers b), vers = ce qu'elle regarde.
	-- Les places sont celles de Decor.base, mesurées depuis le milieu du terrain.
	local passer = outils.bouton(gui, Vector2.new(1, 1), UDim2.new(1, -30, 1, -24), UDim2.fromOffset(150, 54), "Passer", 21, Color3.fromRGB(52, 60, 82), function() guide.finirTour() end)
	passer.Name, passer.Visible, passer.ZIndex = "PasserVisite", false, 30
	function guide.commencerTour(fini)
		local base = workspace.Bases:FindFirstChild("Base" .. joueur.UserId)
		local repere = base and base:FindFirstChild("Vue")
		if not repere then return end
		guide.tour = { t = 0, n = 0, sol = repere.CFrame * CFrame.new(8, -6, 22), fini = fini }
		cible, passer.Visible, bulle.Visible = nil, true, false
	end
	function guide.finirTour()
		local tour = guide.tour
		if not tour then return end
		guide.tour, guide.contenu = nil, nil
		bulle.Visible, passer.Visible = false, false
		tour.fini()
	end
	function guide.vue(dt)
		local tour = guide.tour
		tour.t += math.min(dt, 0.1)
		local n = math.floor(tour.t / G.ARRET) + 1
		local arret = G.VISITE[n]
		if not arret then
			guide.finirTour()
			return nil
		end
		if n ~= tour.n then
			tour.n, depuis = n, os.clock()
			texte.Text, bulle.Visible = arret.texte, true
		end
		local a = tour.t / G.ARRET - n + 1
		a = a * a * (3 - 2 * a)
		return CFrame.lookAt(tour.sol * arret.a:Lerp(arret.b, a), tour.sol * arret.vers)
	end
	return guide
end

return G

--[[ LE GUIDE : une bulle en bas de l'écran explique quoi faire pendant les toutes premières voitures, puis disparaît.
Il affiche aussi, en haut, un message si la sauvegarde ne marche pas. ]]
local C = require(script.Parent:WaitForChild("Config"))
local G = {}
local OR, ROUGE = Color3.fromRGB(255, 202, 66), Color3.fromRGB(196, 52, 48)

-- Le conseil à afficher maintenant : texte, bouton à entourer
function G.conseil(etat, ouvert, tactile, dedans)
	if etat.phase == "trajet" or ouvert == "dialogue" or ouvert == "boutique" then return nil end
	local premiere = etat.lavages == 0
	if etat.phase == "travail" then
		if etat.client and C.Dedans(etat.etape) and not etat.assis then -- avant de monter dans la voiture : toujours expliqué
			if not etat.client.parle then return "Va parler à ton client : il a les clés de la voiture" end
			if not etat.kit then return "Prends le kit intérieur, posé derrière ton camion", "echelle" end
			return "Tu as le kit : va à la voiture et entre dedans", "echelle"
		end
		if not premiere or not etat.client then return nil end
		if not etat.client.parle and etat.rang == 1 and etat.progression < 0.35 then
			return if tactile then "Va voir ton client et touche « Parler »" else "Va voir ton client et appuie sur T pour lui parler"
		end
		local p = etat.progression
		if p >= C.PASSER_DES then
			if etat.rang > 1 then return nil end -- chaque conseil n'est donné qu'au début
			return "Continue jusqu'à 100 % : c'est comme ça qu'on gagne 5 étoiles !"
		end
		if etat.rang == 1 and p < 0.12 then
			return if tactile then "Vise la voiture et garde le doigt sur LAVER" else "Vise la voiture et garde le clic gauche appuyé"
		elseif dedans then
			return if tactile then "Glisse ton doigt pour regarder partout, devant et derrière" else "Bouge la souris pour regarder partout, devant et derrière"
		elseif etat.rang == 1 and etat.etape ~= 3 and p < 0.35 then
			return "Fais le tour de la voiture, n'oublie aucun côté"
		elseif etat.rang <= 2 and etat.etape ~= 3 and p > 0.2 and not etat.echelle then
			return "Le toit est trop haut ? Sors l'échelle !", "echelle"
		end
		return nil
	end
	if premiere then
		if ouvert == "clients" then return "Choisis une voiture, puis clique sur « J'y vais ! »" end
		return if tactile then "Bienvenue ! Touche « Clients » pour trouver ta première voiture" else "Bienvenue ! Appuie sur T pour trouver ta première voiture", "clients"
	end
	-- Après les premières voitures : le cadeau, puis le premier achat
	if ouvert or etat.lavages > 5 then return nil end
	if etat.cadeau then return "Un cadeau t'attend : ouvre-le !", "cadeau" end
	local moinsCher = math.huge
	for cle, niveau in etat.niveaux do
		if niveau > 1 then return nil end
		if C.Prix[cle] then moinsCher = math.min(moinsCher, C.Prix[cle][1]) end
	end
	if etat.argent >= moinsCher then return "Tu as assez d'argent pour ton premier achat !", "boutique" end
	return "Encore " .. moinsCher - etat.argent .. " $ avant ton premier achat"
end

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
	local halos = {}
	for nom, b in boutons do
		local tour = outils.cadre(b, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, 12, 1, 12), OR, 20, 1)
		tour.Interactable = false
		halos[nom] = outils.contour(tour, OR, 5, 1)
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
	function guide.maj(etat, ouvert, dedans)
		local contenu
		contenu, cible = G.conseil(etat, ouvert, tactile, dedans)
		if telephone and (ouvert or joueur:GetAttribute("Bonus")) then contenu = nil end -- le menu a besoin de toute la place
		if contenu and contenu ~= guide.contenu then
			texte.Text = contenu
			depuis = os.clock()
		end
		guide.contenu = contenu
		bulle.Visible = contenu ~= nil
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
	function guide.montrer(oui, kit, t)
		local objet
		if oui then
			local id = tostring(joueur.UserId)
			local camion = not kit and workspace.Bases:FindFirstChild("Camion" .. id)
			local chantier = kit and workspace.Chantiers:FindFirstChild(id)
			local lavable = chantier and chantier:FindFirstChild("Lavable")
			objet = if kit then lavable and lavable:FindFirstChild("Vehicule") else camion and camion:FindFirstChild("Kit")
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
			h.Transparency = if nom == cible and bulle.Visible then 0.45 + 0.45 * math.sin(t * 6) else 1
		end
		if guide.studio and bandeau.Visible and t - guide.debut > 15 then bandeau.Visible = false end
	end
	return guide
end

return G

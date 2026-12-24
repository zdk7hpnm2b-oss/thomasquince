--[[ LE BOUTON « BONUS » : missions du jour, inviter ses amis, codes cadeaux, Argent x2 et pack de départ. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local C = require(ReplicatedStorage:WaitForChild("Config"))
local Langue = require(ReplicatedStorage:WaitForChild("Langue"))
local I = require(ReplicatedStorage:WaitForChild("Images"))
local Ecran = require(ReplicatedStorage:WaitForChild("Ecran"))
local evAction, evEtat = ReplicatedStorage:WaitForChild("Action"), ReplicatedStorage:WaitForChild("Etat")
local joueur, camera = Players.LocalPlayer, workspace.CurrentCamera
local tactile = Ecran.tactile

local rgb = Color3.fromRGB
local FOND, CARTE, TRAIT = rgb(15, 18, 27), rgb(29, 34, 48), rgb(82, 94, 120)
local CYAN, BLEU, VERT, OR, VIOLET = rgb(64, 205, 255), rgb(32, 128, 246), rgb(52, 199, 110), rgb(255, 202, 66), rgb(150, 92, 236)
local ROSE, DOUX, BLANC, GRIS, ROUGE = rgb(236, 64, 122), rgb(168, 184, 212), Color3.new(1, 1, 1), rgb(78, 88, 110), rgb(255, 110, 100)
local GRAS, NORMAL = Enum.Font.BuilderSansExtraBold, Enum.Font.BuilderSansMedium

---------------------------------------------------------------
-- PETITS OUTILS D'ÉCRAN
---------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "EcranBonus", false, true, 2
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ClipToDeviceSafeArea = false
gui.Parent = joueur:WaitForChild("PlayerGui")
local echelle = Instance.new("UIScale")
echelle.Parent = gui

local function finir(o, parent, x, y, l, h, couleur, rayon)
	o.Position, o.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(l, h)
	o.BackgroundColor3, o.BorderSizePixel = couleur or FOND, 0
	if not couleur then o.BackgroundTransparency = 1 end
	o.Parent = parent
	if rayon then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, rayon)
		c.Parent = o
	end
	return o
end
local function ecrire(o, contenu, taille, couleur, police, gauche)
	o.Text, o.TextSize, o.TextColor3, o.Font, o.TextWrapped = contenu, taille, couleur or BLANC, police or GRAS, true
	o.TextXAlignment = if gauche then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	return o
end
local function cadre(parent, x, y, l, h, couleur, rayon) return finir(Instance.new("Frame"), parent, x, y, l, h, couleur, rayon) end
local function texte(parent, x, y, l, h, contenu, taille, couleur, police, gauche)
	return ecrire(finir(Instance.new("TextLabel"), parent, x, y, l, h), contenu, taille, couleur, police, gauche)
end
local function contour(o, couleur, epaisseur, transparence)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color, s.Thickness, s.Transparency = couleur, epaisseur, transparence
	s.Parent = o
end
local function son(nom, volume)
	local id = C.Sons[nom]
	local s = Instance.new("Sound")
	s.SoundId, s.Volume = "rbxassetid://" .. (if type(id) == "table" then id[1] else id), volume
	s.SoundGroup = Ecran.groupe("Bruitages")
	s.Parent = SoundService
	s:Play()
	task.delay(4, function() s:Destroy() end)
end
local function bouton(parent, x, y, l, h, contenu, taille, couleur, action)
	local b = ecrire(finir(Instance.new("TextButton"), parent, x, y, l, h, couleur, 14), contenu, taille)
	b.Activated:Connect(function()
		if Ecran.glisse then return end
		son("bulle", 0.5)
		action()
	end)
	return b
end
local function nombre(n)
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = string.gsub(s, "^(%d+)(%d%d%d)", "%1 %2")
	until k == 0
	return s
end

---------------------------------------------------------------
-- LE BOUTON DE GAUCHE ET LE PANNEAU
---------------------------------------------------------------
local ouvert, permis, bonus = false, false, nil
local montrer
local acces = bouton(gui, 20, 394, 268, 58, "", 22, ROSE, function() montrer(not ouvert) end)
I.icone(acces, "trophee", 10, 5, 48)
texte(acces, 68, 0, 190, 58, if tactile then "Bonus" else "Bonus  [N]", 22, BLANC, GRAS, true)
local pastille = cadre(acces, 236, -8, 34, 34, ROUGE, 17)
local tPastille = texte(pastille, 0, 0, 34, 34, "", 20)
acces.Visible = false
-- CADEAU DE PRÉSENCE : un compte à rebours toujours visible, à la place du cadeau du jour
local present = bouton(gui, 20, 460, 268, 58, "", 20, GRIS, function() evAction:FireServer("presence") end)
I.icone(present, "argent", 10, 5, 48)
local tPresent = texte(present, 68, 0, 194, 58, "", 19, BLANC, GRAS, true)
present.Visible = false
local finAttente = 0

local p = finir(Ecran.nouveauPanneau(), gui, 0, 0, 1000, 640, FOND, 28)
p.AnchorPoint, p.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
p.BackgroundTransparency, p.Active, p.Visible = 0.03, true, false
contour(p, TRAIT, 2, 0.3)
local zoom = Instance.new("UIScale")
zoom.Parent = p
I.icone(p, "trophee", 24, 14, 52)
texte(p, 88, 18, 600, 44, "Bonus", 30, BLANC, GRAS, true)
local croix = bouton(p, 930, 14, 52, 52, "", 20, FOND, function() montrer(false) end)
croix.BackgroundTransparency, croix.Modal = 1, true
I.icone(croix, "fermer", 0, 0, 52)
Ecran.suivreCroix(p, croix)
local function ajuster()
	echelle.Scale = Ecran.mesurer()
	if Ecran.tel then
		Ecran.tuile(acces, 3)
		Ecran.carte(present, 138)
		pastille.Position = UDim2.fromOffset(70, -8)
	else
		acces.Position, present.Position = UDim2.fromOffset(20, 394 + Ecran.haut), UDim2.fromOffset(20, 462 + Ecran.haut)
	end
	Ecran.panneau(p, 640)
end
Ecran.suivre(ajuster)

-- À gauche : les missions du jour
texte(p, 28, 82, 480, 30, "MISSIONS DU JOUR", 20, OR, GRAS, true)
local NOMS = {
	voitures = "Lave %s voitures", etoiles = "Obtiens %s fois 5 étoiles", parler = "Parle à %s clients",
	demandes = "Respecte %s demandes de clients", lieux = "Travaille dans %s lieux différents", argent = "Gagne %s $ en lavant",
}
local lignes = {}
for i = 1, 4 do -- la 4e ligne est le coffre du jour
	local y = 118 + (i - 1) * 124
	local c = cadre(p, 28, y, 480, 114, CARTE, 18)
	contour(c, if i == 4 then OR else TRAIT, 1.5, if i == 4 then 0.2 else 0.5)
	local jauge = cadre(c, 18, 78, 270, 14, rgb(44, 52, 72), 7)
	lignes[i] = {
		nom = texte(c, 18, 10, 300, 56, "", 20, BLANC, GRAS, true),
		barre = cadre(jauge, 0, 0, 0, 14, CYAN, 7),
		compte = texte(c, 292, 70, 60, 30, "", 17, DOUX, NORMAL),
		prix = texte(c, 330, 10, 134, 34, "", 22, OR),
		b = bouton(c, 352, 54, 112, 46, "", 17, GRIS, function()
			if i == 4 then evAction:FireServer("coffreDuJour") else evAction:FireServer("mission", i) end
		end),
	}
end

-- À droite : amis, code, offres
local function bloc(y, h, titre)
	local c = cadre(p, 524, y, 448, h, CARTE, 18)
	contour(c, TRAIT, 1.5, 0.5)
	texte(c, 18, 10, 412, 26, titre, 20, OR, GRAS, true)
	return c
end
local cAmis = bloc(82, 126, "JOUE AVEC TES AMIS")
texte(cAmis, 18, 38, 412, 24, "+" .. C.AMIS.bonus * 100 .. " % d'argent par ami sur le serveur", 17, DOUX, NORMAL, true)
local tAmis = texte(cAmis, 18, 68, 240, 46, "", 19, VERT, GRAS, true)
bouton(cAmis, 270, 68, 160, 46, "Inviter", 20, BLEU, function()
	pcall(function() SocialService:PromptGameInvite(joueur) end)
end)

local cCode = bloc(220, 126, "CODE CADEAU")
local champ = ecrire(finir(Instance.new("TextBox"), cCode, 18, 42, 242, 46, rgb(44, 52, 72), 12), "", 20)
champ.PlaceholderText, champ.PlaceholderColor3, champ.ClearTextOnFocus = Langue.t("Écris ton code"), DOUX, false
local tCode = texte(cCode, 18, 92, 412, 26, "", 17, DOUX, NORMAL, true)
local function valider()
	if champ.Text ~= "" then evAction:FireServer("code", string.sub(champ.Text, 1, 30)) end
end
bouton(cCode, 270, 42, 160, 46, "Valider", 20, VERT, valider)
champ.FocusLost:Connect(function(entree) if entree then valider() end end)

local cOffres = bloc(358, 256, "OFFRES")
local function offre(y, titre, detail, couleur, id, genre, acheter)
	local c = cadre(cOffres, 14, y, 420, 98, rgb(40, 46, 64), 14)
	contour(c, couleur, 2, 0.2)
	texte(c, 16, 10, 250, 30, titre, 22, couleur, GRAS, true)
	texte(c, 16, 40, 250, 50, detail, 16, DOUX, NORMAL, true)
	local o = { cadre = c, y = y, prix = "Acheter" }
	o.b = bouton(c, 276, 24, 130, 50, "", 19, couleur, function()
		if o.eu or not bonus then return end
		if id > 0 then acheter() else tCode.Text = "Bientôt en vente" end
	end)
	if id > 0 then
		task.spawn(function()
			local ok, info = pcall(function() return MarketplaceService:GetProductInfo(id, genre) end)
			if ok and info and info.PriceInRobux then o.prix = info.PriceInRobux .. " Robux" end
		end)
	end
	return o
end
local sauvegarde = nil -- jamais d'achat sans sauvegarde
local oPass = offre(42, "Argent x2", "Chaque lavage rapporte le double, pour toujours", VERT, C.PASS.id, Enum.InfoType.GamePass, function()
	MarketplaceService:PromptGamePassPurchase(joueur, C.PASS.id)
end)
local oDepart = offre(148, "Pack de départ", nombre(C.DEPART.pieces) .. " $\n" .. C.DEPART.prestige .. " coffrets Prestige", VIOLET, C.DEPART.id, Enum.InfoType.Product, function()
	if sauvegarde ~= "lecture" then MarketplaceService:PromptProductPurchase(joueur, C.DEPART.id) end
end)

---------------------------------------------------------------
-- MISE À JOUR
---------------------------------------------------------------
local function compteARebours()
	local c = bonus and bonus.presence
	present.Visible = c ~= nil and acces.Visible and not joueur:GetAttribute("CadeauJour") and not (Ecran.tel and joueur:GetAttribute("Note"))
	if not present.Visible then return end
	local reste = math.ceil(finAttente - os.clock())
	tPresent.Text = if reste > 0 then string.format("Cadeau dans %d:%02d", reste // 60, reste % 60) else "Cadeau prêt !\n+" .. nombre(c.prix) .. " $"
	present.BackgroundColor3 = if reste > 0 then GRIS else VERT
end
local function afficher()
	if not bonus then return end
	local prets, tout = 0, true
	for _, m in bonus.missions do
		if not m.pris then tout = false end
		if m.fait >= m.n and not m.pris then prets += 1 end
	end
	if tout and not bonus.pris then prets += 1 end
	acces.Visible = permis and not ouvert and not joueur:GetAttribute("Album") and (joueur:GetAttribute("Panneau") or "") == ""
	compteARebours()
	pastille.Visible, tPastille.Text = prets > 0, tostring(prets)
	p.Visible = ouvert and permis
	if not p.Visible then return end
	for i, l in lignes do
		local m = bonus.missions[i]
		local fait, n, prix, pris
		if m then
			fait, n, prix, pris = m.fait, m.n, m.prix, m.pris
			l.nom.Text = string.format(NOMS[m.cle], nombre(m.n))
		else
			fait, n, prix, pris = 0, 3, bonus.prix, bonus.pris
			for _, autre in bonus.missions do
				if autre.pris then fait += 1 end
			end
			l.nom.Text = "COFFRE DU JOUR : récupère les 3 missions"
		end
		l.barre.Size = UDim2.fromOffset(270 * math.clamp(fait / n, 0, 1), 14)
		l.barre.BackgroundColor3 = if fait >= n then VERT else CYAN
		l.compte.Text = if n > 99 then math.floor(fait / n * 100) .. "%" else fait .. "/" .. n
		l.prix.Text = "+" .. nombre(prix) .. " $"
		l.b.Text = if pris then "Reçu" elseif fait >= n then "Récupérer" else "En cours"
		l.b.BackgroundColor3 = if fait >= n and not pris then VERT else GRIS
	end
	tAmis.Text = if bonus.amis > 0 then "Amis ici : " .. bonus.amis .. "  •  +" .. math.floor(bonus.amis * C.AMIS.bonus * 100 + 0.5) .. " %" else "Aucun ami ici"
	-- Une offre sans numéro n'est visible que dans Studio
	local place = 42
	for _, o in { oPass, oDepart } do
		o.eu = if o == oPass then bonus.pass else bonus.depart
		local id = if o == oPass then C.PASS.id else C.DEPART.id
		o.cadre.Visible = (id > 0 or RunService:IsStudio()) and not (o == oDepart and o.eu)
		o.b.Text = if o.eu then "Activé" else o.prix
		if o.cadre.Visible then
			o.cadre.Position = UDim2.fromOffset(14, place)
			place += 106
		end
	end
	cOffres.Visible = place > 42
	cOffres.Size = UDim2.fromOffset(448, place + 2)
end
---------------------------------------------------------------
-- LES DEUX PROPOSITIONS : inviter un ami (après la première voiture à 5 étoiles) et le pack de départ (après 2 voitures).
-- Chacune est montrée une seule fois dans toute la vie du joueur, chez lui, et jamais deux à la suite.
---------------------------------------------------------------
local carton = cadre(gui, 0, 0, 580, 252, FOND, 26)
carton.AnchorPoint, carton.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
carton.Active, carton.Visible, carton.ZIndex = true, false, 5
contour(carton, OR, 3, 0)
local iCarton = { ami = I.icone(carton, "trophee", 26, 28, 84), depart = I.icone(carton, "argent", 26, 28, 84) }
local titreCarton = texte(carton, 130, 22, 424, 40, "", 28, OR, GRAS, true)
local texteCarton = texte(carton, 130, 64, 424, 86, "", 19, DOUX, NORMAL, true)
local cestQuoi, dejaVu, attente, chezSoi = nil, {}, false, false
local function fermerCarton()
	cestQuoi, carton.Visible = nil, false
end
bouton(carton, 26, 168, 232, 60, "Non merci", 21, GRIS, fermerCarton)
local ouiCarton = bouton(carton, 274, 168, 280, 60, "", 21, VERT, function()
	local quoi = cestQuoi
	fermerCarton()
	if quoi == "ami" then
		pcall(function() SocialService:PromptGameInvite(joueur) end)
	elseif quoi == "depart" and sauvegarde ~= "lecture" and not bonus.depart then
		MarketplaceService:PromptProductPurchase(joueur, C.DEPART.id)
	end
end)
local function tranquille() -- chez lui, sans aucun panneau ouvert
	return chezSoi and permis and not ouvert and not joueur:GetAttribute("Album") and joueur:GetAttribute("Panneau") == ""
end
local function proposer()
	if attente or cestQuoi or not (bonus and bonus.propose) or not tranquille() then return end
	if not (bonus.propose.ami and not dejaVu.ami or bonus.propose.depart and not dejaVu.depart) then return end
	attente = true
	task.delay(2.5, function() -- on le laisse d'abord arriver chez lui
		local quoi
		if tranquille() and bonus.propose.ami and not dejaVu.ami then
			local ok, peut = pcall(function() return SocialService:CanSendGameInviteAsync(joueur) end)
			if ok and peut then quoi = "ami" else dejaVu.ami = true end -- Roblox ne le permet pas à tous les comptes : on réessaiera un autre jour
		end
		if not quoi and bonus.propose.depart and not dejaVu.depart and oDepart.prix ~= "Acheter" then quoi = "depart" end -- jamais sans son vrai prix
		if quoi and tranquille() then
			dejaVu[quoi], cestQuoi = true, quoi
			evAction:FireServer("vu", quoi)
			for nom, icone in iCarton do icone.Visible = nom == quoi end
			titreCarton.Text = if quoi == "ami" then "5 étoiles, bravo !" else "Pack de départ"
			texteCarton.Text = if quoi == "ami" then "Lave avec un ami :\n+" .. C.AMIS.bonus * 100 .. " % d'argent par ami sur le serveur"
				else nombre(C.DEPART.pieces) .. " $\n" .. C.DEPART.prestige .. " coffrets Prestige\nTu le retrouves quand tu veux dans « Bonus »."
			ouiCarton.Text = if quoi == "ami" then "Inviter" else oDepart.prix
			ouiCarton.BackgroundColor3 = if quoi == "ami" then BLEU else VIOLET
			carton.Visible = true
			son("bulle", 0.5, 1.2)
			chezSoi = false -- la prochaine attendra son prochain retour
		end
		attente = false
	end)
end
function montrer(oui)
	if ouvert == oui then return end
	ouvert = oui
	if oui then fermerCarton() end
	joueur:SetAttribute("Bonus", oui) -- l'autre écran ferme ses panneaux
	if oui then
		tCode.Text = ""
		if Ecran.tactile then p.CanvasPosition = Vector2.zero end
		zoom.Scale = 0.85
		TweenService:Create(zoom, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	afficher()
end

local phase = nil
evEtat.OnClientEvent:Connect(function(etat)
	bonus, sauvegarde = etat.bonus, etat.sauvegarde
	if bonus and bonus.presence then finAttente = os.clock() + bonus.presence.reste end
	afficher()
	if etat.phase ~= phase then phase, chezSoi = etat.phase, etat.phase == "libre" end
	if phase ~= "libre" then fermerCarton() end
	proposer()
end)
ReplicatedStorage:WaitForChild("Retour").OnClientEvent:Connect(function(ok, contenu)
	tCode.Text, tCode.TextColor3 = contenu, if ok then VERT else ROUGE
	son(if ok then "argent" else "bulle", 0.6)
	if ok then champ.Text = "" end
end)
-- « Panneau » : ce que montre l'autre écran. "cache" = en trajet ou au travail.
local function suivre()
	local autre = joueur:GetAttribute("Panneau") or "cache"
	permis = autre ~= "cache"
	if autre ~= "" then
		montrer(false)
		fermerCarton()
	end
	afficher()
	proposer()
end
joueur:GetAttributeChangedSignal("Panneau"):Connect(suivre)
joueur:GetAttributeChangedSignal("Album"):Connect(function()
	if joueur:GetAttribute("Album") then
		montrer(false)
		fermerCarton()
	end
	afficher()
end)
suivre()
UserInputService.InputBegan:Connect(function(i, dejaUtilise)
	if not dejaUtilise and permis and i.KeyCode == Enum.KeyCode.N then montrer(not ouvert) end
end)
for _, nom in { "CadeauJour", "Note" } do joueur:GetAttributeChangedSignal(nom):Connect(afficher) end
task.spawn(function()
	while true do
		task.wait(1)
		compteARebours()
	end
end)
evAction:FireServer("pret")

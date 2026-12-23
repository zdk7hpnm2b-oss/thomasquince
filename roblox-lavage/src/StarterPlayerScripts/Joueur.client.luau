--[[ JOUEUR : vue à la première personne, outil en main, écran (ordinateur, téléphone, manette) ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local C = require(ReplicatedStorage:WaitForChild("Config"))
local evEtat = ReplicatedStorage:WaitForChild("Etat")
local evOutil = ReplicatedStorage:WaitForChild("Outil")
local evAction = ReplicatedStorage:WaitForChild("Action")
local joueur = Players.LocalPlayer
local camera = workspace.CurrentCamera
local tactile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

joueur.CameraMode = Enum.CameraMode.LockFirstPerson

local etat = nil
local boutiqueOuverte = false
local appuie = false

---------------------------------------------------------------
-- OUTILS POUR DESSINER L'ÉCRAN
---------------------------------------------------------------
local BLEU, VERT, NUIT = Color3.fromRGB(40, 150, 235), Color3.fromRGB(60, 195, 100), Color3.fromRGB(22, 28, 42)
local OR, GRIS, BLANC = Color3.fromRGB(255, 200, 50), Color3.fromRGB(95, 102, 120), Color3.new(1, 1, 1)

local gui = Instance.new("ScreenGui")
gui.Name = "Ecran"
gui.ResetOnSpawn = false
gui.Parent = joueur:WaitForChild("PlayerGui")
local echelle = Instance.new("UIScale")
echelle.Parent = gui
local function ajuster()
	echelle.Scale = math.clamp(camera.ViewportSize.Y / 900, 0.5, 1.3)
end
ajuster()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajuster)

local function arrondir(objet, rayon)
	local c = objet:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, rayon)
	c.Parent = objet
end
local function cadre(parent, ancre, position, taille, couleur, transparence)
	local f = Instance.new("Frame")
	f.AnchorPoint = ancre
	f.Position = position
	f.Size = taille
	f.BackgroundColor3 = couleur
	f.BackgroundTransparency = transparence or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	arrondir(f, 14)
	return f
end
local function habiller(t, texte, taille, couleur, gauche)
	t.Text = texte
	t.TextSize = taille
	t.TextColor3 = couleur or BLANC
	t.Font = Enum.Font.GothamBold
	t.TextWrapped = true
	t.TextXAlignment = if gauche then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
end
local function texte(parent, position, taille, contenu, police, couleur, gauche)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = position
	t.Size = taille
	habiller(t, contenu, police, couleur, gauche)
	t.Parent = parent
	return t
end
local function bouton(parent, position, taille, contenu, police, couleur, action)
	local b = Instance.new("TextButton")
	b.Position = position
	b.Size = taille
	b.BackgroundColor3 = couleur
	b.BorderSizePixel = 0
	habiller(b, contenu, police)
	b.Parent = parent
	arrondir(b, 12)
	b.Activated:Connect(action)
	return b
end
local function etoiles(n)
	return string.rep("★", n) .. string.rep("☆", 5 - n)
end
local function nombre(n)
	local s = tostring(math.floor(n))
	while true do
		local k
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1 %2")
		if k == 0 then return s end
	end
end

---------------------------------------------------------------
-- ÉCRAN DE TRAVAIL
---------------------------------------------------------------
local haut = cadre(gui, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 14), UDim2.fromOffset(520, 104), NUIT, 0.15)
local hTitre = texte(haut, UDim2.fromOffset(16, 8), UDim2.new(1, -32, 0, 30), "", 24)
local hConsigne = texte(haut, UDim2.fromOffset(16, 38), UDim2.new(1, -32, 0, 24), "", 18, Color3.fromRGB(190, 210, 235))
local fondBarre = cadre(haut, Vector2.new(0, 0), UDim2.fromOffset(16, 70), UDim2.new(1, -32, 0, 22), GRIS)
local barre = cadre(fondBarre, Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(0, 1), BLEU)
local hPourcent = texte(fondBarre, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), "", 16)

local gauche = cadre(gui, Vector2.new(0, 0.5), UDim2.new(0, 14, 0.42, 0), UDim2.fromOffset(250, 112), NUIT, 0.15)
local gArgent = texte(gauche, UDim2.fromOffset(16, 8), UDim2.new(1, -32, 0, 34), "", 28, OR, true)
local gNote = texte(gauche, UDim2.fromOffset(16, 42), UDim2.new(1, -32, 0, 26), "", 18, BLANC, true)
local gRang = texte(gauche, UDim2.fromOffset(16, 68), UDim2.new(1, -32, 0, 36), "", 15, Color3.fromRGB(190, 210, 235), true)

local viseur = cadre(gui, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(10, 10), BLANC, 0.2)
viseur.Interactable = false

local ouvrirBoutique, fermerBoutique
local bBoutique = bouton(gui, UDim2.new(0, 14, 0.42, 66), UDim2.fromOffset(250, 48), if tactile then "🛒 Boutique" else "🛒 Boutique (B)", 20, BLEU, function()
	if boutiqueOuverte then fermerBoutique() else ouvrirBoutique() end
end)
local bSuivant = bouton(gui, UDim2.new(0.5, -150, 0, 126), UDim2.fromOffset(300, 44), if tactile then "Étape suivante ▶" else "Étape suivante (F) ▶", 19, VERT, function()
	evAction:FireServer("suivant")
end)

-- Gros bouton pour téléphone
local bLaver = bouton(gui, UDim2.new(1, -330, 1, -250), UDim2.fromOffset(130, 130), "LAVER", 26, BLEU, function() end)
bLaver.BackgroundTransparency = 0.25
arrondir(bLaver, 65)
bLaver.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch then appuie = true end
end)
bLaver.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch then appuie = false end
end)

---------------------------------------------------------------
-- PANNEAUX (résultat, téléphone, boutique) : « Modal » libère la souris
---------------------------------------------------------------
local function panneau(largeur, hauteur)
	local p = cadre(gui, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.52), UDim2.fromOffset(largeur, hauteur), NUIT, 0.04)
	p.Visible = false
	return p
end

local pResultat = panneau(560, 390)
local rEtoiles = texte(pResultat, UDim2.fromOffset(20, 20), UDim2.new(1, -40, 0, 70), "", 62, OR)
local rReaction = texte(pResultat, UDim2.fromOffset(20, 96), UDim2.new(1, -40, 0, 60), "", 24)
local rDetail = texte(pResultat, UDim2.fromOffset(20, 160), UDim2.new(1, -40, 0, 90), "", 22, Color3.fromRGB(190, 210, 235))
local rNouveau = texte(pResultat, UDim2.fromOffset(20, 252), UDim2.new(1, -40, 0, 50), "", 22, OR)
bouton(pResultat, UDim2.new(0.5, -150, 1, -74), UDim2.fromOffset(300, 56), "Client suivant ▶", 24, VERT, function()
	evAction:FireServer("continuer")
end).Modal = true

local pOffres = panneau(880, 470)
texte(pOffres, UDim2.fromOffset(20, 14), UDim2.new(1, -40, 0, 40), "📱 Choisis ton prochain client", 28)
local oTexte = {}
for i = 1, 3 do
	local carte = cadre(pOffres, Vector2.new(0, 0), UDim2.fromOffset(20 + (i - 1) * 284, 68), UDim2.fromOffset(272, 310), Color3.fromRGB(40, 50, 74))
	oTexte[i] = {
		quartier = texte(carte, UDim2.fromOffset(12, 12), UDim2.new(1, -24, 0, 26), "", 18, Color3.fromRGB(130, 200, 255)),
		client = texte(carte, UDim2.fromOffset(12, 42), UDim2.new(1, -24, 0, 30), "", 22),
		voiture = texte(carte, UDim2.fromOffset(12, 80), UDim2.new(1, -24, 0, 56), "", 22),
		salete = texte(carte, UDim2.fromOffset(12, 140), UDim2.new(1, -24, 0, 26), "", 18, Color3.fromRGB(215, 180, 140)),
		paye = texte(carte, UDim2.fromOffset(12, 172), UDim2.new(1, -24, 0, 50), "", 34, OR),
	}
	bouton(carte, UDim2.new(0, 16, 1, -68), UDim2.new(1, -32, 0, 52), "Accepter", 22, VERT, function()
		evAction:FireServer("accepter", i)
	end).Modal = true
end
local oProchain = texte(pOffres, UDim2.fromOffset(20, 392), UDim2.new(1, -40, 0, 60), "", 20, Color3.fromRGB(190, 210, 235))

local pBoutique = panneau(760, 600)
texte(pBoutique, UDim2.fromOffset(20, 14), UDim2.new(1, -120, 0, 40), "🛒 Boutique : améliore ton matériel", 26, BLANC, true)
bouton(pBoutique, UDim2.new(1, -66, 0, 12), UDim2.fromOffset(50, 44), "X", 24, Color3.fromRGB(215, 65, 65), function() fermerBoutique() end).Modal = true
local lignes = {}
for i, article in C.Boutique do
	local l = cadre(pBoutique, Vector2.new(0, 0), UDim2.fromOffset(20, 68 + (i - 1) * 86), UDim2.fromOffset(720, 78), Color3.fromRGB(40, 50, 74))
	texte(l, UDim2.fromOffset(12, 8), UDim2.fromOffset(60, 62), article.icone, 40)
	texte(l, UDim2.fromOffset(82, 8), UDim2.fromOffset(400, 30), article.titre, 21, BLANC, true)
	lignes[article.cle] = {
		detail = texte(l, UDim2.fromOffset(82, 38), UDim2.fromOffset(410, 30), "", 17, Color3.fromRGB(190, 210, 235), true),
		achat = bouton(l, UDim2.fromOffset(510, 14), UDim2.fromOffset(196, 50), "", 20, VERT, function()
			evAction:FireServer("acheter", article.cle)
		end),
	}
end

---------------------------------------------------------------
-- L'OUTIL EN MAIN (visible seulement par le joueur)
---------------------------------------------------------------
local main = Instance.new("Folder")
main.Name = "Main"
main.Parent = camera
local pieces, buse, particules = {}, nil, nil

local function piece(taille, decalage, couleur, cylindre)
	local p = Instance.new("Part")
	p.Size = taille
	p.Color = couleur
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	if cylindre then p.Shape = Enum.PartType.Cylinder end
	p.Parent = main
	table.insert(pieces, { part = p, decalage = decalage })
	return p
end

local outilActuel = nil
local function montrerOutil(cle, niveau)
	local signature = cle .. niveau
	if outilActuel == signature then return end
	outilActuel = signature
	main:ClearAllChildren()
	pieces, buse, particules = {}, nil, nil
	-- Bras + gant noir
	piece(Vector3.new(0.42, 0.42, 1.5), CFrame.new(0.1, -0.12, 1.15), Color3.fromRGB(35, 45, 70))
	piece(Vector3.new(0.38, 0.4, 0.5), CFrame.new(0.05, -0.05, 0.25), Color3.fromRGB(25, 25, 28))
	local teinte = ({ GRIS, BLEU, VERT, Color3.fromRGB(170, 80, 240), OR })[niveau]
	local debout = CFrame.Angles(0, 0, math.pi / 2)
	local long = CFrame.Angles(0, math.pi / 2, 0)
	if cle == "mousse" then
		piece(Vector3.new(0.8, 0.5, 0.5), CFrame.new(0, -0.35, -0.25) * debout, C.RGB(C.CouleurMousse[niveau]), true)
		buse = piece(Vector3.new(0.7, 0.16, 0.16), CFrame.new(0, 0.2, -0.35) * long, teinte, true)
	elseif cle == "jet" then
		piece(Vector3.new(0.3, 0.5, 0.35), CFrame.new(0, 0, 0), teinte)
		buse = piece(Vector3.new(1.7, 0.13, 0.13), CFrame.new(0, 0.2, -0.95) * long, Color3.fromRGB(40, 40, 45), true)
	elseif cle == "gant" then
		piece(Vector3.new(0.75, 0.3, 0.75), CFrame.new(0, 0, -0.3), teinte)
		for x = -1, 1 do
			for z = -1, 1 do
				piece(Vector3.new(0.2, 0.14, 0.2), CFrame.new(x * 0.24, -0.2, -0.3 + z * 0.24), teinte:Lerp(BLANC, 0.35))
			end
		end
	elseif cle == "brosse" then
		piece(Vector3.new(0.7, 0.12, 0.12), CFrame.new(0, 0, -0.35) * long, Color3.fromRGB(30, 30, 34), true)
		piece(Vector3.new(0.4, 0.42, 0.42), CFrame.new(0, 0, -0.85) * long, teinte, true)
	else
		piece(Vector3.new(0.95, 0.1, 0.75), CFrame.new(0, -0.05, -0.3), teinte)
		piece(Vector3.new(0.95, 0.45, 0.08), CFrame.new(0, -0.28, -0.66), teinte:Lerp(BLANC, 0.2))
	end
	if buse then
		local sortie = Instance.new("Attachment")
		sortie.CFrame = CFrame.new(buse.Size.X / 2, 0, 0) -- bout du tube
		sortie.Parent = buse
		particules = Instance.new("ParticleEmitter")
		local mousse = cle == "mousse"
		particules.Texture = "rbxasset://textures/particles/smoke_main.dds"
		particules.Color = ColorSequence.new(if mousse then C.RGB(C.CouleurMousse[niveau]) else Color3.fromRGB(205, 235, 255))
		particules.Size = NumberSequence.new(0.12, if mousse then 1.3 else 0.7)
		particules.Transparency = NumberSequence.new(0.1, 1)
		particules.Lifetime = NumberRange.new(0.25, 0.4)
		particules.Speed = NumberRange.new(38, 46)
		particules.SpreadAngle = if mousse then Vector2.new(9, 9) else Vector2.new(3, 3)
		particules.EmissionDirection = Enum.NormalId.Right
		particules.Rate = 90
		particules.Enabled = false
		particules.Parent = sortie
	end
end

---------------------------------------------------------------
-- METTRE L'ÉCRAN À JOUR
---------------------------------------------------------------
local function rafraichir()
	if not etat then return end
	local travail = etat.phase == "travail"
	local libre = travail and not boutiqueOuverte
	haut.Visible = travail
	viseur.Visible = libre
	bLaver.Visible = libre and tactile
	bSuivant.Visible = libre and etat.progression >= C.PASSER_DES
	pBoutique.Visible = boutiqueOuverte
	pResultat.Visible = etat.phase == "resultat" and not boutiqueOuverte
	pOffres.Visible = etat.phase == "offres" and not boutiqueOuverte
	if not libre then appuie = false end

	gArgent.Text = nombre(etat.argent) .. " $"
	gNote.Text = if etat.lavages > 0 then string.format("★ %.1f  (%d lavages)", etat.moyenne, etat.lavages) else "Premier client !"
	local rang = C.QuartierDebloque(etat.reputation)
	local suivant = C.Quartiers[rang + 1]
	gRang.Text = if suivant
		then string.format("Réputation %d / %d\nBientôt : %s", etat.reputation, suivant.reputation, suivant.nom)
		else "Réputation " .. etat.reputation .. "\nTous les quartiers débloqués !"

	if travail then
		local e = C.Etapes[etat.etape]
		hTitre.Text = string.format("Étape %d/%d : %s  •  %s", etat.etape, #C.Etapes, e.titre, etat.voiture)
		hConsigne.Text = e.consigne
		barre.Size = UDim2.fromScale(etat.progression, 1)
		hPourcent.Text = math.floor(etat.progression * 100) .. " %"
		montrerOutil(e.cle, etat.niveaux[e.cle])
	elseif etat.phase == "resultat" then
		local r = etat.resultat
		rEtoiles.Text = etoiles(r.etoiles)
		rReaction.Text = r.client .. " : « " .. r.reaction .. " »"
		rDetail.Text = string.format("Propreté : %d %%\nPayé : %s $%s", math.floor(r.proprete * 100), nombre(r.paye),
			if r.pourboire > 0 then "\nPourboire : +" .. nombre(r.pourboire) .. " $" else "")
		rNouveau.Text = if r.nouveau then "🎉 Nouveau quartier débloqué : " .. r.nouveau .. " !" else ""
	elseif etat.phase == "offres" and etat.offres then
		for i, o in etat.offres do
			local q = C.Quartiers[o.quartier]
			oTexte[i].quartier.Text = "📍 " .. q.nom
			oTexte[i].client.Text = o.client
			oTexte[i].voiture.Text = "🚗 " .. q.voitures[o.modele].nom
			oTexte[i].salete.Text = C.Salete[o.salete].nom
			oTexte[i].paye.Text = nombre(o.paye) .. " $"
		end
		oProchain.Text = if suivant
			then string.format("🔒 %s : encore %d de réputation. Un lavage 5 étoiles = +%d.", suivant.nom, suivant.reputation - etat.reputation, C.Reputation[5])
			else "Tu travailles pour les clients les plus riches de la ville !"
	end

	for _, article in C.Boutique do
		local l = lignes[article.cle]
		local n = etat.niveaux[article.cle]
		if n >= C.NIVEAU_MAX then
			l.detail.Text = article.niveaux[n] .. " (maximum)"
			l.achat.Text = "MAX"
			l.achat.BackgroundColor3 = GRIS
		else
			l.detail.Text = article.niveaux[n] .. "  →  " .. article.niveaux[n + 1]
			l.achat.Text = nombre(C.PrixNiveau[n]) .. " $"
			l.achat.BackgroundColor3 = if etat.argent >= C.PrixNiveau[n] then VERT else GRIS
		end
	end
end

function ouvrirBoutique()
	boutiqueOuverte = true
	rafraichir()
end
function fermerBoutique()
	boutiqueOuverte = false
	rafraichir()
end

evEtat.OnClientEvent:Connect(function(nouveau)
	etat = nouveau
	rafraichir()
end)

---------------------------------------------------------------
-- TOUCHES
---------------------------------------------------------------
UserInputService.InputBegan:Connect(function(i, dejaUtilise)
	if dejaUtilise then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.ButtonR2 then
		appuie = true
	elseif i.KeyCode == Enum.KeyCode.B or i.KeyCode == Enum.KeyCode.ButtonY then
		if boutiqueOuverte then fermerBoutique() else ouvrirBoutique() end
	elseif i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonX then
		if etat and etat.phase == "travail" then
			evAction:FireServer("suivant")
		end
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.ButtonR2 then
		appuie = false
	end
end)

---------------------------------------------------------------
-- À CHAQUE IMAGE : bouger la main, viser, laver
---------------------------------------------------------------
local dernierEnvoi = 0
RunService.RenderStepped:Connect(function()
	local travail = etat ~= nil and etat.phase == "travail" and not boutiqueOuverte
	local actif = travail and appuie
	local t = os.clock()

	-- Position de la main (elle frotte ou elle vibre)
	local bouge = CFrame.new()
	if actif then
		bouge = if buse then CFrame.new(math.random() * 0.02, math.random() * 0.02, 0)
			else CFrame.new(math.sin(t * 16) * 0.28, math.cos(t * 16) * 0.12, -0.25)
	end
	local base = camera.CFrame * CFrame.new(0.95, -0.75, -1.9) * CFrame.Angles(math.rad(4), math.rad(9), 0) * bouge
	for _, p in pieces do
		p.part.CFrame = base * p.decalage
		p.part.Transparency = if travail then 0 else 1
	end
	if particules then
		particules.Enabled = actif
	end

	-- Viser la voiture au centre de l'écran
	if not travail then return end
	local chantier = workspace.Chantiers:FindFirstChild(tostring(joueur.UserId))
	local lavable = chantier and chantier:FindFirstChild("Lavable")
	if not lavable then return end
	local filtre = RaycastParams.new()
	filtre.FilterType = Enum.RaycastFilterType.Include
	filtre.FilterDescendantsInstances = { lavable }
	local touche = workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * C.Etapes[etat.etape].portee, filtre)
	viseur.BackgroundColor3 = if touche then VERT else BLANC
	if actif and touche and t - dernierEnvoi >= 0.075 then
		dernierEnvoi = t
		evOutil:FireServer(touche.Position)
	end
end)

workspace:WaitForChild("Chantiers")
evAction:FireServer("pret")

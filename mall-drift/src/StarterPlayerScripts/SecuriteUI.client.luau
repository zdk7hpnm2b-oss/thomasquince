--[[
	SecuriteUI  (LocalScript)
	À placer dans : StarterPlayer > StarterPlayerScripts   — nom conseillé : SecuriteUI

	Ce que le joueur voit quand la sécurité s'en mêle :
	  • « LA SÉCURITÉ T'A REPÉRÉ ! » + sirènes 🚨 (1 à 3 selon le nombre de gardes)
	  • les bords de l'écran clignotent en rouge et bleu pendant la poursuite
	  • « TU AS SEMÉ LA SÉCURITÉ ! +XP » quand tu leur échappes
	  • « LE GARDE A GLISSÉ ! 😂 » quand un garde tombe sur le sol mouillé
	  • « ATTRAPÉ ! » puis fondu au noir : retour au garage
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local Ecran = require(ReplicatedStorage:WaitForChild("Ecran")) -- (interface réduite sur les petits écrans)

local joueur = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)

local gui = Instance.new("ScreenGui")
gui.Name = "SecuriteHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.Parent = joueur:WaitForChild("PlayerGui")

-- Bords de l'écran qui clignotent (rouge / bleu, comme un gyrophare)
local bords = {}
for _, info in ipairs({
	{ UDim2.new(1, 0, 0, 26), UDim2.fromScale(0, 0) },
	{ UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 1, -26) },
	{ UDim2.new(0, 26, 1, 0), UDim2.fromScale(0, 0) },
	{ UDim2.new(0, 26, 1, 0), UDim2.new(1, -26, 0, 0) },
}) do
	local f = Instance.new("Frame")
	f.Size = info[1]
	f.Position = info[2]
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.fromRGB(255, 40, 40)
	f.BackgroundTransparency = 1
	f.Parent = gui
	table.insert(bords, f)
end

-- Barre d'alerte en haut au centre
local barre = Instance.new("TextLabel")
barre.AnchorPoint = Vector2.new(0.5, 0)
barre.Size = UDim2.new(0, 420, 0, 44)
barre.Position = UDim2.new(0.5, 0, 0, 52)
barre.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
barre.BackgroundTransparency = 1 -- (pas de bande noire : texte rouge avec un contour noir)
barre.TextColor3 = Color3.fromRGB(255, 80, 80)
barre.TextStrokeTransparency = 0.1
barre.TextStrokeColor3 = Color3.new(0, 0, 0)
barre.Font = Enum.Font.FredokaOne
barre.TextScaled = true
barre.Visible = false
barre.Parent = gui
Instance.new("UICorner", barre).CornerRadius = UDim.new(0, 10)
local margeBarre = Instance.new("UIPadding")
margeBarre.PaddingTop = UDim.new(0, 6)
margeBarre.PaddingBottom = UDim.new(0, 6)
margeBarre.Parent = barre
Ecran.Adapter(barre)

-- Grand message au centre
local grandMessageActuel: TextLabel? = nil
-- Petite bulle en haut au centre, AU-DESSUS du menu (messages du serveur : ami qui cherche
-- une partie, VIP activé, 1er achat x2…)
local guiBulle = Instance.new("ScreenGui")
guiBulle.Name = "BulleMessages"
guiBulle.ResetOnSpawn = false
guiBulle.DisplayOrder = 45
guiBulle.Parent = joueur:WaitForChild("PlayerGui")
local function bulleMenu(texte: string)
	for _, ancienne in ipairs(guiBulle:GetChildren()) do
		ancienne:Destroy()
	end
	local b = Instance.new("TextLabel")
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.Size = UDim2.new(0, 520, 0, 44)
	b.Position = UDim2.new(0.5, 0, 0, 10)
	b.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
	b.BackgroundTransparency = 0.1
	b.TextColor3 = Color3.fromRGB(140, 255, 160)
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = texte
	Instance.new("UICorner", b).CornerRadius = UDim.new(0.5, 0)
	local bord = Instance.new("UIStroke")
	bord.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bord.Color = Color3.fromRGB(140, 255, 160)
	bord.Thickness = 2
	bord.Parent = b
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 9)
	marge.PaddingBottom = UDim.new(0, 9)
	marge.PaddingLeft = UDim.new(0, 18)
	marge.PaddingRight = UDim.new(0, 18)
	marge.Parent = b
	local echelle = Instance.new("UIScale")
	echelle.Scale = Ecran.Facteur()
	echelle.Parent = b
	b.Parent = guiBulle
	task.delay(4, function()
		TweenService:Create(b, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		TweenService:Create(bord, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		task.wait(0.45)
		b:Destroy()
	end)
end

local function grandMessage(texte: string, couleur: Color3, duree: number)
	if grandMessageActuel then
		grandMessageActuel:Destroy() -- (un seul grand message à la fois)
	end
	local l = Instance.new("TextLabel")
	grandMessageActuel = l
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Size = UDim2.new(0.55, 0, 0, 44) -- (plus petit, en haut : ne cache plus la route)
	l.Position = UDim2.fromScale(0.5, 0.3)
	l.BackgroundTransparency = 1
	l.TextColor3 = couleur
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = texte
	l.ZIndex = 5
	local contour = Instance.new("UIStroke")
	contour.Thickness = 3
	contour.Color = Color3.fromRGB(15, 15, 20)
	contour.Parent = l
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.3
	echelle.Parent = l
	l.Parent = gui
	TweenService:Create(echelle, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = Ecran.Facteur() }):Play()
	task.delay(duree, function()
		TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(contour, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		task.wait(0.45)
		l:Destroy()
	end)
end

-- Écran noir (pour le retour au garage après une arrestation)
local noir = Instance.new("Frame")
noir.Size = UDim2.fromScale(1, 1)
noir.BackgroundColor3 = Color3.new(0, 0, 0)
noir.BackgroundTransparency = 1
noir.ZIndex = 10
noir.Parent = gui

local niveauAlerte = 0

local function afficherNiveau(niveau: number)
	niveauAlerte = niveau
	joueur:SetAttribute("Poursuivi", niveau > 0) -- (lu par le script de conduite : boost d'évasion)
	if niveau <= 0 then
		barre.Visible = false
		return
	end
	barre.Visible = not joueur:GetAttribute("Depart") -- (pas par-dessus les feux de départ)
	barre.Text = string.rep("🚨", niveau) .. string.rep("⚪", 3 - niveau) .. "  SÉCURITÉ À TES TROUSSES !"
end

joueur:GetAttributeChangedSignal("Depart"):Connect(function()
	barre.Visible = niveauAlerte > 0 and not joueur:GetAttribute("Depart")
end)

-- Clignotement des bords pendant la poursuite
RunService.RenderStepped:Connect(function()
	if niveauAlerte <= 0 then
		for _, f in ipairs(bords) do
			f.BackgroundTransparency = 1
		end
		return
	end
	local t = os.clock()
	local rouge = math.floor(t * 4) % 2 == 0
	local force = 0.35 + 0.2 * math.sin(t * 12)
	for _, f in ipairs(bords) do
		f.BackgroundColor3 = if rouge then Color3.fromRGB(255, 40, 40) else Color3.fromRGB(40, 90, 255)
		f.BackgroundTransparency = 1 - force * (0.5 + 0.25 * niveauAlerte)
	end
end)

---------------------------------------------------------------------
-- 💓 TENSION : quand un policier se rapproche, le cœur bat de plus en plus vite
-- (contour rouge qui pulse en « boum-boum », + « !! » au centre)
---------------------------------------------------------------------
local camera = workspace.CurrentCamera
local vignette = {}
for _, info in ipairs({
	{ UDim2.new(1, 0, 0.22, 0), UDim2.fromScale(0, 0), 90 },
	{ UDim2.new(1, 0, 0.22, 0), UDim2.fromScale(0, 0.78), -90 },
	{ UDim2.new(0.16, 0, 1, 0), UDim2.fromScale(0, 0), 0 },
	{ UDim2.new(0.16, 0, 1, 0), UDim2.fromScale(0.84, 0), 180 },
}) do
	local f = Instance.new("Frame")
	f.Size = info[1]
	f.Position = info[2]
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.fromRGB(200, 0, 20)
	f.BackgroundTransparency = 1
	f.ZIndex = 2
	f.Parent = gui
	local d = Instance.new("UIGradient") -- rouge au bord, transparent vers le centre
	d.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	d.Rotation = info[3]
	d.Parent = f
	table.insert(vignette, f)
end
local alerteProche = Instance.new("TextLabel")
alerteProche.AnchorPoint = Vector2.new(0.5, 0)
alerteProche.Size = UDim2.fromOffset(90, 70)
alerteProche.Position = UDim2.new(0.5, 0, 0, 138) -- (juste sous la barre d'alerte : recalculé selon l'écran)
alerteProche.BackgroundTransparency = 1
alerteProche.Font = Enum.Font.FredokaOne
alerteProche.TextScaled = true
alerteProche.TextColor3 = Color3.fromRGB(255, 60, 60)
alerteProche.Text = "!!"
alerteProche.Visible = false
alerteProche.ZIndex = 3
alerteProche.Parent = gui
local contourProche = Instance.new("UIStroke")
contourProche.Thickness = 3
contourProche.Color = Color3.new(1, 1, 1)
contourProche.Parent = alerteProche
local echelleProche = Instance.new("UIScale")
echelleProche.Parent = alerteProche

local function maPosition(): Vector3?
	local perso = joueur.Character
	local h = perso and perso:FindFirstChildOfClass("Humanoid")
	local siege = h and h.SeatPart
	if siege then
		return siege.Position
	end
	local racine = perso and perso:FindFirstChild("HumanoidRootPart") :: BasePart?
	return racine and racine.Position or nil
end

-- Caméra « sûre » : si un mur, un plafond ou le plancher du 1er étage est entre la scène et
-- la caméra voulue, la caméra s'arrête juste devant (avant, elle traversait le plancher de
-- l'étage pendant la cinématique d'arrestation → on voyait à travers).
local rayonCameraSure = RaycastParams.new()
rayonCameraSure.FilterType = Enum.RaycastFilterType.Exclude
local function cameraSure(cible: Vector3, voulu: Vector3): Vector3
	local exclus: { Instance } = {}
	if joueur.Character then
		table.insert(exclus, joueur.Character)
	end
	for _, nom in ipairs({ "KartsJoueurs", "BotsManche", "Securite", "KartsDemoMenu", "ChronoPortes" }) do
		local d = workspace:FindFirstChild(nom)
		if d then
			table.insert(exclus, d)
		end
	end
	rayonCameraSure.FilterDescendantsInstances = exclus
	local depart = cible + Vector3.new(0, 1.5, 0)
	local r = workspace:Raycast(depart, voulu - depart, rayonCameraSure)
	if r and r.Instance.CanCollide then
		return r.Position + (depart - voulu).Unit * 1.2
	end
	return voulu
end

-- Distance du policier le plus proche (police du mall en kart, ou police en ligne)
local function policierLePlusProche(moi: Vector3): number
	local meilleur = math.huge
	local monRole = joueur:GetAttribute("Role")
	if monRole == "Police" or monRole == "Battle" or monRole == "Chrono" or joueur:GetAttribute("EnTuto") then
		return meilleur
	end
	local securite = workspace:FindFirstChild("Securite")
	if securite and monRole == nil then
		for _, g in ipairs(securite:GetChildren()) do
			local racine = g:FindFirstChild("HumanoidRootPart") :: BasePart?
			if racine and g:FindFirstChild("KartPolice", true) then
				meilleur = math.min(meilleur, (racine.Position - moi).Magnitude)
			end
		end
	end
	if monRole == "Fugitif" then
		for _, nom in ipairs({ "KartsJoueurs", "BotsManche" }) do
			local dossier = workspace:FindFirstChild(nom)
			if dossier then
				for _, m in ipairs(dossier:GetChildren()) do
					if m:IsA("Model") and m:GetAttribute("Role") == "Police" then
						local p = m:GetPivot().Position
						meilleur = math.min(meilleur, (p - moi).Magnitude)
					end
				end
			end
		end
	end
	return meilleur
end

local phaseCoeur = 0
local prochaineVerif = 0
local tension = 0 -- 0 = calme, 1 = le policier est collé à toi
RunService.RenderStepped:Connect(function(dt)
	local maintenant = os.clock()
	if maintenant > prochaineVerif then
		prochaineVerif = maintenant + 0.2
		local moi = maPosition()
		local d = if moi then policierLePlusProche(moi) else math.huge
		tension = math.clamp((45 - d) / (45 - 8), 0, 1)
	end
	if tension <= 0 then
		for _, f in ipairs(vignette) do
			f.BackgroundTransparency = 1
		end
		alerteProche.Visible = false
		return
	end
	-- Le cœur bat de 80 à 190 battements par minute selon la proximité
	local bpm = 80 + 110 * tension
	phaseCoeur = (phaseCoeur + dt * bpm / 60) % 1
	-- « boum-boum » : deux pulsations rapprochées à chaque battement
	local pulse = math.max(math.exp(-((phaseCoeur - 0.05) ^ 2) / 0.002), 0.7 * math.exp(-((phaseCoeur - 0.22) ^ 2) / 0.002))
	for _, f in ipairs(vignette) do
		f.BackgroundTransparency = 1 - (0.25 + 0.55 * pulse) * tension
	end
	local f = Ecran.Facteur()
	alerteProche.Visible = tension > 0.45 and not joueur:GetAttribute("Depart")
	alerteProche.Position = UDim2.new(0.5, 0, 0, 48 + 90 * f)
	echelleProche.Scale = (1 + 0.35 * pulse) * f
end)

---------------------------------------------------------------------
-- 🚔 L'ARRESTATION : gyrophares en rafale, caméra qui se jette sur toi,
-- barreaux de prison qui tombent et tampon « ATTRAPÉ ! » qui s'écrase
---------------------------------------------------------------------
local stroboscope = Instance.new("Frame")
stroboscope.Size = UDim2.fromScale(1, 1)
stroboscope.BackgroundColor3 = Color3.fromRGB(255, 40, 40)
stroboscope.BackgroundTransparency = 1
stroboscope.BorderSizePixel = 0
stroboscope.ZIndex = 6
stroboscope.Parent = gui
local barreaux = {}
for i = 1, 9 do
	local b = Instance.new("Frame")
	b.AnchorPoint = Vector2.new(0.5, 1)
	b.Size = UDim2.new(0, 26, 1, 0)
	b.Position = UDim2.new(i / 10, 0, 0, 0)
	b.BackgroundColor3 = Color3.fromRGB(40, 42, 48)
	b.BorderSizePixel = 0
	b.Visible = false
	b.ZIndex = 7
	b.Parent = gui
	local reflet = Instance.new("UIGradient")
	reflet.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(60, 62, 70)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(170, 175, 185)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 42, 48)),
	})
	reflet.Parent = b
	table.insert(barreaux, b)
end
local tampon = Instance.new("TextLabel")
tampon.AnchorPoint = Vector2.new(0.5, 0.5)
tampon.Size = UDim2.new(0.7, 0, 0, 120)
tampon.Position = UDim2.fromScale(0.5, 0.42)
tampon.BackgroundTransparency = 1
tampon.Font = Enum.Font.FredokaOne
tampon.TextScaled = true
tampon.TextColor3 = Color3.fromRGB(255, 50, 50)
tampon.Text = "🚔 ATTRAPÉ !"
tampon.Visible = false
tampon.ZIndex = 8
tampon.Parent = gui
local contourTampon = Instance.new("UIStroke")
contourTampon.Thickness = 6
contourTampon.Color = Color3.new(1, 1, 1)
contourTampon.Parent = tampon
local echelleTampon = Instance.new("UIScale")
echelleTampon.Parent = tampon
local sousTampon = Instance.new("TextLabel")
sousTampon.AnchorPoint = Vector2.new(0.5, 0)
sousTampon.Size = UDim2.new(0.6, 0, 0, 40)
sousTampon.Position = UDim2.fromScale(0.5, 0.53)
sousTampon.BackgroundTransparency = 1
sousTampon.Font = Enum.Font.FredokaOne
sousTampon.TextScaled = true
sousTampon.TextColor3 = Color3.new(1, 1, 1)
sousTampon.Visible = false
sousTampon.ZIndex = 8
sousTampon.Parent = gui
local contourSous = Instance.new("UIStroke")
contourSous.Thickness = 3
contourSous.Parent = sousTampon

-- 🎬 CINÉMATIQUE D'ARRESTATION (≈ 3,4 s) : PLUS RIEN D'AUTRE À L'ÉCRAN
--   0) impact : flash blanc, la caméra « encaisse »
--   1) ralenti : la caméra tourne lentement autour de toi, gyrophares rouge / bleu
--   2) contrechamp : par-dessus l'épaule du policier, on se rapproche de toi
--   3) plongée : vue du dessus, les barreaux tombent, tampon « ATTRAPÉ ! »
local DUREE_CINEMATIQUE = 3.4
joueur:SetAttribute("DureeCinematiqueArrestation", DUREE_CINEMATIQUE)
local bandesCinema = {}
for _, haut in ipairs({ true, false }) do
	local b = Instance.new("Frame")
	b.AnchorPoint = Vector2.new(0, if haut then 1 else 0)
	b.Size = UDim2.new(1, 0, 0.13, 0)
	b.Position = UDim2.fromScale(0, if haut then 0 else 1)
	b.BackgroundColor3 = Color3.new(0, 0, 0)
	b.BorderSizePixel = 0
	b.Visible = false
	b.ZIndex = 9
	b.Parent = gui
	table.insert(bandesCinema, { cadre = b, haut = haut })
end
local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.ZIndex = 9
flash.Parent = gui
-- 🔊 Les sons de la police (sous licence Roblox / Pro Sound Effects)
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local SONS = Config.Sons or {}
local sonsCinematique: { Sound } = {}
local function sonUnique(id: string?, volume: number)
	if not id or id == "" then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.SoundGroup = Config.GroupeSon("Effets")
	s.Parent = game:GetService("SoundService")
	s:Play()
	table.insert(sonsCinematique, s)
	s.Ended:Connect(function()
		s:Destroy()
	end)
	game:GetService("Debris"):AddItem(s, 10)
end
task.spawn(function() -- (chargés à l'avance : chaque son tombe pile au bon moment)
	local liste = {}
	for _, cle in ipairs({ "Sirene", "SireneCoup", "Menottes", "Radio", "Barreaux", "Tampon" }) do
		if SONS[cle] then
			local son = Instance.new("Sound") -- (un son se précharge via un objet Sound, pas son adresse)
			son.SoundId = SONS[cle]
			table.insert(liste, son)
		end
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(liste)
	end)
end)

-- 📸 LA FICHE DE POLICE : ta photo d'identité judiciaire (avec la toise derrière),
-- ton nom, un numéro de dossier et le motif de l'arrestation. Le tampon s'écrase dessus.
local fiche = Instance.new("Frame")
fiche.AnchorPoint = Vector2.new(0.5, 0.5)
fiche.Size = UDim2.fromOffset(460, 270)
fiche.Position = UDim2.fromScale(0.5, 0.5)
fiche.BackgroundColor3 = Color3.fromRGB(245, 240, 226)
fiche.Visible = false
fiche.ZIndex = 8
fiche.Parent = gui
Ecran.Adapter(fiche)
Instance.new("UICorner", fiche).CornerRadius = UDim.new(0, 10)
local enTeteFiche = Instance.new("TextLabel")
enTeteFiche.Size = UDim2.new(1, 0, 0, 38)
enTeteFiche.BackgroundColor3 = Color3.fromRGB(25, 45, 110)
enTeteFiche.TextColor3 = Color3.new(1, 1, 1)
enTeteFiche.Font = Enum.Font.FredokaOne
enTeteFiche.TextScaled = true
enTeteFiche.Text = "🚓 POLICE DU MALL"
enTeteFiche.ZIndex = 9
enTeteFiche.Parent = fiche
Instance.new("UICorner", enTeteFiche).CornerRadius = UDim.new(0, 10)
do
	local m = Instance.new("UIPadding")
	m.PaddingTop = UDim.new(0, 6)
	m.PaddingBottom = UDim.new(0, 6)
	m.Parent = enTeteFiche
end
-- La toise (lignes de taille) derrière la photo
local toise = Instance.new("Frame")
toise.Size = UDim2.fromOffset(170, 200)
toise.Position = UDim2.fromOffset(18, 52)
toise.BackgroundColor3 = Color3.fromRGB(70, 74, 84)
toise.ZIndex = 9
toise.Parent = fiche
for i = 1, 7 do
	local ligne = Instance.new("Frame")
	ligne.Size = UDim2.new(1, 0, 0, 2)
	ligne.Position = UDim2.fromOffset(0, i * 25)
	ligne.BackgroundColor3 = Color3.fromRGB(200, 200, 205)
	ligne.BackgroundTransparency = 0.4
	ligne.BorderSizePixel = 0
	ligne.ZIndex = 10
	ligne.Parent = toise
end
local photo = Instance.new("ImageLabel")
photo.Size = UDim2.fromOffset(170, 170)
photo.Position = UDim2.fromOffset(0, 30)
photo.BackgroundTransparency = 1
photo.ZIndex = 11
photo.Parent = toise
task.spawn(function()
	local ok, image = pcall(function()
		return Players:GetUserThumbnailAsync(joueur.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size180x180)
	end)
	if ok and image then
		photo.Image = image
	end
end)
local function ligneFiche(y: number, taille: number, couleur: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, -222, 0, taille)
	l.Position = UDim2.fromOffset(206, y)
	l.BackgroundTransparency = 1
	l.TextColor3 = couleur
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.ZIndex = 9
	l.Parent = fiche
	return l
end
local nomFiche = ligneFiche(56, 34, Color3.fromRGB(25, 25, 30))
nomFiche.Text = joueur.DisplayName
nomFiche:SetAttribute("SansTraduction", true)
local dossierFiche = ligneFiche(98, 22, Color3.fromRGB(90, 90, 100))
local motifFiche = ligneFiche(132, 44, Color3.fromRGB(180, 30, 40))
local parFiche = ligneFiche(186, 22, Color3.fromRGB(90, 90, 100))
local MOTIFS = {
	"Motif : excès de drift",
	"Motif : délit de fuite en kart",
	"Motif : dérapage dans le food court",
	"Motif : course poursuite dans le mall",
	"Motif : trop de style au volant",
}

local PROPRES = { [stroboscope] = true, [tampon] = true, [sousTampon] = true, [noir] = true, [flash] = true, [fiche] = true }
for _, b in ipairs(barreaux) do
	PROPRES[b] = true
end
for _, b in ipairs(bandesCinema) do
	PROPRES[b.cadre] = true
end

-- Le policier le plus proche (garde du mall, ou police en ligne) : sa position
local function positionPolicier(moi: Vector3): Vector3?
	local meilleur, pos = math.huge, nil
	local securite = workspace:FindFirstChild("Securite")
	if securite then
		for _, g in ipairs(securite:GetChildren()) do
			local racine = g:FindFirstChild("HumanoidRootPart") :: BasePart?
			if racine and (racine.Position - moi).Magnitude < meilleur then
				meilleur, pos = (racine.Position - moi).Magnitude, racine.Position
			end
		end
	end
	for _, nom in ipairs({ "KartsJoueurs", "BotsManche" }) do
		local dossier = workspace:FindFirstChild(nom)
		if dossier then
			for _, m in ipairs(dossier:GetChildren()) do
				if m:IsA("Model") and m:GetAttribute("Role") == "Police" then
					local p = m:GetPivot().Position
					if (p - moi).Magnitude < meilleur then
						meilleur, pos = (p - moi).Magnitude, p
					end
				end
			end
		end
	end
	return if meilleur < 60 then pos else nil
end

local enArrestation = false
local function animationArrestation(parQui: string?, avecFondu: boolean)
	if enArrestation then
		return
	end
	enArrestation = true
	local debut = os.clock()
	local champAvant = camera.FieldOfView
	-- 1) On cache TOUT le reste : HUD, score, menus, chat, liste des joueurs…
	local guisCaches: { [ScreenGui]: boolean } = {}
	local elementsCaches: { [GuiObject]: boolean } = {}
	local playerGui = joueur:FindFirstChildOfClass("PlayerGui")
	local function toutCacher()
		if playerGui then
			for _, g in ipairs(playerGui:GetChildren()) do
				if g:IsA("ScreenGui") and g ~= gui and g.Enabled then
					guisCaches[g] = true
					g.Enabled = false
				end
			end
		end
		for _, c in ipairs(gui:GetChildren()) do
			if c:IsA("GuiObject") and not PROPRES[c] and c.Visible then
				elementsCaches[c] = true
				c.Visible = false
			end
		end
	end
	toutCacher()
	local coreOk = pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
	-- Gyrophares : une vraie lumière rouge / bleue qui éclaire la scène
	local lumiere = Instance.new("Part")
	lumiere.Name = "GyrophareCinematique"
	lumiere.Size = Vector3.new(0.2, 0.2, 0.2)
	lumiere.Transparency = 1
	lumiere.Anchored = true
	lumiere.CanCollide = false
	lumiere.CanQuery = false
	lumiere.CanTouch = false
	lumiere.Parent = workspace
	local gyro = Instance.new("PointLight")
	gyro.Range = 26
	gyro.Brightness = 6
	gyro.Parent = lumiere

	-- Points de départ de la scène (on les fige : la caméra ne doit pas « sauter »)
	local moi0 = maPosition() or camera.Focus.Position
	local flic0 = positionPolicier(moi0)
	local cote = if flic0 then (moi0 - flic0) * Vector3.new(1, 0, 1) else camera.CFrame.LookVector * Vector3.new(-1, 0, -1)
	if cote.Magnitude < 0.1 then
		cote = Vector3.new(0, 0, 1)
	end
	cote = cote.Unit
	local angleDepart = math.atan2(cote.Z, cote.X) + math.rad(70)

	-- Bandes noires de cinéma qui arrivent
	for _, b in ipairs(bandesCinema) do
		b.cadre.Visible = true
		b.cadre.Position = UDim2.fromScale(0, if b.haut then 0 else 1)
		TweenService:Create(b.cadre, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0, if b.haut then 0.13 else 0.87) }):Play()
	end
	-- Sons : coup de sirène, clic des menottes, radio de la police
	joueur:SetAttribute("CinematiqueArrestation", true) -- (le moteur du kart se fait discret)
	sonUnique(SONS.SireneCoup, 0.7)
	task.delay(0.35, sonUnique, SONS.Menottes, 0.9)
	task.delay(1.35, sonUnique, SONS.Radio, 0.55)
	-- Impact : flash blanc
	flash.BackgroundTransparency = 0.1
	TweenService:Create(flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()

	local function adoucir(x: number): number
		x = math.clamp(x, 0, 1)
		return x * x * (3 - 2 * x)
	end
	RunService:BindToRenderStep("CameraArrestation", Enum.RenderPriority.Camera.Value + 30, function()
		local t = os.clock() - debut
		if t > DUREE_CINEMATIQUE + 1.5 then
			return
		end
		toutCacher() -- (si un autre script réaffiche quelque chose pendant la scène)
		local moi = maPosition() or moi0
		local flic = positionPolicier(moi) or flic0
		-- Gyrophares : rouge / bleu en alternance rapide, sur le policier (ou au-dessus de toi)
		local rouge = math.floor(t * 7) % 2 == 0
		gyro.Color = if rouge then Color3.fromRGB(255, 30, 30) else Color3.fromRGB(40, 80, 255)
		lumiere.Position = (flic or moi) + Vector3.new(0, 4, 0)
		stroboscope.BackgroundColor3 = gyro.Color
		stroboscope.BackgroundTransparency = 0.88 + 0.06 * math.sin(t * 20)
		local cfCam: CFrame
		if t < 1.35 then
			-- Plan 1 : ralenti, la caméra tourne autour de toi (basse, dramatique)
			local a = angleDepart + math.rad(55) * adoucir(t / 1.35)
			local rayon = 10 - 2.5 * adoucir(t / 1.35)
			local pos = cameraSure(moi, moi + Vector3.new(math.cos(a) * rayon, 2.6, math.sin(a) * rayon))
			cfCam = CFrame.lookAt(pos, moi + Vector3.new(0, 1.2, 0))
			camera.FieldOfView = champAvant - 18 + 6 * math.min(t / 0.2, 1)
			-- (petite secousse au moment de l'impact seulement)
			local choc = math.max(0, 1 - t / 0.4)
			cfCam = cfCam * CFrame.new((math.random() - 0.5) * choc, (math.random() - 0.5) * choc, 0)
		elseif t < 2.4 then
			-- Plan 2 : contrechamp par-dessus l'épaule du policier, on se rapproche de toi
			local a = adoucir((t - 1.35) / 1.05)
			local source = flic or (moi + cote * -9)
			local axe = (moi - source) * Vector3.new(1, 0, 1)
			axe = if axe.Magnitude > 0.1 then axe.Unit else cote
			local droite = axe:Cross(Vector3.yAxis)
			local pos = cameraSure(moi, source - axe * (4 - 2 * a) + droite * 2.2 + Vector3.new(0, 3.2, 0))
			cfCam = CFrame.lookAt(pos, moi + Vector3.new(0, 1.3, 0))
			camera.FieldOfView = champAvant - 22 - 8 * a
		else
			-- Plan 3 : plongée, la caméra monte au-dessus de toi en tournant
			local a = adoucir((t - 2.4) / 1.0)
			-- (montée bornée à +18 : le plancher du 1er étage est à +24 du sol)
			local pos = cameraSure(moi, moi + Vector3.new(math.cos(angleDepart) * (3 - 2 * a), 9 + 9 * a, math.sin(angleDepart) * (3 - 2 * a)))
			cfCam = CFrame.lookAt(pos, moi) * CFrame.Angles(0, 0, a * 0.6)
			camera.FieldOfView = champAvant - 10
		end
		camera.CFrame = cfCam
	end)

	-- Plan 3 : les barreaux de prison tombent et rebondissent
	task.delay(2.4, function()
		sonUnique(SONS.Barreaux, 0.75)
		for i, b in ipairs(barreaux) do
			b.Visible = true
			b.Position = UDim2.new(i / 10, 0, 0, 0)
			task.delay(i * 0.025, function()
				TweenService:Create(b, TweenInfo.new(0.45, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { Position = UDim2.new(i / 10, 0, 1, 0) }):Play()
			end)
		end
	end)
	-- Le tampon « ATTRAPÉ ! » s'écrase (de très gros à normal, un peu penché)
	-- La fiche de police arrive (flash photo), puis le tampon s'écrase dessus
	task.delay(2.5, function()
		dossierFiche.Text = ("Dossier n° %d"):format(math.random(1000, 9999))
		motifFiche.Text = MOTIFS[math.random(1, #MOTIFS)]
		parFiche.Text = if parQui then ("Arrêté par : %s"):format(parQui) else "Arrêté par : la sécurité du mall"
		fiche.Visible = true
		fiche.Rotation = 8
		fiche.Position = UDim2.fromScale(0.5, 1.4)
		TweenService:Create(fiche, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.52), Rotation = -3 }):Play()
	end)
	task.delay(2.75, function()
		sonUnique(SONS.Tampon, 1)
		tampon.ZIndex = 12
		tampon.Position = UDim2.fromScale(0.58, 0.6)
		tampon.Size = UDim2.new(0.42, 0, 0, 90)
		tampon.Visible = true
		tampon.TextTransparency = 0
		contourTampon.Transparency = 0
		tampon.Rotation = -14
		echelleTampon.Scale = 3.2
		TweenService:Create(echelleTampon, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1 }):Play()
		TweenService:Create(tampon, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Rotation = -8 }):Play()
		flash.BackgroundTransparency = 0.5
		TweenService:Create(flash, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	end)
	-- 💡 L'astuce : un kart plus rapide sème la police (donne envie de progresser / d'acheter)
	task.delay(1.8, function()
		sousTampon.Text = "💡 Un kart plus rapide sème la police : GARAGE !"
		sousTampon.Size = UDim2.new(0.8, 0, 0, 34)
		sousTampon.Position = UDim2.fromScale(0.5, 0.86)
		sousTampon.TextColor3 = Color3.fromRGB(255, 220, 90)
		sousTampon.ZIndex = 13
		sousTampon.Visible = true
	end)
	-- Fin : fondu au noir, puis on rend l'écran (le serveur ramène au garage pendant le noir :
	-- on part alors DIRECTEMENT au menu, sans passer par le garage)
	task.delay(DUREE_CINEMATIQUE, function()
		TweenService:Create(noir, TweenInfo.new(0.3), { BackgroundTransparency = 0 }):Play()
		task.wait(0.35)
		RunService:UnbindFromRenderStep("CameraArrestation")
		camera.FieldOfView = champAvant
		lumiere:Destroy()
		stroboscope.BackgroundTransparency = 1
		tampon.Visible = false
		sousTampon.Visible = false
		fiche.Visible = false
		joueur:SetAttribute("CinematiqueArrestation", nil)
		for _, son in ipairs(sonsCinematique) do
			if son.Parent then
				TweenService:Create(son, TweenInfo.new(0.5), { Volume = 0 }):Play()
			end
		end
		table.clear(sonsCinematique)
		for _, b in ipairs(barreaux) do
			b.Visible = false
		end
		for _, b in ipairs(bandesCinema) do
			b.cadre.Visible = false
		end
		for g in pairs(guisCaches) do
			if g.Parent then
				g.Enabled = true
			end
		end
		for c in pairs(elementsCaches) do
			if c.Parent then
				c.Visible = true
			end
		end
		if coreOk then
			pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
			end)
		end
		if avecFondu then
			task.wait(0.6) -- (le temps que le serveur te sorte du kart)
			joueur:SetAttribute("RetourMenu", "direct")
			task.wait(0.4)
		elseif joueur:GetAttribute("Role") ~= nil then
			-- EN LIGNE : pendant le choix (réapparaître / vengeance) et avant le mode spectateur,
			-- la caméra reste en hauteur et tourne lentement au-dessus de la scène de
			-- l'arrestation. On ne voit JAMAIS le garage (le personnage y attend, à l'abri).
			local debutAttente = os.clock()
			local centre = moi0
			camera.CameraType = Enum.CameraType.Scriptable
			RunService:BindToRenderStep("CameraAttenteArrestation", Enum.RenderPriority.Camera.Value + 25, function()
				local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
				local auVolant = h ~= nil and h.SeatPart ~= nil
				if auVolant or joueur:GetAttribute("Role") == nil or joueur:GetAttribute("Spectateur") or os.clock() - debutAttente > 30 then
					RunService:UnbindFromRenderStep("CameraAttenteArrestation")
					if not auVolant and not joueur:GetAttribute("Spectateur") then
						camera.CameraType = Enum.CameraType.Custom
					end
					return
				end
				local a = (os.clock() - debutAttente) * 0.12
				camera.CameraType = Enum.CameraType.Scriptable
				-- (sous le plancher de l'étage et jamais à travers un mur)
				local posOrbite = cameraSure(centre, centre + Vector3.new(math.cos(a) * 26, 15, math.sin(a) * 26))
				camera.CFrame = CFrame.lookAt(posOrbite, centre)
			end)
			task.wait(0.3) -- (la caméra est en place avant que le noir s'efface)
		end
		TweenService:Create(noir, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
		enArrestation = false
	end)
end

---------------------------------------------------------------------
-- 🚨 LA SIRÈNE QUI TE SUIT : pendant une poursuite (sécurité du mall à tes trousses,
-- ou tu es FUGITIF et un policier est près de toi), la sirène vient de la police :
-- elle se rapproche, passe à gauche / à droite et s'éloigne quand tu la sèmes.
---------------------------------------------------------------------
do
	local ancre = Instance.new("Attachment")
	ancre.Name = "SirenePoursuite"
	ancre.Parent = workspace.Terrain
	local sirene = Instance.new("Sound")
	sirene.SoundId = SONS.Sirene or ""
	sirene.Looped = true
	sirene.Volume = 0
	sirene.RollOffMinDistance = 25
	sirene.RollOffMaxDistance = 180
	sirene.SoundGroup = Config.GroupeSon("Effets")
	sirene.Parent = ancre
	local function region()
		if sirene.TimeLength > 4 then
			sirene.PlaybackRegionsEnabled = true
			sirene.LoopRegion = NumberRange.new(sirene.TimeLength * 0.1, sirene.TimeLength * 0.9)
		end
	end
	sirene.Loaded:Connect(region)
	region()
	local volume, voulu, prochainScan = 0, 0, 0
	local cible: Vector3? = nil
	RunService.Heartbeat:Connect(function(dt)
		local maintenant = os.clock()
		if maintenant > prochainScan then
			prochainScan = maintenant + 0.2
			voulu, cible = 0, nil
			local moi = maPosition()
			local poursuivi = niveauAlerte > 0 or joueur:GetAttribute("Role") == "Fugitif"
			if moi and poursuivi and not enArrestation and not joueur:GetAttribute("Spectateur") then
				local flic = positionPolicier(moi)
				if flic then
					cible = flic + Vector3.new(0, 3, 0)
					voulu = 0.6
				elseif niveauAlerte > 0 then
					-- (repéré mais personne en vue : la sirène est derrière toi, plus loin)
					cible = moi - camera.CFrame.LookVector * Vector3.new(1, 0, 1) * 30 + Vector3.new(0, 3, 0)
					voulu = 0.35
				end
			end
		end
		if cible then
			ancre.WorldPosition = ancre.WorldPosition:Lerp(cible, math.clamp(dt * 6, 0, 1))
		end
		volume += (voulu - volume) * math.clamp(dt * (if voulu > volume then 4 else 1.5), 0, 1)
		sirene.Volume = volume
		if volume > 0.01 and not sirene.IsPlaying then
			sirene:Play()
		elseif volume <= 0.01 and voulu == 0 and sirene.IsPlaying then
			sirene:Stop()
		end
	end)
end

-- Mode en ligne : PartieUI demande l'animation (vie perdue / plus de vies)
joueur:GetAttributeChangedSignal("AnimArrestation"):Connect(function()
	local valeur = joueur:GetAttribute("AnimArrestation")
	if type(valeur) == "string" and valeur ~= "" then
		local parQui = string.match(valeur, "^(.-)|")
		animationArrestation(parQui, false)
	end
end)

remotes:WaitForChild("Alerte", 120).OnClientEvent:Connect(function(info)
	if type(info) ~= "table" then
		return
	end
	if info.etat == "repere" then
		afficherNiveau(info.niveau or 1)
		grandMessage("🚨 LA SÉCURITÉ T'A REPÉRÉ ! 🚨", Color3.fromRGB(255, 70, 70), 1.2)
	elseif info.etat == "niveau" then
		local avant = niveauAlerte
		afficherNiveau(info.niveau or 0)
		-- (les renforts se voient déjà sur la barre 🚨 en haut : pas de texte en plus)
		local _ = avant
	elseif info.etat == "seme" then
		afficherNiveau(0)
		grandMessage(("TU AS SEMÉ LA SÉCURITÉ ! 😎  +%d XP"):format(info.bonus or 0), Color3.fromRGB(110, 255, 140), 1.6)
	elseif info.etat == "message" then
		-- (menu ouvert : le grand message serait CACHÉ sous le menu → petite bulle au-dessus)
		local hud = joueur:FindFirstChild("PlayerGui") and joueur.PlayerGui:FindFirstChild("PartieHUD")
		local menu = hud and hud:FindFirstChild("Menu")
		if menu and menu:IsA("GuiObject") and menu.Visible then
			bulleMenu(tostring(info.texte or ""))
		else
			grandMessage(tostring(info.texte or ""), Color3.fromRGB(110, 255, 140), 2.4)
		end
	elseif info.etat == "glisse" then
		grandMessage(("LE GARDE A GLISSÉ ! 😂  +%d XP"):format(info.bonus or 0), Color3.fromRGB(120, 210, 255), 1.8)
	elseif info.etat == "attrape" then
		afficherNiveau(0)
		animationArrestation(nil, true) -- (gyrophares, barreaux, tampon, puis fondu au noir)
	end
end)

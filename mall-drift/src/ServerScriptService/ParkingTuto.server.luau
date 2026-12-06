--[[
	ParkingTuto (Script, dans ServerScriptService)

	LE PARKING SOUTERRAIN DU GOLDEN MALL (niveau P1) : un petit circuit à part,
	juste pour le TUTO (apprendre à accélérer, tourner, drifter, booster).
	  • une boucle autour d'un îlot central (voitures garées, piliers)
	  • des cônes dans les virages et un slalom dans la ligne droite du fond
	  • ligne de départ à damier, flèches au sol, néons au plafond, enseignes dorées
	Le serveur (MallDriftServer) y pose le kart du tuto grâce à la pièce « DepartTuto ».
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))

local TYPE = Config.TypeDePlace()
if TYPE ~= "Lobby" and TYPE ~= "ToutEnUn" then
	return -- (pas de tuto dans les places des modes de jeu)
end

local SOL = 1
local C = Vector3.new(1500, SOL, 0) -- (loin du mall : on ne le voit jamais depuis la map)
local DX, DZ = 85, 58 -- demi-taille du parking
local HAUT = 16 -- hauteur sous plafond
local ILOT_X, ILOT_Z = 42, 14 -- demi-taille de l'îlot central

local OR = Color3.fromRGB(255, 195, 50)
local JAUNE = Color3.fromRGB(255, 205, 0)
local BLANC = Color3.fromRGB(235, 235, 235)

local dossier = Instance.new("Folder")
dossier.Name = "ParkingTuto"
dossier.Parent = workspace

local function bloc(taille: Vector3, position: Vector3, couleur: Color3, matiere: Enum.Material?, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = taille
	p.Position = C + position
	p.Color = couleur
	p.Material = matiere or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent or dossier
	return p
end

-- Peinture au sol (sans collision, juste au-dessus du béton)
local function peinture(taille: Vector2, position: Vector2, couleur: Color3, rotation: number?): Part
	local p = bloc(Vector3.new(taille.X, 0.05, taille.Y), Vector3.new(position.X, 0.03, position.Y), couleur)
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	if rotation then
		p.CFrame = CFrame.new(p.Position) * CFrame.Angles(0, math.rad(rotation), 0)
	end
	return p
end

---------------------------------------------------------------------
-- Le béton : sol, plafond, murs
---------------------------------------------------------------------
bloc(Vector3.new(DX * 2 + 4, 2, DZ * 2 + 4), Vector3.new(0, -1, 0), Color3.fromRGB(72, 74, 80), Enum.Material.Concrete)
local plafond = bloc(Vector3.new(DX * 2 + 4, 2, DZ * 2 + 4), Vector3.new(0, HAUT + 1, 0), Color3.fromRGB(52, 52, 58), Enum.Material.Concrete)
plafond.CastShadow = false
for _, m in ipairs({
	{ Vector3.new(DX * 2 + 4, HAUT, 2), Vector3.new(0, HAUT / 2, -DZ - 1) },
	{ Vector3.new(DX * 2 + 4, HAUT, 2), Vector3.new(0, HAUT / 2, DZ + 1) },
	{ Vector3.new(2, HAUT, DZ * 2 + 4), Vector3.new(-DX - 1, HAUT / 2, 0) },
	{ Vector3.new(2, HAUT, DZ * 2 + 4), Vector3.new(DX + 1, HAUT / 2, 0) },
}) do
	bloc(m[1], m[2], Color3.fromRGB(96, 96, 104), Enum.Material.Concrete)
	-- Bas des murs : bande jaune et noire (comme un vrai parking), filet doré au-dessus
	local bas = bloc(Vector3.new(math.max(m[1].X - 0.2, 2.2), 1.6, math.max(m[1].Z - 0.2, 2.2)), Vector3.new(m[2].X, 0.8, m[2].Z), JAUNE)
	bas.CanCollide = false
	local filet = bloc(Vector3.new(math.max(m[1].X - 0.2, 2.3), 0.35, math.max(m[1].Z - 0.2, 2.3)), Vector3.new(m[2].X, 5, m[2].Z), OR, Enum.Material.Neon)
	filet.CanCollide = false
end

---------------------------------------------------------------------
-- L'îlot central : bordure jaune, piliers, voitures garées
---------------------------------------------------------------------
bloc(Vector3.new(ILOT_X * 2, 0.8, ILOT_Z * 2), Vector3.new(0, 0.4, 0), Color3.fromRGB(100, 100, 106), Enum.Material.Concrete)
for _, b in ipairs({
	{ Vector3.new(ILOT_X * 2 + 1, 0.9, 1), Vector3.new(0, 0.45, -ILOT_Z) },
	{ Vector3.new(ILOT_X * 2 + 1, 0.9, 1), Vector3.new(0, 0.45, ILOT_Z) },
	{ Vector3.new(1, 0.9, ILOT_Z * 2 + 1), Vector3.new(-ILOT_X, 0.45, 0) },
	{ Vector3.new(1, 0.9, ILOT_Z * 2 + 1), Vector3.new(ILOT_X, 0.45, 0) },
}) do
	bloc(b[1], b[2], JAUNE)
end
for _, x in ipairs({ -34, -11, 11, 34 }) do
	local pilier = bloc(Vector3.new(3, HAUT, 3), Vector3.new(x, HAUT / 2, 0), Color3.fromRGB(150, 150, 158), Enum.Material.Concrete)
	pilier.CastShadow = false
	local bande = bloc(Vector3.new(3.2, 1.2, 3.2), Vector3.new(x, 3, 0), JAUNE)
	bande.CanCollide = false
end
-- Voitures garées (simples, colorées)
local couleursVoitures = {
	Color3.fromRGB(200, 40, 50), Color3.fromRGB(40, 90, 200), Color3.fromRGB(240, 240, 245),
	Color3.fromRGB(30, 30, 34), Color3.fromRGB(255, 170, 30), Color3.fromRGB(60, 170, 110),
}
local n = 0
for _, x in ipairs({ -23, 0, 23 }) do
	for _, z in ipairs({ -6.5, 6.5 }) do
		n += 1
		local couleur = couleursVoitures[n]
		bloc(Vector3.new(6.5, 2.4, 11), Vector3.new(x, 2, z), couleur, Enum.Material.SmoothPlastic)
		local cabine = bloc(Vector3.new(5.8, 1.8, 6), Vector3.new(x, 4.1, z + (if z > 0 then 0.8 else -0.8)), Color3.fromRGB(25, 30, 40), Enum.Material.Glass)
		cabine.Transparency = 0.15
		cabine.CanCollide = false
	end
end
-- Places de parking peintes sur l'îlot
for _, x in ipairs({ -34.5, -11.5, 11.5, 34.5 }) do
	for _, z in ipairs({ -7, 7 }) do
		local ligne = peinture(Vector2.new(0.35, 12), Vector2.new(x, z), BLANC)
		ligne.Position += Vector3.new(0, 0.8, 0)
	end
end

---------------------------------------------------------------------
-- Le circuit : ligne de départ, flèches, ligne pointillée, places le long des murs
---------------------------------------------------------------------
-- Ligne de départ à damier (ligne droite sud, on roule vers +X)
for i = 0, 21 do
	for rang = 0, 1 do
		local noir = (i + rang) % 2 == 0
		peinture(Vector2.new(2, 2), Vector2.new(6 + rang * 2, ILOT_Z + 1 + i * 2), if noir then Color3.fromRGB(20, 20, 22) else BLANC)
	end
end
-- Pointillés au milieu de la voie
local MZ = (ILOT_Z + DZ) / 2 -- milieu des lignes droites
local MX = (ILOT_X + DX) / 2 -- milieu des côtés
for x = -ILOT_X, ILOT_X, 10 do
	peinture(Vector2.new(5, 0.4), Vector2.new(x, MZ), BLANC)
	peinture(Vector2.new(5, 0.4), Vector2.new(x, -MZ), BLANC)
end
for z = -ILOT_Z + 4, ILOT_Z - 4, 10 do
	peinture(Vector2.new(0.4, 5), Vector2.new(MX, z), BLANC)
	peinture(Vector2.new(0.4, 5), Vector2.new(-MX, z), BLANC)
end
-- Flèches (sens du circuit : sud → +X, est → -Z, nord → -X, ouest → +Z)
local function fleche(x: number, z: number, angle: number)
	local tige = peinture(Vector2.new(6, 1.4), Vector2.new(x, z), BLANC, angle)
	local avant = tige.CFrame * CFrame.new(3.6, 0, 0)
	for _, s in ipairs({ 1, -1 }) do
		local branche = peinture(Vector2.new(3, 1.2), Vector2.new(0, 0), BLANC)
		branche.CFrame = avant * CFrame.Angles(0, math.rad(35 * s), 0) * CFrame.new(-1.2, 0, 0)
	end
end
fleche(-30, MZ + 8, 0)
fleche(30, MZ + 8, 0)
fleche(MX + 8, 0, 90)
fleche(30, -MZ - 8, 180)
fleche(-30, -MZ - 8, 180)
fleche(-MX - 8, 0, -90)
-- Places de parking peintes le long des murs nord et sud (décor)
for x = -DX + 4, DX - 4, 7 do
	peinture(Vector2.new(0.35, 7), Vector2.new(x, DZ - 3.5), BLANC)
	peinture(Vector2.new(0.35, 7), Vector2.new(x, -DZ + 3.5), BLANC)
end

---------------------------------------------------------------------
-- Les cônes : dans les 4 virages et un slalom dans la ligne droite nord
---------------------------------------------------------------------
local function cone(x: number, z: number)
	local base = bloc(Vector3.new(1.8, 0.25, 1.8), Vector3.new(x, 0.125, z), Color3.fromRGB(25, 25, 25))
	base.CanCollide = false
	local corps = Instance.new("Part")
	corps.Anchored = true
	corps.CanCollide = false
	corps.Shape = Enum.PartType.Cylinder
	corps.Size = Vector3.new(2.4, 1, 1)
	corps.CFrame = CFrame.new(C + Vector3.new(x, 1.45, z)) * CFrame.Angles(0, 0, math.rad(90))
	corps.Color = Color3.fromRGB(255, 110, 20)
	corps.Material = Enum.Material.SmoothPlastic
	corps.Parent = dossier
	local bande = corps:Clone()
	bande.Size = Vector3.new(0.45, 1.06, 1.06)
	bande.Color = BLANC
	bande.CFrame = CFrame.new(C + Vector3.new(x, 1.6, z)) * CFrame.Angles(0, 0, math.rad(90))
	bande.Parent = dossier
end
for _, sx in ipairs({ -1, 1 }) do
	for _, sz in ipairs({ -1, 1 }) do
		-- un arc de cônes à chaque coin de l'îlot : on tourne autour
		for _, a in ipairs({ 0, 45, 90 }) do
			local r = 5
			cone(sx * (ILOT_X + 2 + r * math.cos(math.rad(a))), sz * (ILOT_Z + 2 + r * math.sin(math.rad(a))))
		end
	end
end
for i, x in ipairs({ -30, -15, 0, 15, 30 }) do
	cone(x, -MZ + (if i % 2 == 0 then 6 else -6)) -- slalom
end

---------------------------------------------------------------------
-- Lumière : néons au plafond au-dessus du circuit
---------------------------------------------------------------------
local function neon(x: number, z: number, long: boolean)
	local n2 = bloc(if long then Vector3.new(10, 0.3, 0.8) else Vector3.new(0.8, 0.3, 10), Vector3.new(x, HAUT - 0.2, z), Color3.fromRGB(245, 245, 255), Enum.Material.Neon)
	n2.CanCollide = false
	n2.CastShadow = false
	local l = Instance.new("PointLight")
	l.Range = 26
	l.Brightness = 1.4
	l.Color = Color3.fromRGB(255, 240, 215)
	l.Parent = n2
end
for x = -60, 60, 24 do
	neon(x, MZ, true)
	neon(x, -MZ, true)
end
for _, z in ipairs({ -20, 20 }) do
	neon(MX, z, false)
	neon(-MX, z, false)
end

---------------------------------------------------------------------
-- Enseignes dorées
---------------------------------------------------------------------
local function enseigne(taille: Vector3, position: Vector3, face: Enum.NormalId, texte: string, couleur: Color3)
	local p = bloc(taille, position, Color3.fromRGB(20, 18, 24))
	p.CanCollide = false
	local cadre = Instance.new("SelectionBox") -- (un liseré doré autour)
	cadre.Adornee = p
	cadre.Color3 = OR
	cadre.LineThickness = 0.08
	cadre.SurfaceTransparency = 1
	cadre.Parent = p
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud -- (sans ça, PixelsPerStud est ignoré : texte flou)
	sg.PixelsPerStud = 50
	sg.LightInfluence = 0
	sg.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = couleur
	t.Text = texte
	t.Parent = sg
end
-- Au départ, face au joueur (mur est)
enseigne(Vector3.new(0.4, 5, 26), Vector3.new(DX - 0.3, 9, MZ), Enum.NormalId.Left, "🏁 ÉCOLE DE DRIFT", OR)
-- Mur ouest et murs nord / sud
enseigne(Vector3.new(0.4, 5, 30), Vector3.new(-DX + 0.3, 9, 0), Enum.NormalId.Right, "🅿️ P1 · GOLDEN MALL", OR)
enseigne(Vector3.new(30, 4, 0.4), Vector3.new(0, 10, -DZ + 0.3), Enum.NormalId.Back, "PARKING · NIVEAU P1", Color3.fromRGB(235, 235, 240))
enseigne(Vector3.new(30, 4, 0.4), Vector3.new(0, 10, DZ - 0.3), Enum.NormalId.Front, "GOLDEN MALL ✦ DUBAÏ", OR)

---------------------------------------------------------------------
-- Le point de départ du kart du tuto
---------------------------------------------------------------------
local depart = Instance.new("Part")
depart.Name = "DepartTuto"
depart.Anchored = true
depart.CanCollide = false
depart.CanQuery = false
depart.CanTouch = false
depart.Transparency = 1
depart.Size = Vector3.new(1, 1, 1)
local pos = C + Vector3.new(-14, 3, MZ)
depart.CFrame = CFrame.lookAt(pos, pos + Vector3.new(1, 0, 0)) -- (vers +X, la ligne de départ devant)
depart.Parent = dossier

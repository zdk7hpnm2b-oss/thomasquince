--[[ IMAGES DE L'ÉCRAN : icônes du pack, et « photos » en 3D (voitures, maisons, matériel) ]]
local AssetService = game:GetService("AssetService")
local C = require(script.Parent:WaitForChild("Config"))
local Icones = require(script.Parent:WaitForChild("Icones"))
local Figer = require(script.Parent:WaitForChild("Figer"))
local I = {}

---------------------------------------------------------------
-- ICÔNES : dessinées au lancement à partir de Icones.luau
---------------------------------------------------------------
-- Si l'autorisation « Mesh / Image APIs » est désactivée, Roblox refuse le dessin : un emoji prend la place.
local SECOURS = {
	argent = "💵", clients = "👥", ameliorer = "🔧", maison = "🏠", trophee = "🏆", cadenas = "🔒", lieu = "📍", etoile = "⭐",
	medaille_or = "🥇", medaille_argent = "🥈", medaille_bronze = "🥉", eclair = "⚡", coche = "✅", fermer = "❌", suivant = "➡️",
	couronne = "👑", stats = "📊",
}
local dessins, attente, file, refuse = {}, {}, {}, false -- attente = les étiquettes qui attendent leur icône
local function dessiner(nom)
	local couleursDe = {}
	local n, source = Icones.taille, Icones.images[nom]
	for i = 1, #Icones.lettres do
		local hex = string.sub(source[1], i * 8 - 7, i * 8)
		if #hex == 8 then
			local r, v, b, a = string.match(hex, "(..)(..)(..)(..)")
			couleursDe[string.sub(Icones.lettres, i, i)] = tonumber(a .. b .. v .. r, 16)
		end
	end
	local pixels, place = buffer.create(n * n * 4), 0
	for lettre, fois in string.gmatch(source[2], "(%D)(%d*)") do
		for _ = 1, tonumber(fois) or 1 do
			buffer.writeu32(pixels, place, couleursDe[lettre])
			place += 4
		end
	end
	local image = Figer.creer(function() return AssetService:CreateEditableImage({ Size = Vector2.new(n, n) }) end)
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), pixels)
	return Figer.figer(image)
end

local function emoji(label, nom)
	local t = label:FindFirstChild("secours")
	if not t then
		t = Instance.new("TextLabel")
		t.Name = "secours"
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.TextScaled = true
		t.ZIndex = label.ZIndex
		t.Parent = label
		label:GetPropertyChangedSignal("ImageColor3"):Connect(function() -- étoile pas encore gagnée : pâle
			t.TextTransparency = if label.ImageColor3 == Color3.new(1, 1, 1) then 0 else 0.75
		end)
	end
	t.Text = SECOURS[nom] or "•"
end
local function poser(label, nom)
	if label.Name ~= "icone_" .. nom then return end -- l'étiquette a changé d'icône entre-temps
	if dessins[nom] then
		label.ImageContent = dessins[nom]
		local t = label:FindFirstChild("secours")
		if t then t.Text = "" end
	else
		emoji(label, nom)
	end
end
-- Une icône à la fois : la mémoire est rendue avant de dessiner la suivante
local function travailler()
	Figer.icones = true
	while #file > 0 do
		local nom = table.remove(file, 1)
		if not refuse then
			local ok, resultat = pcall(dessiner, nom)
			if ok then
				dessins[nom] = resultat
			else -- une seule erreur, au lieu d'une par icône
				refuse = true
				warn("Icône " .. nom .. " : " .. tostring(resultat))
			end
		end
		dessins[nom] = dessins[nom] or false
		local labels = attente[nom]
		attente[nom] = nil
		for _, label in labels do poser(label, nom) end
		if not refuse then task.wait() end
	end
	Figer.icones = false
end

function I.icone(parent, nom, x, y, taille)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Position, i.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(taille, taille)
	i.ScaleType = Enum.ScaleType.Fit
	i.Parent = parent
	I.changer(i, nom)
	return i
end
function I.changer(label, nom)
	label.Name = "icone_" .. nom
	local id = C.ImagesIcones[nom]
	if id and id > 0 then
		label.Image = "rbxassetid://" .. id
		return
	end
	if dessins[nom] ~= nil then return poser(label, nom) end
	if attente[nom] then
		table.insert(attente[nom], label)
		return
	end
	attente[nom] = { label }
	table.insert(file, nom)
	if not Figer.icones then
		Figer.icones = true
		task.defer(travailler)
	end
end

---------------------------------------------------------------
-- PHOTOS EN 3D
---------------------------------------------------------------
function I.vitrine(parent, x, y, l, h, rayon, haut, bas)
	local v = Instance.new("ViewportFrame")
	v.Position, v.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(l, h)
	v.BackgroundColor3 = Color3.new(1, 1, 1)
	v.BorderSizePixel = 0
	v.Ambient = Color3.fromRGB(150, 156, 170)
	v.LightColor = Color3.fromRGB(255, 246, 230)
	v.LightDirection = Vector3.new(-0.6, -1, -0.8)
	v.Parent = parent
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0, rayon)
	coin.Parent = v
	local fond = Instance.new("UIGradient") -- fond de studio photo
	fond.Color = ColorSequence.new(haut, bas)
	fond.Rotation = 90
	fond.Parent = v
	local camera = Instance.new("Camera")
	camera.FieldOfView = 28
	camera.Parent = v
	v.CurrentCamera = camera
	return { cadre = v, camera = camera, ratio = l / h, signature = nil, centre = Vector3.zero, rayon = 1 }
end

-- Remplit la vitrine seulement si son contenu change. construire(dossier) pose les pièces.
function I.remplir(v, signature, construire)
	if v.signature == signature then return false end
	v.signature = signature
	if v.contenu then v.contenu:Destroy() end
	local dossier = Instance.new("Model")
	construire(dossier)
	v.contenu = dossier
	-- Boîte qui entoure toutes les pièces
	local mini, maxi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, p in dossier:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local demi = p.Size / 2
			local r, u, f = p.CFrame.RightVector, p.CFrame.UpVector, p.CFrame.LookVector
			local e = Vector3.new(
				math.abs(r.X) * demi.X + math.abs(u.X) * demi.Y + math.abs(f.X) * demi.Z,
				math.abs(r.Y) * demi.X + math.abs(u.Y) * demi.Y + math.abs(f.Y) * demi.Z,
				math.abs(r.Z) * demi.X + math.abs(u.Z) * demi.Y + math.abs(f.Z) * demi.Z)
			mini, maxi = mini:Min(p.Position - e), maxi:Max(p.Position + e)
		end
	end
	v.centre = (mini + maxi) / 2
	v.boite = (maxi - mini) / 2
	dossier.Parent = v.cadre
	return true
end

-- Place la caméra pour que tout tienne dans l'image. angle = tour autour de l'objet, hauteur = plongée
function I.cadrer(v, angle, hauteur, marge)
	local dir = Vector3.new(math.sin(angle) * math.cos(hauteur), math.sin(hauteur), math.cos(angle) * math.cos(hauteur))
	local cam = CFrame.lookAt(v.centre + dir, v.centre)
	local tan = math.tan(math.rad(v.camera.FieldOfView / 2))
	local distance = 0
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			for z = -1, 1, 2 do
				local coin = Vector3.new(x * v.boite.X, y * v.boite.Y, z * v.boite.Z)
				local devant = coin:Dot(dir)
				distance = math.max(distance, devant + math.abs(coin:Dot(cam.UpVector)) / tan, devant + math.abs(coin:Dot(cam.RightVector)) / (tan * v.ratio))
			end
		end
	end
	v.camera.CFrame = CFrame.lookAt(v.centre + dir * distance * (marge or 1.06), v.centre)
end

return I

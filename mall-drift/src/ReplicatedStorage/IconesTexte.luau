--[[
	IconesTexte (ModuleScript, dans ReplicatedStorage)

	Remplace l'emoji au DÉBUT ou à la FIN d'un texte par la vraie icône du pack
	(une ImageLabel posée exactement à sa place) :
	    « 🏆 CLASSEMENT »  →  [image trophée] CLASSEMENT
	    « +50 💰 »         →  +50 [image pièce]
	    « ✕ »              →  [image croix] (l'icône remplit le bouton)
	    « R$ 199 »         →  [image Robux] 199

	Seulement si l'icône peut être affichée (Config.ImageIcone, KartConfig) : sinon l'emoji reste.
	Appelé par le script Traduction, juste après la traduction de chaque texte.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))

local IconesTexte = {}

local NOM_IMAGE = "IconeTexte"
local ESPACE_DEBUT = "    " -- (la place de l'icône avant le texte)
local ESPACE_FIN = string.rep("\u{00A0}", 4) -- (espaces insécables : comptés même en fin de texte)

-- Les emojis connus, les plus longs d'abord (« ⚠️ » avant « ⚠ »)
local emojis: { string } = {}
for e in pairs(Config.IconeDeLEmoji) do
	table.insert(emojis, e)
end
table.sort(emojis, function(a, b)
	return #a > #b
end)

local function commencePar(texte: string, debut: string): boolean
	return texte:sub(1, #debut) == debut
end
local function finitPar(texte: string, fin: string): boolean
	return #texte >= #fin and texte:sub(-#fin) == fin
end

-- Le caractère collé à l'emoji (premier ou dernier) est-il aussi un emoji / symbole ?
local function symbole(texte: string, auDebut: boolean): boolean
	local t = if auDebut then texte:match("^%s*(.-)$") else texte:match("^(.-)%s*$")
	if not t or t == "" then
		return false
	end
	local code: number?
	if auDebut then
		code = utf8.codepoint(t, 1)
	else
		local derniers = {}
		for _, c in utf8.codes(t) do
			table.insert(derniers, c)
		end
		code = derniers[#derniers]
		if code == 0xFE0F and #derniers > 1 then -- (sélecteur d'emoji : on regarde avant)
			code = derniers[#derniers - 1]
		end
	end
	return code ~= nil and code >= 0x2190
end

-- → image, mode (« seul » / « debut » / « fin »), texte à afficher
local function analyser(texte: string): (any, string?, string?)
	local propre = texte:match("^%s*(.-)%s*$") or texte
	if propre == "" then
		return nil
	end
	for _, e in ipairs(emojis) do
		-- (l'image n'est demandée que si le texte commence ou finit par cet emoji)
		local image = (commencePar(propre, e) or finitPar(propre, e)) and Config.ImageIcone(e)
		if image then
			if propre == e then
				return image, "seul", ""
			end
			if commencePar(propre, e) then
				local reste = propre:sub(#e + 1)
				local suivant = reste:match("^%s*(.)")
				-- (pas pour « ❤️❤️🖤 » : une rangée d'emojis reste en emojis ; « R$ » seulement devant un nombre)
				if not symbole(reste, true) and (e ~= "R$" or (suivant and suivant:match("%d"))) then
					return image, "debut", ESPACE_DEBUT .. reste
				end
			end
			if e ~= "R$" and finitPar(propre, e) then
				local corps = propre:sub(1, #propre - #e)
				if not symbole(corps, false) then
					return image, "fin", corps .. ESPACE_FIN
				end
			end
		end
	end
	return nil
end

local branches: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function marges(objet: GuiObject): (number, number, number, number)
	local p = objet:FindFirstChildOfClass("UIPadding")
	if not p then
		return 0, 0, 0, 0
	end
	local t = objet.AbsoluteSize
	return p.PaddingLeft.Scale * t.X + p.PaddingLeft.Offset,
		p.PaddingRight.Scale * t.X + p.PaddingRight.Offset,
		p.PaddingTop.Scale * t.Y + p.PaddingTop.Offset,
		p.PaddingBottom.Scale * t.Y + p.PaddingBottom.Offset
end

-- Facteur des UIScale au-dessus du texte (et sur lui) : AbsoluteSize en tient compte,
-- mais pas TextBounds, et les positions données à l'image seront encore multipliées par lui
local function echelleTotale(objet: Instance): number
	local k = 1
	local o: Instance? = objet
	while o and not o:IsA("LayerCollector") do
		for _, enfant in ipairs(o:GetChildren()) do
			if enfant:IsA("UIScale") then
				k *= enfant.Scale
			end
		end
		o = o.Parent
	end
	return if k > 0.01 then k else 1
end

-- Met l'image pile à l'endroit de l'emoji
local function placer(objet: any)
	local img = objet:FindFirstChild(NOM_IMAGE)
	local mode = objet:GetAttribute("IconeMode")
	if not img or not mode then
		return
	end
	-- (dans une SurfaceGui, AbsoluteSize est en pixels de la surface : même calcul)
	-- (tout est calculé dans les unités du texte, SANS les UIScale : sinon, sur téléphone,
	--  l'icône était décalée — ex. la pièce posée au milieu de « MÉDAILLE OR +100 »)
	local k = echelleTotale(objet)
	local g, d, h, b = marges(objet)
	g, d, h, b = g / k, d / k, h / k, b / k
	local largeur = objet.AbsoluteSize.X / k - g - d
	local hauteur = objet.AbsoluteSize.Y / k - h - b
	img.ZIndex = objet.ZIndex
	img.ImageTransparency = objet.TextTransparency
	if mode == "seul" then
		local cote = math.min(largeur, hauteur)
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Size = UDim2.fromOffset(cote, cote)
		img.Position = UDim2.fromOffset(g + largeur / 2, h + hauteur / 2)
		return
	end
	local bornes = objet.TextBounds
	-- (taille d'une ligne : la police si elle est fixe, sinon la hauteur du texte)
	local ligne = if objet.TextScaled then bornes.Y else math.min(objet.TextSize, bornes.Y)
	ligne = math.min(ligne, hauteur, largeur * 0.5)
	local x0 = g
	if objet.TextXAlignment == Enum.TextXAlignment.Center then
		x0 = g + (largeur - bornes.X) / 2
	elseif objet.TextXAlignment == Enum.TextXAlignment.Right then
		x0 = g + largeur - bornes.X
	end
	local y0 = h
	if objet.TextYAlignment == Enum.TextYAlignment.Center then
		y0 = h + (hauteur - bornes.Y) / 2
	elseif objet.TextYAlignment == Enum.TextYAlignment.Bottom then
		y0 = h + hauteur - bornes.Y
	end
	local cote = ligne * 0.95
	img.Size = UDim2.fromOffset(cote, cote)
	if mode == "debut" then
		img.AnchorPoint = Vector2.new(0, 0.5)
		img.Position = UDim2.fromOffset(x0, y0 + ligne / 2)
	else
		img.AnchorPoint = Vector2.new(1, 0.5)
		img.Position = UDim2.fromOffset(x0 + bornes.X, y0 + bornes.Y - ligne / 2)
	end
end

local function brancher(objet: any)
	if branches[objet] then
		return
	end
	branches[objet] = true
	local function maj()
		placer(objet)
	end
	for _, prop in ipairs({ "TextBounds", "AbsoluteSize", "TextTransparency", "ZIndex", "TextXAlignment", "TextYAlignment" }) do
		objet:GetPropertyChangedSignal(prop):Connect(maj)
	end
end

-- Renvoie le texte à afficher (l'emoji enlevé si son icône est posée)
function IconesTexte.Appliquer(objet: Instance, texte: string): string
	if not (objet:IsA("TextLabel") or objet:IsA("TextButton")) or type(texte) ~= "string" then
		return texte
	end
	-- (« SansIcone » : texte à taille automatique centré, où l'icône ne se place pas juste
	--  → on garde l'emoji, que Roblox dessine lui-même exactement à sa place)
	local image, mode, affiche = nil, nil, nil
	if not objet:GetAttribute("SansIcone") then
		image, mode, affiche = analyser(texte)
	end
	local img = objet:FindFirstChild(NOM_IMAGE) :: ImageLabel?
	if not image then
		if img then
			img:Destroy()
			objet:SetAttribute("IconeMode", nil)
		end
		return texte
	end
	if not img then
		local nouvelle = Instance.new("ImageLabel")
		nouvelle.Name = NOM_IMAGE
		nouvelle.BackgroundTransparency = 1
		nouvelle.ScaleType = Enum.ScaleType.Fit
		nouvelle.Parent = objet
		img = nouvelle
	end
	Config.PoserIcone(img :: ImageLabel, image)
	objet:SetAttribute("IconeMode", mode)
	brancher(objet)
	task.defer(placer, objet) -- (après que Roblox a recalculé la taille du nouveau texte)
	return affiche :: string
end

return IconesTexte

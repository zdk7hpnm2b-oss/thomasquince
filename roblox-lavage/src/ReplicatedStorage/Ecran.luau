--[[ TAILLE DE L'ÉCRAN : tout est dessiné en « points » puis agrandi ou réduit.
Sur téléphone, l'écran est peu haut : on agrandit tout, et chaque chose a une place à elle. ]]
local UserInputService = game:GetService("UserInputService")
local E = { tel = false, echelle = 1, haut = 0 }
E.tactile = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local BARRE = 62 -- hauteur (en pixels) de la barre de Roblox, en haut à gauche

function E.mesurer()
	local vue = workspace.CurrentCamera.ViewportSize
	if vue.Y < 100 then vue = Vector2.new(1280, 720) end -- au démarrage, Roblox annonce un écran de 1 pixel
	E.tel = E.tactile and math.min(vue.X, vue.Y) < 520
	E.echelle = if E.tel then math.clamp(math.min(vue.Y / 650, vue.X / 1190), 0.42, 1)
		else math.clamp(math.min(vue.Y / 900, vue.X / 1250), 0.42, 1.4)
	E.sousBarre = BARRE / E.echelle           -- première ligne libre sous la barre de Roblox
	E.haut = math.max(0, E.sousBarre - 58)     -- de combien descendre l'affichage habituel
	E.large = vue.X >= 720                     -- assez de place pour tout mettre à droite de la barre ?
	E.libre = vue.Y / E.echelle - E.sousBarre - 8
	-- Sur téléphone, tout est collé aux bords. Les iPhone gardent une marge vide de chaque côté, à cause de l'encoche :
	-- la colonne de droite, tout en haut, peut y déborder un peu (sans toucher le coin arrondi ni l'encoche).
	local gauche, droite = 0, 0
	pcall(function()
		local g = game:GetService("GuiService")
		local tout, sur = g:GetInsetArea(Enum.ScreenInsets.None), g:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets)
		gauche, droite = sur.Min.X - tout.Min.X, tout.Max.X - sur.Max.X
	end)
	E.gauche = 6 - math.clamp(gauche - 50, 0, 10) / E.echelle
	E.droite = math.clamp(droite - 36, -4, 26) / E.echelle -- de combien dépasser à droite
	return E.echelle
end

-- Chaque écran donne ici sa fonction de placement. Au lancement, Roblox change plusieurs fois d'avis sur la taille
-- (fenêtre, barre du haut, encoche) : on vérifie sans arrêt, et TOUS les écrans se replacent ensemble.
local placements, vu = {}, nil
function E.suivre(placer)
	table.insert(placements, placer)
	placer()
end
game:GetService("RunService").RenderStepped:Connect(function()
	local vue = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
	if not vue then return end
	E.mesurer()
	local maintenant = string.format("%d %d %.1f %.1f %s", vue.X, vue.Y, E.gauche, E.droite, tostring(E.tel))
	if maintenant == vu then return end
	vu = maintenant
	for _, placer in placements do task.spawn(placer) end
end)

-- TÉLÉPHONE : un bouton devient une petite tuile (icône, un mot dessous), ou une petite carte à droite
E.PAS = 84 -- hauteur d'une tuile, espace compris
local function ranger(b, xi, yi, icone, xt, yt, lt, ht)
	for _, o in b:GetChildren() do
		if o:IsA("ImageLabel") then
			o.Position, o.Size = UDim2.fromOffset(xi, yi), UDim2.fromOffset(icone, icone)
		elseif o:IsA("TextLabel") then
			o.Position, o.Size, o.TextSize = UDim2.fromOffset(xt, yt), UDim2.fromOffset(lt, ht), 17
			o.TextXAlignment = if xt < 10 then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
		end
	end
end
function E.tuile(b, rang) -- rang = 1 pour la première, sous la barre de Roblox
	b.Position, b.Size = UDim2.fromOffset(E.gauche, E.sousBarre + (rang - 1) * E.PAS), UDim2.fromOffset(96, 78)
	ranger(b, 25, 4, 46, 1, 50, 94, 26)
end
function E.carte(b, y)
	b.Position, b.Size = UDim2.new(1, -212 + E.droite, 0, y), UDim2.fromOffset(212, 48)
	ranger(b, 6, 4, 40, 54, 0, 154, 48)
end

-- Panneau plus haut que l'écran du téléphone : on le fait glisser au doigt
function E.panneau(p, hauteur)
	local largeur = p.Size.X.Offset
	local h = if E.tel then math.min(hauteur, E.libre) else hauteur
	p.Size = UDim2.fromOffset(largeur, h)
	if E.tactile then
		p.CanvasSize = UDim2.fromScale(0, hauteur / h)
		p.ScrollingEnabled = h < hauteur
		p.ScrollBarThickness = if h < hauteur then 8 else 0
	end
	if E.tel then
		p.AnchorPoint, p.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, E.sousBarre)
	end
end
function E.nouveauPanneau()
	local p = Instance.new(if E.tactile then "ScrollingFrame" else "Frame")
	if E.tactile then p.ScrollingDirection, p.ScrollBarImageColor3 = Enum.ScrollingDirection.Y, Color3.fromRGB(168, 184, 212) end
	return p
end
-- La croix reste en haut du panneau, même quand on le fait glisser
function E.suivreCroix(p, croix)
	if not E.tactile then return end
	croix.ZIndex = 9
	local x, y = croix.Position.X, croix.Position.Y.Offset
	p:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		croix.Position = UDim2.new(x.Scale, x.Offset, 0, y + p.CanvasPosition.Y / E.echelle)
	end)
end
-- RÉGLAGES du joueur (menu Options) : vitesse de la caméra au doigt, graphismes légers, volumes
E.vitesse, E.leger = 1, false
local groupes = {}
function E.groupe(nom)
	local g = groupes[nom]
	if not g then
		g = Instance.new("SoundGroup")
		g.Name = nom
		g.Volume = 1
		g.Parent = game:GetService("SoundService")
		groupes[nom] = g
	end
	return g
end
-- Un des deux autres écrans (Bonus, Album) est-il ouvert ?
function E.menu(joueur)
	return joueur:GetAttribute("Bonus") == true or joueur:GetAttribute("Album") == true
end
return E

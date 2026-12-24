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

-- GLISSER UN PANNEAU AU DOIGT : on peut poser le doigt n'importe où, même sur une image ou un bouton.
-- Tant qu'on glisse, les boutons ne réagissent pas (E.glisse) : on n'achète rien par erreur.
E.glisse = false
local panneaux, doigt, elan = {}, nil, nil
local function defiler(p, y)
	p.CanvasPosition = Vector2.new(0, math.clamp(y, 0, panneaux[p].max * E.echelle))
end
function E.enBas(p) -- montre le bas d'un panneau trop haut pour l'écran
	local function bas()
		if panneaux[p] and panneaux[p].max then defiler(p, math.huge) end
	end
	bas()
	-- Le panneau grandit en s'ouvrant : une fois en place, on redescend tout en bas (sinon les boutons des packs sont coupés)
	task.delay(0.4, function() if p.Visible then bas() end end)
end
-- Roblox compte la réduction de l'écran (UIScale) deux fois dans la hauteur à défiler : on mesure ce qu'il donne et on corrige
local function ajuster(p)
	local d, vu, taille = panneaux[p], p.AbsoluteCanvasSize.Y, p.AbsoluteSize.Y
	if not d or d.max <= 0 or vu <= 0 or taille <= 0 then return end
	local voulu, k = d.total / d.h, p.CanvasSize.Y.Scale
	local juste = math.clamp(k * voulu * taille / vu, voulu * 0.5, voulu * 8)
	if math.abs(juste / k - 1) > 0.005 then p.CanvasSize = UDim2.fromScale(0, juste) end
end
UserInputService.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.Touch or doigt then return end
	for p, d in panneaux do
		local coin, taille = p.AbsolutePosition, p.AbsoluteSize
		local x, y = i.Position.X - coin.X, i.Position.Y - coin.Y
		if d.max > 0 and p.Visible and x >= 0 and y >= 0 and x <= taille.X and y <= taille.Y then
			ajuster(p)
			doigt, elan = { i = i, p = p, y = i.Position.Y, depart = p.CanvasPosition.Y, dernier = i.Position.Y, t = os.clock(), v = 0 }, nil
			return
		end
	end
end)
UserInputService.InputChanged:Connect(function(i)
	if not doigt or i ~= doigt.i then return end
	local y, t = i.Position.Y, os.clock()
	if not E.glisse then
		if math.abs(y - doigt.y) < 8 then return end -- un simple appui bouge toujours un peu
		E.glisse, doigt.p.Interactable = true, false
	end
	if t > doigt.t then
		doigt.v = doigt.v * 0.5 + (doigt.dernier - y) / (t - doigt.t) * 0.5
		doigt.dernier, doigt.t = y, t
	end
	defiler(doigt.p, doigt.depart + doigt.y - y)
end)
UserInputService.InputEnded:Connect(function(i)
	if not doigt or i ~= doigt.i then return end
	local p = doigt.p
	if E.glisse then
		if os.clock() - doigt.t < 0.1 then elan = { p = p, v = math.clamp(doigt.v, -3000, 3000) } end
		task.delay(0.08, function() E.glisse, p.Interactable = false, true end)
	end
	doigt = nil
end)
game:GetService("RunService").RenderStepped:Connect(function(dt)
	if not elan then return end
	if not elan.p.Visible or math.abs(elan.v) < 20 then elan = nil return end
	defiler(elan.p, elan.p.CanvasPosition.Y + elan.v * dt) -- le panneau continue sur sa lancée, puis ralentit
	elan.v *= math.exp(-4 * dt)
end)
local function placerBarre(p)
	local d = panneaux[p]
	d.barre.Visible = d.max > 0
	d.barre.Size = UDim2.fromOffset(8, math.max(40, d.h * d.h / d.total - 16))
	local place = p.CanvasPosition.Y / E.echelle
	d.barre.Position = UDim2.new(1, -12, 0, place + 8 + (d.h - 16 - d.barre.Size.Y.Offset) * (if d.max > 0 then math.clamp(place / d.max, 0, 1) else 0))
end

-- Panneau plus haut que l'écran du téléphone : on le fait glisser
function E.panneau(p, hauteur)
	local largeur = p.Size.X.Offset
	local h = if E.tel then math.min(hauteur, E.libre) else hauteur
	p.Size = UDim2.fromOffset(largeur, h)
	if E.tactile then
		local avant, place = panneaux[p], p.CanvasPosition
		-- Rien n'a changé (un achat, une fermeture) : on ne touche pas à la hauteur, sinon Roblox remonte le panneau
		local change = not avant or avant.total ~= hauteur or math.abs(avant.h - h) > 0.01
		if change then p.CanvasSize = UDim2.fromScale(0, hauteur / h / (if hauteur > h then E.echelle else 1)) end
		p.ScrollingEnabled, p.ScrollBarThickness = false, 0 -- le glissement et la barre sont faits ici (plus haut)
		if not panneaux[p] then
			local barre, coin = Instance.new("Frame"), Instance.new("UICorner")
			barre.Name, barre.BackgroundColor3, barre.BorderSizePixel, barre.ZIndex = "Barre", Color3.fromRGB(168, 184, 212), 0, 10
			coin.CornerRadius, coin.Parent, barre.Parent = UDim.new(0, 4), barre, p
			-- Un bouton invisible derrière tout le contenu : le doigt posé sur une image ne fait plus tourner la caméra
			local fond = Instance.new("TextButton")
			fond.Name, fond.Text, fond.BackgroundTransparency, fond.AutoButtonColor, fond.Selectable, fond.ZIndex = "Fond", "", 1, false, false, 0
			fond.Parent = p
			panneaux[p] = { barre = barre, fond = fond }
			p:GetPropertyChangedSignal("CanvasPosition"):Connect(function() placerBarre(p) end)
			for _, nom in { "AbsoluteCanvasSize", "AbsoluteSize", "Visible" } do
				p:GetPropertyChangedSignal(nom):Connect(function() ajuster(p) end)
			end
		end
		local d = panneaux[p]
		d.max, d.h, d.total = math.max(0, hauteur - h), h, hauteur
		d.fond.Size = UDim2.fromOffset(largeur, hauteur)
		ajuster(p)
		if change then
			defiler(p, place.Y) -- on reste où on était (ou au plus bas possible)
			task.defer(defiler, p, place.Y)
		end
		placerBarre(p)
	end
	if E.tel then
		p.AnchorPoint, p.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, E.sousBarre)
	end
end
function E.nouveauPanneau()
	local p = Instance.new(if E.tactile then "ScrollingFrame" else "Frame")
	if E.tactile then p.ScrollingDirection = Enum.ScrollingDirection.Y end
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

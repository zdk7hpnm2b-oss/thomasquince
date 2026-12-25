--[[
	Ecran (ModuleScript, dans ReplicatedStorage)

	Adapte l'interface EN JEU à la taille de l'écran : sur un grand écran (1080 p)
	tout garde sa taille, sur un téléphone tout est réduit (jusqu'à moitié) pour
	que les informations ne se marchent pas dessus.

	• Ecran.Facteur()            : 1 sur grand écran … 0,6 sur petit téléphone
	                                (pas moins : en dessous, le texte devient illisible)
	• Ecran.Marges()             : la place prise par l'encoche / les coins arrondis
	                                (gauche, droite) et la barre Roblox du haut
	Les éléments collés au bord gauche / droit sont décalés hors de l'encoche,
	et ceux du haut passent toujours sous la barre Roblox (quelle que soit sa hauteur).
	• Ecran.Adapter(element)     : réduit un élément (taille ET position en pixels)
	• Ecran.Placer(element)      : seulement la position (pour un élément qui a déjà
	                                sa propre animation de taille : on multiplie alors
	                                la taille visée de l'animation par Ecran.Facteur())
]]

local Ecran = {}

local MARGE_HAUT = 48 -- (hauteur de référence de la barre Roblox du haut, pour laquelle l'interface a été dessinée)
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local function camera(): Camera?
	return workspace.CurrentCamera
end

function Ecran.Facteur(): number
	local c = camera()
	local hauteur = if c then c.ViewportSize.Y else 1080
	if hauteur <= 1 then
		return 1
	end
	return math.clamp(hauteur / 1000, 0.6, 1)
end

-- Vrai sur un téléphone / une tablette sans clavier
function Ecran.Tactile(): boolean
	local UIS = game:GetService("UserInputService")
	-- (tablette avec clavier, émulateur de Studio : on regarde aussi le dernier appui)
	return UIS.TouchEnabled and (not UIS.KeyboardEnabled or UIS:GetLastInputType() == Enum.UserInputType.Touch)
end

-- Interface « téléphone » : décidée UNE fois au démarrage, la même pour tous les scripts
-- (sinon, dans l'émulateur de Studio ou sur une tablette avec clavier, certains éléments
--  passaient en version téléphone et d'autres non selon le dernier clic)
local interfaceTactile: boolean? = nil
function Ecran.InterfaceTactile(): boolean
	if interfaceTactile == nil then
		local UIS = game:GetService("UserInputService")
		interfaceTactile = UIS.TouchEnabled and (not UIS.KeyboardEnabled or UIS:GetLastInputType() == Enum.UserInputType.Touch or not UIS.MouseEnabled)
	end
	return interfaceTactile :: boolean
end

-- Zone sûre de l'appareil (encoche, coins arrondis) : mesurée avec un cadre invisible
local sonde: Frame? = nil
if RunService:IsClient() then
	local Players = game:GetService("Players")
	local joueur = Players.LocalPlayer
	local playerGui = joueur and joueur:WaitForChild("PlayerGui", 5)
	if playerGui then
		local g = Instance.new("ScreenGui")
		g.Name = "ZoneSure"
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
		g.Parent = playerGui
		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundTransparency = 1
		f.Parent = g
		sonde = f
	end
end

-- (gauche, droite, haut) en pixels
function Ecran.Marges(): (number, number, number)
	local gauche, droite = 0, 0
	local c = camera()
	if sonde and c and sonde.AbsoluteSize.X > 1 then
		gauche = math.max(0, sonde.AbsolutePosition.X)
		droite = math.max(0, c.ViewportSize.X - (sonde.AbsolutePosition.X + sonde.AbsoluteSize.X))
	end
	local barre = GuiService.TopbarInset.Max.Y -- (bas de la barre Roblox ; 0 si inconnue)
	local haut = if barre > 0 then math.max(MARGE_HAUT, barre + 6) else MARGE_HAUT
	return gauche, droite, haut
end

local function placer(element: GuiObject, base: UDim2)
	local f = Ecran.Facteur()
	local gauche, droite, haut = Ecran.Marges()
	local y = base.Y.Offset
	if base.Y.Scale == 0 and y >= MARGE_HAUT then
		y = haut + (y - MARGE_HAUT) * f -- (on garde la place de la barre Roblox)
	else
		y *= f
	end
	local x = base.X.Offset * f
	if base.X.Scale == 0 then
		x += gauche -- (collé à gauche : on sort de l'encoche)
	elseif base.X.Scale == 1 then
		x -= droite
	end
	element.Position = UDim2.new(base.X.Scale, x, base.Y.Scale, y)
end

local suivis: { { element: GuiObject, base: UDim2, echelle: UIScale? } } = {}

local function suivre(element: GuiObject, echelle: UIScale?)
	local entree = { element = element, base = element.Position, echelle = echelle }
	table.insert(suivis, entree)
	placer(element, entree.base)
	if echelle then
		echelle.Scale = Ecran.Facteur()
	end
end

function Ecran.Adapter(element: GuiObject)
	local echelle = element:FindFirstChild("EchelleEcran") :: UIScale?
	if not echelle then
		local e = Instance.new("UIScale")
		e.Name = "EchelleEcran"
		e.Parent = element
		echelle = e
	end
	suivre(element, echelle)
end

function Ecran.Placer(element: GuiObject)
	suivre(element, nil)
end

-- Quand la fenêtre change de taille (rotation du téléphone…), on recalcule tout
local function toutReplacer()
	for _, s in ipairs(suivis) do
		if s.element.Parent then
			placer(s.element, s.base)
			if s.echelle then
				s.echelle.Scale = Ecran.Facteur()
			end
		end
	end
end
local function brancher()
	local c = camera()
	if not c then
		return
	end
	c:GetPropertyChangedSignal("ViewportSize"):Connect(toutReplacer)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(toutReplacer)
	if sonde then
		sonde:GetPropertyChangedSignal("AbsolutePosition"):Connect(toutReplacer)
		sonde:GetPropertyChangedSignal("AbsoluteSize"):Connect(toutReplacer)
	end
end
brancher()

return Ecran

--[[
	Ecran (ModuleScript, dans ReplicatedStorage)

	Adapte l'interface EN JEU à la taille de l'écran : sur un grand écran (1080 p)
	tout garde sa taille, sur un téléphone tout est réduit (jusqu'à moitié) pour
	que les informations ne se marchent pas dessus.

	• Ecran.Facteur()            : 1 sur grand écran … 0,5 sur petit téléphone
	• Ecran.Adapter(element)     : réduit un élément (taille ET position en pixels)
	• Ecran.Placer(element)      : seulement la position (pour un élément qui a déjà
	                                sa propre animation de taille : on multiplie alors
	                                la taille visée de l'animation par Ecran.Facteur())
]]

local Ecran = {}

local MARGE_HAUT = 48 -- (la barre Roblox du haut : on ne remonte jamais au-dessus)

local function camera(): Camera?
	return workspace.CurrentCamera
end

function Ecran.Facteur(): number
	local c = camera()
	local hauteur = if c then c.ViewportSize.Y else 1080
	if hauteur <= 1 then
		return 1
	end
	return math.clamp(hauteur / 1000, 0.5, 1)
end

-- Vrai sur un téléphone / une tablette sans clavier
function Ecran.Tactile(): boolean
	local UIS = game:GetService("UserInputService")
	return UIS.TouchEnabled and not UIS.KeyboardEnabled
end

local function placer(element: GuiObject, base: UDim2)
	local f = Ecran.Facteur()
	local y = base.Y.Offset
	if base.Y.Scale == 0 and y >= MARGE_HAUT then
		y = MARGE_HAUT + (y - MARGE_HAUT) * f -- (on garde la place de la barre Roblox)
	else
		y *= f
	end
	element.Position = UDim2.new(base.X.Scale, base.X.Offset * f, base.Y.Scale, y)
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
local function brancher()
	local c = camera()
	if not c then
		return
	end
	c:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		for _, s in ipairs(suivis) do
			if s.element.Parent then
				placer(s.element, s.base)
				if s.echelle then
					s.echelle.Scale = Ecran.Facteur()
				end
			end
		end
	end)
end
brancher()

return Ecran

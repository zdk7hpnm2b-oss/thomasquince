--!strict
-- Dessin : les petits éléments d'interface partagés (étiquettes et bulles), pour un style unique.
local Dessin = {}

Dessin.OR = Color3.fromRGB(255, 196, 64)
Dessin.VERT = Color3.fromRGB(90, 230, 140)
Dessin.NUIT = Color3.fromRGB(16, 20, 32)

function Dessin.etiquette(parent: Instance, taille: number, epais: boolean): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = if epais then Enum.Font.FredokaOne else Enum.Font.GothamMedium
	t.TextSize = taille
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = parent
	local contour = Instance.new("UIStroke")
	contour.Thickness = 2
	contour.Color = Color3.fromRGB(14, 18, 30)
	contour.Transparency = 0.2
	contour.Parent = t
	return t
end

-- Fond arrondi et liseré, pour un texte ou un bouton
function Dessin.habiller(t: TextLabel | TextButton, couleur: Color3)
	t.BackgroundColor3 = Dessin.NUIT
	t.BackgroundTransparency = 0.15
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.new(1, 1, 1)
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0, 14)
	coin.Parent = t
	local bord = Instance.new("UIStroke")
	bord.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bord.Color = couleur
	bord.Thickness = 2
	bord.Parent = t
end

function Dessin.bulle(parent: Instance, taille: number, couleur: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0)
	t.AutomaticSize = Enum.AutomaticSize.XY
	t.TextSize = taille
	t.Visible = false
	Dessin.habiller(t, couleur)
	local marge = Instance.new("UIPadding")
	marge.PaddingTop, marge.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
	marge.Parent = t
	t.Parent = parent
	return t
end

-- 12345 → « 12 345 »
function Dessin.milliers(n: number): string
	local t = string.format("%d", math.floor(n + 0.5))
	local morceaux = string.reverse((string.gsub(string.reverse(t), "(%d%d%d)", "%1 ")))
	return (string.gsub(morceaux, "^ ", ""))
end

return Dessin

--!strict
--[[
	Interface (étape 1) : la vitesse en bas au milieu, et UN SEUL conseil à la fois en haut
	(en bas, il y a les pouces). Le conseil disparaît dès que le geste est compris.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Textes = require(Partage.Textes)
local Conduite = require(script.Parent.Conduite)
local Ecran = require(script.Parent.Ecran)

local Interface = {}

local function etiquette(parent: Instance, taille: number, epais: boolean): TextLabel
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

function Interface.demarrer()
	local bas = Ecran.creer("Compteur", false, 2)
	local vitesse = etiquette(bas, 40, true)
	vitesse.AnchorPoint = Vector2.new(0.5, 1)
	vitesse.Position = UDim2.new(0.5, 0, 1, -30)
	vitesse.Size = UDim2.fromOffset(160, 44)
	local unite = etiquette(bas, 15, false)
	unite.AnchorPoint = Vector2.new(0.5, 1)
	unite.Position = UDim2.new(0.5, 0, 1, -12)
	unite.Size = UDim2.fromOffset(160, 18)
	unite.Text = string.format("%s  ·  v%d", Textes.KMH, Config.VERSION)

	local haut = Ecran.creer("Conseil", true, 3)
	local bulle = Instance.new("TextLabel")
	bulle.AnchorPoint = Vector2.new(0.5, 0)
	bulle.Position = UDim2.new(0.5, 0, 0, 10)
	bulle.AutomaticSize = Enum.AutomaticSize.XY
	bulle.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
	bulle.BackgroundTransparency = 0.15
	bulle.Font = Enum.Font.FredokaOne
	bulle.TextSize = if Ecran.TACTILE then 20 else 24
	bulle.TextColor3 = Color3.new(1, 1, 1)
	bulle.Visible = false
	bulle.Parent = haut
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0, 14)
	coin.Parent = bulle
	local marge = Instance.new("UIPadding")
	marge.PaddingTop, marge.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
	marge.PaddingLeft, marge.PaddingRight = UDim.new(0, 18), UDim.new(0, 18)
	marge.Parent = bulle
	local bord = Instance.new("UIStroke")
	bord.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bord.Color = Color3.fromRGB(255, 196, 64)
	bord.Thickness = 2
	bord.Parent = bulle

	local sorte = if Ecran.TACTILE then "TACTILE" elseif Ecran.MANETTE then "MANETTE" else "CLAVIER"
	local conduire = (Textes :: any)["CONSEIL_" .. sorte] :: string
	local redresser = (Textes :: any)["CONSEIL_" .. sorte .. "_REDRESSER"] :: string
	local bloque, attente = 0, 0

	while true do
		local dt = task.wait(0.1)
		vitesse.Text = tostring(math.floor(math.abs(Conduite.vitesse) + 0.5))
		local conseil: string? = nil
		if not Conduite.modele then
			attente += dt
			conseil = if attente > 1.5 then Textes.PREPARATION else nil
		else
			attente = 0
			-- « Coincé ? » : je demande d'avancer et rien ne bouge depuis 2 secondes
			bloque = if Conduite.gaz ~= 0 and math.abs(Conduite.vitesse) < 2 then bloque + dt else 0
			if bloque > 2 then
				conseil = redresser
			elseif Conduite.parcouru < 70 then
				conseil = conduire
			end
		end
		if conseil then
			bulle.Text = conseil
		end
		bulle.Visible = conseil ~= nil
	end
end

return Interface

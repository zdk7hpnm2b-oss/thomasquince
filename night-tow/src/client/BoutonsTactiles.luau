--!strict
--[[
	BoutonsTactiles : les commandes au pouce.
	À gauche : ◀ ▶ (on peut glisser de l'une à l'autre sans lever le doigt).
	À droite : GAZ (le plus gros) et FREIN, avec DROIT au-dessus.
]]
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Textes = require(Partage.Textes)
local Ecran = require(script.Parent.Ecran)

local Boutons = {}

local etat = { sens = 0, gaz = false, frein = false, volant = 0 }
local gui: ScreenGui? = nil

local function rond(parent: Instance, texte: string, couleur: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Name = texte
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.AutoButtonColor = false
	b.BackgroundColor3 = couleur
	b.BackgroundTransparency = 0.3
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = texte
	b.Parent = parent
	local coin = Instance.new("UICorner")
	coin.CornerRadius = UDim.new(0.5, 0)
	coin.Parent = b
	local bord = Instance.new("UIStroke")
	bord.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bord.Color = Color3.new(1, 1, 1)
	bord.Thickness = 3
	bord.Transparency = 0.35
	bord.Parent = b
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0.27, 0)
	marge.PaddingBottom = UDim.new(0.27, 0)
	marge.PaddingLeft = UDim.new(0.12, 0)
	marge.PaddingRight = UDim.new(0.12, 0)
	marge.Parent = b
	return b
end

local function appui(entree: InputObject): boolean
	return entree.UserInputType == Enum.UserInputType.Touch or entree.UserInputType == Enum.UserInputType.MouseButton1
end

function Boutons.creer(redresser: () -> ())
	local ecran = Ecran.creer("Commandes", false, 5)
	gui = ecran
	local gris, vert, rouge = Color3.fromRGB(44, 52, 70), Color3.fromRGB(52, 158, 92), Color3.fromRGB(190, 62, 54)

	-- La zone des flèches : c'est elle qui reçoit le doigt
	local zone = Instance.new("TextButton")
	zone.Name = "Volant"
	zone.Text = ""
	zone.AutoButtonColor = false
	zone.BackgroundTransparency = 1
	zone.AnchorPoint = Vector2.new(0, 1)
	zone.Parent = ecran
	local gauche, droite = rond(zone, "◀", gris), rond(zone, "▶", gris)
	gauche.Interactable, droite.Interactable = false, false -- (la zone reçoit le doigt à leur place)
	local gaz, frein = rond(ecran, Textes.GAZ, vert), rond(ecran, Textes.FREIN, rouge)
	local droit = rond(ecran, Textes.DROIT, gris)

	local function montrer()
		gauche.BackgroundTransparency = if etat.sens < 0 then 0 else 0.3
		droite.BackgroundTransparency = if etat.sens > 0 then 0 else 0.3
		gaz.BackgroundTransparency = if etat.gaz then 0 else 0.3
		frein.BackgroundTransparency = if etat.frein then 0 else 0.3
	end

	-- Chaque commande garde SON doigt, même s'il glisse hors du bouton
	local lachers: { () -> () } = {}
	local function maintenir(b: GuiButton, changer: (Vector3?) -> ())
		local doigt: InputObject? = nil
		local function lacher()
			doigt = nil
			changer(nil)
			montrer()
		end
		table.insert(lachers, lacher)
		b.InputBegan:Connect(function(entree)
			if appui(entree) and not doigt then
				doigt = entree
				changer(entree.Position)
				montrer()
			end
		end)
		UserInputService.InputChanged:Connect(function(entree)
			local d = doigt
			if d and (entree == d or (entree.UserInputType == Enum.UserInputType.MouseMovement and d.UserInputType == Enum.UserInputType.MouseButton1)) then
				changer(entree.Position)
				montrer()
			end
		end)
		UserInputService.InputEnded:Connect(function(entree)
			local d = doigt
			if d and (entree == d or (entree.UserInputType == Enum.UserInputType.MouseButton1 and d.UserInputType == Enum.UserInputType.MouseButton1)) then
				lacher()
			end
		end)
	end
	maintenir(zone, function(position)
		etat.sens = if not position then 0 elseif position.X < zone.AbsolutePosition.X + zone.AbsoluteSize.X / 2 then -1 else 1
	end)
	maintenir(gaz, function(position)
		etat.gaz = position ~= nil
	end)
	maintenir(frein, function(position)
		etat.frein = position ~= nil
	end)
	droit.Activated:Connect(function()
		redresser()
	end)

	-- Menu Roblox ouvert, appel, changement d'application : on relâche tout (sinon le gaz reste collé)
	local function toutLacher()
		for _, lacher in lachers do
			lacher()
		end
	end
	GuiService.MenuOpened:Connect(toutLacher)
	UserInputService.WindowFocusReleased:Connect(toutLacher)

	Ecran.suivre(function()
		local vue = Ecran.taille()
		local t = math.clamp(math.min(vue.Y * 0.27, vue.X * 0.13), 64, 150) -- taille d'une flèche
		local bord = math.max(14, t * 0.2)
		zone.Size = UDim2.fromOffset(t * 2.25, t * 1.35)
		zone.Position = UDim2.new(0, bord, 1, -bord * 0.6)
		gauche.Size, droite.Size = UDim2.fromOffset(t, t), UDim2.fromOffset(t, t)
		gauche.Position, droite.Position = UDim2.new(0, t / 2, 0.5, 0), UDim2.new(1, -t / 2, 0.5, 0)
		local g = t * 1.25
		gaz.Size = UDim2.fromOffset(g, g)
		gaz.Position = UDim2.new(1, -bord - g / 2, 1, -bord - g / 2)
		frein.Size = UDim2.fromOffset(t, t)
		frein.Position = UDim2.new(1, -bord * 2 - g - t / 2, 1, -bord - t / 2)
		local petit = math.max(t * 0.62, 48)
		droit.Size = UDim2.fromOffset(petit, petit)
		droit.Position = UDim2.new(1, -bord - petit / 2, 1, -bord * 2 - g - petit / 2)
	end)
end

function Boutons.visible(oui: boolean)
	if gui then
		gui.Enabled = oui
	end
end

-- gaz (-1 à 1) et volant (-1 à 1). Un petit appui sur une flèche = un petit coup de volant.
function Boutons.lire(dt: number): (number, number)
	local T = Config.Tactile
	if etat.sens == 0 then
		etat.volant = 0
	elseif etat.volant * etat.sens <= 0 then
		etat.volant = etat.sens * T.DepartFleche
	else
		etat.volant = math.clamp(etat.volant + etat.sens * dt * (1 - T.DepartFleche) / T.MonteeFleche, -1, 1)
	end
	return if etat.frein then -1 elseif etat.gaz then 1 else 0, etat.volant
end

return Boutons

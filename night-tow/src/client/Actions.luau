--!strict
--[[
	Actions : le gros bouton TREUIL (touche E, bouton A de la manette, ou le pouce).
	Il n'apparaît que lorsqu'il peut servir. Le serveur revérifie tout de toute façon.
]]
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Textes = require(Partage.Textes)
local Conduite = require(script.Parent.Conduite)
local Dessin = require(script.Parent.Dessin)
local Ecran = require(script.Parent.Ecran)

local Actions = {}

Actions.pres = false -- une voiture libre est à portée du treuil
Actions.possible = false -- … et je suis arrêté : le bouton est là

local function voiturePres(): boolean
	local modele = Conduite.modele
	local chassis = modele and modele.PrimaryPart
	if not modele or not chassis or Conduite.voiture or modele:GetAttribute("Treuil") then
		return false
	end
	for _, m in CollectionService:GetTagged("Voiture") do
		local cv = m:IsA("Model") and m.PrimaryPart
		if cv and m:GetAttribute("Etat") == "libre"
			and (cv.Position - chassis.Position).Magnitude < Config.Treuil.Portee - 1 then
			return true
		end
	end
	return false
end

function Actions.demarrer()
	local ecran = Ecran.creer("Actions", false, 6)
	local bouton = Instance.new("TextButton")
	bouton.Name = "Treuil"
	bouton.Text = if Ecran.TACTILE then Textes.TREUIL elseif Ecran.MANETTE then "A  ·  " .. Textes.TREUIL else "E  ·  " .. Textes.TREUIL
	Dessin.habiller(bouton, Dessin.OR)
	bouton.BackgroundColor3 = Color3.fromRGB(178, 112, 22)
	bouton.Visible = false
	bouton.Parent = ecran
	Ecran.suivre(function()
		local vue = Ecran.taille()
		if Ecran.TACTILE then -- au-dessus de FREIN, sous le pouce droit
			local t = math.clamp(math.min(vue.Y * 0.27, vue.X * 0.13), 64, 150)
			local bord = math.max(14, t * 0.2)
			bouton.AnchorPoint = Vector2.new(1, 1)
			bouton.Size = UDim2.fromOffset(t * 1.6, t * 0.75)
			bouton.Position = UDim2.new(1, -bord * 2.2 - t * 1.25, 1, -bord * 2 - t)
			bouton.TextSize = t * 0.32
		else
			bouton.AnchorPoint = Vector2.new(0.5, 1)
			bouton.Size = UDim2.fromOffset(230, 58)
			bouton.Position = UDim2.new(0.5, 0, 1, -110)
			bouton.TextSize = 28
		end
	end)

	local action = ReplicatedStorage:WaitForChild("Action") :: RemoteEvent
	local dernier = 0
	local function treuil()
		if Actions.possible and os.clock() - dernier > 0.5 then
			dernier = os.clock()
			action:FireServer("treuil")
		end
	end
	bouton.Activated:Connect(function()
		treuil()
	end)
	ContextActionService:BindAction("NightTow_Treuil", function(_, etat)
		if etat == Enum.UserInputState.Begin then
			treuil()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.E, Enum.KeyCode.ButtonA)

	while true do
		Actions.pres = voiturePres()
		Actions.possible = Actions.pres and math.abs(Conduite.vitesse) < Config.Treuil.VitesseMax
		bouton.Visible = Actions.possible
		task.wait(0.1)
	end
end

return Actions

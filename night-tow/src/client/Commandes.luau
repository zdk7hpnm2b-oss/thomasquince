--!strict
-- Commandes : rassemble clavier, manette et téléphone en deux nombres, « gaz » et « volant ».
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local BoutonsTactiles = require(script.Parent.BoutonsTactiles)
local Ecran = require(script.Parent.Ecran)

local Commandes = {}

local K = Enum.KeyCode
-- Claviers français (ZQSD) et américain (WASD) à la fois, plus les flèches
local AVANCER, RECULER = { K.W, K.Z, K.Up }, { K.S, K.Down }
local GAUCHE, DROITE = { K.A, K.Q, K.Left }, { K.D, K.Right }

local function enfoncee(touches: { Enum.KeyCode }): number
	for _, t in touches do
		if UserInputService:IsKeyDown(t) then
			return 1
		end
	end
	return 0
end

function Commandes.brancher(redresser: () -> ())
	if Ecran.TACTILE then
		BoutonsTactiles.creer(redresser)
	end
	ContextActionService:BindAction("NightTow_Redresser", function(_, etat)
		if etat == Enum.UserInputState.Begin then
			redresser()
		end
		return Enum.ContextActionResult.Sink
	end, false, K.R, K.ButtonX)
end

function Commandes.lire(dt: number): (number, number)
	local gaz, volant = 0, 0
	if Ecran.TACTILE then
		gaz, volant = BoutonsTactiles.lire(dt)
	end
	if UserInputService:GetFocusedTextBox() then
		return gaz, volant -- on écrit dans le chat : le clavier ne conduit pas
	end
	local gazClavier = enfoncee(AVANCER) - enfoncee(RECULER)
	local volantClavier = enfoncee(DROITE) - enfoncee(GAUCHE)
	gaz = if gazClavier ~= 0 then gazClavier else gaz
	volant = if volantClavier ~= 0 then volantClavier else volant

	local manette = UserInputService:GetConnectedGamepads()[1]
	if manette then
		local droite, gauche = 0, 0
		for _, e in UserInputService:GetGamepadState(manette) do
			if e.KeyCode == K.ButtonR2 then
				droite = e.Position.Z
			elseif e.KeyCode == K.ButtonL2 then
				gauche = e.Position.Z
			elseif e.KeyCode == K.Thumbstick1 and math.abs(e.Position.X) > 0.15 then
				-- petit geste = petit virage
				volant = math.sign(e.Position.X) * ((math.abs(e.Position.X) - 0.15) / 0.85) ^ 1.3
			end
		end
		if droite > 0.1 or gauche > 0.1 then
			gaz = droite - gauche
		end
	end
	return math.clamp(gaz, -1, 1), math.clamp(volant, -1, 1)
end

return Commandes

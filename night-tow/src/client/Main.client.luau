--!strict
-- Démarrage chez le joueur. Un module en panne n'empêche pas les autres de marcher.
local Actions = require(script.Parent.Actions)
local Animation = require(script.Parent.Animation)
local AnimationVoitures = require(script.Parent.AnimationVoitures)
local Boutique = require(script.Parent.Boutique)
local Camera = require(script.Parent.Camera)
local Conduite = require(script.Parent.Conduite)
local Interface = require(script.Parent.Interface)
local Objectif = require(script.Parent.Objectif)

local modules: { [string]: () -> () } = {
	Conduite = Conduite.demarrer,
	Camera = Camera.demarrer,
	Animation = Animation.demarrer,
	AnimationVoitures = AnimationVoitures.demarrer,
	Actions = Actions.demarrer,
	Boutique = Boutique.demarrer,
	Objectif = Objectif.demarrer,
	Interface = Interface.demarrer,
}
for nom, demarrer in modules do
	task.spawn(function()
		local ok, erreur = pcall(demarrer)
		if not ok then
			warn("[Night Tow] " .. nom .. " : " .. tostring(erreur))
		end
	end)
end

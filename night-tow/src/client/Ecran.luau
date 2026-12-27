--!strict
--[[
	Ecran : téléphone ou ordinateur ? On décide UNE fois, au démarrage, et on n'en change plus.
	(Dans Mall Drift, l'interface changeait en cours de partie : boutons qui disparaissent.)
	L'encoche et la barre Roblox du haut sont évitées grâce à « ScreenInsets ».
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Ecran = {}

local dernier = UserInputService:GetLastInputType()
local tactile = UserInputService.TouchEnabled
	and (not UserInputService.KeyboardEnabled or not UserInputService.MouseEnabled or dernier == Enum.UserInputType.Touch)

Ecran.TACTILE = tactile
Ecran.MANETTE = not tactile and (GuiService:IsTenFootInterface() or string.find(dernier.Name, "Gamepad") ~= nil)

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui

-- sousBarre = true : sous la barre Roblox du haut. false : tout l'écran, sauf l'encoche.
function Ecran.creer(nom: string, sousBarre: boolean, ordre: number): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = nom
	g.ResetOnSpawn = false
	g.DisplayOrder = ordre
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.ScreenInsets = if sousBarre then Enum.ScreenInsets.CoreUISafeInsets else Enum.ScreenInsets.DeviceSafeInsets
	g.Parent = playerGui
	return g
end

function Ecran.taille(): Vector2
	local camera = Workspace.CurrentCamera
	local vue = if camera then camera.ViewportSize else Vector2.zero
	-- (au tout début, Roblox annonce parfois un écran de 1 pixel)
	return if vue.X > 100 and vue.Y > 100 then vue else Vector2.new(1280, 720)
end

-- Appelle « placer » maintenant, puis à chaque changement de taille de l'écran
function Ecran.suivre(placer: () -> ())
	local connexion: RBXScriptConnection? = nil
	local function brancher()
		if connexion then
			connexion:Disconnect()
		end
		local camera = Workspace.CurrentCamera
		connexion = if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(placer) else nil
		placer()
	end
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(brancher)
	brancher()
end

return Ecran

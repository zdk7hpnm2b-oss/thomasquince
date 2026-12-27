--!strict
--[[
	Camera : suit la dépanneuse par derrière, sans jamais traverser un mur.
	Amélioration par rapport à Mall Drift : on lance une « boule » et pas un simple rayon,
	donc la caméra ne passe plus à moitié dans l'angle d'un mur.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage:WaitForChild("Partage").Config)
local Conduite = require(script.Parent.Conduite)

local Camera = {}

local R = Config.Camera
local direction = -Vector3.zAxis
local recul = 1 -- part de la distance voulue (moins de 1 quand un mur est derrière)
local suivie: Model? = nil

local rayon = RaycastParams.new()
rayon.CollisionGroup = "Depanneuse"
rayon.RespectCanCollide = true -- (les objets qu'on traverse ne cachent plus le mur derrière eux)

local function image(dt: number)
	local camera = Workspace.CurrentCamera
	local modele = Conduite.modele
	local chassis = modele and modele.PrimaryPart
	if not camera then
		return
	end
	if not chassis then
		if suivie then -- plus au volant : on rend la caméra normale
			suivie = nil
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = R.Champ
		end
		return
	end
	local avant = Vector3.new(chassis.CFrame.LookVector.X, 0, chassis.CFrame.LookVector.Z)
	if avant.Magnitude < 0.05 then
		return
	end
	avant = avant.Unit
	if suivie ~= modele then
		suivie = modele
		direction, recul = avant, 1
	end
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable -- (Roblox la remet à zéro quand le personnage change)
	end

	local melange = direction:Lerp(avant, 1 - math.exp(-R.Souplesse * dt))
	direction = if melange.Magnitude > 0.05 then melange.Unit else avant

	local centre = chassis.Position
	local pivot = centre + Vector3.new(0, 5, 0)
	local trajet = centre - direction * R.Distance + Vector3.new(0, R.Hauteur, 0) - pivot
	local obstacle = Workspace:Spherecast(pivot, R.Rayon, trajet, rayon)
	local possible = if obstacle then math.max(obstacle.Distance / trajet.Magnitude, 0.15) else 1
	-- Elle se rapproche tout de suite (jamais dans le mur), et repart doucement
	recul = if possible < recul then possible else recul + (possible - recul) * (1 - math.exp(-R.RetourMur * dt))

	local vise = centre + direction * R.RegardDevant + Vector3.new(0, 2.5, 0)
	camera.CFrame = CFrame.lookAt(pivot + trajet * recul, vise)
	camera.Focus = chassis.CFrame
	camera.FieldOfView = R.Champ + R.ChampVitesse * math.clamp(math.abs(Conduite.vitesse) / Config.Depanneuse.VitesseMax, 0, 1)
end

function Camera.demarrer()
	RunService:BindToRenderStep("NightTow_Camera", Enum.RenderPriority.Camera.Value + 1, image)
end

return Camera

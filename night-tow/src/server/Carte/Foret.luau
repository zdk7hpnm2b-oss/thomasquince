--!strict
-- Foret : des sapins en blocs simples, plantés au hasard (mais toujours les mêmes) loin de la route.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Route = require(Partage.Route)
local Fabrique = require(script.Parent.Parent.Fabrique)

local C = Config.Carte
local Foret = {}

local TRONC = Color3.fromRGB(62, 48, 40)
local VERTS = { Color3.fromRGB(32, 58, 48), Color3.fromRGB(26, 50, 44), Color3.fromRGB(38, 64, 46) }

-- Vrai si un arbre a le droit de pousser ici
function Foret.libre(x: number, z: number): boolean
	if Route.distance(x, z) < C.LargeurRoute / 2 + 12 then
		return false
	end
	if math.abs(x - C.RiviereX) < C.RiviereLargeur / 2 + 6 and z < C.LacZ + 6 then
		return false -- la rivière
	end
	if math.abs(x) < 62 and z > 270 then
		return false -- le garage et sa flèche
	end
	if math.abs(x - C.StationX) < 58 and z < -330 then
		return false -- la station
	end
	return not (math.abs(x + C.DemiLongueur) < 100 and math.abs(z) < C.TunnelDemiLongueur + 16) -- la colline du tunnel
end

local function sapin(x: number, z: number, h: Random, parent: Instance)
	local taille = h:NextNumber(0.8, 1.45)
	local vert = VERTS[h:NextInteger(1, #VERTS)]
	local tourne = h:NextNumber(0, math.pi)
	local arbre = Instance.new("Model")
	arbre.Name = "Sapin"
	Fabrique.decor(Vector3.new(1.8, 9, 1.8) * taille, CFrame.new(x, 4.5 * taille, z), { nom = "Tronc", couleur = TRONC, matiere = Enum.Material.Wood, parent = arbre })
	for i = 0, 2 do
		local l = (13 - i * 3.8) * taille
		Fabrique.decor(Vector3.new(l, 7 * taille, l), CFrame.new(x, (10 + i * 6) * taille, z) * CFrame.Angles(0, tourne + i * math.pi / 4, 0), {
			nom = "Feuillage", couleur = vert, matiere = Enum.Material.Grass, collision = false, parent = arbre,
		})
	end
	arbre.Parent = parent
end

function Foret.construire(parent: Instance)
	local h = Random.new(C.Graine)
	local plantes, essais = 0, 0
	while plantes < C.Arbres and essais < C.Arbres * 40 do
		essais += 1
		-- La plupart près de la route (c'est ce qu'on voit), les autres un peu partout
		local x, z = 0, 0
		if h:NextNumber() < 0.8 then
			local cote = (C.LargeurRoute / 2 + h:NextNumber(13, 62)) * (if h:NextNumber() < 0.5 then -1 else 1)
			local ici = Route.repere(h:NextNumber(0, Route.LONGUEUR), cote).Position
			x, z = ici.X, ici.Z
		else
			x = h:NextNumber(-640, 640)
			z = h:NextNumber(-440, 460)
		end
		if Foret.libre(x, z) then
			plantes += 1
			sapin(x, z, h, parent)
		end
	end
end

return Foret

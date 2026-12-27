--!strict
-- Garage : le point de départ, avec une place par joueur, ouvert sur la route.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Fabrique = require(script.Parent.Parent.Fabrique)

local C = Config.Carte
local decor = Fabrique.decor
local Garage = {}

local OR = Color3.fromRGB(255, 196, 64)

-- L'emplacement d'une dépanneuse (n de 1 à 4), le nez vers la route
function Garage.place(n: number): CFrame
	local x = ((n - 1) % C.Places - (C.Places - 1) / 2) * C.EcartPlaces
	return CFrame.new(x, 0, C.GarageZ)
end

function Garage.construire(parent: Instance)
	local devant, fond = C.GarageZ - 26, C.GarageZ + 44
	local milieu, profondeur = (devant + fond) / 2, fond - devant
	local largeur, haut = C.Places * C.EcartPlaces + 12, 18
	local brique, sombre = Color3.fromRGB(112, 70, 60), Color3.fromRGB(52, 56, 66)
	local bordRoute = C.DemiLargeur + C.LargeurRoute / 2

	decor(Vector3.new(largeur, 1, fond - bordRoute), CFrame.new(0, -0.4, (fond + bordRoute) / 2), { nom = "Dalle", couleur = Color3.fromRGB(104, 107, 114), matiere = Enum.Material.Concrete, parent = parent }):SetAttribute("Route", true)
	for _, cote in { -1, 1 } do
		decor(Vector3.new(2, haut, profondeur), CFrame.new(cote * (largeur / 2 + 1), haut / 2, milieu), { nom = "Mur", couleur = brique, matiere = Enum.Material.Brick, ombre = true, parent = parent })
	end
	decor(Vector3.new(largeur + 4, haut, 2), CFrame.new(0, haut / 2, fond + 1), { nom = "Mur", couleur = brique, matiere = Enum.Material.Brick, ombre = true, parent = parent })
	decor(Vector3.new(largeur + 6, 2, profondeur + 6), CFrame.new(0, haut + 1, milieu), { nom = "Toit", couleur = sombre, matiere = Enum.Material.Metal, ombre = true, parent = parent })

	-- l'enseigne au-dessus de l'entrée
	local bandeau = decor(Vector3.new(largeur + 4, 6, 1.5), CFrame.new(0, haut + 4, devant - 3), { nom = "Enseigne", couleur = Color3.fromRGB(24, 26, 36), parent = parent })
	Fabrique.enseigne(bandeau, Enum.NormalId.Front, "NIGHT TOW", OR)
	decor(Vector3.new(largeur + 4, 0.5, 1.8), CFrame.new(0, haut + 0.8, devant - 3), { nom = "Lisere", couleur = OR, matiere = Enum.Material.Neon, collision = false, parent = parent })

	-- les places peintes au sol, leurs numéros et leurs lampes
	for n = 1, C.Places do
		local ici = Garage.place(n)
		for _, cote in { -1, 1 } do
			decor(Vector3.new(0.5, 0.1, 30), ici * CFrame.new(cote * (C.EcartPlaces / 2 - 0.4), 0.14, 0), { nom = "Ligne", couleur = OR, collision = false, parent = parent })
		end
		local numero = decor(Vector3.new(4, 4, 0.3), CFrame.new(ici.X, 11, fond - 0.2), { nom = "Numero", couleur = sombre, collision = false, parent = parent })
		Fabrique.enseigne(numero, Enum.NormalId.Front, tostring(n), OR)
		local l = decor(Vector3.new(2, 0.4, 12), CFrame.new(ici.X, haut - 0.3, C.GarageZ), { nom = "Neon", couleur = Color3.fromRGB(255, 232, 196), matiere = Enum.Material.Neon, collision = false, parent = parent })
		Fabrique.lampe(l, Color3.fromRGB(255, 220, 170), 30, 1.2)
	end

	-- la zone de livraison, peinte devant l'entrée
	local z1, z2 = C.LivraisonZ1, devant - 4
	local vert = Color3.fromRGB(90, 230, 140)
	for _, z in { z1, z2 } do
		decor(Vector3.new(C.LivraisonDemiX * 2, 0.1, 0.8), CFrame.new(0, 0.15, z), { nom = "Livraison", couleur = vert, matiere = Enum.Material.Neon, collision = false, parent = parent })
	end
	for i = -5, 5 do
		decor(Vector3.new(1.6, 0.1, 13), CFrame.new(i * 8, 0.14, (z1 + z2) / 2) * CFrame.Angles(0, math.rad(38), 0), { nom = "Rayure", couleur = OR, transparence = 0.45, collision = false, parent = parent })
	end

	-- un peu de vie contre le mur du fond : établi, étagères, pneus
	for _, dx in { -34, 34 } do
		decor(Vector3.new(14, 3.4, 4), CFrame.new(dx, 1.8, fond - 2.4), { nom = "Etabli", couleur = Color3.fromRGB(110, 78, 50), matiere = Enum.Material.Wood, parent = parent })
	end
	for i = 0, 3 do
		decor(Vector3.new(1.3, 4, 4), CFrame.new(-6, 0.8 + i * 1.3, fond - 3.4) * CFrame.Angles(0, 0, math.pi / 2), { nom = "Pneu", couleur = Color3.fromRGB(28, 28, 32), forme = Enum.PartType.Cylinder, parent = parent })
	end

	-- la grande flèche lumineuse de l'autre côté de la route : « c'est par là » (vers la droite)
	local zFleche = C.DemiLargeur - C.LargeurRoute / 2 - 8
	for _, dx in { -16, 16 } do
		decor(Vector3.new(0.8, 10, 0.8), CFrame.new(dx, 5, zFleche), { nom = "Poteau", couleur = sombre, parent = parent })
	end
	decor(Vector3.new(38, 7, 0.8), CFrame.new(0, 11, zFleche), { nom = "PanneauFleche", couleur = Color3.fromRGB(20, 22, 30), parent = parent })
	for i = 0, 3 do
		for _, sens in { -1, 1 } do
			decor(Vector3.new(4.2, 1, 0.4), CFrame.new(-12 + i * 8, 11 + sens * 1.2, zFleche + 0.6) * CFrame.Angles(0, 0, -sens * math.rad(38)), { nom = "Fleche", couleur = OR, matiere = Enum.Material.Neon, collision = false, parent = parent })
		end
	end

	-- Là où Roblox fait apparaître le personnage (invisible, le serveur l'assoit aussitôt)
	for n = 1, C.Places do
		local depart = Instance.new("SpawnLocation")
		depart.Name = "Depart"
		depart.Size = Vector3.new(6, 1, 6)
		depart.CFrame = Garage.place(n) * CFrame.new(0, -0.4, 0)
		depart.Transparency = 1
		depart.Anchored = true
		depart.CanCollide = false
		depart.CanQuery = false
		depart.CanTouch = false
		depart.Neutral = true
		depart.Duration = 0
		depart.Parent = parent
	end
end

return Garage

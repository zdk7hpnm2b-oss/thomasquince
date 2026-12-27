--!strict
-- Lieux : le pont, le tunnel et la station-service.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Fabrique = require(script.Parent.Parent.Fabrique)

local C = Config.Carte
local decor = Fabrique.decor
local Lieux = {}

local BETON = Color3.fromRGB(122, 126, 134)
local ACIER = Color3.fromRGB(92, 50, 46)
local ROCHE = Color3.fromRGB(66, 70, 76)

function Lieux.pont(parent: Instance)
	local z, longueur = -C.DemiLargeur, C.RiviereLargeur + 8
	local bord = C.LargeurRoute / 2 + 2
	decor(Vector3.new(longueur, 3, C.LargeurRoute + 8), CFrame.new(C.RiviereX, -2.4, z), { nom = "Tablier", couleur = BETON, matiere = Enum.Material.Concrete, parent = parent })
	for _, cote in { -1, 1 } do
		-- le parapet (solide) et sa poutre métallique au-dessus
		decor(Vector3.new(longueur, 3.4, 1), CFrame.new(C.RiviereX, 1.5, z + cote * bord), { nom = "Parapet", couleur = BETON, matiere = Enum.Material.Concrete, parent = parent })
		decor(Vector3.new(longueur, 1.2, 1.2), CFrame.new(C.RiviereX, 15, z + cote * bord), { nom = "Poutre", couleur = ACIER, matiere = Enum.Material.CorrodedMetal, collision = false, parent = parent })
		for i = 0, 4 do
			local x = C.RiviereX - longueur / 2 + 1 + i * (longueur - 2) / 4
			decor(Vector3.new(1.4, 14, 1.4), CFrame.new(x, 8, z + cote * bord), { nom = "Montant", couleur = ACIER, matiere = Enum.Material.CorrodedMetal, parent = parent })
			if i < 4 then
				local pas = (longueur - 2) / 4
				local y1, y2 = if i % 2 == 0 then 3 else 14.5, if i % 2 == 0 then 14.5 else 3
				local a = Vector3.new(x, y1, z + cote * bord)
				local b = Vector3.new(x + pas, y2, z + cote * bord)
				decor(Vector3.new(0.8, 0.8, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), { nom = "Diagonale", couleur = ACIER, matiere = Enum.Material.CorrodedMetal, collision = false, parent = parent })
			end
		end
	end
	for _, x in { C.RiviereX - 22, C.RiviereX + 22 } do
		decor(Vector3.new(5, 18, C.LargeurRoute), CFrame.new(x, -12.5, z), { nom = "Pile", couleur = BETON, matiere = Enum.Material.Concrete, parent = parent })
	end
end

function Lieux.tunnel(parent: Instance)
	local x, demi, haut = -C.DemiLongueur, C.TunnelDemiLongueur, C.TunnelHauteur
	local mur = C.LargeurRoute / 2 + 4
	for _, cote in { -1, 1 } do
		decor(Vector3.new(2, haut, demi * 2), CFrame.new(x + cote * (mur + 1), haut / 2, 0), { nom = "MurTunnel", couleur = BETON, matiere = Enum.Material.Concrete, parent = parent })
		-- la colline, en gros blocs un peu de travers
		decor(Vector3.new(44, haut + 6, demi * 2 - 6), CFrame.new(x + cote * (mur + 24), (haut + 6) / 2, 0), { nom = "Colline", couleur = ROCHE, matiere = Enum.Material.Rock, parent = parent })
		for i, z in { -62, -8, 50 } do
			decor(Vector3.new(38, 30, 52), CFrame.new(x + cote * (mur + 34), 14, z) * CFrame.Angles(0.12 * cote, i * 0.5, 0.35 * cote), { nom = "Colline", couleur = ROCHE, matiere = Enum.Material.Rock, parent = parent })
		end
		-- la bande qui guide dans le noir
		decor(Vector3.new(0.2, 0.5, demi * 2), CFrame.new(x + cote * (mur - 0.1), 4, 0), { nom = "Bande", couleur = Color3.fromRGB(255, 190, 90), matiere = Enum.Material.Neon, collision = false, parent = parent })
	end
	decor(Vector3.new(mur * 2 + 4, 2, demi * 2), CFrame.new(x, haut + 1, 0), { nom = "Plafond", couleur = BETON, matiere = Enum.Material.Concrete, parent = parent })
	decor(Vector3.new(mur * 2 + 60, 10, demi * 2 - 14), CFrame.new(x, haut + 6, 0), { nom = "Colline", couleur = ROCHE, matiere = Enum.Material.Rock, parent = parent })
	for _, bout in { -1, 1 } do
		decor(Vector3.new(mur * 2 + 12, 5, 3), CFrame.new(x, haut + 2.5, bout * (demi + 1)), { nom = "Portail", couleur = BETON, matiere = Enum.Material.Concrete, parent = parent })
		for _, cote in { -1, 1 } do
			decor(Vector3.new(5, haut, 3), CFrame.new(x + cote * (mur + 3.5), haut / 2, bout * (demi + 1)), { nom = "Portail", couleur = BETON, matiere = Enum.Material.Concrete, parent = parent })
		end
	end
	for z = -72, 72, 36 do
		local l = decor(Vector3.new(6, 0.4, 1.4), CFrame.new(x, haut - 0.3, z), { nom = "Neon", couleur = Color3.fromRGB(255, 196, 120), matiere = Enum.Material.Neon, collision = false, parent = parent })
		Fabrique.lampe(l, Color3.fromRGB(255, 186, 110), 34, 1.3)
	end
end

function Lieux.station(parent: Instance)
	local x, bordRoute = C.StationX, -C.DemiLargeur - C.LargeurRoute / 2
	local blanc, bleu = Color3.fromRGB(214, 218, 222), Color3.fromRGB(70, 210, 220)
	decor(Vector3.new(94, 1, 78), CFrame.new(x, -0.4, bordRoute - 38), { nom = "Dalle", couleur = Color3.fromRGB(96, 99, 106), matiere = Enum.Material.Concrete, parent = parent }):SetAttribute("Route", true)
	-- l'auvent
	local zAuvent = bordRoute - 30
	decor(Vector3.new(50, 2, 28), CFrame.new(x, 17, zAuvent), { nom = "Auvent", couleur = blanc, ombre = true, parent = parent })
	decor(Vector3.new(50.4, 0.7, 28.4), CFrame.new(x, 17, zAuvent), { nom = "Lisere", couleur = bleu, matiere = Enum.Material.Neon, collision = false, parent = parent })
	for _, dx in { -21, 21 } do
		decor(Vector3.new(1.6, 16, 1.6), CFrame.new(x + dx, 8, zAuvent), { nom = "Poteau", couleur = blanc, parent = parent })
	end
	for _, dx in { -10, 10 } do
		decor(Vector3.new(5, 0.6, 10), CFrame.new(x + dx, 0.3, zAuvent), { nom = "Ilot", couleur = BETON, matiere = Enum.Material.Concrete, parent = parent })
		decor(Vector3.new(2.4, 6, 3.4), CFrame.new(x + dx, 3.5, zAuvent), { nom = "Pompe", couleur = Color3.fromRGB(196, 72, 62), parent = parent })
		decor(Vector3.new(2.6, 1.6, 2.4), CFrame.new(x + dx, 5.4, zAuvent), { nom = "EcranPompe", couleur = bleu, matiere = Enum.Material.Neon, collision = false, parent = parent })
		local l = decor(Vector3.new(8, 0.3, 3), CFrame.new(x + dx, 15.8, zAuvent), { nom = "Neon", couleur = Color3.fromRGB(235, 245, 255), matiere = Enum.Material.Neon, collision = false, parent = parent })
		Fabrique.lampe(l, Color3.fromRGB(214, 236, 255), 42, 1.6)
	end
	-- la boutique
	local zBoutique = bordRoute - 66
	decor(Vector3.new(44, 13, 18), CFrame.new(x, 6.5, zBoutique), { nom = "Boutique", couleur = Color3.fromRGB(150, 152, 160), matiere = Enum.Material.Concrete, ombre = true, parent = parent })
	decor(Vector3.new(36, 6.5, 0.3), CFrame.new(x, 4.8, zBoutique + 9.1), { nom = "Vitrine", couleur = Color3.fromRGB(255, 214, 140), matiere = Enum.Material.Neon, transparence = 0.25, collision = false, parent = parent })
	for _, dx in { -9, 0, 9 } do
		decor(Vector3.new(0.7, 6.6, 0.5), CFrame.new(x + dx, 4.8, zBoutique + 9.2), { nom = "Cadre", couleur = Color3.fromRGB(40, 42, 48), collision = false, parent = parent })
	end
	local panneau = decor(Vector3.new(18, 3.4, 0.5), CFrame.new(x, 10.6, zBoutique + 9.3), { nom = "Panneau", couleur = Color3.fromRGB(24, 28, 38), collision = false, parent = parent })
	Fabrique.enseigne(panneau, Enum.NormalId.Back, "★ 24/7 ★", bleu)
end

return Lieux

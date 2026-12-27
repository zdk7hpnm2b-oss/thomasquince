--!strict
--[[
	Voitures : les 8 voitures abandonnées au bord de la route. On n'en crée jamais d'autres :
	une voiture livrée est repeinte et reposée ailleurs.
	Etat (attribut du modèle) : « libre », « treuil », « remorque » ou « livree ».
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Attelage = require(Partage.Attelage)
local Config = require(Partage.Config)
local Route = require(Partage.Route)
local FabriqueVoiture = require(script.Parent.FabriqueVoiture)

local C = Config.Carte
local Voitures = {}

export type Fiche = { modele: Model, genre: string, longueur: number, place: number, s: number }
local fiches: { Fiche } = {}
Voitures.fiches = fiches

local hasard = Random.new()

-- Les emplacements possibles, au bord de la route (jamais sur le pont, dans le tunnel ou devant une entrée)
local places: { { s: number, cote: number } } = {}
do
	local cote = 1
	for s = 150, Route.LONGUEUR - 130, 105 do
		local p = Route.point(s)
		local pont = p.Z < -200 and math.abs(p.X - C.RiviereX) < C.RiviereLargeur / 2 + 22
		local tunnel = p.X < -400 and math.abs(p.Z) < C.TunnelDemiLongueur + 22
		local station = p.Z < -200 and math.abs(p.X - C.StationX) < 60
		if not (pont or tunnel or station) then
			cote = -cote
			table.insert(places, { s = s, cote = cote })
		end
	end
end
Voitures.places = places

function Voitures.repere(place: number, angle: number): CFrame
	local p = places[place]
	return Route.repere(p.s, p.cote * (C.LargeurRoute / 2 - 4.6), Attelage.HAUTEUR_VOITURE + 0.16) * CFrame.Angles(0, angle, 0)
end

-- Pose une voiture sur un emplacement libre, si possible loin des joueurs (elle ne doit pas surgir sous leurs yeux)
function Voitures.poser(f: Fiche, joueurs: { Vector3 })
	local prises: { [number]: boolean } = {}
	for _, autre in fiches do
		if autre ~= f then
			prises[autre.place] = true
		end
	end
	local meilleur, record = 1, -1
	for i, p in places do
		if not prises[i] then
			local proche = 260 -- (au-delà, le brouillard cache tout : toutes les places se valent)
			for _, j in joueurs do
				proche = math.min(proche, (Route.point(p.s) - j).Magnitude)
			end
			local note = proche + hasard:NextNumber(0, 60)
			if note > record then
				meilleur, record = i, note
			end
		end
	end
	f.place, f.s = meilleur, places[meilleur].s
	local chassis = f.modele.PrimaryPart :: BasePart
	chassis.Anchored = true
	FabriqueVoiture.peindre(f.modele, FabriqueVoiture.COULEURS[hasard:NextInteger(1, #FabriqueVoiture.COULEURS)])
	FabriqueVoiture.groupe(f.modele, "Default")
	f.modele:PivotTo(Voitures.repere(meilleur, math.rad(hasard:NextNumber(-9, 9))))
	f.modele:SetAttribute("Etat", "libre")
end

function Voitures.libre(f: Fiche): boolean
	return f.modele:GetAttribute("Etat") == "libre"
end

-- La voiture libre la plus proche d'un point
function Voitures.proche(position: Vector3, portee: number): Fiche?
	local meilleure: Fiche? = nil
	local record = portee
	for _, f in fiches do
		if Voitures.libre(f) then
			local d = ((f.modele.PrimaryPart :: BasePart).CFrame.Position - position).Magnitude
			if d <= record then
				meilleure, record = f, d
			end
		end
	end
	return meilleure
end

function Voitures.demarrer()
	local dossier = Instance.new("Folder")
	dossier.Name = "Voitures"
	dossier.Parent = Workspace
	for _, genre in Config.Flotte do
		local modele = FabriqueVoiture.construire(genre)
		local f: Fiche = { modele = modele, genre = genre, longueur = (Config.Voitures :: any)[genre].Longueur, place = 0, s = 0 }
		table.insert(fiches, f)
		Voitures.poser(f, {})
		modele.Parent = dossier
	end
end

return Voitures

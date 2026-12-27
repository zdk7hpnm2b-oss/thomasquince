--!strict
--[[
	Objectif : toujours visible. Une ligne en haut (« 📻 Van en panne : vers le pont »), une flèche
	qui montre par où passer SUR LA ROUTE (pas à travers le lac), et une colonne de lumière sur place.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Route = require(Partage.Route)
local Textes = require(Partage.Textes)
local Conduite = require(script.Parent.Conduite)
local Dessin = require(script.Parent.Dessin)
local Ecran = require(script.Parent.Ecran)

local Objectif = {}

local joueur = Players.LocalPlayer

-- Ce qu'il y a à montrer : le texte, la distance par la route, et le point à suivre
local function calculer(p: Vector3): (string?, number, Vector3)
	local sorte = joueur:GetAttribute("Objectif")
	local s, position = joueur:GetAttribute("ObjectifS"), joueur:GetAttribute("ObjectifPosition")
	if type(s) ~= "number" or typeof(position) ~= "Vector3" then
		return nil, 0, p
	end
	local ici = Route.plusProche(p)
	local ecart = Route.ecart(ici, s)
	local direct = (Vector3.new(position.X, p.Y, position.Z) - p).Magnitude
	local proche = direct < 130
	local suivre = position
	if not proche then
		suivre = Route.point(ici + math.sign(ecart) * 70)
	end
	local texte: string
	if sorte == "garage" then
		texte = Textes.RETOUR
	else
		local genre = joueur:GetAttribute("ObjectifGenre")
		texte = string.format(Textes.RADIO, (Textes :: any)[genre or ""] or "", (Textes :: any)["LIEU_" .. Route.lieu(s)] or "")
	end
	return texte, if proche then direct else math.max(math.abs(ecart), direct), suivre
end

function Objectif.demarrer()
	local ecran = Ecran.creer("Objectif", true, 3)
	local taille = if Ecran.TACTILE then 17 else 21
	local ligne = Dessin.bulle(ecran, taille, Dessin.OR)
	ligne.Position = UDim2.new(0.5, 0, 0, 6)
	local fleche = Dessin.etiquette(ecran, taille * 2.2, true)
	fleche.AnchorPoint = Vector2.new(0.5, 0.5)
	fleche.Size = UDim2.fromOffset(50, 50)
	fleche.Position = UDim2.new(0.5, 0, 0, taille + 58)
	fleche.Text = "▲"
	fleche.TextColor3 = Dessin.OR
	fleche.Visible = false

	-- La colonne de lumière
	local colonne = Instance.new("Part")
	colonne.Name = "Balise"
	colonne.Anchored, colonne.CanCollide, colonne.CanQuery, colonne.CanTouch = true, false, false, false
	colonne.CastShadow = false
	colonne.Material = Enum.Material.Neon
	colonne.Transparency = 0.55
	colonne.Size = Vector3.new(1.2, 90, 1.2)
	local suivre: Vector3? = nil

	RunService.RenderStepped:Connect(function()
		local camera = Workspace.CurrentCamera
		if suivre and camera then
			local v = camera.CFrame:VectorToObjectSpace(suivre - camera.CFrame.Position)
			fleche.Rotation = math.deg(math.atan2(v.X, -v.Z))
		end
	end)

	while true do
		task.wait(0.15)
		local modele = Conduite.modele
		local chassis = modele and modele.PrimaryPart
		local texte: string?, distance, point = nil, 0, Vector3.zero
		if modele and chassis and not modele:GetAttribute("Treuil") then
			texte, distance, point = calculer(chassis.Position)
		end
		ligne.Visible = texte ~= nil
		fleche.Visible = texte ~= nil
		suivre = if texte then point else nil
		if texte then
			ligne.Text = texte .. "  ·  " .. string.format(Textes.METRES, math.floor(distance / 10 + 0.5) * 10)
			local garage = joueur:GetAttribute("Objectif") == "garage"
			local couleur = if garage then Dessin.VERT else Dessin.OR
			fleche.TextColor3 = couleur
			colonne.Color = couleur
			local position = joueur:GetAttribute("ObjectifPosition") :: Vector3
			colonne.Position = Vector3.new(position.X, 52, position.Z)
		end
		colonne.Parent = if texte then Workspace else nil
	end
end

return Objectif

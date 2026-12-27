--!strict
-- Démarrage du serveur : la nuit, la carte, puis les joueurs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Partage").Config)
local Ambiance = require(script.Parent.Ambiance)
local Carte = require(script.Parent.Carte)
local Joueurs = require(script.Parent.Joueurs)
local Remorquage = require(script.Parent.Remorquage)
local Voitures = require(script.Parent.Voitures)

local debut = os.clock()
Ambiance.installer()
Carte.construire()
Joueurs.groupes()
Voitures.demarrer()
Remorquage.demarrer()
Joueurs.demarrer()
print(string.format("[Night Tow] version %d prête en %.2f s", Config.VERSION, os.clock() - debut))

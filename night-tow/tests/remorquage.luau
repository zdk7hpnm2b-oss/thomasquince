-- Remorquage : les 5 voitures, la physique de la remorque, puis tout le parcours côté serveur
-- (treuil → accrochée → livrée) avec de faux joueurs, tricheurs compris.
local O = require("./lib/outils")
local R = O.roblox
local CF, V3 = R.CFrame, R.Vector3
local Config, Route, Attelage = O.charger("shared/Config"), O.charger("shared/Route"), O.charger("shared/Attelage")
local Modele = O.charger("shared/ModeleConduite")

-- 1) Les voitures ------------------------------------------------------------
local FV = O.charger("server/FabriqueVoiture")
for genre, f in Config.Voitures do
	local m = FV.construire(genre)
	local n, masses, ancrees, bas = 0, 0, 0, 99
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") then
			n += 1
			if not d.Massless then masses += 1 end
			if d.Anchored then ancrees += 1 end
			if d.CanCollide then bas = math.min(bas, d.CFrame.Position.Y - d.Size.Y / 2) end
		end
	end
	-- tout est relié au châssis ?
	local relie, change = { [m.PrimaryPart] = true }, true
	while change do
		change = false
		for _, j in m:GetDescendants() do
			if (j:IsA("WeldConstraint") or j:IsA("Motor6D")) and relie[j.Part0] ~= relie[j.Part1] then
				relie[j.Part0], relie[j.Part1], change = true, true, true
			end
		end
	end
	local r = 0
	for _ in relie do r += 1 end
	O.verifier(r == n and masses == 1 and ancrees == 1 and math.abs(bas) < 0.01 and n < 60,
		genre .. " : " .. n .. " pièces reliées, un seul bloc pesant, posée au sol")
end

-- 2) La remorque ---------------------------------------------------------------
local function rouler(genre, images, dt, gaz, volant, angle, v)
	local e, L = Modele.nouveau(), Config.Voitures[genre].Longueur
	local maxi = 0
	for _ = 1, images do
		local c, r
		v, c, r = Modele.avancer(e, { dt = dt, gaz = gaz, volant = volant, avant = v, cote = 0, auSol = true, surRoute = true, tactile = false, charge = Config.Voitures[genre].Charge })
		angle += (Modele.remorque(angle, v, r, Attelage.CROCHET_Z, Attelage.BARRE + L - 2.5) - r) * dt
		maxi = math.max(maxi, math.abs(angle))
	end
	return v, angle, maxi
end
for _, genre in { "Citadine", "Limousine" } do
	for _, dt in { 1 / 60, 1 / 20 } do
		local n = math.floor(1 / dt + 0.5)
		local _, a = rouler(genre, 6 * n, dt, 1, 0, 0.8, 0)
		O.verifier(math.abs(a) < 0.03, string.format("%s, %d images/s : revient dans l'axe en roulant", genre, n))
		local _, b, m = rouler(genre, 8 * n, dt, -1, 0, 0.5, 0)
		O.verifier(math.abs(b) < 0.03 and m < 0.75, "   marche arrière : ne se met pas en travers")
		local _, _, k = rouler(genre, 10 * n, dt, 1, 1, 0, 40)
		O.verifier(k < math.rad(Config.Remorque.AngleMax + 8), string.format("   virage à fond : pliée de %.0f° au maximum", math.deg(k)))
		local _, _, k2 = rouler(genre, 10 * n, dt, -1, 1, 0, 0)
		O.verifier(k2 < math.rad(Config.Remorque.AngleMax + 8), string.format("   marche arrière en braquant : %.0f°", math.deg(k2)))
	end
	print(string.format("       vitesse de pointe avec %s : %.0f", genre, (rouler(genre, 1500, 1 / 60, 1, 0, 0, 0))))
end
local nan = 0 / 0
local x = Modele.remorque(nan, nan, nan, 11, 12)
O.verifier(x == x, "un nombre abîmé (NaN) ne casse rien")

-- Le trajet du treuil finit exactement au crochet, sans saut brusque
local dep = Route.repere(400, 5, Attelage.HAUTEUR_DEPANNEUSE)
local depart = Route.repere(420, 14, Attelage.HAUTEUR_VOITURE)
local pas, avant = 0, depart.Position
for i = 0, 144 do
	local p = Attelage.trajet(depart, dep, 23, i / 144).Position
	pas = math.max(pas, (p - avant).Magnitude)
	avant = p
end
O.verifier((avant - Attelage.cible(dep, 23).Position).Magnitude < 0.01 and pas < 2.5, string.format("treuil : trajet continu (%.1f studs par image au plus)", pas))

-- 3) Le serveur, avec de faux joueurs --------------------------------------------
local function propriete(classe, nom, defaut)
	local valeurs = setmetatable({}, { __mode = "k" })
	R.implementProperty(classe, nom, function(i) return valeurs[i] or defaut end, function(i, v) valeurs[i] = v end)
end
propriete("BasePart", "AssemblyLinearVelocity", V3.zero)
propriete("BasePart", "AssemblyAngularVelocity", V3.zero)
local conducteurs = {}
R.implementMethod("BasePart", "SetNetworkOwner", function(p, j)
	assert(not p.Anchored, "SetNetworkOwner sur une pièce ancrée")
	conducteurs[p] = j
end)
R.implementMethod("Model", "PivotTo", function(m, cible)
	local base = m.PrimaryPart.CFrame:Inverse()
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") then d.CFrame = cible * (base * d.CFrame) end
	end
end)

local attente = {}
O.tache.delay = function(t, f) table.insert(attente, f) end
local function finirAttente()
	local l = attente
	attente = {}
	for _, f in l do f() end
end
local joueurs, camions, volants, dits = {}, {}, {}, {}
O.services.Players = { GetPlayers = function() return joueurs end }
local obstacle = {}
local Voitures = O.charger("server/Voitures")
O.services.Workspace = setmetatable({
	GetServerTimeNow = function() return 0 end,
	GetPartBoundsInBox = function() return obstacle end,
}, { __index = O.espace })
local perdue
O.remplacer("server/Joueurs", {
	modele = function(j) return camions[j] end,
	auVolant = function(j) return volants[j] end,
	quandPerdue = function(f) perdue = f end,
})
local treuil
O.remplacer("server/Reseau", {
	quand = function(_, f) treuil = f end,
	dire = function(j, sorte, v) table.insert(dits, sorte .. ":" .. tostring(v)) end,
})
O.tache.spawn = function() end
local paye = {}
O.remplacer("server/Comptes", { livraison = function(j, montant)
	j:SetAttribute("Livraisons", (j:GetAttribute("Livraisons") or 0) + 1)
	table.insert(paye, montant)
end })
local Remorquage = O.charger("server/Remorquage")
O.services.Workspace = O.espace
Voitures.demarrer()
Remorquage.demarrer()

local Depanneuse = O.charger("server/Depanneuse")
local function joueur(id)
	local a = {}
	local j = { UserId = id, Name = "J" .. id, GetAttribute = function(_, k) return a[k] end, SetAttribute = function(_, k, v) a[k] = v end }
	table.insert(joueurs, j)
	camions[j] = Depanneuse.construire(j, CF.new(0, 0, 398), 60, 2)
	volants[j] = true
	return j
end
local function etats()
	local n = {}
	for _, f in Voitures.fiches do local e = f.modele:GetAttribute("Etat") n[e] = (n[e] or 0) + 1 end
	return n
end

O.verifier(#Voitures.fiches == 8, "8 voitures, jamais plus")
O.verifier(#Voitures.places >= 16, #Voitures.places .. " emplacements au bord de la route")
local uniques, nb = {}, 0
for _, f in Voitures.fiches do if not uniques[f.place] then uniques[f.place] = true nb += 1 end end
O.verifier(nb == 8, "jamais deux voitures au même endroit")

local A, B = joueur(1), joueur(2)
Remorquage.passage()
O.verifier(A:GetAttribute("Objectif") == "voiture" and A:GetAttribute("ObjectifS") ~= B:GetAttribute("ObjectifS"), "deux joueurs n'ont pas la même voiture à chercher")
treuil(A)
O.verifier(etats().libre == 8 and dits[#dits] == "refus:REFUS_LOIN", "treuil depuis le garage : refusé (trop loin)")

local function garer(j)
	camions[j].PrimaryPart.AssemblyLinearVelocity = V3.zero
	local s = j:GetAttribute("ObjectifS")
	camions[j]:PivotTo(Route.repere(s + 12, 0, Attelage.HAUTEUR_DEPANNEUSE))
end
garer(A)
camions[A].PrimaryPart.AssemblyLinearVelocity = V3.new(30, 0, 0)
treuil(A)
O.verifier(etats().libre == 8 and dits[#dits] == "refus:REFUS_VITE", "treuil en roulant : refusé")
camions[A].PrimaryPart.AssemblyLinearVelocity = V3.zero
obstacle = { true }
treuil(A)
O.verifier(etats().libre == 8 and dits[#dits] == "refus:REFUS_PLACE", "obstacle derrière : refusé")
obstacle = {}
volants[A] = false
treuil(A)
O.verifier(etats().libre == 8, "pas au volant : rien")
volants[A] = true
treuil(A)
treuil(A)
O.verifier(etats().treuil == 1 and #attente == 1 and camions[A]:GetAttribute("Treuil") == true, "treuil lancé une seule fois, même en appuyant deux fois")
camions[B]:PivotTo(camions[A].PrimaryPart.CFrame)
treuil(B)
O.verifier(etats().treuil == 1, "un autre joueur ne peut pas prendre la même voiture")
finirAttente()
O.verifier(camions[A]:GetAttribute("Treuil") == nil, "le treuil est libéré")
local f
for _, g in Voitures.fiches do if g.modele:GetAttribute("Etat") == "remorque" then f = g end end
local cd = camions[A].PrimaryPart
local joint = cd:FindFirstChild("Attelage")
O.verifier(f ~= nil and joint ~= nil and conducteurs[f.modele.PrimaryPart] == A and camions[A]:GetAttribute("Treuil") == nil, "accrochée, et confiée au conducteur")
local a0 = (cd.CFrame * joint.Attachment0.CFrame).Position
local a1 = (f.modele.PrimaryPart.CFrame * joint.Attachment1.CFrame).Position
O.verifier((a0 - a1).Magnitude < 0.01, "les deux bouts de l'attelage se touchent exactement (aucune secousse)")
Remorquage.passage()
O.verifier(A:GetAttribute("Objectif") == "garage", "l'objectif devient : retour au garage")

local function auGarage(j)
	local c = CF.new(0, Attelage.HAUTEUR_DEPANNEUSE, 370)
	camions[j]:PivotTo(c)
	f.modele:PivotTo(Attelage.cible(c, f.longueur))
end
auGarage(A)
Remorquage.passage()
O.verifier(A:GetAttribute("Livraisons") == nil, "téléportation jusqu'au garage : pas payée tout de suite")
O.horloge += 60
cd.AssemblyLinearVelocity = V3.new(50, 0, 0)
Remorquage.passage()
O.verifier(A:GetAttribute("Livraisons") == nil, "trop vite dans le garage : pas livrée")
cd.AssemblyLinearVelocity = V3.new(8, 0, 0)
Remorquage.passage()
Remorquage.passage()
O.verifier(A:GetAttribute("Livraisons") == 1 and etats().livree == 1 and not cd:FindFirstChild("Attelage") and not cd:FindFirstChild("Cable"), "livrée une seule fois, câble et attelage retirés")
finirAttente()
O.verifier(etats().libre == 8 and f.modele.PrimaryPart.Anchored, "la même voiture ressert ailleurs")

O.verifier(#paye == 1 and paye[1] >= 100, "payée une fois : " .. tostring(paye[1]) .. " $")

-- Départ en plein treuil, puis en plein remorquage
Remorquage.passage()
garer(A)
treuil(A)
perdue(A)
finirAttente()
O.verifier(etats().libre == 8 and conducteurs[f.modele.PrimaryPart] ~= nil, "départ pendant le treuil : la voiture redevient libre")
camions[A]:SetAttribute("Treuil", nil)
Remorquage.passage()
garer(A)
treuil(A)
finirAttente()
O.verifier(etats().remorque == 1, "deuxième remorquage")
perdue(A)
O.verifier(etats().libre == 8, "départ en plein remorquage : la voiture redevient libre")

-- 60 livraisons : rien ne s'accumule, les 8 voitures restent à des places différentes
for _ = 1, 60 do
	Remorquage.passage()
	garer(A)
	treuil(A)
	finirAttente()
	for _, g in Voitures.fiches do if g.modele:GetAttribute("Etat") == "remorque" then f = g end end
	auGarage(A)
	O.horloge += 60
	Remorquage.passage()
	finirAttente()
end
uniques, nb = {}, 0
for _, g in Voitures.fiches do if not uniques[g.place] then uniques[g.place] = true nb += 1 end end
O.verifier(A:GetAttribute("Livraisons") == 61 and nb == 8 and etats().libre == 8, "61 livraisons d'affilée (" .. tostring(A:GetAttribute("Livraisons")) .. ") sans rien casser")

-- Pour regarder le résultat en 3D : lune run tests/remorquage.luau export chemin.json
local args = require("@lune/process").args
if args[1] == "export" then
	local out = {}
	local function ajouter(m)
		for _, p in m:GetDescendants() do
			if p:IsA("Part") and p.Transparency < 1 then
				table.insert(out, { n = p.Name, f = p.Shape.Name, t = p.Transparency, m = p.Material.Name, c = { p.Color.R, p.Color.G, p.Color.B }, s = { p.Size.X, p.Size.Y, p.Size.Z }, p = { p.CFrame:GetComponents() } })
			end
		end
	end
	for i = 1, 5 do
		local g = Voitures.fiches[i]
		g.modele:PivotTo(CF.new((i - 3) * 12, Attelage.HAUTEUR_VOITURE, 0))
		FV.peindre(g.modele, FV.COULEURS[i])
		ajouter(g.modele)
	end
	local c = CF.new(45, Attelage.HAUTEUR_DEPANNEUSE, -12)
	camions[A]:PivotTo(c)
	Voitures.fiches[8].modele:PivotTo(Attelage.cible(c, Voitures.fiches[8].longueur))
	ajouter(camions[A])
	ajouter(Voitures.fiches[8].modele)
	require("@lune/fs").writeFile(args[2], require("@lune/serde").encode("json", out))
end
O.fin()

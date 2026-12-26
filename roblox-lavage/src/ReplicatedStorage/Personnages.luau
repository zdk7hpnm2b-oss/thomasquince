--[[ PERSONNAGES : fabrique les clients et les habitants (corps R15, coiffures, vêtements) ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local P = {}
local rgb = Color3.fromRGB
local M = Enum.Material
local PEAUX = { rgb(244, 208, 178), rgb(224, 172, 132), rgb(160, 108, 76), rgb(104, 68, 50), rgb(236, 190, 154) }
local CHEVEUX = { rgb(40, 30, 26), rgb(96, 62, 40), rgb(196, 152, 90), rgb(136, 136, 140), rgb(142, 70, 40), rgb(26, 26, 30) }
local HAUTS = { rgb(206, 72, 66), rgb(62, 118, 180), rgb(240, 236, 226), rgb(86, 142, 98), rgb(238, 178, 72), rgb(146, 96, 160), rgb(70, 76, 92), rgb(226, 138, 150), rgb(84, 164, 172) }
local BAS = { rgb(52, 68, 100), rgb(40, 42, 50), rgb(150, 132, 104), rgb(88, 92, 100), rgb(104, 74, 58) }
P.ADULTES, P.ENFANTS = 12, 4

-- Une pièce de vêtement collée à une partie du corps
local function coudre(m, membre, taille, decalage, couleur, matiere, forme)
	local corps = m:FindFirstChild(membre)
	if not corps then return end
	local p = Instance.new("Part")
	p.Name = "Couture"
	p.Size, p.CFrame = corps.Size * taille, corps.CFrame * CFrame.new(corps.Size * decalage)
	p.Color, p.Material = couleur, matiere or M.Fabric
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	if forme then
		local s = Instance.new("SpecialMesh")
		s.MeshType = Enum.MeshType[forme]
		s.Parent = p
	end
	local lien = Instance.new("Weld") -- place écrite en dur : une WeldConstraint gardait parfois un décalage après la copie
	lien.Part0, lien.Part1 = corps, p
	lien.C0 = CFrame.new(corps.Size * decalage)
	lien.Parent = p
	p.Parent = m
	return p
end

-- Les cheveux de base : le dessus du crâne (plus haut que les yeux) et la nuque
local function chevelure(m, couleur)
	coudre(m, "Head", Vector3.new(1.2, 0.72, 1.2), Vector3.new(0, 0.38, 0.1), couleur, nil, "Sphere")
	coudre(m, "Head", Vector3.new(1.14, 0.95, 0.56), Vector3.new(0, 0.1, 0.34), couleur, nil, "Sphere")
end
local function casquette(m, couleur)
	coudre(m, "Head", Vector3.new(1.28, 0.7, 1.28), Vector3.new(0, 0.43, 0.09), couleur, nil, "Sphere")
	coudre(m, "Head", Vector3.new(0.8, 0.08, 0.6), Vector3.new(0, 0.36, -0.7), couleur)
end

local function coiffer(m, a, cheveux, haut, enfant)
	local v = Vector3.new
	local style = a:NextInteger(1, 6)
	chevelure(m, cheveux)
	if style == 1 then -- cheveux longs
		coudre(m, "Head", v(1.08, 1.5, 0.5), v(0, -0.22, 0.42), cheveux, nil, "Sphere")
	elseif style == 2 then -- chignon
		coudre(m, "Head", v(0.5, 0.45, 0.5), v(0, 0.62, 0.36), cheveux, nil, "Sphere")
	elseif style == 3 then -- casquette
		casquette(m, haut)
	elseif style == 4 and not enfant then -- chapeau de paille
		coudre(m, "Head", v(1.9, 0.1, 1.9), v(0, 0.4, 0.05), rgb(226, 196, 134), nil, "Sphere")
		coudre(m, "Head", v(1.28, 0.7, 1.28), v(0, 0.48, 0.09), rgb(226, 196, 134), nil, "Sphere")
	elseif style == 5 then -- queue de cheval
		coudre(m, "Head", v(0.36, 0.95, 0.4), v(0, 0.06, 0.66), cheveux, nil, "Sphere")
	end
end

-- Fabrique un personnage (appel lent : à lancer dans un fil à part). Renvoie nil si Roblox refuse.
function P.creer(graine, riche, enfant)
	local a = Random.new(graine)
	local peau, cheveux = PEAUX[a:NextInteger(1, #PEAUX)], CHEVEUX[a:NextInteger(1, #CHEVEUX)]
	local haut = if riche then rgb(32, 36, 52) else HAUTS[a:NextInteger(1, #HAUTS)]
	local bas = if riche then rgb(24, 26, 34) else BAS[a:NextInteger(1, #BAS)]
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor, desc.LeftArmColor, desc.RightArmColor = peau, peau, peau
	desc.TorsoColor, desc.LeftLegColor, desc.RightLegColor = haut, bas, bas
	desc.BodyTypeScale, desc.ProportionScale = 0.35, 0.2
	desc.HeightScale, desc.WidthScale = a:NextNumber(0.94, 1.04), a:NextNumber(0.86, 1)
	if enfant then -- petit dès sa création : réduit après coup (ScaleTo), sa coiffure rentrait dans la tête
		desc.HeightScale, desc.WidthScale, desc.DepthScale, desc.HeadScale = 0.64, 0.62, 0.62, 0.78
	end
	local ok, m = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not m then return nil end
	local h, racine, tete = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart"), m:FindFirstChild("Head")
	if not (h and racine and tete) then return nil end
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	h.EvaluateStateMachine = false -- pas de physique : seulement les animations
	local couleurs = m:FindFirstChildOfClass("BodyColors")
	if couleurs then couleurs:Destroy() end
	-- Manches, chaussures
	for nom, couleur in { UpperTorso = haut, LowerTorso = bas, LeftUpperArm = haut, RightUpperArm = haut, LeftFoot = rgb(52, 44, 40), RightFoot = rgb(52, 44, 40) } do
		local corps = m:FindFirstChild(nom)
		if corps then corps.Color = couleur end
	end
	if enfant then -- laisser Roblox finir la réduction, puis la couper avant de coudre : sinon il réduit aussi la coiffure
		racine.Anchored = true
		m:PivotTo(CFrame.new(0, -200, 0))
		m.Parent = workspace
		task.wait(1)
		h.AutomaticScalingEnabled = false
		m.Parent = nil
	end
	coiffer(m, a, cheveux, haut, enfant)
	if riche then
		coudre(m, "UpperTorso", Vector3.new(0.3, 0.8, 0.1), Vector3.new(0, 0.08, -0.5), rgb(246, 246, 246))
		coudre(m, "UpperTorso", Vector3.new(0.1, 0.7, 0.1), Vector3.new(0, 0.02, -0.54), rgb(150, 34, 44))
	else
		local tenue = a:NextInteger(1, 5)
		if tenue == 1 then -- jupe
			coudre(m, "LowerTorso", Vector3.new(1.2, 2.6, 1.35), Vector3.new(0, -0.9, 0), haut:Lerp(rgb(255, 255, 255), 0.2), nil, "Sphere")
		elseif tenue == 2 then -- sac à dos
			coudre(m, "UpperTorso", Vector3.new(0.75, 0.8, 0.5), Vector3.new(0, 0, 0.72), HAUTS[a:NextInteger(1, #HAUTS)])
		elseif tenue == 3 then -- gilet ouvert
			for _, s in { -1, 1 } do
				coudre(m, "UpperTorso", Vector3.new(0.34, 1.04, 1.08), Vector3.new(s * 0.36, 0, 0), bas)
			end
		elseif tenue == 4 then -- tablier
			coudre(m, "UpperTorso", Vector3.new(0.7, 1, 0.08), Vector3.new(0, -0.1, -0.53), rgb(244, 240, 228))
		end
	end
	-- Hauteur du bassin au-dessus du sol
	local pied = m:FindFirstChild("LeftFoot")
	local hauteur = if pied then racine.Position.Y - pied.Position.Y + pied.Size.Y / 2 else 0
	m:SetAttribute("haut", if hauteur > 1 and hauteur < 4.5 then hauteur elseif enfant then 2 else 3)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		end
	end
	racine.Anchored = true
	m.PrimaryPart = racine
	return m
end

-- Met la tenue de l'équipe à une copie d'habitant : polo et casquette bleus, éponge à la main
function P.tenue(m)
	local cheveux
	for _, p in m:GetChildren() do
		if p.Name == "Couture" then
			cheveux = cheveux or p.Color -- la première cousue est toujours la coiffure
			p:Destroy()
		end
	end
	local bleu = rgb(28, 104, 214)
	for nom, couleur in { UpperTorso = bleu, LeftUpperArm = bleu, RightUpperArm = bleu, LowerTorso = rgb(34, 40, 58), LeftUpperLeg = rgb(34, 40, 58), LeftLowerLeg = rgb(34, 40, 58), RightUpperLeg = rgb(34, 40, 58), RightLowerLeg = rgb(34, 40, 58) } do
		local corps = m:FindFirstChild(nom)
		if corps then corps.Color = couleur end
	end
	local v = Vector3.new
	chevelure(m, cheveux or CHEVEUX[1])
	casquette(m, bleu)
	coudre(m, "UpperTorso", v(0.5, 0.3, 0.06), v(0, 0.15, -0.52), rgb(255, 255, 255))
	coudre(m, "RightHand", v(1.1, 1.3, 1.8), v(0, -0.6, 0), rgb(255, 204, 60))
end

-- Joue une animation officielle de Roblox, et renvoie la piste
function P.jouer(m, id, boucle, vitesse)
	local ok, piste = pcall(function()
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. id
		local piste = m:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator"):LoadAnimation(a)
		piste.Looped = boucle
		piste:Play(0.25, 1, vitesse or 1)
		return piste
	end)
	return if ok then piste else nil
end

-- Côté serveur : les modèles d'habitants, que chaque joueur copie sur son écran
function P.preparer()
	local dossier = Instance.new("Folder")
	dossier.Name = "Habitants"
	dossier.Parent = ReplicatedStorage
	for k = 1, P.ADULTES + P.ENFANTS do
		task.spawn(function()
			local enfant = k > P.ADULTES
			local m = P.creer(k * 37 + 5, false, enfant)
			if m then
				m.Name = if enfant then "Enfant" else "Adulte"
				m.Parent = dossier
			end
		end)
	end
end

return P

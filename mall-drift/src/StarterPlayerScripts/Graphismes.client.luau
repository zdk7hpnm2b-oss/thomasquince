--[[
	Graphismes  (LocalScript)
	À placer dans : StarterPlayer > StarterPlayerScripts   — nom conseillé : Graphismes

	Adapte les graphismes à l'appareil, pour que le jeu reste FLUIDE partout
	(la majorité des joueurs Roblox sont sur téléphone : un jeu qui rame, ils partent) :
	  • PC / console / graphismes élevés : rendu complet (ombres, rayons du soleil)
	  • Jamais de profondeur de champ : l'image reste nette partout
	  • Téléphone / graphismes bas : mode LÉGER (pas d'ombres des lampes, pas de flou,
	    moins de particules) — l'image reste belle, mais tourne bien mieux
	Ça se réajuste tout seul si le joueur change ses réglages graphiques Roblox.
]]

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local joueur = Players.LocalPlayer
local reglagesRoblox = UserSettings():GetService("UserGameSettings")

local function modeLeger(): boolean
	-- ⚙️ RÉGLAGES : « Beau » ou « Fluide » choisi par le joueur (sinon : automatique)
	local choix = joueur:GetAttribute("Graphismes")
	if choix == "beau" then
		return false
	elseif choix == "fluide" then
		return true
	end
	local telephone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local niveau = reglagesRoblox.SavedQualityLevel.Value -- 0 = automatique, 1 à 10 sinon
	if niveau == 0 then
		return telephone
	end
	return niveau <= 4
end

local debitsParticules: { [ParticleEmitter]: number } = {}
-- ⚡ LUMIÈRES PAR ZONE : chaque lumière de la carte a un état « voulu » (réglages graphiques) ;
-- en plus, seules celles PROCHES de la caméra restent allumées (les lumières coûtent cher,
-- surtout sur téléphone, et on ne voit pas celles de l'autre bout du mall ou du garage)
local etatOrigine: { [Light]: boolean } = {}
local voulues: { [Light]: boolean } = {}

local function appliquer()
	local leger = modeLeger()
	joueur:SetAttribute("GraphismesLegers", leger)
	for _, nom in ipairs({ "RayonsMallDrift" }) do
		local e = Lighting:FindFirstChild(nom)
		if e and e:IsA("PostEffect") then
			e.Enabled = not leger
		end
	end
	local halo = Lighting:FindFirstChild("HaloMallDrift")
	if halo and halo:IsA("BloomEffect") then
		halo.Size = if leger then 10 else 12
	end
	local carte = workspace:FindFirstChild("GoldenMall")
	if not carte then
		return
	end
	-- (par paquets, avec une pause entre chaque : sinon toute la carte d'un coup = l'image saccade)
	for i, d in ipairs(carte:GetDescendants()) do
		if d:IsA("SpotLight") or d:IsA("PointLight") or d:IsA("SurfaceLight") then
			if etatOrigine[d] == nil then
				etatOrigine[d] = d.Enabled
			end
			if leger and d:IsA("SpotLight") and d.Shadows then
				d.Shadows = false
			elseif leger and d:IsA("PointLight") and d.Shadows then
				d.Shadows = false
			end
			-- (lumières d'ambiance en plus : vitrines, food court, garage, halos des enseignes…
			--  coupées en mode fluide)
			local ambiance = d:GetAttribute("LumiereZone") or d:IsA("SurfaceLight")
			voulues[d] = (etatOrigine[d] or ambiance) and not (leger and ambiance)
		elseif d:IsA("ParticleEmitter") then
			if not debitsParticules[d] then
				debitsParticules[d] = d.Rate
			end
			local voulu = if leger then debitsParticules[d] * 0.5 else debitsParticules[d]
			if d.Rate ~= voulu then
				d.Rate = voulu
			end
		end
		if i % 600 == 0 then
			task.wait()
		end
	end
end

-- La carte est construite par le serveur et arrive par morceaux pendant les premières
-- secondes : on attend qu'elle ait FINI d'arriver (plus rien de nouveau depuis 0,6 s),
-- puis on règle les graphismes UNE fois. « GraphismesPrets » prévient le tuto.
task.spawn(function()
	local carte = workspace:WaitForChild("GoldenMall", 30)
	if carte then
		local dernierAjout = os.clock()
		local connexion = carte.DescendantAdded:Connect(function()
			dernierAjout = os.clock()
		end)
		local debut = os.clock()
		while os.clock() - dernierAjout < 0.6 and os.clock() - debut < 8 do
			task.wait(0.1)
		end
		connexion:Disconnect()
		appliquer()
	end
	joueur:SetAttribute("GraphismesPrets", true)
end)
reglagesRoblox:GetPropertyChangedSignal("SavedQualityLevel"):Connect(appliquer)

-- La boucle des lumières proches (2 fois par seconde, par paquets)
task.spawn(function()
	while not joueur:GetAttribute("GraphismesPrets") do
		task.wait(0.5)
	end
	local carte = workspace:FindFirstChild("GoldenMall")
	if carte then
		-- (lumières ajoutées après coup : cascade, horloge…)
		carte.DescendantAdded:Connect(function(d)
			if (d:IsA("SpotLight") or d:IsA("PointLight") or d:IsA("SurfaceLight")) and voulues[d] == nil then
				task.wait()
				etatOrigine[d] = d.Enabled
				local ambiance = d:GetAttribute("LumiereZone") or d:IsA("SurfaceLight")
				voulues[d] = d.Enabled and not (joueur:GetAttribute("GraphismesLegers") and ambiance)
			end
		end)
	end
	while true do
		local portee = if joueur:GetAttribute("GraphismesLegers") then 120 else 190
		local oeil = workspace.CurrentCamera.CFrame.Position
		local n = 0
		for l, voulue in pairs(voulues) do
			if l.Parent == nil then
				voulues[l] = nil
				etatOrigine[l] = nil
			else
				local support = l.Parent
				local pos = if support:IsA("BasePart") then support.Position elseif support:IsA("Attachment") then support.WorldPosition else nil
				local allumee = voulue and (pos == nil or (pos - oeil).Magnitude < portee + (l :: any).Range)
				if l.Enabled ~= allumee then
					l.Enabled = allumee
				end
				n += 1
				if n % 400 == 0 then
					task.wait()
				end
			end
		end
		task.wait(0.5)
	end
end)
joueur:GetAttributeChangedSignal("Graphismes"):Connect(appliquer)

---------------------------------------------------------------------
-- ✨ ENSEIGNES NÉON ANIMÉES (chez chaque joueur : fluide, sans charger le serveur)
--   1 enseigne sur 3 « respire », 1 sur 3 change doucement de couleur,
--   quelques-unes grésillent comme un vieux néon, et les vitrines lumineuses pulsent
---------------------------------------------------------------------
task.spawn(function()
	local carte = workspace:WaitForChild("GoldenMall", 30)
	if not carte then
		return
	end
	-- (après le réglage des graphismes : la carte est complète, et rien ne tombe en même temps)
	local debutAttente = os.clock()
	while not joueur:GetAttribute("GraphismesPrets") and os.clock() - debutAttente < 10 do
		task.wait(0.1)
	end
	local enseignes: { { texte: TextLabel, mode: number, phase: number, couleur: Color3 } } = {}
	local fonds: { { part: BasePart, phase: number, base: number } } = {}
	local ballons: { { part: BasePart, phase: number, cf: CFrame } } = {}
	local hasard = Random.new(7)
	for i, d in ipairs(carte:GetDescendants()) do
		if i % 800 == 0 then
			task.wait() -- (par paquets : pas d'à-coup)
		end
		if d:IsA("TextLabel") and d.Parent and d.Parent:IsA("SurfaceGui") then
			local support = d.Parent.Parent
			if support and support:IsA("BasePart") and (support.Name == "Enseigne" or support.Name == "EnseigneExterieure") then
				local tirage = hasard:NextInteger(1, 10)
				local mode = if tirage <= 4 then 1 elseif tirage <= 8 then 2 else 3 -- 1 respire, 2 couleur, 3 grésille
				table.insert(enseignes, { texte = d, mode = mode, phase = hasard:NextNumber(0, 6), couleur = d.TextColor3 })
			end
		elseif d:IsA("BasePart") and d.Name == "FondLumineux" then
			table.insert(fonds, { part = d, phase = hasard:NextNumber(0, 6), base = d.Transparency })
		elseif d:IsA("BasePart") and d.Name == "Ballon" then
			table.insert(ballons, { part = d, phase = hasard:NextNumber(0, 6), cf = d.CFrame })
		end
	end
	while true do
		local leger = joueur:GetAttribute("GraphismesLegers") == true
		local t = os.clock()
		for _, e in ipairs(enseignes) do
			if e.mode == 1 then
				e.texte.TextTransparency = 0.25 * (0.5 + 0.5 * math.sin(t * 2 + e.phase))
			elseif e.mode == 2 then
				local h, sat, v = e.couleur:ToHSV()
				e.texte.TextColor3 = Color3.fromHSV((h + 0.08 * math.sin(t * 0.6 + e.phase)) % 1, math.max(sat, 0.5), math.max(v, 0.9))
			else
				-- Vieux néon qui grésille : il s'éteint brièvement de temps en temps
				local coupure = math.sin(t * 13 + e.phase) > 0.93 or math.sin(t * 7.3 + e.phase * 2) > 0.97
				e.texte.TextTransparency = if coupure then 0.85 else 0
			end
		end
		for _, f in ipairs(fonds) do
			f.part.Transparency = math.clamp(f.base + 0.15 * math.sin(t * 1.5 + f.phase), 0, 0.9)
		end
		-- Les ballons flottent et se balancent doucement
		for _, b in ipairs(ballons) do
			b.part.CFrame = b.cf * CFrame.new(0, 0.35 * math.sin(t * 1.3 + b.phase), 0) * CFrame.Angles(0.06 * math.sin(t * 0.9 + b.phase), 0, 0.06 * math.cos(t * 1.1 + b.phase))
		end
		task.wait(if leger then 0.15 else 0.05) -- (moins souvent sur téléphone)
	end
end)

---------------------------------------------------------------------
-- ✨ EFFET « WAOUH » : karts géants qui tournent, projecteurs qui balaient
--   l'atrium, vague de lumière sur les corniches LED, socles qui pulsent
---------------------------------------------------------------------
task.spawn(function()
	local carte = workspace:WaitForChild("GoldenMall", 30)
	if not carte then
		return
	end
	local luxe = carte:WaitForChild("DecorLuxe", 30)
	if not luxe then
		return
	end
	task.wait(1)
	local vitrines: { { modele: Model, base: CFrame, phase: number } } = {}
	local projecteurs: { { part: BasePart, base: CFrame, phase: number } } = {}
	local leds: { { part: BasePart, indice: number } } = {}
	local socles: { BasePart } = {}
	for _, d in ipairs(luxe:GetChildren()) do
		if d:IsA("Model") and d:GetAttribute("Tourne") then
			table.insert(vitrines, { modele = d, base = d:GetPivot(), phase = #vitrines * 2 })
		elseif d:IsA("BasePart") then
			if d.Name == "Projecteur" then
				table.insert(projecteurs, { part = d, base = d.CFrame, phase = (d:GetAttribute("Phase") or 0) :: number })
			elseif d.Name == "LEDCorniche" then
				table.insert(leds, { part = d, indice = (d:GetAttribute("Indice") or 0) :: number })
			elseif d.Name == "AnneauVitrine" then
				table.insert(socles, d)
			end
		end
	end
	local OR_LED = Color3.fromRGB(225, 160, 40)
	local BLANC_LED = Color3.fromRGB(255, 245, 220)

	-- Mouvements fluides (chaque image) : vitrines et projecteurs
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, v in ipairs(vitrines) do
			v.modele:PivotTo(v.base * CFrame.new(0, 0.8 * math.sin(t * 1.2 + v.phase), 0) * CFrame.Angles(0, t * 0.5 + v.phase, 0))
		end
		for _, p in ipairs(projecteurs) do
			-- le faisceau décrit un grand cercle lent, en se penchant plus ou moins
			local inclinaison = math.rad(20 + 10 * math.sin(t * 0.37 + p.phase))
			p.part.CFrame = p.base * CFrame.Angles(0, t * 0.45 + p.phase, 0) * CFrame.Angles(inclinaison, 0, 0)
		end
	end)

	-- Vague de lumière sur les LED + socles qui respirent (moins souvent sur téléphone)
	while true do
		local leger = joueur:GetAttribute("GraphismesLegers") == true
		local t = os.clock()
		for _, l in ipairs(leds) do
			local vague = math.max(0, math.sin(t * 2.2 - l.indice * 0.5)) ^ 6
			l.part.Color = OR_LED:Lerp(BLANC_LED, vague)
		end
		for _, s in ipairs(socles) do
			s.Transparency = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(t * 2))
		end
		task.wait(if leger then 0.2 else 0.06)
	end
end)

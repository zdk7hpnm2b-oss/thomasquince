--[[
	FinitionsMall (Script, dans ServerScriptService)

	✨ Les finitions du décor, une fois le mall construit par MallDriftServer :

	🪨 MATÉRIAUX PLUS RÉALISTES
	  • matériaux Roblox « 2022 » (textures plus fines) quand c'est possible
	  • marbre poli : reflets légers sur les sols et les murs en marbre
	  • verre : un vrai reflet sur les vitrines et les portes
	  • métal brossé et dorures : un peu plus brillants
	  • sols de restaurants / bois / ardoise : mats (pas de reflet en plastique)

	💡 ÉCLAIRAGE PAR ZONE (chaque coin du mall a son ambiance)
	  • boutiques : les vitrines éclairent le couloir devant elles (lumière chaude
	    teintée aux couleurs du magasin) + toutes les boutiques allumées dedans
	  • food court : lumière chaude orangée de « terrasse de restaurant »
	  • garage VIP : néons violets et bleus façon showroom
	  Toutes ces lumières en plus portent l'attribut « LumiereZone » : sur les petits
	  téléphones (mode « Fluide »), le script Graphismes les éteint pour garder les FPS.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MaterialService = game:GetService("MaterialService")

pcall(function()
	(MaterialService :: any).Use2022Materials = true
end)

-- Le mall est fini quand MallDriftServer a créé ses remotes (à la toute fin)
ReplicatedStorage:WaitForChild("MallDriftRemotes", 120)
local carte = workspace:WaitForChild("GoldenMall", 60)
if not carte then
	return
end
task.wait(1)

local function lumiereZone(l: any): any
	l:SetAttribute("LumiereZone", true)
	return l
end

---------------------------------------------------------------------
-- 🪨 MATÉRIAUX
---------------------------------------------------------------------
local REFLET: { [Enum.Material]: number } = {
	[Enum.Material.Marble] = 0.1,
	[Enum.Material.Glass] = 0.22,
	[Enum.Material.Metal] = 0.12,
	[Enum.Material.Foil] = 0.18,
	[Enum.Material.DiamondPlate] = 0.08,
}
local MAT: { [Enum.Material]: boolean } = {
	[Enum.Material.WoodPlanks] = true,
	[Enum.Material.Wood] = true,
	[Enum.Material.Slate] = true,
	[Enum.Material.Brick] = true,
	[Enum.Material.Fabric] = true,
	[Enum.Material.Rubber] = true,
	[Enum.Material.Grass] = true,
}
for i, d in ipairs(carte:GetDescendants()) do
	if d:IsA("BasePart") and d.Transparency < 1 and not d:GetAttribute("SansReflet") then
		local voulu = REFLET[d.Material]
		if voulu then
			-- (on ne baisse jamais un reflet déjà réglé à la main : miroirs, sol époxy…)
			if d.Reflectance < voulu then
				-- les grands murs en marbre restent plus discrets que les sols
				if d.Material == Enum.Material.Marble and d.Size.Y > 6 then
					voulu = 0.05
				end
				d.Reflectance = voulu
			end
		elseif MAT[d.Material] and d.Reflectance > 0 then
			d.Reflectance = 0
		end
	end
	if i % 2000 == 0 then
		task.wait()
	end
end

---------------------------------------------------------------------
-- 💡 BOUTIQUES : les vitrines éclairent le couloir
---------------------------------------------------------------------
local BLANC_CHAUD = Color3.fromRGB(255, 236, 205)
for _, modele in ipairs(carte:GetChildren()) do
	if modele:IsA("Model") and modele.Name:sub(1, 9) == "Boutique_" then
		local ferme = modele:FindFirstChild("RideauMetallique") ~= nil
		local bandeau = modele:FindFirstChild("Bandeau")
		local teinte = if bandeau and bandeau:IsA("BasePart") then bandeau.Color else BLANC_CHAUD
		if not ferme then
			for _, vitre in ipairs(modele:GetChildren()) do
				if vitre:IsA("BasePart") and vitre.Name == "Vitrine" and not vitre:FindFirstChildOfClass("SurfaceLight") then
					local l = lumiereZone(Instance.new("SurfaceLight"))
					l.Face = Enum.NormalId.Front -- (la façade regarde vers le couloir)
					l.Angle = 75
					l.Range = 11
					l.Brightness = 0.7
					l.Color = BLANC_CHAUD:Lerp(teinte, 0.25)
					l.Shadows = false
					l.Parent = vitre
				end
			end
			-- toutes les boutiques allumées à l'intérieur (avant : 1 sur 2)
			local plafonnier = modele:FindFirstChild("Plafonnier")
			local l = plafonnier and plafonnier:FindFirstChildOfClass("PointLight")
			if l and not l.Enabled then
				lumiereZone(l)
				l.Enabled = true
			end
		end
	end
end
task.wait()

---------------------------------------------------------------------
-- 💡 FOOD COURT : lumière chaude de terrasse
---------------------------------------------------------------------
local foodCourt = carte:FindFirstChild("FoodCourt")
local terrasse = foodCourt and foodCourt:FindFirstChild("SolTerrasse")
if terrasse and terrasse:IsA("BasePart") then
	local centre = terrasse.Position
	local ORANGE = Color3.fromRGB(255, 180, 110)
	for _, dz in ipairs({ -36, 0, 36 }) do
		-- petite suspension lumineuse (comme des guirlandes de restaurant)
		local suspension = Instance.new("Part")
		suspension.Name = "SuspensionFoodCourt"
		suspension.Shape = Enum.PartType.Ball
		suspension.Size = Vector3.new(1.6, 1.6, 1.6)
		suspension.Position = centre + Vector3.new(0, 15, dz)
		suspension.Color = ORANGE
		suspension.Material = Enum.Material.Neon
		suspension.Anchored = true
		suspension.CanCollide = false
		suspension.CanQuery = false
		suspension.CanTouch = false
		suspension.CastShadow = false
		suspension.Parent = foodCourt
		local l = lumiereZone(Instance.new("PointLight"))
		l.Range = 30
		l.Brightness = 0.9
		l.Color = ORANGE
		l.Shadows = false
		l.Parent = suspension
	end
end

---------------------------------------------------------------------
-- 💡 GARAGE VIP : ambiance showroom violet / bleu
---------------------------------------------------------------------
local garage = carte:FindFirstChild("GarageVIP")
if garage then
	local VIOLET = Color3.fromRGB(170, 80, 255)
	local BLEU = Color3.fromRGB(70, 150, 255)
	for _, neon in ipairs(garage:GetChildren()) do
		if neon:IsA("BasePart") and neon.Name == "NeonMur" and not neon:FindFirstChildOfClass("SurfaceLight") then
			-- le néon colore le mur et le sol brillant tout autour
			local l = lumiereZone(Instance.new("SurfaceLight"))
			l.Face = Enum.NormalId.Bottom
			l.Angle = 120
			l.Range = 14
			l.Brightness = 1.4
			l.Color = VIOLET
			l.Shadows = false
			l.Parent = neon
		end
	end
	local sol = garage:FindFirstChild("SolGarage")
	if sol and sol:IsA("BasePart") then
		-- 2 halos bleus dans les coins du fond (le sol époxy les reflète)
		for _, dx in ipairs({ -0.38, 0.38 }) do
			local a = Instance.new("Attachment")
			a.Name = "HaloGarage"
			a.Position = Vector3.new(sol.Size.X * dx, 8, sol.Size.Z * 0.3)
			a.Parent = sol
			local l = lumiereZone(Instance.new("PointLight"))
			l.Range = 28
			l.Brightness = 1.1
			l.Color = BLEU
			l.Shadows = false
			l.Parent = a
		end
	end
end

--[[ LE FINAL : la voiture terminée tourne à l'écran. D'abord comme avant (sale), puis une vague de lumière la nettoie.
     C'est le moment à filmer. Un clic ou un appui le passe. ]]
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local A = require(script.Parent:WaitForChild("Atelier"))
local L = require(script.Parent:WaitForChild("Lavage"))
local Formes = require(script.Parent:WaitForChild("Carrosseries"))
local F = { en = nil }
local rgb = Color3.fromRGB
local FIN_AVANT, FIN_VAGUE = 1.7, 3.1 -- secondes : la voiture sale, puis la vague

local ecran, titre, sous, bandes
local function creer()
	ecran = Instance.new("ScreenGui")
	ecran.Name, ecran.ResetOnSpawn, ecran.DisplayOrder = "EcranFinal", false, 4
	ecran.ScreenInsets, ecran.ClipToDeviceSafeArea = Enum.ScreenInsets.None, false -- tout l'écran, même derrière l'encoche
	bandes = {}
	for i = 0, 1 do -- bandes noires, comme au cinéma
		local b = Instance.new("Frame")
		b.AnchorPoint, b.Position, b.Size = Vector2.new(0, i), UDim2.fromScale(0, i), UDim2.fromScale(1, 0.1)
		b.BackgroundColor3, b.BorderSizePixel = rgb(8, 9, 12), 0
		b.Parent = ecran
	end
	local function ligne(y, h, couleur)
		local t = Instance.new("TextLabel")
		t.AnchorPoint, t.Position, t.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, y), UDim2.fromScale(0.8, h)
		t.BackgroundTransparency, t.TextScaled, t.Font, t.TextColor3 = 1, true, Enum.Font.BuilderSansExtraBold, couleur
		local trait = Instance.new("UIStroke")
		trait.Thickness, trait.Color = 3, rgb(15, 18, 27)
		trait.Parent = t
		t.Parent = ecran
		return t
	end
	titre, sous = ligne(0.2, 0.13, Color3.new(1, 1, 1)), ligne(0.938, 0.045, rgb(168, 184, 212))
	ecran.Enabled = false
	ecran.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	UserInputService.InputBegan:Connect(function(i)
		local genre = i.UserInputType
		if F.en and F.en.t > 0.5 and (genre == Enum.UserInputType.MouseButton1 or genre == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.ButtonA) then F.en.passe = true end
	end)
end

-- r : vehicule, style, sol, salete (0 = pas de carrosserie sale à montrer), couleur, propre (éclat final), son(nom, volume, vitesse)
function F.jouer(r, fini)
	F.arreter()
	if not ecran then creer() end
	local e = { r = r, fini = fini, t = 0, duree = if r.salete > 0 then 5.4 else 3, plaques = {}, peintes = {} }
	F.en = e
	for _, p in r.vehicule:GetChildren() do
		if p.Name == "peinture" then table.insert(e.peintes, { p = p, eclat = p.Reflectance }) end
	end
	if r.salete > 0 then
		e.dossier = Instance.new("Folder")
		e.dossier.Name = "Final"
		L.salir(e.dossier, r.style, r.sol, r.salete)
		for _, p in e.dossier:GetChildren() do table.insert(e.plaques, { p = p, z = r.sol:PointToObjectSpace(p.Position).Z }) end
		local f = Formes[r.style]
		e.vague = A.bloc(e.dossier, Vector3.new(f.l + 1.6, f.H + 1.2, 0.12), r.sol, rgb(150, 225, 255), Enum.Material.Neon)
		e.vague.CanCollide, e.vague.CanQuery, e.vague.CastShadow, e.vague.Transparency = false, false, false, 1
		e.dossier.Parent = workspace
		F.teindre(e, 0)
	end
	titre.Text = if r.salete > 0 then "AVANT" else "TERMINÉ !"
	titre.TextColor3 = if r.salete > 0 then rgb(214, 170, 120) else rgb(255, 202, 66)
	sous.Text = if UserInputService.TouchEnabled then "Touche l'écran pour passer" else "Clique pour passer"
	ecran.Enabled = true
	r.son("passage", 0.35, 0.8)
end
function F.teindre(e, propre)
	for _, x in e.peintes do
		x.p.Color = e.r.couleur:Lerp(rgb(116, 100, 78), 0.6 * (1 - propre))
		x.p.Reflectance = x.eclat * propre
	end
end
function F.arreter()
	local e = F.en
	if not e then return end
	F.en = nil
	ecran.Enabled = false
	F.teindre(e, 1)
	if e.dossier then e.dossier:Destroy() end
end

-- À chaque image. Renvoie où mettre la caméra, ou nil quand c'est fini.
function F.image(dt)
	local e = F.en
	if not e then return nil end
	e.t += dt
	local t, r = e.t, e.r
	if t >= e.duree or e.passe or not r.vehicule.Parent then
		F.arreter()
		e.fini()
		return nil
	end
	if r.salete > 0 then
		local demi = Formes[r.style].L / 2 + 0.8
		local a = math.clamp((t - FIN_AVANT) / (FIN_VAGUE - FIN_AVANT), 0, 1)
		if a > 0 and not e.net then
			local front = demi - 2 * demi * a
			e.vague.Transparency = 0.35
			e.vague.CFrame = r.sol * CFrame.new(0, Formes[r.style].H / 2 + 0.3, front)
			for i = #e.plaques, 1, -1 do
				if e.plaques[i].z > front then
					e.plaques[i].p:Destroy()
					e.plaques[i] = e.plaques[#e.plaques]
					e.plaques[#e.plaques] = nil
				end
			end
			F.teindre(e, a)
			if not e.lance then
				e.lance = true
				r.son("etape", 0.6, 0.9)
			end
			if a >= 1 then
				e.net = true
				e.vague.Transparency = 1
				titre.Text, titre.TextColor3 = "APRÈS", rgb(120, 235, 160)
				r.son("ding", 0.6, 1.1)
				r.son("bravo", 0.35)
			end
		end
	end
	-- La caméra tourne autour de la voiture, s'approche, puis va se placer pour la note
	local a = t / e.duree
	local doux = a * a * (3 - 2 * a)
	local angle = 1.9 - 1.2 * doux
	local pres = 13.5 + 3.5 * a * a
	local centre = r.sol.Position + Vector3.new(0, 2, 0)
	local oeil = centre + Vector3.new(math.sin(angle) * pres, 3.6 + 2.1 * doux, math.cos(angle) * pres)
	return CFrame.lookAt(oeil, centre) * CFrame.new(3.4 * math.clamp((t - e.duree + 0.7) / 0.7, 0, 1), 0, 0)
end

return F

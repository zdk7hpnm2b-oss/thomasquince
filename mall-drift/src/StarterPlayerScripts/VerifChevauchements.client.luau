--[[
	VerifChevauchements (LocalScript, dans StarterPlayerScripts) — DANS STUDIO SEULEMENT

	🔎 Toutes les 2 secondes, cherche les TEXTES qui se recouvrent à l'écran
	(un texte posé sur un autre texte, c'est presque toujours un bug d'interface)
	et les textes coupés (trop longs pour leur cadre).
	Chaque problème est écrit UNE fois dans l'Output :
	  [Chevauchement] PartieHUD.Menu.Titre  ×  ReglagesEnJeu.BoutonReglagesJeu
	En jeu publié, ce script ne fait rien.
]]

local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end

local Players = game:GetService("Players")
local joueur = Players.LocalPlayer
local playerGui = joueur:WaitForChild("PlayerGui")

local dejaSignales: { [string]: boolean } = {}

local function nom(g: Instance): string
	local morceaux = {}
	local x: Instance? = g
	while x and x ~= playerGui do
		table.insert(morceaux, 1, x.Name)
		x = x.Parent
	end
	return table.concat(morceaux, ".")
end

-- Vraiment visible ? (ScreenGui actif, tous les parents visibles, texte pas transparent)
local function visible(g: GuiObject): boolean
	if not g.Visible or g.AbsoluteSize.X < 2 or g.AbsoluteSize.Y < 2 then
		return false
	end
	local t = g :: any
	if t.TextTransparency >= 0.95 or t.Text == "" then
		return false
	end
	local x: Instance? = g.Parent
	while x and x ~= playerGui do
		if x:IsA("GuiObject") and not x.Visible then
			return false
		elseif x:IsA("ScreenGui") then
			return x.Enabled
		elseif x:IsA("SurfaceGui") or x:IsA("BillboardGui") then
			return false -- (textes dans le décor : pas concernés)
		end
		x = x.Parent
	end
	return true
end

-- Le rectangle VISIBLE (coupé par les parents qui ont ClipsDescendants)
local function rectangle(g: GuiObject): (Vector2, Vector2)
	local a, b = g.AbsolutePosition, g.AbsolutePosition + g.AbsoluteSize
	local x: Instance? = g.Parent
	while x and x ~= playerGui do
		if x:IsA("GuiObject") and x.ClipsDescendants then
			local pa, pb = x.AbsolutePosition, x.AbsolutePosition + x.AbsoluteSize
			a = Vector2.new(math.max(a.X, pa.X), math.max(a.Y, pa.Y))
			b = Vector2.new(math.min(b.X, pb.X), math.min(b.Y, pb.Y))
		end
		x = x.Parent
	end
	return a, b
end

local function signaler(cle: string, texteMsg: string)
	if not dejaSignales[cle] then
		dejaSignales[cle] = true
		warn(texteMsg)
	end
end

task.wait(8) -- (le temps que l'interface se construise)
while true do
	local textes = {}
	for _, d in ipairs(playerGui:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and visible(d) then
			local a, b = rectangle(d)
			if b.X - a.X > 2 and b.Y - a.Y > 2 then
				table.insert(textes, { g = d, a = a, b = b })
			end
			-- texte coupé (seulement les textes de taille fixe : TextScaled rétrécit tout seul)
			if not d.TextScaled and not d.TextWrapped and not d.TextFits then
				signaler("coupe:" .. nom(d), ("[Texte coupé] %s : « %s »"):format(nom(d), string.sub(d.Text, 1, 40)))
			end
		end
	end
	for i = 1, #textes do
		local A = textes[i]
		for k = i + 1, #textes do
			local B = textes[k]
			-- (un texte DANS un autre bouton/texte : voulu, on ignore)
			if not A.g:IsAncestorOf(B.g) and not B.g:IsAncestorOf(A.g) then
				local largeur = math.min(A.b.X, B.b.X) - math.max(A.a.X, B.a.X)
				local hauteur = math.min(A.b.Y, B.b.Y) - math.max(A.a.Y, B.a.Y)
				-- (recouvrement d'au moins 6 px dans les deux sens : un simple contact n'est pas un bug)
				if largeur > 6 and hauteur > 6 then
					local na, nb = nom(A.g), nom(B.g)
					if na > nb then
						na, nb = nb, na
					end
					signaler(na .. "|" .. nb, ("[Chevauchement] %s « %s »  ×  %s « %s »"):format(
						nom(A.g), string.sub(A.g.Text, 1, 30), nom(B.g), string.sub(B.g.Text, 1, 30)))
				end
			end
		end
	end
	task.wait(2)
end

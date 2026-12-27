-- Construit la vraie carte et la vraie dépanneuse, puis cherche ce qui gênerait un joueur.
local O = require("./lib/outils")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local CF = O.roblox.CFrame
local Config, Route = O.charger("shared/Config"), O.charger("shared/Route")
O.charger("server/Carte").construire()
local Garage, Dep = O.charger("server/Carte/Garage"), O.charger("server/Depanneuse")

local pieces, lumieres, libres = {}, 0, 0
for _, d in O.espace:GetDescendants() do
	if d:IsA("BasePart") then
		table.insert(pieces, d)
		if not d.Anchored then libres += 1 end
	elseif d:IsA("Light") then lumieres += 1 end
end
print("CARTE : " .. #pieces .. " pièces, " .. lumieres .. " lumières")
O.verifier(#pieces < 3000, "moins de 3000 pièces")
O.verifier(libres == 0, "tout le décor est ancré")
local grande = 0
for _, p in pieces do grande = math.max(grande, p.Size.X, p.Size.Y, p.Size.Z) end
O.verifier(grande <= 2048, "aucune pièce plus grande que la limite de Roblox (2048)")

-- Les pièces solides, rangées dans une grille de 40 studs (sinon le test dure des minutes)
local MAILLE, grille, grandes = 40, {}, {}
for _, p in pieces do
	if p.CanCollide then
		local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = p.CFrame:GetComponents()
		local t = p.Size / 2
		local b = { nom = p.Name, x = x, y = y, z = z, r = { r00, r01, r02, r10, r11, r12, r20, r21, r22 }, tx = t.X, ty = t.Y, tz = t.Z }
		local r = math.sqrt(t.X ^ 2 + t.Y ^ 2 + t.Z ^ 2) + 1
		if r > 150 then
			table.insert(grandes, b)
		else
			for i = math.floor((x - r) / MAILLE), math.floor((x + r) / MAILLE) do
				for j = math.floor((z - r) / MAILLE), math.floor((z + r) / MAILLE) do
					local cle = i * 1000 + j
					grille[cle] = grille[cle] or {}
					table.insert(grille[cle], b)
				end
			end
		end
	end
end
local function dans(liste, px, py, pz, marge)
	for _, b in liste do
		local dx, dy, dz, r = px - b.x, py - b.y, pz - b.z, b.r
		if math.abs(r[1] * dx + r[4] * dy + r[7] * dz) < b.tx + marge
			and math.abs(r[2] * dx + r[5] * dy + r[8] * dz) < b.ty
			and math.abs(r[3] * dx + r[6] * dy + r[9] * dz) < b.tz + marge then return b end
	end
	return nil
end
local function touche(x, y, z, marge)
	return dans(grandes, x, y, z, marge) or dans(grille[math.floor(x / MAILLE) * 1000 + math.floor(z / MAILLE)] or {}, x, y, z, marge)
end
local genes, trous = {}, 0
for s = 0, Route.LONGUEUR, 4 do
	for cote = -17, 17, 3.4 do
		local ici = Route.repere(s, cote).Position
		if not touche(ici.X, 0.05, ici.Z, 0.01) then trous += 1 print("       trou : s=" .. s .. " côté " .. cote) end
		for _, y in { 1.2, 3, 6, 9, 12, 15, 18 } do
			local p = touche(ici.X, y, ici.Z, 0.5)
			if p then genes[p.nom .. " vers s=" .. math.floor(s / 50) * 50] = true end
		end
	end
end
for g in genes do print("       gêne : " .. g) end
O.verifier(next(genes) == nil, "la route est libre partout, tunnel et pont compris")
O.verifier(trous == 0, "aucun trou dans la route")
local bloque = false
for n = 1, 4 do
	local pl = Garage.place(n).Position
	for z = pl.Z + 10, 322, -2 do
		for dx = -5, 5, 2.5 do for _, y in { 1, 4, 9 } do
			local p = touche(pl.X + dx, y, z, 0)
			if p then bloque = true print("       gêne : " .. p.nom) end
		end end
	end
end
O.verifier(not bloque, "les 4 sorties du garage sont libres")

print("DÉPANNEUSE")
local m = Dep.construire({ Name = "Test", UserId = 1 }, CF.new(0, 0, 0), 60, 5)
local ch, relies, liens, nb, masse, bas = m.PrimaryPart, {}, {}, 0, {}, math.huge
for _, d in m:GetDescendants() do
	if d:IsA("WeldConstraint") or d:IsA("Motor6D") then
		liens[d.Part0] = liens[d.Part0] or {}
		table.insert(liens[d.Part0], d.Part1)
	elseif d:IsA("BasePart") then
		nb += 1
		if not d.Massless then table.insert(masse, d.Name) end
		if d.CanCollide then bas = math.min(bas, d.CFrame.Position.Y - d.Size.Y / 2) end
	end
end
local n, file = 0, { ch }
while #file > 0 do
	local p = table.remove(file)
	if not relies[p] then relies[p] = true n += 1 for _, q in liens[p] or {} do table.insert(file, q) end end
end
print("  " .. nb .. " pièces")
O.verifier(n == nb, "toutes les pièces sont attachées au châssis")
O.verifier(#masse == 1 and masse[1] == "Chassis", "une seule pièce a une masse : le châssis")
O.verifier(math.abs(bas) < 0.01, "posée juste sur le sol")
local sieges = 0
for _, d in m:GetChildren() do if d:IsA("Seat") then sieges += 1 end end
O.verifier(sieges == 4, "4 sièges")

-- Pour regarder le résultat en 3D : lune run tests/carte.luau export chemin.json
local args = require("@lune/process").args
if args[1] == "export" then
	m = Dep.construire({ Name = "Test", UserId = 1 }, Garage.place(2), 60, 5)
	local m2 = Dep.construire({ Name = "Test", UserId = 1 }, Route.repere(430, 8), 60, 5)
	local out = {}
	local function ajouter(p)
		table.insert(out, { n = p.Name, f = p.Shape.Name, t = p.Transparency, m = p.Material.Name, c = { p.Color.R, p.Color.G, p.Color.B }, s = { p.Size.X, p.Size.Y, p.Size.Z }, p = { p.CFrame:GetComponents() } })
	end
	for _, p in pieces do if p:IsA("Part") and p.Transparency < 1 then ajouter(p) end end
	for _, x in { m, m2 } do for _, p in x:GetDescendants() do if p:IsA("Part") and p.Transparency < 1 then ajouter(p) end end end
	fs.writeFile(args[2], serde.encode("json", out))
end
O.fin()

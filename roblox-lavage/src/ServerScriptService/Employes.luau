--[[ EMPLOYÉS : ils lavent des voitures devant le garage. L'argent s'accumule dans la caisse, le joueur vient le chercher.
     Une place d'employé par niveau de garage. Réglages dans Config (C.EMPLOYES). ]]
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))
local X = {}
local donnees, envoyer, carriere, compta, annoncer

function X.brancher(lesDonnees, envoi, afficher, compte, annonce)
	donnees, envoyer, carriere, compta, annoncer = lesDonnees, envoi, afficher, compte, annonce
end

local function entier(n, max) -- une sauvegarde abîmée ne casse jamais le jeu
	return if type(n) == "number" and n == n then math.clamp(math.floor(n), 0, max) else 0
end
function X.charger(d, s)
	s = if type(s) == "table" then s else {}
	d.employes = { n = entier(s.n, #C.EMPLOYES.prix), caisse = entier(s.caisse, 1e9), vu = s.vu == true, a = os.clock() }
end
function X.garder(d)
	return { n = d.employes.n, caisse = math.floor(d.employes.caisse), vu = d.employes.vu }
end

local function parMinute(d)
	return math.floor(C.Quartiers[C.QuartierDebloque(d.niveau)].paye * C.EMPLOYES.part * d.employes.n + 0.5)
end
local function espacer(n)
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = string.gsub(s, "^(%d+)(%d%d%d)", "%1 %2")
	until k == 0
	return s
end
-- Compte ce que les employés ont gagné depuis la dernière fois. La caisse pleine, ils continuent, mais elle ne monte plus.
local function encaisser(d)
	local e, maintenant = d.employes, os.clock()
	local gain = parMinute(d) * (maintenant - e.a) / 60
	e.a = maintenant
	e.caisse = math.max(e.caisse, math.min(parMinute(d) * C.EMPLOYES.minutes, e.caisse + gain))
end

local function montrer(d)
	local p, e = d.poste, d.employes
	if not (p and p.repere.Parent) then return end
	local places = d.niveaux.garage
	p.repere:SetAttribute("employes", e.n)
	p.tEquipe.Text = "MES EMPLOYÉS : " .. e.n .. "/" .. places .. "\n" .. (if e.n > 0 then "+" .. espacer(parMinute(d)) .. " $ par minute" else "Ils lavent pour toi !")
	p.engager.Enabled = e.n < #C.EMPLOYES.prix
	if p.engager.Enabled then
		p.engager.ActionText = if e.n < places then "Engager : " .. espacer(C.EMPLOYES.prix[e.n + 1]) .. " $" else "Il faut le garage niveau " .. e.n + 1
	end
	local somme = math.floor(e.caisse)
	p.tCaisse.Text = (if e.n > 0 and somme >= parMinute(d) * C.EMPLOYES.minutes then "CAISSE PLEINE" else "CAISSE") .. "\n" .. espacer(somme) .. " $"
	p.caisse.Enabled = somme >= 1
	if somme >= 1 then p.caisse.ActionText = "Prendre " .. espacer(somme) .. " $" end
end
X.montrer = montrer

-- Appelé à chaque (re)construction de la base : les panneaux sont neufs
function X.installer(joueur, d, poste)
	d.poste = poste
	poste.engager.Triggered:Connect(function(qui)
		if qui ~= joueur or donnees[joueur] ~= d or d.phase == "trajet" then return end
		local e = d.employes
		local prix = C.EMPLOYES.prix[e.n + 1]
		if not prix then return end
		if e.n >= d.niveaux.garage then
			annoncer(joueur, "Il faut le garage niveau " .. e.n + 1, "bulle")
		elseif d.argent < prix then
			annoncer(joueur, "Il te manque " .. espacer(prix - d.argent) .. " $", "bulle")
		else
			encaisser(d) -- ce qui est déjà gagné l'est avec l'ancienne équipe
			d.argent -= prix
			e.n += 1
			e.vu = true
			compta(d, -prix, "Shop", "employe")
			carriere(d)
			montrer(d)
			annoncer(joueur, "Nouvel employé !", "argent")
			envoyer(joueur)
		end
	end)
	poste.caisse.Triggered:Connect(function(qui)
		if qui ~= joueur or donnees[joueur] ~= d or d.phase == "trajet" then return end
		encaisser(d)
		local somme = math.floor(d.employes.caisse)
		if somme < 1 then return end
		d.employes.caisse -= somme
		d.argent += somme -- jamais compté dans « gagné » : le classement ne récompense que le lavage du joueur
		compta(d, somme, "Gameplay", "employes")
		carriere(d)
		montrer(d)
		annoncer(joueur, "+" .. espacer(somme) .. " $", "argent")
		envoyer(joueur)
	end)
	montrer(d)
end

function X.tour() -- toutes les 5 secondes
	for joueur, d in donnees do
		encaisser(d)
		montrer(d)
		local e = d.employes
		if e.n == 0 and not e.vu and d.phase == "libre" and d.lieu == "base" and d.lavages >= 3 and d.argent >= C.EMPLOYES.prix[1] then
			e.vu = true -- dit une seule fois
			annoncer(joueur, "Tu peux engager ton premier employé, devant ton garage !", "bulle")
		end
	end
end

return X

-- La route (maths) et la conduite (calculs), sans la physique de Roblox.
local O = require("./lib/outils")
local V = O.roblox.Vector3
local Config, Route, Modele = O.charger("shared/Config"), O.charger("shared/Route"), O.charger("shared/ModeleConduite")
print("ROUTE")
local pireSaut, pireDistance, pirePlus, pireDir = 0, 0, 0, 1
for s = 0, Route.LONGUEUR, 1 do
	local a, d = Route.point(s)
	local b, d2 = Route.point(s + 1)
	pireSaut = math.max(pireSaut, math.abs((b - a).Magnitude - 1))
	pireDir = math.min(pireDir, d:Dot(d2), if (b - a).Magnitude > 0 then (b - a).Unit:Dot(d) else 1)
	pireDistance = math.max(pireDistance, Route.distance(a.X, a.Z))
end
for s = 5, Route.LONGUEUR, 97 do
	local e = math.abs(Route.plusProche(Route.repere(s, 15).Position) - s)
	pirePlus = math.max(pirePlus, math.min(e, Route.LONGUEUR - e))
end
O.verifier(pireSaut < 0.01, "la boucle est continue et fermée")
O.verifier(pireDir > 0.999, "la direction suit toujours la route")
O.verifier(pireDistance < 0.01, "distance à la route = 0 sur la route")
O.verifier(pirePlus < 1.5, "le point le plus proche est le bon")
O.verifier(math.abs(Route.distance(0, Config.Carte.GarageZ) - 78) < 0.01, "distance du garage à la route")
print(string.format("  longueur %.0f studs, soit %.0f s à fond", Route.LONGUEUR, Route.LONGUEUR / Config.Depanneuse.VitesseMax))

print("CONDUITE")
local function rouler(images, dt, gaz, volant, depart, tactile, surRoute)
	local e, v, c, r, x = Modele.nouveau(), depart or 0, 0, 0, 0
	local trace = {}
	for i = 1, images do
		v, c, r = Modele.avancer(e, { dt = dt, gaz = gaz, volant = volant, avant = v, cote = c, auSol = true, surRoute = surRoute ~= false, tactile = tactile == true })
		x += v * dt
		trace[i] = v
	end
	return v, c, r, x, trace
end
local _, _, _, x1, t = rouler(60 * 12, 1 / 60, 1, 0)
local a50
for i, v in t do if v > 50 then a50 = i / 60 break end end
O.verifier(t[6] < 1.5, "départ progressif (0,1 s : " .. string.format("%.1f", t[6]) .. ")")
O.verifier(a50 and a50 > 2 and a50 < 5, string.format("0 à 50 en %.1f s : lourd, mais pas mou", a50 or -1))
O.verifier(t[#t] <= 62.01 and t[#t] > 60, "vitesse maximum respectée")
local lent = rouler(20 * 12, 1 / 20, 1, 0)
O.verifier(math.abs(lent - t[#t]) < 1, "même vitesse à 20 et à 60 images par seconde")
local d20, d60 = select(4, rouler(20 * 4, 1 / 20, 1, 0)), select(4, rouler(60 * 4, 1 / 60, 1, 0))
O.verifier(math.abs(d20 / d60 - 1) < 0.08, "un téléphone lent n'est pas désavantagé")
local arret, dist = Modele.nouveau(), 0
local v, n = 62, 0
while v > 0.01 and n < 600 do v = Modele.avancer(arret, { dt = 1 / 60, gaz = -1, volant = 0, avant = v, cote = 0, auSol = true, surRoute = true, tactile = false }) dist += v / 60 n += 1 end
O.verifier(dist < 60, string.format("freinage à fond : %.0f studs", dist))
O.verifier(math.abs((rouler(400, 1 / 60, -1, 0)) + 20) < 0.1, "marche arrière limitée")
O.verifier((rouler(600, 1 / 60, 1, 0, 0, false, false)) < 38, "plus lent dans l'herbe")
O.verifier((rouler(600, 1 / 60, 0, 0, 62)) == 0, "s'arrête toute seule")
O.verifier(math.abs(select(3, rouler(100, 1 / 60, 0, 1, 0))) < 0.001, "ne tourne pas à l'arrêt")
local v2, _, r2 = rouler(600, 1 / 60, 1, 1)
O.verifier(r2 < 0 and v2 / -r2 < 160, string.format("rayon de virage à fond : %.0f (la route fait 160)", v2 / -r2))
O.verifier(select(3, rouler(300, 1 / 60, -1, 1)) > 0, "volant inversé en marche arrière, comme une vraie voiture")
local nan = 0 / 0
local a, b, c = Modele.avancer(Modele.nouveau(), { dt = nan, gaz = nan, volant = nan, avant = nan, cote = nan, auSol = true, surRoute = true, tactile = true })
O.verifier(a == a and b == b and c == c, "un nombre abîmé (NaN) ne casse rien")
O.fin()

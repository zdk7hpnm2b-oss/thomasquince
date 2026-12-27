-- outils : fait tourner les modules du jeu hors de Roblox Studio (avec Lune), avec un faux « game ».
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local O = {}
O.roblox = roblox

-- Random de Roblox n'existe pas dans Lune : un petit générateur prévisible le remplace.
-- (La forêt n'est donc pas EXACTEMENT la même que dans Studio, mais les règles sont les mêmes.)
local Random = {}
Random.__index = Random
function Random.new(graine) return setmetatable({ n = (graine or 12345) % 2147483647 }, Random) end
function Random:NextNumber(a, b)
	self.n = (self.n * 48271) % 2147483647
	return (a or 0) + ((b or 1) - (a or 0)) * (self.n / 2147483647)
end
function Random:NextInteger(a, b) return math.min(b, math.floor(self:NextNumber(a, b + 1))) end

local racine = "src/"
O.espace = roblox.Instance.new("Folder")
local cache = {}
local env

-- Un faux « script » : script.Parent.X et :WaitForChild("X") mènent aux fichiers
local function noeud(chemin)
	return setmetatable({}, { __index = function(_, cle)
		if cle == "Parent" then return noeud((string.match(chemin, "^(.*)/[^/]+$")) or "") end
		if cle == "chemin" then return chemin end
		if cle == "WaitForChild" or cle == "FindFirstChild" then return function(_, nom) return noeud(chemin .. "/" .. nom) end end
		return noeud(chemin .. "/" .. cle)
	end })
end
function O.charger(chemin)
	if cache[chemin] then return cache[chemin] end
	local fichier = racine .. chemin .. ".luau"
	if not fs.isFile(fichier) then fichier = racine .. chemin .. "/init.luau" end
	local e = table.clone(env) -- (Lune ne suit pas les métatables pour l'environnement)
	e.script = noeud(chemin)
	cache[chemin] = luau.load(fs.readFile(fichier), { debugName = fichier, environment = e })()
	return cache[chemin]
end
local services = {
	ReplicatedStorage = { WaitForChild = function(_, nom) return noeud(if nom == "Partage" then "shared" else nom) end },
	Workspace = O.espace,
	CollectionService = { AddTag = function() end },
}
O.services = services
O.tache = {}
O.horloge = 1000 -- le temps des tests, qu'on avance à la main
function O.remplacer(chemin, module) cache[chemin] = module end
env = {
	game = { GetService = function(_, nom) return services[nom] or error("service absent : " .. nom) end },
	require = function(n) return O.charger(n.chemin) end,
	Random = Random,
	task = O.tache,
	OverlapParams = { new = function() return {} end },
	ColorSequence = roblox.ColorSequence, NumberSequence = roblox.NumberSequence,
	Instance = roblox.Instance, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame,
	Color3 = roblox.Color3, UDim = roblox.UDim, UDim2 = roblox.UDim2, Enum = roblox.Enum, PhysicalProperties = roblox.PhysicalProperties,
}
for _, nom in { "math", "table", "string", "os", "pcall", "print", "warn", "error", "assert", "type", "typeof", "tostring", "tonumber", "setmetatable", "ipairs", "pairs", "next", "select" } do
	env[nom] = ({ math = math, table = table, string = string, os = os, pcall = pcall, print = print, warn = warn, error = error, assert = assert, type = type, typeof = roblox.typeof or typeof, tostring = tostring, tonumber = tonumber, setmetatable = setmetatable, ipairs = ipairs, pairs = pairs, next = next, select = select })[nom]
end
env.os = { clock = function() return O.horloge end, time = function() return math.floor(O.horloge) end }
env.game.BindToClose = function(_, f) O.fermeture = f end
function O.oublier(chemin) cache[chemin] = nil end -- (pour simuler un deuxième serveur)

local rates = 0
function O.verifier(condition, texte)
	print((if condition then "  ok   " else "  RATÉ ") .. texte)
	if not condition then rates += 1 end
end
function O.fin()
	if rates > 0 then print(rates .. " test(s) raté(s)") require("@lune/process").exit(1) end
end
return O

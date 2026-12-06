--[[
	ProduitsRoblox (Script, dans ServerScriptService)

	Au démarrage : lit la liste des « Produits pour développeurs » du jeu
	(create.roblox.com → Monétisation) et branche chaque produit sur le bon
	objet du jeu grâce à son NOM. Plus besoin de recopier les numéros à la main.
	Les numéros déjà écrits dans KartConfig restent prioritaires.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage:WaitForChild("KartConfig", 120))

local function charger(): boolean
	local ok, pages = pcall(function()
		return MarketplaceService:GetDeveloperProductsAsync()
	end)
	if not ok or not pages then
		return false
	end
	local ids: { [string]: number } = {}
	local n = 0
	while true do
		for _, produit in ipairs(pages:GetCurrentPage()) do
			local id = produit.ProductId or produit.DeveloperProductId
			if type(produit.Name) == "string" and type(id) == "number" then
				ids[Config.NomProduitNormal(produit.Name)] = id
				n += 1
			end
		end
		if pages.IsFinished then
			break
		end
		local suite = pcall(function()
			pages:AdvanceToNextPageAsync()
		end)
		if not suite then
			break
		end
	end
	Config.BrancherProduits(ids)
	ReplicatedStorage:SetAttribute("ProduitsRoblox", HttpService:JSONEncode(ids))
	print(("[Golden Mall] %d produits Robux branchés automatiquement"):format(n))
	return true
end

task.spawn(function()
	for essai = 1, 5 do
		if charger() then
			return
		end
		task.wait(5 * essai)
	end
	warn("[Golden Mall] Impossible de lire les produits Robux (jeu pas encore publié ?)")
end)

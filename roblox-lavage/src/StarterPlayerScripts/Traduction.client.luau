--[[ Traduit tous les textes affichés, au moment où ils apparaissent ou changent. Les textes sont dans Langue et Langues. ]]
local L = require(game:GetService("ReplicatedStorage"):WaitForChild("Langue"))

local suivis = setmetatable({}, { __mode = "k" })
local function suivre(o, propriete)
	local dernier -- ce que l'on vient d'écrire : à ne pas traduire deux fois
	local function changer()
		local texte = o[propriete]
		if texte == dernier or texte == "" then return end
		local nouveau = L.traduire(texte)
		dernier = nouveau
		if nouveau ~= texte then o[propriete] = nouveau end
	end
	o:GetPropertyChangedSignal(propriete):Connect(changer)
	changer()
end
local function regarder(o)
	if suivis[o] then return end
	-- Déjà dans la langue du joueur : Roblox ne doit pas le retraduire. En anglais, on le laisse faire (japonais, turc, russe...)
	if L.code ~= "en" and (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") or o:IsA("ProximityPrompt")) then o.AutoLocalize = false end
	if L.code == "fr" then return end
	if o:IsA("TextLabel") or o:IsA("TextButton") then
		suivis[o] = true
		suivre(o, "Text")
	elseif o:IsA("ProximityPrompt") then
		suivis[o] = true
		suivre(o, "ActionText")
		suivre(o, "ObjectText")
	end
end
for _, racine in { game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"), workspace } do
	racine.DescendantAdded:Connect(regarder)
	for i, o in racine:GetDescendants() do
		regarder(o)
		if i % 4000 == 0 then task.wait() end
	end
end

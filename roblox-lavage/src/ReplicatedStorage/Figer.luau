--[[ FIGER : Roblox donne très peu de mémoire aux images et aux formes encore « modifiables », surtout sur téléphone.
Une fois dessinées, on les transforme en versions figées, presque gratuites, et on rend aussitôt la mémoire. ]]
local AssetService = game:GetService("AssetService")
local F = { icones = false } -- icones = vrai pendant que les icônes se dessinent : les formes attendent leur tour

-- Crée un objet modifiable. Mémoire pleine = Roblox répond « rien » : on attend que la place se libère et on réessaie.
function F.creer(fabrique)
	for essai = 1, 4 do
		local objet = fabrique()
		if objet then return objet end
		task.wait(0.25 * essai)
	end
	error("mémoire pleine", 0)
end

function F.figer(objet)
	local ok, reponse, contenu = pcall(function()
		return AssetService:CreateDataModelContentAsync(Content.fromObject(objet))
	end)
	if ok and reponse == Enum.CreateContentResult.Success then
		objet:Destroy()
		return contenu
	end
	if not F.prevenu then
		F.prevenu = true
		warn("Figer refusé : " .. tostring(reponse))
	end
	return Content.fromObject(objet) -- tant pis : on garde la version modifiable
end

return F

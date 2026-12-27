--[[ SAUVEGARDE : une seule partie ouverte à la fois par joueur, même s'il change vite de serveur.
La sauvegarde porte le nom de la partie qui l'a ouverte (session). Le serveur suivant attend que le précédent ait fini d'écrire,
et un serveur qui n'a plus la main n'écrit plus jamais. ]]
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local S = {}
local ATTENTE = 30 -- secondes laissées à l'ancien serveur pour finir ; ensuite on reprend la main
local PERIMEE = 300 -- une partie qui n'a rien écrit depuis 5 minutes est morte (le serveur s'est arrêté d'un coup)

local function prevenir(joueur)
	local ecran = Instance.new("ScreenGui")
	ecran.Name = "Attente"
	ecran.ResetOnSpawn = false
	ecran.DisplayOrder = 50
	local texte = Instance.new("TextLabel")
	texte.AnchorPoint = Vector2.new(0.5, 0.5)
	texte.Position = UDim2.fromScale(0.5, 0.4)
	texte.Size = UDim2.fromScale(0.6, 0.12)
	texte.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	texte.BackgroundTransparency = 0.15
	texte.TextColor3 = Color3.new(1, 1, 1)
	texte.TextScaled = true
	texte.Font = Enum.Font.GothamBold
	texte.Text = "On récupère ta partie, encore quelques secondes..."
	texte.Parent = ecran
	ecran.Parent = joueur:FindFirstChild("PlayerGui")
	return ecran
end

-- Renvoie : lu ?, les données (ou nil), nouveau joueur ?, la session à redonner à S.ecrire
function S.ouvrir(magasin, cle, joueur)
	local session = HttpService:GenerateGUID(false)
	local limite, echecs, ecran = os.clock() + ATTENTE, 0, nil
	local lu, libre, s, nouveau
	while true do
		lu = pcall(function()
			magasin:UpdateAsync(cle, function(v)
				local autre = v and v.session
				libre = not autre or autre.id == session or os.time() - autre.t > PERIMEE or os.clock() > limite
				if not libre then return nil end -- rien n'est écrit
				nouveau = v == nil or v.argent == nil
				s = v or {}
				s.session, s.fini = { id = session, t = os.time() }, nil
				return s
			end)
		end)
		if lu and libre then break end
		if not lu then echecs += 1 end
		if echecs == 4 or RunService:IsStudio() and not lu or not joueur.Parent then break end
		if lu and not ecran then ecran = prevenir(joueur) end
		task.wait(if lu then 2 else echecs)
	end
	if ecran then ecran:Destroy() end
	if not (lu and libre) then return false, nil, false, session end
	return true, s, nouveau, session
end

-- contenu() : les données du moment. fin = la partie se ferme, le serveur suivant peut lire.
-- Renvoie "ok", "echec" (à réessayer) ou "perdu" (une autre partie a pris la main : rien n'est écrit)
function S.ecrire(magasin, cle, session, contenu, fin)
	local amoi
	local ok = pcall(function()
		magasin:UpdateAsync(cle, function(v)
			local autre = v and v.session
			-- fini = la dernière partie fermée : si c'est la nôtre, notre écriture était passée malgré une erreur
			if autre then amoi = autre.id == session else amoi = not (v and v.fini) or v.fini == session end
			if not amoi then return nil end
			local n = contenu()
			if fin then n.fini = session else n.session = { id = session, t = os.time() } end
			return n
		end)
	end)
	return if not ok then "echec" elseif amoi then "ok" else "perdu"
end

return S

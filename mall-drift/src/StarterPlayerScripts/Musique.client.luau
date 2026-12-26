--[[
	Musique (LocalScript, dans StarterPlayerScripts)

	🎵 La musique de fond du jeu :
	  • les morceaux de Config.Musique s'enchaînent (ordre mélangé à chaque partie)
	  • plus forte dans le menu, plus douce au volant
	  • bouton « 🎵 OUI / 🔇 NON » en haut du menu (à côté des langues) ;
	    le choix est sauvegardé (il suit le joueur la prochaine fois)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("KartConfig"))
local reglages = Config.Musique or {}
local morceaux = table.clone(reglages.Morceaux or {})
if #morceaux == 0 then
	return
end
-- (ordre mélangé : pas toujours le même morceau au début)
for i = #morceaux, 2, -1 do
	local j = math.random(1, i)
	morceaux[i], morceaux[j] = morceaux[j], morceaux[i]
end

local son = Instance.new("Sound")
son.Name = "MusiqueDeFond"
son.Looped = false
son.Volume = 0
son.SoundGroup = Config.GroupeSon("Musique") -- (volume réglable dans ⚙️ RÉGLAGES)
son.Parent = SoundService

local indice = 0
local debutMorceau = 0
local function suivant()
	debutMorceau = os.clock()
	indice = indice % #morceaux + 1
	son.SoundId = "rbxassetid://" .. tostring(morceaux[indice])
	son.TimePosition = 0
	son:Play()
end
son.Ended:Connect(suivant)
-- (diagnostic dans l'Output : la musique s'est-elle chargée ? quels volumes ?)
task.delay(15, function()
	print(("[Golden Mall] Sons : musique %s · bouton 🎵 %s · volume musique %d %% · effets %d %%"):format(
		if son.IsLoaded and son.TimeLength > 0 then "chargée ✓"
			elseif joueur:GetAttribute("Musique") == false then "coupée dans les réglages (normal)"
			else "PAS chargée ✗",
		if joueur:GetAttribute("Musique") == false then "NON" else "OUI",
		math.floor(Config.GroupeSon("Musique").Volume * 100 + 0.5),
		math.floor(Config.GroupeSon("Effets").Volume * 100 + 0.5)
	))
end)
-- (morceau impossible à charger : on passe au suivant au lieu de rester muet)
task.spawn(function()
	while true do
		task.wait(4)
		if joueur:GetAttribute("Musique") ~= false and son.SoundId ~= "" and son.TimeLength == 0 and os.clock() - debutMorceau > 8 then
			suivant()
		end
	end
end)

local function volumeVoulu(): number
	if joueur:GetAttribute("Musique") == false then
		return 0
	end
	local h = joueur.Character and joueur.Character:FindFirstChildOfClass("Humanoid")
	local auVolant = h ~= nil and h.SeatPart ~= nil
	return if auVolant then (reglages.VolumeConduite or 0.18) else (reglages.VolumeMenu or 0.35)
end

local fondu: Tween? = nil
local function majVolume()
	local v = volumeVoulu()
	if v > 0 and not son.IsPlaying then
		if son.SoundId == "" then
			suivant()
		else
			son:Resume()
		end
	end
	if fondu then
		fondu:Cancel()
	end
	fondu = TweenService:Create(son, TweenInfo.new(0.8), { Volume = v })
	fondu.Completed:Connect(function(etat)
		if etat == Enum.PlaybackState.Completed and v == 0 then
			son:Pause()
		end
	end)
	fondu:Play()
end

joueur:GetAttributeChangedSignal("Musique"):Connect(majVolume)
local function surPerso(perso: Model)
	local h = perso:WaitForChild("Humanoid", 10) :: Humanoid?
	if h then
		h:GetPropertyChangedSignal("SeatPart"):Connect(majVolume)
	end
	majVolume()
end
if joueur.Character then
	task.spawn(surPerso, joueur.Character)
end
joueur.CharacterAdded:Connect(surPerso)
-- (démarre un peu après l'arrivée, quand le profil a dit si la musique est coupée)
task.delay(2, majVolume)

---------------------------------------------------------------------
-- LE BOUTON DANS LE MENU : 🎵 OUI / 🔇 NON (à gauche des langues)
---------------------------------------------------------------------
task.spawn(function()
	local playerGui = joueur:WaitForChild("PlayerGui")
	local hud = playerGui:WaitForChild("PartieHUD", 60)
	local menu = hud and hud:WaitForChild("Menu", 30)
	local colonne = menu and menu:WaitForChild("ColonneDroite", 30)
	local barre = colonne and colonne:WaitForChild("ChoixLangue", 30)
	if not barre then
		return
	end
	local OR = Color3.fromRGB(255, 205, 70)
	local b = Instance.new("TextButton")
	b.Name = "BoutonMusique"
	b.LayoutOrder = -1 -- (avant le 🌐 des langues)
	b.Size = UDim2.new(0, 70, 0, 36) -- (⚙️ 40 + 🎵 70 + 3 langues 54 + écarts = 296 px : tient dans 300 px)
	b.AutoButtonColor = true
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.ZIndex = 22
	b:SetAttribute("SansTraduction", true)
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	local trait = Instance.new("UIStroke")
	trait.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	trait.Color = OR
	trait.Thickness = 2
	trait.Parent = b
	local marge = Instance.new("UIPadding")
	marge.PaddingTop = UDim.new(0, 5)
	marge.PaddingBottom = UDim.new(0, 5)
	marge.PaddingLeft = UDim.new(0, 6)
	marge.PaddingRight = UDim.new(0, 6)
	marge.Parent = b
	local function majBouton()
		local active = joueur:GetAttribute("Musique") ~= false
		b.Text = if active then "🎵 OUI" else "🔇 NON"
		b.BackgroundColor3 = if active then OR else Color3.fromRGB(30, 30, 38)
		b.TextColor3 = if active then Color3.fromRGB(20, 20, 25) else Color3.new(1, 1, 1)
		trait.Transparency = if active then 0 else 0.6
	end
	majBouton()
	joueur:GetAttributeChangedSignal("Musique"):Connect(majBouton)
	b.Activated:Connect(function()
		local active = joueur:GetAttribute("Musique") == false -- (on inverse)
		joueur:SetAttribute("Musique", active) -- (tout de suite)
		local remotes = ReplicatedStorage:FindFirstChild("MallDriftRemotes")
		local evenement = remotes and remotes:FindFirstChild("ChoisirMusique")
		if evenement and evenement:IsA("RemoteEvent") then
			evenement:FireServer(active) -- (sauvegardé pour les prochaines fois)
		end
		local e = Instance.new("UIScale")
		e.Scale = 1.15
		e.Parent = b
		TweenService:Create(e, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		task.delay(0.3, function()
			e:Destroy()
		end)
	end)
	b.Parent = barre
end)

--!strict
-- Fabrique : petites fonctions pour créer des pièces sans répéter dix lignes à chaque fois.
local Fabrique = {}

export type Options = {
	couleur: Color3?,
	matiere: Enum.Material?,
	forme: Enum.PartType?,
	transparence: number?,
	collision: boolean?, -- false = on passe au travers (et les rayons aussi)
	ombre: boolean?,
	nom: string?,
	parent: Instance?,
}

-- Une pièce de décor : toujours ancrée, sans ombre sauf si on la demande
function Fabrique.decor(taille: Vector3, cf: CFrame, o: Options): Part
	local p = Instance.new("Part")
	p.Name = o.nom or "Decor"
	p.Shape = o.forme or Enum.PartType.Block
	p.Size = taille
	p.CFrame = cf
	p.Color = o.couleur or Color3.fromRGB(120, 124, 132)
	p.Material = o.matiere or Enum.Material.SmoothPlastic
	p.Transparency = o.transparence or 0
	p.Anchored = true
	p.CastShadow = o.ombre == true
	local solide = o.collision ~= false
	p.CanCollide = solide
	p.CanQuery = solide
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = o.parent
	return p
end

function Fabrique.lampe(support: Instance, couleur: Color3, portee: number, force: number): PointLight
	local l = Instance.new("PointLight")
	l.Color = couleur
	l.Range = portee
	l.Brightness = force
	l.Shadows = false
	l.Parent = support
	return l
end

-- Un texte peint sur une face
function Fabrique.enseigne(support: BasePart, face: Enum.NormalId, texte: string, couleur: Color3)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 24
	g.LightInfluence = 0
	g.Brightness = 1.4
	g.MaxDistance = 260
	g.Parent = support
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = couleur
	t.Text = texte
	t.Parent = g
end

function Fabrique.dossier(nom: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = nom
	f.Parent = parent
	return f
end

return Fabrique

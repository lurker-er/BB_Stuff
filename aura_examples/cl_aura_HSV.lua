local AURA_MATERIAL = CreateMaterial("EnhancedAura", "UnlitGeneric", {
    ["$basetexture"] = "sprites/light_glow02",
    ["$additive"]    = 1,
    ["$vertexcolor"] = 1,
    ["$vertexalpha"] = 1,
    ["$ignorez"]     = 0,
})
local AURA_SIZE = 32
local AURA_SPEED = 64

hook.Add("PreDrawTranslucentRenderables", "EnhancedAura", function()

    render.SetMaterial(AURA_MATERIAL)
    
    for _, ply in ipairs(player.GetAll()) do
        if not IsValid(ply) or not ply:Alive() or ply:GetNoDraw() then continue end

        local bottom = ply:GetPos().z
        local top = bottom + 72
        local heightDiff = top - bottom
        local hue = (RealTime() * AURA_SPEED) % 360 -- Cycle through the rainbow


        for i = 0, ply:GetBoneCount() - 1 do
            local matrix = ply:GetBoneMatrix(i)
            if not matrix then continue end
            local pos = matrix:GetTranslation()
            local fraction = math.Clamp((pos.z - bottom) / heightDiff, 0, 1)
            local boneHue = (hue + (fraction * 270)) % 360 -- used 270 to have most colors visible at once but no repeats
            local color = HSVToColor(boneHue, 1, 1)
            color.a = 255 -- essentially changes the size/strength of the glow
            local pulse = math.sin(RealTime() * 5 + i * 0.21) * 12
            local dynamicSize = AURA_SIZE + pulse
            
            render.DrawSprite(pos, dynamicSize, dynamicSize, color)
        end
    end
end)
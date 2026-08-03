local AURA_MATERIAL = CreateMaterial("BlackVoidAura_Dense", "UnlitGeneric", {
    ["$basetexture"] = "particle/particle_glow_01",
    ["$vertexcolor"] = 1,
    ["$vertexalpha"] = 1,
    ["$ignorez"]     = 0,
})
local STAR_MATERIAL = CreateMaterial("VoidStars", "UnlitGeneric", {
    ["$basetexture"] = "sprites/light_glow02", 
    ["$additive"]    = 1,
    ["$vertexcolor"] = 1,
    ["$vertexalpha"] = 1,
})

local AURA_SIZE = 32
local DIVISIONS  = 3
-- 1. Localize Globals
local DrawSprite = render.DrawSprite
local SetMaterial = render.SetMaterial
local OverrideBlend = render.OverrideBlend
local RT = RealTime
local Sin = math.sin
local Abs = math.abs
local GetPlayers = player.GetAll

-- 2. Scratch Objects
local scratch_lerp = Vector(0, 0, 0)
local scratch_star = Vector(0, 0, 0)
-- This table stores bone positions so we only ask the engine for them ONCE per player
local posCache = {} 
local parentCache = {}

-- Static Colors
local col_aura = Color(255, 255, 255, 255)

local LAYERS = {
    { grid = 16, speed = 0.2,  count = 3, col = Color(200, 220, 255) },
    { grid = 16, speed = 0.05, count = 2, col = color_white }
}

hook.Add("PreDrawOpaqueRenderables", "BlackAuraDense_Final", function()
    local time = RT()
    local plys = GetPlayers()
    
    -----------------------------------------------------
    -- PASS 1: CACHE & AURA
    -----------------------------------------------------
    SetMaterial(AURA_MATERIAL)
    OverrideBlend(true, BLEND_ZERO, BLEND_ONE_MINUS_SRC_COLOR, BLENDFUNC_ADD)
    
    for p = 1, #plys do
        local ply = plys[p]
        if not IsValid(ply) or not ply:Alive() or ply:GetNoDraw() then continue end
        
        posCache[p] = posCache[p] or {}
        parentCache[p] = parentCache[p] or {}

        for i = 0, 25 do
            local matrix = ply:GetBoneMatrix(i)
            if not matrix then 
                posCache[p][i] = nil
                continue 
            end

            local pos = matrix:GetTranslation()
            posCache[p][i] = pos -- Store for later passes
            
            -- Draw Aura Joint
            local pulse = Sin(time * 2 + i) * 8
            DrawSprite(pos, AURA_SIZE + pulse, AURA_SIZE + pulse, col_aura)

            -- Filler Segments
            local p_idx = ply:GetBoneParent(i)
            parentCache[p][i] = p_idx -- Store for later passes
            
            if p_idx and p_idx ~= -1 then
                local pm = ply:GetBoneMatrix(p_idx)
                if pm then
                    local p_pos = pm:GetTranslation()
                    for step = 1, DIVISIONS do
                        local frac = step / (DIVISIONS + 1)
                        scratch_lerp.x = pos.x + (p_pos.x - pos.x) * frac
                        scratch_lerp.y = pos.y + (p_pos.y - pos.y) * frac
                        scratch_lerp.z = pos.z + (p_pos.z - pos.z) * frac

                        local sub_pulse = Sin(time * 2 + i + step) * 12
                        DrawSprite(scratch_lerp, AURA_SIZE + sub_pulse, AURA_SIZE + sub_pulse, col_aura)
                    end
                end
            end
        end
    end
    OverrideBlend(false)

    -----------------------------------------------------
    -- PASS 3: STARS (Using Cached Positions)
    -----------------------------------------------------
    SetMaterial(STAR_MATERIAL)
    for p = 1, #plys do
        local ply = plys[p]
        if not posCache[p] or not IsValid(ply) then continue end
        local plyWorldPos = ply:GetPos()
        local pPosCache = posCache[p]

        for i = 0, 25 do
            local bonePos = pPosCache[i]
            if not bonePos then continue end

            for l = 1, #LAYERS do
                local layer = LAYERS[l]
                local gSize = layer.grid
                local hGrid = gSize * 0.5
                local mX, mY, mZ = plyWorldPos.x * layer.speed, plyWorldPos.y * layer.speed, plyWorldPos.z * layer.speed

                for s = 1, layer.count do
                    local seed = i * 543 + s * 123 + (l * 77)
                    local x = ((seed % 100) / 100 * gSize - mX) % gSize
                    local y = ((seed * 0.7 % 100) / 100 * gSize - mY) % gSize
                    local z = ((seed * 1.3 % 100) / 100 * gSize - mZ) % gSize

                    scratch_star.x = bonePos.x + (x - hGrid)
                    scratch_star.y = bonePos.y + (y - hGrid)
                    scratch_star.z = bonePos.z + (z - hGrid)

                    local flicker = Abs(Sin(time * ((seed % 10) / 5 + 0.5) + seed))
                    local s_size = ((seed % 5) / 2 + (l == 2 and 0.5 or 0)) * flicker

                    DrawSprite(scratch_star, s_size, s_size, layer.col)
                end
            end
        end
    end
end)
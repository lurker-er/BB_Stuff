local EYE_MAT_BASE = CreateMaterial("AngelicEye_Base", "UnlitGeneric", {
    ["$basetexture"] = "models/vortigaunt/eyeball",
    ["$additive"] = 1, ["$vertexcolor"] = 1, ["$vertexalpha"] = 1,["$ignorez"] = 0,["$alphatest"] = 1,["$selfillum"] = 1,
})
local EYE_MAT_GLOW = CreateMaterial("AngelicEye_Pupil", "UnlitGeneric", {
    ["$basetexture"] = "shadertest/eyeball",
    ["$additive"] = 0, ["$vertexcolor"] = 1, ["$vertexalpha"] = 1,["$ignorez"] = 0,["$translucent"] = 1,
})
local BEAM_MAT = CreateMaterial("AngelicEye_Pupil2", "UnlitGeneric", {
    ["$basetexture"] = "sprites/laserbeam",
    ["$additive"] = 1, ["$vertexcolor"] = 1, ["$vertexalpha"] = 1,["$ignorez"] = 0,["$translucent"] = 1,
})
local RINGS = {
    { radius = 37, speed_range = {29, 41},  eyes = 13, color = Color(255, 60, 60, 15) },
    { radius = 31, speed_range = {37, 71},  eyes = 11, color = Color(255, 40, 40, 15) },
    { radius = 23, speed_range = {73, 113}, eyes = 7,  color = Color(255, 20, 20, 15) }
}

local ringState = ringState or {}

local function UpdateRingPhysics(idx, dt)
    ringState[idx] = ringState[idx] or {
        angle = math.random(0, 360),
        target_vel = RINGS[idx].speed_range[1],
        current_vel = 0,
        next_reversal = CurTime() + math.random(5, 15)
    }

    local s = ringState[idx]
    local time = CurTime()

    if time > s.next_reversal then
        local range = RINGS[idx].speed_range
        s.target_vel = math.random(range[1], range[2]) * (math.random() > 0.5 and 1 or -1)
        s.next_reversal = time + math.random(5, 21)
    end
    s.current_vel = Lerp(dt * 1.5, s.current_vel, s.target_vel)
    
    -- Integrate Angle (Prevents snapping)
    s.angle = s.angle + (s.current_vel * dt)

    -- Precession Calculation
    local p = RINGS[idx].pMult or 1
    local pitch = math.sin(time * p/3) * 60
    local yaw   = math.cos(time * (p * 0.9)/3) * 60
    local roll  = math.sin(time * (p * 1.1)/3) * 60

    -- Fresh matrix every frame to ensure precession doesn't become a mess
    local m = Matrix()
    m:Identity()
    
    -- Base orientation for ring index
    if idx == 1 then m:Rotate(Angle(120, 0, 165))
    elseif idx == 2 then m:Rotate(Angle(10, 0, 150))
    else m:Rotate(Angle(0, 60, 120))
    end

    -- Apply precession
    m:Rotate(Angle(pitch, yaw, roll))
    
    -- Apply spin
    m:Rotate(Angle(0, s.angle, 0))

    s.matrix = m
end
local ATTACH_BONE = "ValveBiped.Bip01_Spine1"
hook.Add("PostDrawTranslucentRenderables", "BiblicalAngelRings", function()
    local dt = FrameTime()
    if dt == 0 then return end
    
    local time = CurTime()
    local plys = player.GetAll()

    for p = 1, #plys do
        local ply = plys[p]
        if not IsValid(ply) or not ply:Alive() or ply:GetNoDraw() then continue end

        -- Bone Attachment Logic
        local boneID = ply:LookupBone(ATTACH_BONE)
        local center
        
        if boneID then
            local matrix = ply:GetBoneMatrix(boneID)
            if matrix then
                center = matrix:GetTranslation() - Vector(0, 0, 6)
            else
                -- Fallback if matrix is temporarily unavailable
                center = ply:WorldSpaceCenter()
            end
        else
            -- Fallback for models without a standard biped skeleton
            center = ply:WorldSpaceCenter() + Vector(0, 0, 3)
        end

        for i, data in ipairs(RINGS) do
            UpdateRingPhysics(i, dt)
            local state = ringState[i]
            local ringMat = state.matrix
            
            -- Centroid Offset (The "Floating" effect)
            local drift = Vector(
                math.sin(time * (1.3 + i*data.radius)) * 0.1,
                math.cos(time * (1.2 + i*data.radius)) * 0.1,
                math.sin(time * (1.4 + i*data.radius)) * 0.1
            )
            local ringCenter = center + drift

            local fwd = ringMat:GetForward()
            local rgt = ringMat:GetRight()
            local up  = ringMat:GetUp()
            -----------------------------------------------------
            -- PASS 1: THE TWIN BEAM BANDS
            -----------------------------------------------------
            render.SetMaterial(BEAM_MAT)
            
            local segments = math.floor(data.eyes * 2)-- Beams interpolate, so we don't need 90 segments
            local beamWidth = 10
            local beamOffset = 1 -- How far apart the two bands are (framing the eyes)
            local spinTime = time * 1600
            -- We draw two beams: one +3 units 'up' from the ring plane, one -3 units 'down'
            for side = -1, 1, 2 do
                render.StartBeam(segments + 1)
                for seg = 0, segments do
                    local theta = math.rad(seg * (360 / segments) + spinTime)
                    local lp = (fwd * math.cos(theta) * data.radius) + (rgt * math.sin(theta) * data.radius)
                    
                    -- Add the vertical offset relative to the ring's tilt
                    local pos = ringCenter + lp + (up * (side * beamOffset))
                    local uv = seg / segments
                    render.AddBeam(pos, beamWidth, uv, data.color)
                end
                render.EndBeam()
            end
            -- Draw the Eyes
            for e = 1, data.eyes do
                local theta = math.rad(e * (360 / data.eyes))
                local localPos = (fwd * math.cos(theta) * data.radius) + (rgt * math.sin(theta) * data.radius)
                local eyePos = ringCenter + localPos
                
                -- Unique seed for this specific eye to desync timing
                local eyeSeed = (i * 100) + e
                
                -- Blink logic
                local freq = (math.fmod(eyeSeed * 0.02, 1))
                local rawBlink = math.sin(time * freq + (eyeSeed * 13.7)) * 5000 + 4999
                local blinkScale = math.Clamp(rawBlink, 0, 1)

                -- Visual Sizing
                local baseSize = (11 - i) + math.sin(time * 2 + eyeSeed) * 1.2
                local currentWidth = baseSize
                local currentHeight = baseSize * blinkScale -- Physical vertical flattening

                -- 1. Draw Base Eyeball
                render.SetMaterial(EYE_MAT_BASE)
                render.DrawSprite(eyePos, currentWidth, currentHeight * 0.8, color_white)

                -- 2. Draw Pupil (Glow)
                if blinkScale > 0.05 then
                    render.SetMaterial(EYE_MAT_GLOW)
                    -- Sync pupil height to eyelid height
                    render.DrawSprite(eyePos, currentWidth * 0.45, currentHeight * 0.45, Color(255, 0, 0))
                end
            end
        end
    end
end)
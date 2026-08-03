local glow = CreateMaterial("BlackVoidAura_Dense", "UnlitGeneric", {
    ["$basetexture"] = "particle/particle_glow_01",
    ["$vertexcolor"] = 1,
    ["$vertexalpha"] = 1,
    ["$ignorez"]     = 0,
})
local pi2 = math.pi * 2

local sin = math.sin
local cos = math.cos

local function DrawSprite(pos,size,col)
    render.SetMaterial(glow)
    render.DrawSprite(pos,size,size,col)
end

local function DrawRing(center,radius,count,size,col,time,spin,vertical)
    local plyAng = EyeAngles()
    local right = plyAng:Right()
    local up = plyAng:Up()

    for i=0,count-1 do
        local a = (i/count)*pi2 + time*spin
        
        local pos

        if vertical then
            pos =
                center +
                right * cos(a) * radius +
                up * sin(a) * radius
        else
            pos =
                center +
                right * cos(a) * radius +
                plyAng:Forward() * sin(a) * radius
        end

        local pulse = size + sin(time*8+i)/2
        DrawSprite(pos,pulse,col)
    end
end



hook.Add("PreDrawOpaqueRenderables","BlackHoleSpriteEffect",function()

    local time = CurTime()

    for _,ply in ipairs(player.GetAll()) do

        if not IsValid(ply)
        or not ply:Alive()
        or ply:GetNoDraw()
        then continue end


        local center = ply:GetPos() + Vector(0,0,40)

        local ang = EyeAngles()
        local right = ang:Right()
            right.z = 0
            right:Normalize()
        local forward = ang:Forward()
            forward.z = 0
            forward:Normalize()
        local up = ang:Up()

        ---------------------------------
        -- Relativistic Jets
        ---------------------------------

        for dir=-1,1,2 do

            for i=1,18 do

                local offset =
                    up * i * 3 * dir +
                    right * sin(time*4+i) +
                    forward * cos(time*3+i)

                local size = 18-(i*0.5)

                DrawSprite(
                    center+offset,
                    size,
                    Color(
                        120,
                        190,
                        255,
                        120
                    )
                )
            end
        end
        ---------------------------------
        -- Outer accretion disk BACK
        ---------------------------------

        for r=38,60,6 do
        
            for i=0,47 do
            
                local a =
                    (i/48)*pi2 +
                    time*(2/r)
            
                if sin(a) > 0 then
                
                    local wobble =
                        sin(time*5+i)*3
                
                    local pos =
                        center +
                        right*cos(a)*(r+wobble) +
                        forward*sin(a)*(r+wobble)
                
                
                    local bright =
                        80 +
                        sin(a+time*2)*50
                
                
                    DrawSprite(
                        pos,
                        14,
                        Color(
                            255,
                            bright,
                            80,
                            120
                        )
                    )
                
                end
            end
        end


        ---------------------------------
        -- Inner orbit BACK
        ---------------------------------

        for r=24,33,6 do
        
            for i=0,40 do
            
                local a =
                    (i/41)*pi2 +
                    time*(5/r)
            
                if sin(a) > 0 then
                
                    local pos =
                        center +
                        right*cos(a)*r +
                        forward*sin(a)*r
                
                
                    DrawSprite(
                        pos,
                        14+sin(time*12+i)*3,
                        Color(
                            255,
                            220,
                            120,
                            230
                        )
                    )
                
                end
            end
        end

        ---------------------------------
        -- Event horizon
        ---------------------------------
        render.OverrideBlend(true, BLEND_ZERO, BLEND_ONE_MINUS_SRC_COLOR, BLENDFUNC_ADD)
        for i=1,24 do
            DrawSprite(
                center,
                56,
                Color(255, 255, 255, 255)
            )
        end
        render.OverrideBlend(false)

        ---------------------------------
        -- Photon sphere
        ---------------------------------

        DrawRing(
            center,
            18,
            64,
            6,
            Color(255,245,200,230),
            time,
            1.5,
            true
        )



        ---------------------------------
        -- Lensing shells
        ---------------------------------

        DrawRing(
            center,
            20.5,
            64,
            7,
            Color(120,170,255,90),
            time,
            -1.5,
            true
        )




        ---------------------------------
        -- Inner orbit FRONT
        ---------------------------------

        for r=24,33,6 do
        
            for i=0,40 do
            
                local a =
                    (i/41)*pi2 +
                    time*(5/r)
            
                if sin(a) < 0 then
                
                    local pos =
                        center +
                        right*cos(a)*r +
                        forward*sin(a)*r
                
                
                    DrawSprite(
                        pos,
                        14+sin(time*12+i)*3,
                        Color(
                            255,
                            220,
                            120,
                            230
                        )
                    )
                
                end
            end
        end
        ---------------------------------
        -- Outer accretion disk FRONT
        ---------------------------------

        for r=38,60,6 do
        
            for i=0,47 do
            
                local a =
                    (i/48)*pi2 +
                    time*(2/r)
            
                if sin(a) < 0 then
                
                    local wobble =
                        sin(time*5+i)*3
                
                    local pos =
                        center +
                        right*cos(a)*(r+wobble) +
                        forward*sin(a)*(r+wobble)
                
                
                    local bright =
                        120 +
                        sin(a+time*2)*80
                
                
                    DrawSprite(
                        pos,
                        14,
                        Color(
                            255,
                            bright,
                            80,
                            200
                        )
                    )
                
                end
            end
        end



    end
end)
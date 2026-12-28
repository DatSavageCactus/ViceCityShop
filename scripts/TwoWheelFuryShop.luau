-- Two Wheel Fury shop 1.0.1 by DatSavageCactus (VISE, GTA VI 1.0.2.1, offline story mode)
-- Copyright (c) 2026 DatSavageCactus. MIT License.
--
-- Walk up to the counter in the Two Wheel Fury office, hold LT to focus on the clerk (right mouse button) and press Y: a store
-- menu opens with the helmets and the GoPro. With nobody behind the counter the button alone is enough.
-- The one you point at is put on you, taking it keeps it, leaving brings back what you had. Everything is free for now.
-- What you took is yours: it is in the wardrobe from then on, and picking it here again puts it on.
-- Helmets and a few GoPros stand and hang around the counter as decoration. They are only there while you are close.
-- The game can't open its own store menu here: it only does that at a clothing store's racks. So this one is drawn like it.
-- ViceCityHelmets does the dressing and remembers what was taken: without it there are no helmets here. The GoPro mod is asked
-- for its mounts.
-- Needs VISE 1.0.1's scripts/lib: vise_helpers, world_helpers, prompt_hub, ui_kit_draw, ui_kit_input, ui_kit_game.

local FINAL = false -- the Final Chapter helmet: true brings it back, here and in ViceCityHelmets.luau

local ViseHelpers = require("vise_helpers")
local World = require("world_helpers")
local Hub = require("prompt_hub")
local Draw = require("ui_kit_draw")
local Input = require("ui_kit_input")
local Game = require("ui_kit_game")

-- The building's own zero and turn. All spots below are in its own metres: x to the street, y along the counter, z from the floor.
local ZERO, TURN = { -2071.353, -2107.850, 3.951 }, math.rad(58)
local NEAR, FAR = 30, 45 -- the props are made within, taken away beyond, metres
local TILL = { 4.0, 7.9, 1.2 } -- where the prompt is when nobody stands behind the counter
local PROMPT, REACH = "twf_shop", 1.9
local FROM_CLERK = 3.4 -- metres: he stands on the other side of the counter
local MOST_TRIES = 4 -- per prop and visit

local function log(text: string)
    vise.log("Two Wheel Fury shop: " .. text)
end
local warned: { [string]: boolean } = {}
local function call(name: string, sig: string, ...: any): (boolean, any, any, any)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if not ok and not warned[name] then
        warned[name] = true
        log(name .. " failed: " .. tostring(a))
    end
    return ok, a, b, c
end
local function yes(name: string, sig: string, ...: any): boolean
    local ok, v = call(name, sig, ...)
    return ok and v == true
end
local function hex(n: number): string
    return string.format("0x%08X", n)
end
local function unsigned(n: any): number
    return if type(n) ~= "number" then 0 elseif n < 0 then n + 0x100000000 else n
end

local C, S = math.cos(TURN), math.sin(TURN)
local function to_world(x: number, y: number, z: number): (number, number, number)
    return ZERO[1] + C * x - S * y, ZERO[2] + S * x + C * y, ZERO[3] + z
end
local function own_place(entity: string): (number?, number, number)
    local ok, x, y, z = ViseHelpers.entity_coords(entity, false)
    if not ok or type(x) ~= "number" then
        return nil, 0, 0
    end
    local a, b = x - ZERO[1], y - ZERO[2]
    return C * a + S * b, -S * a + C * b, z - ZERO[3]
end

local ped: string? = nil
local who: string? = nil -- "J" or "L"

------------------------------------------------------------------------------
-- THE DECORATION
------------------------------------------------------------------------------
-- stand: x, y is its middle and z its bottom. wall: x, y is on the wall and z its middle.
-- turn: degrees, so that it looks at the customer. Helmets look along their own -y, the HERO's lens along its +y and the
-- game's small camera, which stands in for it, along +x.
type Prop = {
    name: string, models: { string }, how: string, x: number, y: number, z: number, turn: number,
    model: string?, h: string?, asked: number?, waited: number, tries: number,
}
local PROPS: { Prop } = {}
local HERO, STOCK = "bikelife_gopro_hero", "prop_am_camera_action_01a"
local function prop(name: string, models: { string }, how: string, x: number, y: number, z: number, turn: number)
    table.insert(PROPS, { name = name, models = models, how = how, x = x, y = y, z = z, turn = turn,
        model = nil, h = nil, asked = nil, waited = 0, tries = 0 })
end
local function offroad(letter: string): { string }
    return { "prop_am_helmet_motorbike_offroad_01" .. letter, "prop_am_helmet_motorbike_offroad_01a" }
end
local function hung(letter: string): { string }
    return { "mint_helmet_scooter_wall_01" .. letter, "mint_helmet_scooter_wall_01a" }
end
local TOP, SHELF, CASE_HIGH, CASE_LOW = 0.89, 1.39, 0.50, 0.16
-- the empty end of the counter
prop("counter helmet 1", offroad("a"), "stand", 4.05, 5.32, TOP, 90)
prop("counter helmet 2", offroad("c"), "stand", 4.05, 5.70, TOP, 70)
prop("counter GoPro", { HERO, STOCK }, "stand", 4.22, 5.99, TOP, -90)
-- in the glass case under it, between what is there
prop("case GoPro 1", { HERO, STOCK }, "stand", 4.22, 7.97, CASE_HIGH, -90)
prop("case GoPro 2", { HERO, STOCK }, "stand", 4.22, 7.32, CASE_HIGH, -90)
prop("case GoPro 3", { HERO, STOCK }, "stand", 4.20, 7.50, CASE_LOW, -90)
-- behind the counter: between the oil cans on the shelf, and on the wall over it
prop("shelf helmet", offroad("e"), "stand", 5.43, 9.355, SHELF, 0)
prop("back wall helmet 1", hung("a"), "wall", 5.05, 9.54, 1.94, 0)
prop("back wall helmet 2", hung("c"), "wall", 5.45, 9.54, 1.94, 0)
prop("back wall helmet 3", hung("d"), "wall", 5.85, 9.54, 1.94, 0)
-- the wall by the oil stand, over its shelf
prop("side wall helmet 1", hung("e"), "wall", 4.38, 3.60, 1.94, 90)
prop("side wall helmet 2", hung("d"), "wall", 4.38, 3.97, 1.94, 90)
prop("side wall helmet 3", hung("a"), "wall", 4.38, 4.34, 1.94, 90)

local function delete(h: string)
    if ViseHelpers.entity_exists(h) then
        call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h))
    end
end

local function ask(p: Prop): boolean
    p.tries += 1
    p.model = nil
    for _, name in p.models do
        if yes("STREAMING::IS_MODEL_VALID", "u64->b", vise.mm3_64(name)) then
            p.model = name
            break
        end
    end
    if p.model == nil then
        p.tries = MOST_TRIES
        log(p.name .. ": the game knows none of its models")
        return false
    end
    local x, y, z = to_world(p.x, p.y, p.z)
    local id = ViseHelpers.create_object_tracked(vise.mm3_64(p.model), x, y, z, false)
    if id == 0 then
        return false
    end
    p.asked, p.waited = id, 0
    return true
end

local function put(p: Prop, h: string)
    local a, b = buffer.create(32), buffer.create(32)
    call("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", vise.mm3_64(p.model :: string), a, b)
    local x1, y1, z1 = buffer.readf32(a, 0), buffer.readf32(a, 4), buffer.readf32(a, 8)
    local x2, y2, z2 = buffer.readf32(b, 0), buffer.readf32(b, 4), buffer.readf32(b, 8)
    if not (x2 - x1 > 0.01 and x2 - x1 < 1 and y2 - y1 > 0.01 and y2 - y1 < 1 and z2 - z1 > 0.01 and z2 - z1 < 1) then
        x1, y1, z1, x2, y2, z2 = -0.1, -0.1, 0, 0.1, 0.1, 0.3
        log(p.name .. ": no size for " .. (p.model :: string))
    end
    local turn = math.rad(if p.model == STOCK then p.turn + 90 else p.turn)
    -- the point of the model that goes on the spot
    local mx, my = (x1 + x2) / 2, if p.how == "wall" then y2 else (y1 + y2) / 2
    local mz = if p.how == "wall" then (z1 + z2) / 2 else z1
    local c, s = math.cos(turn), math.sin(turn)
    local x, y, z = to_world(p.x - c * mx + s * my, p.y - s * mx - c * my, p.z - mz)
    call("ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", h, false, false, false)
    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, true)
    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, x, y, z, false, false, false, 0)
    call("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", h, 0, 0, TURN + turn, 2, false)
    p.h = h
    log(string.format("%s: %s, %.0f x %.0f x %.0f cm", p.name, p.model :: string, (x2 - x1) * 100, (y2 - y1) * 100, (z2 - z1) * 100))
end

local function take_away()
    for _, p in PROPS do
        if p.h ~= nil then
            delete(p.h)
        end
        p.h, p.tries = nil, 0
    end
end

-- Two at a time, so walking up to the shop doesn't ask the game for all of it at once.
local function decorate(dt: number, near: boolean, second: boolean)
    local waiting = 0
    for _, p in PROPS do
        if p.asked ~= nil then
            p.waited += dt
            local state, h = ViseHelpers.create_result(p.asked)
            if state == 1 and p.waited < 20 then
                waiting += 1
                continue
            end
            ViseHelpers.create_release(p.asked)
            p.asked = nil
            if h == nil then
                log(string.format("%s: not made (state %d after %.0f s)", p.name, state, p.waited))
            elseif near then
                put(p, h)
            else
                delete(h)
            end
        end
    end
    if not near then
        return
    end
    for _, p in PROPS do
        if second and p.h ~= nil and not ViseHelpers.entity_exists(p.h) then
            p.h = nil -- a save was loaded
        end
        if second and waiting < 2 and p.h == nil and p.asked == nil and p.tries < MOST_TRIES and ask(p) then
            waiting += 1
        end
    end
end

------------------------------------------------------------------------------
-- THE MAN AT THE COUNTER. He is the game's own; the counter works without him too.
------------------------------------------------------------------------------
local clerk: string? = nil
local scared = false -- dead, running or fighting: closed
local clerk_y = TILL[2]
local GREET, THANKS, BYE = 0x9C023ECA, 0x697B520F, 0x9AE2B3FC

local told_clerk = ""
local function look_clerk(p: string)
    local x, y, z = to_world(2.9, 7.8, 1)
    local h = World.get_nearest_ped({ x, y, z }, 2.8, p)
    local a, b = nil :: number?, 0
    if h ~= nil then
        a, b = own_place(h)
        if a == nil or a > 3.75 or a < 1.9 or b < 5 or b > 9.7 then
            h = nil
        end
    end
    clerk = h
    scared = h ~= nil and (yes("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true) or yes("PED::IS_PED_FLEEING", "h->b", h))
    clerk_y = if h ~= nil then math.clamp(b, 6.3, 9) else TILL[2]
    local text = if h == nil then "nobody behind the counter" elseif scared then "the clerk is dead or running" else "the clerk is there"
    if text ~= told_clerk then
        told_clerk = text
        log(text .. (if h ~= nil then string.format(", at %.2f, %.2f", a :: number, b) else ""))
    end
end

-- Says something the way the game's scripts ask for it. He stays quiet when his voice has no such line.
local spoke: { [number]: boolean } = {}
local function speak(line: number)
    local h = clerk
    if h == nil or scared or not ViseHelpers.entity_exists(h) then
        return
    end
    local b = buffer.create(0x60)
    buffer.writeu32(b, 0x10, line)
    buffer.writeu32(b, 0x18, 0xFFFFFFFF)
    buffer.writeu32(b, 0x1C, 0xA7D938A5)
    buffer.writeu32(b, 0x24, 4)
    buffer.writeu32(b, 0x28, 2)
    buffer.writeu32(b, 0x40, 2)
    buffer.writeu32(b, 0x44, 0x00010101)
    local ok, said = call("AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE", "h,buf->b", h, b)
    if not spoke[line] then
        spoke[line] = true
        log(string.format("the clerk was asked to say %08X: %s", line, if ok then tostring(said) else "failed"))
    end
end

------------------------------------------------------------------------------
-- HELMETS: the game's own, the same ones as in the wardrobe
------------------------------------------------------------------------------
local function ask_mod(name: string, ...: any): any
    local ok, v = pcall(vise.exports.call, name, ...)
    if not ok and not warned[name] then
        warned[name] = true
        log(name .. " failed: " .. tostring(v))
    end
    return if ok then v else nil
end
local function has_mod(name: string): boolean
    local ok, v = pcall(vise.exports.has, name)
    return ok and v == true
end
type Helmet = { item: number, kind: string, name: string }
local KINDS = { "Sport", "Off-Road", "Open Face", "Half", "Final Chapter", "Skate", "Bicycle" }
local function helmets(list: { { any } }): { Helmet }
    local out: { Helmet } = {}
    for _, h in list do
        if FINAL or h[2] ~= "Final Chapter" then
            table.insert(out, { item = h[1], kind = h[2], name = h[3] })
        end
    end
    return out
end
local LIST: { [string]: { Helmet } } = {
    J = helmets({
        { 0x79485834, "Sport", "Matte Black" }, { 0x5C471E32, "Sport", "Space Gray" }, { 0x0FBC8536, "Sport", "White" },
        { 0xDC20DCA0, "Off-Road", "Black 1" }, { 0xF6537F60, "Off-Road", "Black 2" },
        { 0xEA67792D, "Off-Road", "Iridescent Green & Gold" }, { 0x85D33006, "Off-Road", "Pearlescent White" },
        { 0x0A8E76B0, "Open Face", "Brown & Gold Striped" }, { 0xF76CD06D, "Open Face", "Iridescent Orange" },
        { 0xEF2BBFEB, "Open Face", "White & Red" },
        { 0x5E89C115, "Half", "Black & White Striped" }, { 0x28C5D58E, "Half", "Matte Black" }, { 0x0F59A2B6, "Half", "Matte Green" },
        { 0x247B4D11, "Final Chapter", "Black Fiberglass" },
        { 0xBDBCCAD3, "Skate", "Black" }, { 0x5F6C8E40, "Skate", "Gray Digital Camo" }, { 0x4DAEEAC5, "Skate", "Matte Brown" },
        { 0x17AF82E7, "Bicycle", "Gray & Lime Green" }, { 0x62BD9906, "Bicycle", "Iridescent Blue" }, { 0x950B7DA1, "Bicycle", "White & Black" },
    }),
    L = helmets({
        { 0x431EBB22, "Sport", "Matte Black" }, { 0x9E66F1B5, "Sport", "Space Gray" }, { 0x70B706D9, "Sport", "Dark Gray" },
        { 0x91305748, "Sport", "White" },
        { 0x588C7D01, "Off-Road", "Fluoro Green & Black" }, { 0x46F4D9D2, "Off-Road", "Iridescent Green & Gold" },
        { 0xE24D9085, "Off-Road", "White & Black" },
        { 0xEEB60A7A, "Open Face", "Brown & Gold Striped" }, { 0x1D08671E, "Open Face", "Iridescent Orange" },
        { 0x80BC2E88, "Open Face", "White & Red" },
        { 0xCA016058, "Half", "Black & White Striped" }, { 0xA1730F3C, "Half", "Matte Black" }, { 0xBCD8C607, "Half", "Matte Green" },
        { 0xC3A45326, "Final Chapter", "Black Fiberglass" },
        { 0xA2CEE74C, "Skate", "Black" }, { 0xCC2F3A0C, "Skate", "Leopard Print" }, { 0x855DAC36, "Skate", "Gloss White" },
        { 0x14CFC80D, "Bicycle", "Gray & Lime Green" }, { 0x385F0F2B, "Bicycle", "Iridescent Blue" }, { 0x0B8EB58B, "Bicycle", "White & Black" },
    }),
}
local function title(h: Helmet?): string
    return if h == nil then "no helmet" else h.kind .. ", " .. h.name
end

-- ViceCityHelmets, which puts them on. worn and going are items, 0 for none; going is nil when nothing is being put on.
local with_helmets = false
local worn, going = 0, nil :: number?
local before = 0 -- what leaving brings back
local function helmet_of(item: number): Helmet?
    for _, h in if who ~= nil then LIST[who] else {} do
        if h.item == item then
            return h
        end
    end
    return nil
end
local function look_helmets()
    with_helmets = has_mod("helmets.state") and has_mod("helmets.try") and has_mod("helmets.take") and has_mod("helmets.owns")
    local st = if with_helmets then ask_mod("helmets.state") else nil
    if type(st) == "table" and type(st.on) == "number" then
        worn, going = st.on, st.going
    else
        with_helmets, worn, going = false, 0, nil
    end
end
local function wear(item: number)
    if with_helmets and (going or worn) ~= item then
        ask_mod("helmets.try", item)
        look_helmets()
    end
end

------------------------------------------------------------------------------
-- THE GOPRO, in its own mod
------------------------------------------------------------------------------
local PLACES = { { id = "top", name = "Top" }, { id = "left", name = "Left side" }, { id = "right", name = "Right side" } }
local gopro_at: string? = nil -- the mount it has now, "off", or nil without the mod
-- Its menu page, for a version that can't be asked directly.
local function gopro_rows(): { [string]: any }
    local out: { [string]: any } = {}
    local tab = ask_mod("gopro.tab")
    if type(tab) == "table" and type(tab.rows) == "table" then
        for _, r in tab.rows do
            if type(r) == "table" and type(r.id) == "string" then
                out[r.id] = r.value
            end
        end
    end
    return out
end
local function on_helmet_page(f: ({ [string]: any }) -> ())
    local rows = gopro_rows()
    local flip = rows.page == "Car"
    if flip then
        ask_mod("gopro.press", "page", 1)
        rows = gopro_rows()
    end
    f(rows)
    if flip then
        ask_mod("gopro.press", "page", 1)
    end
end
local function place_in(rows: { [string]: any }): string?
    if rows.where == "Nothing" or rows.on == "Removed" then
        return "off"
    end
    for _, p in PLACES do
        if rows.where == p.name or (rows.where == nil and rows.place == p.name) then
            return p.id
        end
    end
    return nil
end
local function look_gopro()
    if has_mod("gopro.get") then
        local v = ask_mod("gopro.get")
        gopro_at = if type(v) == "string" then v else nil
    elseif has_mod("gopro.tab") and has_mod("gopro.press") then
        on_helmet_page(function(rows)
            gopro_at = place_in(rows)
        end)
    else
        gopro_at = nil
    end
end
local function wear_gopro(id: string)
    if has_mod("gopro.wear") then
        ask_mod("gopro.wear", id)
    else
        on_helmet_page(function(rows)
            local now = place_in(rows)
            if now == nil then
                return
            elseif (now == "off") ~= (id == "off") then
                ask_mod("gopro.press", "on", 1)
            end
            for _ = 1, if id == "off" then 0 else #PLACES do
                if place_in(gopro_rows()) == id then
                    break
                end
                ask_mod("gopro.press", "place", 1)
            end
        end)
    end
    look_gopro()
    log("GoPro: asked for " .. id .. ", it is " .. tostring(gopro_at))
end

------------------------------------------------------------------------------
-- THE CAMERA, on the customer's head from over the counter
------------------------------------------------------------------------------
local PANEL = 800 -- the menu's width; the screen is 1080 high
local cam = 0
local function camera_off()
    if cam ~= 0 then
        call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, true, 350, true, false, 0)
        call("CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, false)
        call("CAMERA::DESTROY_CAM", "i32,b->", cam, false)
        cam = 0
    end
end
local function camera_on(p: string)
    local x, y, z = own_place(p)
    if x == nil then
        return
    end
    call("ENTITY::SET_ENTITY_HEADING", "h,f32->", p, TURN + math.rad(90)) -- facing the counter
    local at = math.clamp(x - 1.15, 3.72, x - 0.8)
    local high = 0.9 -- metres of the picture's height, at the head
    local side = high * PANEL / 2 / 1080 -- so the head is in the middle of what the menu leaves free
    local wx, wy, wz = to_world(at, y + side, z + 0.62)
    local ok, c = call("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", vise.joaat("DEFAULT_SCRIPTED_CAMERA"),
        wx, wy, wz, 0, 0, TURN - math.rad(90), 2 * math.deg(math.atan(high / 2 / (x - at))), true, 2)
    if not ok or type(c) ~= "number" or c == 0 then
        log("no camera: the menu opens without it")
        return
    end
    cam = c
    call("CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, true)
    call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, true, 350, true, false, 0)
end

------------------------------------------------------------------------------
-- THE MENU
------------------------------------------------------------------------------
type Row = { label: string, check: boolean, price: string?, more: boolean, kind: string?, helmet: Helmet?, place: string? }
local open, blocking = false, false
local since_open = 0.0
local tabs = { "HELMETS", "GOPROS" }
local tab, inside, row = 1, nil :: string?, 1
local came_from = 1 -- the row of the list before
local rows: { Row } = {}
local point_t: number? = nil -- until the helmet pointed at is put on

local function build()
    rows = {}
    if tab == 1 and not with_helmets then
        table.insert(rows, { label = "Helmets", check = false, price = "Not installed", more = false })
    elseif tab == 1 and who ~= nil then
        local mine = helmet_of(before)
        for _, kind in KINDS do
            if inside == nil and (FINAL or kind ~= "Final Chapter") then
                table.insert(rows, { label = kind, check = mine ~= nil and mine.kind == kind, more = true, kind = kind })
            end
        end
        for _, h in LIST[who] do
            if h.kind == inside then
                table.insert(rows, { label = h.name, check = h == mine, price = if ask_mod("helmets.owns", h.item) == true then "Owned" else "Free",
                    more = false, helmet = h })
            end
        end
    elseif tab == 2 then
        if inside == nil then
            table.insert(rows, { label = "HERO", check = gopro_at ~= nil and gopro_at ~= "off", price = if gopro_at == nil then "Not installed" else "Free",
                more = gopro_at ~= nil, kind = "HERO" })
        else
            for _, p in PLACES do
                table.insert(rows, { label = p.name, check = gopro_at == p.id, price = "Free", more = false, place = p.id })
            end
        end
    end
    row = math.clamp(row, 1, math.max(#rows, 1))
end

local function point()
    point_t = if rows[row] ~= nil and rows[row].helmet ~= nil then 0.35 else nil
end
-- Back to what is really the customer's.
local function untry()
    point_t = nil
    wear(before)
end

local function close(why: string)
    if not open then
        return
    end
    open = false
    untry()
    camera_off()
    log("closed: " .. why)
end

local function show()
    local p = ped
    if p == nil or who == nil or open then
        return
    end
    look_helmets()
    before = going or worn
    look_gopro()
    open, blocking, since_open = true, true, 0
    tab, inside, row = 1, nil, 1
    build()
    for i, r in rows do
        row = if r.check then i else row
    end
    Input.settle()
    camera_on(p)
    log("opened with " .. title(helmet_of(before)) .. ", GoPro " .. tostring(gopro_at))
    speak(GREET)
end

local function press()
    if Input.pressed("back") then
        if inside ~= nil then
            untry()
            inside, row = nil, came_from
            build()
        else
            close("left")
            speak(BYE)
        end
        return
    end
    local way = (if Input.pressed("tab_right") then 1 else 0) - (if Input.pressed("tab_left") then 1 else 0)
    if way ~= 0 then
        local to = math.clamp(tab + way, 1, #tabs)
        if to ~= tab then
            untry()
            tab, inside, row = to, nil, 1
            build()
        end
        return
    end
    way = (if Input.pressed("down") then 1 else 0) - (if Input.pressed("up") then 1 else 0)
    if way ~= 0 and #rows > 1 then
        row = (row - 1 + way) % #rows + 1
        point()
    end
    local r = rows[row]
    if r == nil or not Input.pressed("accept") then
        return
    elseif r.more then
        came_from, inside, row = row, r.kind, 1
        build()
        for i, o in rows do
            row = if o.check then i else row
        end
        point()
    elseif r.helmet ~= nil then
        local new = r.price ~= "Owned"
        if new or before ~= r.helmet.item then
            point_t = nil
            if ask_mod("helmets.take", r.helmet.item) == true then
                before = r.helmet.item
                log((if new then "taken: " else "swapped to: ") .. title(r.helmet))
                if new then
                    speak(THANKS)
                end
            else
                log(title(r.helmet) .. " could not be taken")
            end
            look_helmets()
            build()
        end
    elseif r.place ~= nil then
        local take = gopro_at ~= r.place
        wear_gopro(if take then r.place :: string else "off")
        if take then
            speak(THANKS)
        end
        build()
    end
end

-- Measured on a photo of the wardrobe, and VISE's notes of the game's pages.
local WHITE, INK = { 246, 246, 250, 1 }, { 62, 62, 72, 1 }
local X, WIDE, PITCH, FIRST = 34, 500, 68, 196
local TITLE, TAB, TEXT = 26, 19, 18 -- how tall the capitals are
local function check_mark(x: number, y: number, size: number)
    Draw.shape("circle", x, y, size, size, INK)
    Draw.shape("circle", x + 2, y + 2, size - 4, size - 4, WHITE)
    Draw.shape("check", x + size * 0.2, y + size * 0.2, size * 0.6, size * 0.6, INK)
end
local function draw()
    Draw.set_alpha(math.clamp(since_open / 0.2, 0, 1))
    -- the panel: purple on the left, lighter below, thinner to the right
    Draw.rect(0, 0, PANEL, 1080, { 150, 142, 178, 0.42 })
    Draw.shape("fade_right", 0, 0, PANEL, 1080, { 80, 74, 146, 0.95 })
    Draw.shape("fade_right", 0, 0, PANEL, 1080, { 80, 74, 146, 0.8 })
    local face = "condensed"
    Draw.text("TWO WHEEL FURY", X, 34, { size = Draw.cap_size(TITLE, face), face = face, color = WHITE, capline = true, tracking = 0.4 })
    -- the tabs
    local device = Input.device()
    local x = X
    local size = Draw.cap_size(TAB, face)
    if device == "pad" then
        Draw.icon("btn_lb", x, 88, 31, 18, WHITE)
    else
        Draw.text("Q", x + 8, 88, { size = size, face = face, color = WHITE, capline = true })
    end
    x += 48
    for i, name in tabs do
        local w = Draw.measure("RMB", size, face, 0.5) + 32
        local ink = if i == tab then INK else WHITE
        if i == tab then
            Draw.rect(x, 79, w, 36, WHITE)
        else
            Draw.rect(x, 79, w, 36, { 255, 255, 255, 0.14 })
            Draw.frame(x, 79, w, 36, 1, { 255, 255, 255, 0.35 })
        end
        Draw.text(name, x + 16, 88, { size = size, face = face, color = ink, capline = true, tracking = 0.5 })
        x += w + 5
    end
    if device == "pad" then
        Draw.icon("btn_rb", x + 12, 88, 31, 18, WHITE)
    else
        Draw.text("E", x + 12, 88, { size = size, face = face, color = WHITE, capline = true })
    end
    if inside ~= nil then
        Draw.text(string.upper(inside), X + 17, 152, { size = Draw.cap_size(20, face), face = face, color = WHITE, capline = true, tracking = 0.8 })
    end
    -- the rows
    size = Draw.cap_size(TEXT)
    for i, r in rows do
        local y = FIRST + (i - 1) * PITCH
        local ink = if i == row then INK else WHITE
        if i == row then
            Draw.rect(X, y, WIDE, PITCH - 1, { 250, 250, 252, 0.97 })
        elseif i ~= row - 1 then
            Draw.rect(X, y + PITCH - 1, WIDE * 0.55, 1, { 255, 255, 255, 0.55 })
            Draw.rect(X + WIDE * 0.55, y + PITCH - 1, WIDE * 0.3, 1, { 255, 255, 255, 0.28 })
        end
        Draw.text(r.label, X + 17, y + (PITCH - TEXT) / 2, { size = size, color = ink, capline = true, max_width = WIDE - 130 })
        if r.check then
            check_mark(X + WIDE - 52, y + 17, 34)
        elseif r.price ~= nil then
            Draw.text(r.price, X + WIDE - 18, y + (PITCH - TEXT) / 2, { size = size, color = ink, capline = true, align = "right" })
        end
    end
    -- what the buttons do
    local r = rows[row]
    local what = if r == nil then nil elseif r.more then "Select" elseif r.helmet ~= nil and r.price == "Owned" then (if r.check then nil else "Wear")
        elseif r.place ~= nil and r.check then "Remove" elseif r.price == "Not installed" then nil else "Take"
    x = X
    for _, hint in { { "accept", what }, { "back", if inside ~= nil then "Back" else "Leave" } } :: { { any } } do
        if hint[2] ~= nil then
            if device == "pad" then
                Draw.icon(if hint[1] == "accept" then "btn_a" else "btn_b", x, 1008, 28, 28, WHITE)
                x += 38
            else
                x += Draw.text(Input.name(hint[1]), x, 1013, { size = size, face = "heavy", color = WHITE, capline = true }) + 10
            end
            x += Draw.text(hint[2], x, 1013, { size = size, color = WHITE, capline = true }) + 34
        end
    end
    local note = if tab == 2 and gopro_at ~= nil and before == 0 then "The GoPro shows once you wear a helmet." else nil
    if note ~= nil then
        Draw.text(note, X, 962, { size = Draw.cap_size(15), color = WHITE, capline = true })
    end
    Draw.set_alpha(1)
end

local function is_open(): boolean
    return open
end
local function no_blur(): boolean
    return true
end
Game.install({ busy = is_open, hooks = { blur = no_blur } })

local slow, screen_t = 0.0, 0.0
local function look_screen(dt: number)
    Game.next_tick()
    screen_t -= dt
    if screen_t <= 0 then
        screen_t = 2
        local w, h = Game.screen()
        if w ~= nil and h ~= nil then
            Draw.set_screen(w, h)
        end
    end
end
local function menu(dt: number)
    if not open and not blocking then
        return
    end
    look_screen(dt)
    Input.poll(dt)
    Input.block_game()
    if not open then -- until the button that closed it is let go, so the game doesn't get it
        blocking = next(Input.state.held) ~= nil
        return
    end
    since_open += dt
    if since_open > 0.2 then
        press()
    end
    if not open then
        return
    end
    if point_t ~= nil then
        point_t -= dt
        if (point_t :: number) <= 0 then
            point_t = nil
            local h = rows[row].helmet
            if h ~= nil then
                wear(h.item)
            end
        end
    end
    Draw.begin_frame(dt)
    draw()
    Draw.end_frame()
end

------------------------------------------------------------------------------
-- EVERY TICK
------------------------------------------------------------------------------
local shut: string? = nil -- why nothing is sold now
local riding = false
local customer = false -- on the customer's side of the counter
local told_shut = ""

local function look_shut(p: string): string?
    if yes("PED::IS_PED_DEAD_OR_DYING", "h,b->b", p, true) then
        return "dead"
    elseif yes("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") then
        return "a cutscene"
    end
    local ok, stars = call("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", p)
    if ok and type(stars) == "number" and stars > 0 then
        return "wanted"
    elseif riding then
        return "in a vehicle"
    elseif scared then
        return "the clerk"
    end
    return nil
end

-- LT, then Y, as with the game's own clerks: the button is there while LT (or the right mouse button) is held.
local focus_t = 0.0 -- seconds it still counts as held
local at_counter = false -- close enough to the till
local function held(f: any, name: string): boolean
    local ok, v = pcall(f, name)
    return ok and (v == true or (type(v) == "number" and v > 0.4))
end
local function manned(): boolean
    return clerk ~= nil and not scared
end
local function ready(): boolean
    return customer and shut == nil and not open and not blocking and who ~= nil
end
local function serving(): boolean
    return ready() and at_counter and (not manned() or focus_t > 0)
end
local hinted: boolean? = nil -- what the log was told: Y is shown, or LT is asked for
local function focus(dt: number)
    local p = ped
    local x, y = nil :: number?, 0
    if p ~= nil and ready() then
        x, y = own_place(p)
    end
    at_counter = x ~= nil and math.sqrt((x - TILL[1]) ^ 2 + (y - clerk_y) ^ 2) < REACH
    if not at_counter or not manned() then
        focus_t, hinted = 0, nil
        return
    end
    local input = vise.input
    if held(input.pad_is_down, "LT") or held(input.pad_axis, "LT") or held(input.is_down, "RMB") then
        focus_t = 0.25
        if held(input.pad_just_pressed, "Y") then
            show()
            return
        end
    else
        focus_t -= dt
    end
    -- While he is focused on, the game shows its own talk menu and not our prompt. So the button is drawn here.
    local browse = focus_t > 0
    if browse ~= hinted then
        hinted = browse
        log(if browse then "shows Y" else "asks for LT")
    end
    look_screen(dt)
    Input.poll(dt)
    local wx, wy, wz = to_world(TILL[1], clerk_y, TILL[3])
    local sx, sy = Game.world_to_screen(wx, wy, wz)
    local cx = if sx ~= nil then sx * Draw.width() else Draw.width() / 2
    local cy = if sy ~= nil then sy * Draw.height() else 700
    local face = "condensed"
    local size = Draw.cap_size(17, face)
    local pad = Input.device() == "pad"
    if browse and not pad then
        return -- Y is the controller's
    end
    local what = if browse then "BROWSE" else "FOCUS"
    local wide = Draw.measure(what, size, face, 0.4)
    local key = if pad then (if browse then 28 else 44) else Draw.measure("RMB", size, face, 0.4)
    local left = cx - (key + 12 + wide) / 2
    Draw.begin_frame(dt)
    if browse then
        Draw.icon("btn_y", left, cy - 14, 28, 28, WHITE)
    elseif pad then
        Draw.icon("btn_lt", left, cy - 13, 44, 26, WHITE)
    else
        Draw.text("RMB", left, cy - 8, { size = size, face = face, color = WHITE, capline = true, tracking = 0.4, shadow = true })
    end
    Draw.text(what, left + key + 12, cy - 8, { size = size, face = face, color = WHITE, capline = true, tracking = 0.4, shadow = true })
    Draw.end_frame()
end

local prompt: any = nil
local since, near = 1.0, false
vise.on_tick(function(dt: number)
    if dt <= 0 or not vise.native.available() then
        return
    end
    since += dt
    local second = since >= 1
    if second then
        since = 0
        local p = ViseHelpers.player_ped()
        local ok, c = call("PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->i32", 0)
        local u = if ok then unsigned(c) else 0
        local w = if u == 0x072B3FF4 then "J" elseif u == 0xD058819F then "L" else nil
        if p ~= ped or w ~= who then
            worn, going, before = 0, nil, 0 -- somebody else now: nothing to bring back
            with_helmets = false
            close("another character")
            ped, who = p, w
        end
        if p ~= nil then
            local x, y, z = own_place(p)
            if x ~= nil then
                local away = math.sqrt((x - 4) ^ 2 + (y - 7) ^ 2 + z ^ 2)
                local now = away < (if near then FAR else NEAR)
                if now ~= near then
                    near = now
                    log(if near then "close by" else "left")
                end
                customer = x > 4.3 and x < 7 and y > 4.6 and y < 9.6 and z > 0 and z < 2.5
                if near then
                    riding = yes("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false)
                end
                if near and away < 12 then
                    look_clerk(p)
                    shut = look_shut(p)
                    if (shut or "") ~= told_shut then
                        told_shut = shut or ""
                        log(if shut ~= nil then "closed for now: " .. shut else "open")
                    end
                    if open and (shut ~= nil or not customer) then
                        close(shut or "walked off")
                    end
                end
            end
        elseif open then
            close("nobody to serve")
        end
        if not near then
            take_away()
            if prompt ~= nil then
                Hub.unregister(PROMPT)
                prompt = nil
            end
        elseif prompt == nil then
            local x, y, z = to_world(TILL[1], clerk_y, TILL[3])
            prompt = Hub.register({ id = PROMPT, text = "BROWSE", pos = { x, y, z }, range = FROM_CLERK, when = serving, on_press = show })
        elseif not open then
            local h = clerk
            if h ~= nil and manned() then
                prompt:set_entity(h, 0, 0, 0.35) -- on him, as the game does: only while he is focused on
            else
                prompt:set_pos(to_world(TILL[1], clerk_y, TILL[3]))
            end
        end
    end
    decorate(dt, near, second)
    if near then
        focus(dt)
    end
    if prompt ~= nil then
        Hub.tick(dt)
    end
    slow += dt
    if slow >= 0.25 then
        if open then
            look_helmets()
        end
        slow = 0
    end
    menu(dt)
end)

vise.on_unload(function(reason: string)
    if reason ~= "shutdown" and vise.native.available() then
        pcall(camera_off)
        pcall(Hub.unregister, PROMPT)
        for _, p in PROPS do
            if p.asked ~= nil then
                local _, h = ViseHelpers.create_result(p.asked)
                ViseHelpers.create_release(p.asked)
                p.h = p.h or h
            end
        end
        pcall(take_away)
    end
end)
vise.exports.provide("twfshop.here", function(): boolean -- ViceCityHelmets then only lists what was taken here
    return true
end)
log("1.0.1 ready")

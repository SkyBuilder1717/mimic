mimic = {}

local S = minetest.get_translator(core.get_current_modname())
local gravity = tonumber(core.settings:get("movement_gravity")) or 9.81

local function play(self, name)
    if self._anim == name then return end

    local p = self.object:get_pos()
    if name == "start" then
        core.sound_play("default_chest_open", {gain = 0.3, pos = p, max_hear_distance = 10}, true)
    elseif name == "revert" then
        core.sound_play("default_chest_close", {gain = 0.3, pos = p, max_hear_distance = 10}, true)
    end

    self._anim = name
    local obj = self.object
    obj:stop_animation()
    obj:play_animation(name, {
        loop = name == "idle" or name == "stand" or name == "walk" or name == "run" or name == "attack",
        speed = 1.0,
        blend = 1.2
    })
end

local function active_anim(self)
    local state = self.state
    if state == "attack" then
        local target = self.attack
        if target and target:is_valid() then
            local d = vector.distance(self.object:get_pos(), target:get_pos())
            if d <= (self.reach or 2) + 0.5 then
                return "attack"
            end
        end
        return "run"
    elseif state == "walk" or state == "run" then
        return state
    end
    return "stand"
end

local function nearest_player(pos, radius)
    local best, best_dist
    for _, player in ipairs(core.get_connected_players()) do
        if player:get_hp() > 0 then
            local d = vector.distance(pos, player:get_pos())
            if d <= radius and (not best_dist or d < best_dist) then
                best, best_dist = player, d
            end
        end
    end
    return best, best_dist
end

local function set_state(self, state)
    self.mimic_state = state
    self.mimic_timer = 0
    self._snapped = false
    if state == "idle" or state == "start" or state == "revert" then
        self._anim = nil
        play(self, state)
    end
end

local function freeze(self)
    local v = self.object:get_velocity()
    self.object:set_velocity({x = 0, y = v.y, z = 0})
    self.object:set_acceleration({x = 0, y = -gravity, z = 0})
end

local HALF_PI = math.pi / 2

local function snap_to_grid(self)
    local obj = self.object
    local pos = obj:get_pos()
    local v = obj:get_velocity()
    if not v then return false end

    if math.abs(v.y) > 0.1 then return false end

    obj:set_pos({
        x = math.floor(pos.x + 0.5),
        y = math.floor(pos.y) + 0.5,
        z = math.floor(pos.z + 0.5)
    })
    obj:set_velocity({x = 0, y = 0, z = 0})

    local yaw = obj:get_yaw() or 0
    obj:set_yaw(math.floor(yaw / HALF_PI + 0.5) * HALF_PI)
    return true
end

mimic.register_mimic = function(name, def)
    mobs:register_mob(name, {
        type = "monster",
        attack_type = "dogfight",
        attack_players = true,
        passive = false,
        hp_min = def.health or 20,
        hp_max = def.health or 20,
        armor = def.armor or 100,
        damage = def.damage or 4,
        reach = def.reach or 2,
        view_range = def.view_range or 16,
        walk_velocity = def.walk_velocity or 1.5,
        run_velocity = def.run_velocity or 5.5,
        jump = true,
        jump_height = 4,
        stepheight = 1.1,
        fall_speed = -gravity,
        walk_chance = 30,
        makes_footstep_sound = true,
        sounds = {},
        collisionbox = {-0.5, 0, -0.5, 0.5, 1, 0.5},
        selectionbox = {-0.5, 0, -0.5, 0.5, 1, 0.5},
        sounds = {
            jump = {name = "default_wood_footstep", gain = 0.15},
            damage = {name = "default_dig_choppy", gain = 0.4},
            death = {name = "default_wood_footstep", gain = 1.0}
        },
        visual = "mesh",
        visual_size = {x = 10, y = 10, z = 10},
        mesh = "mimic_" .. (string.find(name, "chest") and "chest" or "default") .. ".gltf",
        textures = {
            {
                "mimic_blank.png^[combine:64x32:16,0=" .. (def.textures and def.textures.top or "default_chest_top.png") ..
                ":0,16=" .. (def.textures and def.textures.side or "default_chest_side.png") ..
                ":16,16=" .. (def.textures and def.textures.front or "default_chest_front.png")
            }
        },
        drops = def.drops or {},
        on_spawn = function(self)
            set_state(self, "idle")
            freeze(self)
            for i = 0, 2 do
                core.after(i, function()
                    self._snapped = snap_to_grid(self)
                end)
            end
        end,
        do_custom = function(self, dtime)
            self.object:set_properties({infotext = core.registered_nodes["default:chest"].description})

            if not self.mimic_state then
                set_state(self, "idle")
            end

            self.mimic_timer = (self.mimic_timer or 0) + dtime
            local pos = self.object:get_pos()
            local state = self.mimic_state
            if state == "idle" then
                play(self, "idle")
                freeze(self)
                if not self._snapped then
                    self._snapped = snap_to_grid(self)
                end
                if nearest_player(pos, 3) then
                    set_state(self, "start")
                end
                return false
            elseif state == "start" then
                play(self, "start")
                freeze(self)
                if self.mimic_timer >= 1.125 then
                    set_state(self, "active")
                end
                return false
            elseif state == "active" then
                if nearest_player(pos, 3) then
                    self.mimic_timer = 0
                elseif self.mimic_timer >= 15 then
                    set_state(self, "revert")
                    return false
                end
                play(self, active_anim(self))
                self.object:set_acceleration({x = 0, y = -gravity, z = 0})
                return true
            elseif state == "revert" then
                play(self, "revert")
                freeze(self)
                if nearest_player(pos, 3) then
                    set_state(self, "start")
                elseif self.mimic_timer >= 0.4167 then
                    set_state(self, "idle")
                end
                return false
            end
        end,
        do_punch = function(self, hitter, tflp, tcaps, dir)
            if self.mimic_state == "idle" or self.mimic_state == "revert" then
                set_state(self, "start")
            end
        end,
        on_rightclick = function(self, clicker)
            if self.mimic_state == "idle" or self.mimic_state == "revert" then
                set_state(self, "start")
            end
        end
    })
end

core.register_on_mods_loaded(function()
    mimic.register_mimic("mimic:chest", {
        textures = { -- pipeworks changes the chest textures, so we need to get the original ones from the registered node
            top = "(" .. core.registered_nodes["default:chest"].tiles[1] .. ")",
            side = "(" .. core.registered_nodes["default:chest"].tiles[4] .. ")",
            front = "(" .. core.registered_nodes["default:chest"].tiles[6] .. ")"
        },
        drops = {
            {name = "default:wood", chance = 1, min = 2, max = 4},
            {name = "default:gold_ingot", chance = 4, min = 1, max = 4},
            {name = "default:diamond", chance = 6, min = 1, max = 2}
        }
    })

    mobs:register_egg("mimic:chest", S("Mimic"), "mimic_chest_spawn.png", 0)

    mobs:spawn({
        name = "mimic:chest",
        nodes = {"default:cobble", "default:mossycobble", "default:stonebrick", "default:desert_stonebrick"},
        neighbors = {"air"},
        max_light = 7,
        chance = 500,
        active_object_count = 1,
        max_height = -20,
    })
end)
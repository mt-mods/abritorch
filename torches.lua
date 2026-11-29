local S = core.get_translator(core.get_current_modname())

abritorch.colour_list = {
	{ "black", S("Darkened"), "6F6F6F" },
	{ "blue", S("Blue"), "0000FF" },
	{ "cyan", S("Cyan"), "00FFFF" },
	{ "green", S("Green"), "00FF00" },
	{ "magenta", S("Magenta"), "FF00FF" },
	{ "orange", S("Orange"), "FF6103" },
	{ "purple", S("Purple"), "800080" },
	{ "red", S("Red"), "FF0000" },
	{ "yellow", S("Yellow"), "FFFF00" },
	{ "white", S("Frosted"), "FFFFFF" },
}

local colour_to_index = {}
for k, v in ipairs(abritorch.colour_list) do
	colour_to_index[v[1]] = k - 1
end

local enable_ceiling = true

local node_palette = "[combine:32x1"
local item_palette = "[combine:256x1"
for k, v in ipairs(abritorch.colour_list) do
	local colorize = "\\^[noalpha\\^[colorize\\:#" .. v[3] .. "\\:255"
	node_palette = node_palette .. ":" .. (k - 1) .. ",0=[combine\\:1x1" .. colorize
	item_palette = item_palette .. ":" .. ((k - 1) * 8) .. ",0=[combine\\:8x1" .. colorize
end

local torch_image = "abritorch_torch_on_floor.png"
local torch_overlay = "abritorch_torch_on_floor_overlay.png"
local torch_animation = { type = "vertical_frames", aspect_w = 16, aspect_h = 16, length = 3.3 }

function abritorch.get_torch_stack(colour, count)
	local index = colour_to_index[colour] or 0
	local stack = ItemStack(core.itemstring_with_palette("abritorch:torch_hardware", index * 8))
	stack:set_count(count or 1)
	stack:get_meta():set_string("description", S("@1 Torch", abritorch.colour_list[index + 1][2]))
	return stack
end

local function set_description(stack, param2)
	local colorinfo = abritorch.colour_list[math.floor(param2 / 8) + 1]
	if colorinfo then
		stack:get_meta():set_string("description", S("@1 Torch", colorinfo[2]))
	end
end

core.register_craftitem("abritorch:torch_hardware", {
	description = S("Hardware Torch"),
	inventory_image = torch_image,
	inventory_overlay = torch_overlay,
	wield_image = torch_image,
	wield_overlay = torch_overlay,
	wield_scale = { x = 1, y = 1, z = 1 + 1 / 16 },
	palette = item_palette,
	light_source = 13,
	groups = { torch = 1 },
	liquids_pointable = false,
	on_place = function(itemstack, placer, pointed_thing)
		local above = pointed_thing.above
		local under = pointed_thing.under
		local wdir = core.dir_to_wallmounted({ x = under.x - above.x, y = under.y - above.y, z = under.z - above.z })
		if wdir < 1 and not enable_ceiling then
			return itemstack
		end
		local fakestack = itemstack
		local retval
		if wdir <= 1 then
			retval = fakestack:set_name("abritorch:floor_hardware")
		else
			retval = fakestack:set_name("abritorch:wall_hardware")
		end
		if not retval then
			return itemstack
		end
		itemstack = core.item_place(fakestack, placer, pointed_thing)
		itemstack:set_name("abritorch:torch_hardware")

		core.sound_play("default_place_node", { gain = 0.5, pos = pointed_thing.above }, true)

		return itemstack
	end,
})

local function register_torch_node(name, mesh, selection_box)
	core.register_node(name, {
		description = S("Hardware Torch"),
		inventory_image = torch_image,
		inventory_overlay = torch_overlay,
		wield_image = torch_image,
		wield_overlay = torch_overlay,
		wield_scale = { x = 1, y = 1, z = 1 + 1 / 16 },
		drawtype = "mesh",
		mesh = mesh,
		use_texture_alpha = "clip",
		tiles = {
			{ name = "abritorch_torch_on_floor_animated.png", animation = torch_animation },
		},
		overlay_tiles = {
			{ name = "abritorch_torch_on_floor_animated_overlay.png", animation = torch_animation, color = "white" },
		},
		paramtype = "light",
		paramtype2 = "colorwallmounted",
		palette = node_palette,
		sunlight_propagates = true,
		walkable = false,
		light_source = 13,
		groups = {
			choppy = 2,
			dig_immediate = 3,
			flammable = 1,
			not_in_creative_inventory = 1,
			attached_node = 1,
			torch = 1,
			abritorch = 1,
		},
		is_ground_content = false,
		drop = {
			items = {
				{ items = { "abritorch:torch_hardware" }, inherit_color = true },
			},
		},
		preserve_metadata = function(_pos, oldnode, _oldmeta, drops)
			for _, stack in ipairs(drops) do
				if stack:get_name() == "abritorch:torch_hardware" then
					set_description(stack, oldnode.param2)
				end
			end
		end,
		selection_box = selection_box,
		sounds = default.node_sound_wood_defaults(),
	})
end

register_torch_node("abritorch:floor_hardware", "torch_floor.obj", {
	type = "wallmounted",
	wall_top = { -1 / 16, -2 / 16, -1 / 16, 1 / 16, 0.5, 1 / 16 },
	wall_bottom = { -1 / 16, -0.5, -1 / 16, 1 / 16, 2 / 16, 1 / 16 },
})

register_torch_node("abritorch:wall_hardware", "torch_wall.obj", {
	type = "wallmounted",
	wall_top = { -0.1, -0.1, -0.1, 0.1, 0.5, 0.1 },
	wall_bottom = { -0.1, -0.5, -0.1, 0.1, 0.1, 0.1 },
	wall_side = { -0.5, -0.3, -0.1, -0.2, 0.3, 0.1 },
})

local oldnodes = {}
for _, v in ipairs(abritorch.colour_list) do
	local colour = v[1]
	local oldname = "abritorch:torch_" .. colour
	local hex = v[3]

	table.insert(oldnodes, "abritorch:floor_" .. colour)
	table.insert(oldnodes, "abritorch:wall_" .. colour)
	table.insert(oldnodes, oldname)

	local image = torch_image .. "^[multiply:#" .. hex .. "^" .. torch_overlay
	core.register_craftitem(oldname, {
		description = S("@1 Torch", v[2]),
		inventory_image = image,
		wield_image = image,
		wield_scale = { x = 1, y = 1, z = 1 + 1 / 16 },
		light_source = 13,
		groups = { torch = 1, not_in_creative_inventory = 1 },
		liquids_pointable = false,
		on_place = function(itemstack, placer, pointed_thing)
			local newstack = abritorch.get_torch_stack(colour, itemstack:get_count())
			return core.registered_items["abritorch:torch_hardware"].on_place(newstack, placer, pointed_thing)
		end,
	})
end

core.register_lbm({
	label = "abritorch: convert old torches",
	name = "abritorch:torch_convert",
	nodenames = oldnodes,
	run_at_every_load = false,
	action = function(pos, node)
		local parts = node.name:split(":")[2]:split("_")
		local index = colour_to_index[parts[2]]
		if not index then
			return
		end
		local wdir = node.param2 % 8
		local name
		if parts[1] == "floor" or (parts[1] == "torch" and wdir <= 1) then
			name = "abritorch:floor_hardware"
		else
			name = "abritorch:wall_hardware"
		end
		if wdir < 1 and not enable_ceiling then
			core.remove_node(pos)
			return
		end
		core.swap_node(pos, { name = name, param2 = index * 8 + wdir })
	end,
})

if core.features.particlespawner_tweenable then
	core.register_abm({
		nodenames = { "group:abritorch" },
		interval = 1,
		chance = 1,
		catch_up = false,
		action = function(pos, node)
			local colorinfo = abritorch.colour_list[math.floor(node.param2 / 8) + 1]
			local color = colorinfo and ("#" .. colorinfo[3]) or "white"
			core.add_particlespawner({
				pos = {
					min = vector.add(pos, vector.new(-0.1, 0.45, -0.1)),
					max = vector.add(pos, vector.new(0.1, 0.5, 0.1)),
				},
				vel = { min = vector.new(0, 0, 0), max = vector.new(0, 0.15, 0) },
				acc = { min = vector.new(0, 0.1, 0), max = vector.new(0, 0.3, 0) },
				time = 1,
				amount = 2,
				exptime = 1,
				collisiondetection = true,
				collision_removal = true,
				glow = 14,
				texpool = {
					{ name = "abritorch_spark.png", alpha_tween = { 1, 0 }, scale = 0.3 },
					{ name = "abritorch_spark.png^[multiply:" .. color, alpha_tween = { 1, 0 }, scale = 0.5 },
				},
			})
		end,
	})
end

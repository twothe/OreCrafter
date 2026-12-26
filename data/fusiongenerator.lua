local name = "orecrafter-fusiongenerator"

local canCraft = settings.startup["orecrafter_fusiongenerator_craftable"].value
local powerAmount = settings.startup["orecrafter_fusiongenerator_power"].value

local tint = { a=1, r=0.8, g=0.5, b=0.8 }
local icons = { { icon = "__base__/graphics/icons/accumulator.png", tint = tint } }

local fusionGen = {
	collision_box = {	{-0.9, -0.9}, {0.9, 0.9} },
	corpse = "accumulator-remnants",
	damaged_trigger_effect = {
		damage_type_filters = "fire",
		entity_name = "spark-explosion",
		offset_deviation = { {-0.5, -0.5}, {0.5, 0.5} },
		offsets = { {0,	1} },
		type = "create-entity"
	},
	drawing_box_vertical_extension = 0.5,
	dying_explosion = "accumulator-explosion",
	type = "electric-energy-interface",
	energy_production = powerAmount.."kW",
	energy_usage = "0W",
	energy_source = {
		type = "electric",
		usage_priority = "primary-output",
		buffer_capacity = powerAmount.."kJ",
		input_flow_limit = "0W",
		output_flow_limit = powerAmount.."kW"
	},
	flags = {	"placeable-neutral", "player-creation" },
	icons = icons,
	icon_size = 64,
	max_health = 150,
	minable = {	mining_time = 0.5, result = name },
	name = name,
	picture = accumulator_picture(tint),
	selection_box = { {-1, -1}, {1, 1} },
	impact_category = "metal",
	water_reflection = accumulator_reflection(),
}

local fusionGenItem = {
	icons = icons,
	icon_size = 64,
	name = name,
	order = "a1aaa",
	subgroup = "orecrafter-dupe-bootstrap",
	place_result = name,
	stack_size = 50,
	type = "item"
}

-- The portable fusion reactor is exclusive to Space Age.
local reactor = mods["space-age"] and "fusion-reactor-equipment" or "fission-reactor-equipment"
local fusionGenRecipe={
	enabled = false,
	energy_required = 30,
	ingredients = {
		{ type = "item", name = "steel-plate", amount = 20 },
		{ type = "item", name = reactor, amount = 2 },
		{ type = "item", name = "accumulator", amount = 1 },
		{ type = "item", name = "copper-cable", amount = 4 },
	},
	name = name,
	results = {
		{ type = "item", name = name, amount = 1 },
	},
	type = "recipe"
}

local fusionGenTech = {
	effects = { { recipe = name, type = "unlock-recipe" } },
	icons = {{ icon = "__base__/graphics/technology/electric-energy-acumulators.png", icon_size = 256, tint = tint }},
	name = name,
	order = "g-15",
	prerequisites = {
		reactor,
		"electric-energy-accumulators"
	},
	type = "technology",
	unit = {
		count = 500,
		ingredients = {
			{	"automation-science-pack", 1 },
			{	"logistic-science-pack", 1 },
			{ "chemical-science-pack", 1 },
			{	"utility-science-pack", 1	}
		},
		time = 30
	}
}

data:extend{fusionGen, fusionGenItem}
if (canCraft) then
	data:extend{fusionGenRecipe, fusionGenTech}
end

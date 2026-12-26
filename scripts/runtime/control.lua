-- Black-box integration checks. All machines use the real electric network.
local options=(script.test_arg or ""):find("options")~=nil
local space=script.active_mods["space-age"]~=nil
local no_aquilo=script.active_mods["no-aquilo"]~=nil
local generator="orecrafter-fusiongenerator"
local boot="orecrafter_bootstrap"
local dupe="orecrafter-dupe-"

script.on_init(function()
	if not script.test_arg then
		-- Seed a legacy force with only the bootstrap unlock and no player on Vulcanus.
		local force=game.create_force("legacy")
		force.recipes[boot.."-vulcanus"].enabled=true
		force.recipes[dupe.."calcite-vulcanus"].enabled=false
		log("OC_TEST seeded unlock")
	end
	if options then
		remote.call("freeplay","set_disable_crashsite",true)
		remote.call("freeplay","set_skip_intro",true)
	end
end)

local function prepare(surface)
	surface.request_to_generate_chunks({32,32},2)
	surface.force_generate_chunk_requests()
	local count=surface.count_entities_filtered{type={"resource","tree","plant"}}
	log("OC_TEST "..surface.name.." natural sources "..count)
	if not options then
		assert(count==0,surface.name)
		assert(surface.count_entities_filtered{name={"big-rock","huge-rock"}}==0)
		if space then
			assert(surface.count_entities_filtered{name={"big-volcanic-rock","iron-stromatolite","fulgoran-ruin-vault","lithium-iceberg-big"}}==0)
		end
	end
	if options and surface.name=="nauvis" then assert(count>0) end
	local area={{10,10},{66,68}}
	for _,e in pairs(surface.find_entities_filtered{area=area})do e.destroy() end
	local tiles={}
	for x=10,65 do
		for y=10,67 do tiles[#tiles+1]={name="concrete",position={x,y}} end
	end
	surface.set_tiles(tiles,true,true,true)
end

local function machine(surface,index,kind,recipe,inventory)
	local x=16+(index%5)*10
	local y=16+math.floor(index/5)*10
	local function place(name,dx,dy)
		if inventory then assert(inventory.remove{name=name,count=1}==1,name) end
		local spec={name=name,force="player",position={x+dx,y+dy}}
		assert(surface.can_place_entity(spec),"placement "..name.." on "..surface.name)
		return assert(surface.create_entity(spec))
	end
	local gen=place(generator,-4,0)
	assert(math.abs(gen.power_production*60-(options and 2000000 or 1000000))<1)
	place("small-electric-pole",-2.5,0.5)
	local entity=place(kind,0.5,0.5)
	if surface.name=="aquilo" then
		local pipe=place("heat-pipe",0.5,kind=="oil-refinery" and 3.5 or 2.5)
		pipe.temperature=950
	end
	entity.set_recipe(recipe)
	assert(entity.get_recipe() and entity.get_recipe().name==recipe,recipe)
	return entity
end

local function start(p)
	local inv=p.get_main_inventory()
	for name,count in pairs{["burner-mining-drill"]=0,["stone-furnace"]=0,["assembling-machine-1"]=4,
		["assembling-machine-2"]=1,["small-electric-pole"]=5,[generator]=1,wood=1}do
		assert(inv.get_item_count(name)==count,name.." "..inv.get_item_count(name))
	end
	assert((p.force.technologies[generator]~=nil)==options)
	assert((p.force.recipes[generator]~=nil)==options)
	assert((p.force.recipes[dupe.."water-nauvis"]==nil)==options)
	assert((p.force.recipes[boot.."-fluid-nauvis-water"]==nil)==options)
	assert(p.force.recipes[boot].enabled and p.force.recipes[dupe.."iron-ore-nauvis"].enabled)
	prepare(p.surface)
	storage.first=machine(p.surface,0,"assembling-machine-1",boot,inv)
	log("OC_TEST starter inventory and power OK")
end

-- Use only the remaining starting inventory on the original generator's grid.
local function start_chain(p)
	local inv=p.get_main_inventory()
	local function build(name,x,y)
		assert(inv.remove{name=name,count=1}==1)
		local spec={name=name,force=p.force,position={x,y}}
		assert(p.surface.can_place_entity(spec),name)
		return assert(p.surface.create_entity(spec))
	end
	build("small-electric-pole",18.5,17.5)
	build("small-electric-pole",16.5,14.5)
	storage.starters={storage.first}
	for _,xy in ipairs{{16.5,19.5},{20.5,16.5},{20.5,19.5}}do
		local asm=build("assembling-machine-1",xy[1],xy[2])
		asm.set_recipe(boot)
		table.insert(storage.starters,asm)
	end
	storage.iron=build("assembling-machine-2",16.5,12.5)
	storage.iron.set_recipe(dupe.."iron-ore-nauvis")
end

local function run_chain()
	for _,asm in ipairs(storage.starters)do
		local count=asm.get_output_inventory().remove{name="iron-ore",count=5}
		if count>0 then assert(storage.iron.insert{name="iron-ore",count=count}==count) end
	end
	if storage.iron.products_finished==0 then return end
	assert(storage.iron.get_output_inventory().get_item_count("iron-ore")==6)
	log("OC_TEST starter grid produced 5 iron ore and duplicated to 6 at tick "..game.tick)
	return true
end

local machines={
	crafting="assembling-machine-1", ["crafting-with-fluid"]="assembling-machine-2",
	["oil-processing"]="oil-refinery", chemistry="chemical-plant", organic="biochamber"
}

local function test_recipe(surface,index,r)
	local kind=assert(machines[r.categories[1]],r.name)
	local entity=machine(surface,index,kind,r.name)
	if kind=="biochamber" then
		assert(entity.get_fuel_inventory().insert{name="nutrients",count=10}==10)
	end
	local result=r.products[1]
	local is_dupe=r.name:find(dupe,1,true)==1
	if is_dupe then
		local fluid=result.type=="fluid"
		local needed=fluid and (options and 100 or 125) or (options and 3 or 5)
		local gain=fluid and (options and 41 or 40) or (options and 2 or 1)
		assert(result.amount==needed+gain and r.energy==(options and (fluid and 1 or 2) or 5),r.name)
		if fluid then
			assert(entity.insert_fluid{name=result.name,amount=needed}==needed,r.name)
		else
			local stack={name=result.name,count=needed}
			if kind=="biochamber" then stack.spoil_percent=0.7 end
			assert(entity.get_inventory(defines.inventory.crafter_input).insert(stack)==needed,r.name)
			if kind=="chemical-plant" then
				assert(entity.insert_fluid{name="sulfuric-acid",amount=10}==10)
			end
		end
	elseif result.type=="fluid" then
		assert(#r.ingredients==0 and result.amount==(options and 3 or 2),r.name)
		assert(r.energy==(options and 1 or 5),r.name)
	else
		local seen={}
		for _,out in pairs(r.products)do
			assert(out.type=="item" and out.amount==(options and 4 or 2),r.name)
			assert(math.abs(out.independent_probability-0.05)<0.00001,r.name)
			seen[out.name]=true
		end
		if surface.name=="nauvis" then
			assert(seen.wood and seen["iron-ore"] and seen["copper-ore"] and seen.coal and seen.stone and seen["uranium-ore"])
			assert(not seen.carbon and not seen.yumako and not seen.scrap)
		end
	end
	storage.rigs[r.name]=entity
end

local function visit(p,name)
	local surface=p.physical_surface
	assert(surface.name==name)
	local key=name=="nauvis" and boot or boot.."-"..name
	assert(p.force.recipes[key].enabled,"locked after arrival "..name)
	local index=5
	for id,r in pairs(p.force.recipes)do
		if id==key or id:find(boot.."-fluid-"..name.."-",1,true)==1 or
			(id:find(dupe,1,true)==1 and id:sub(-#name-1)=="-"..name) then
			assert(r.enabled,id)
			test_recipe(surface,index,r)
			index=index+1
		end
	end
	log("OC_TEST "..name.." machines "..(index-5))
end

local function production(p)
	storage.rigs={}
	local tech=p.force.technologies
	-- Skip unrelated science. The technologies under test must unlock by production.
	tech["oil-gathering"].researched=true
	tech["uranium-mining"].researched=true
	visit(p,"nauvis")
	if options then
		assert(not p.force.recipes[generator].enabled)
		tech[generator].researched=true
		local r=p.force.recipes[generator]
		assert(r.enabled)
		local e=machine(p.surface,21,"assembling-machine-1",generator)
		for _,ingredient in pairs(r.ingredients)do
			assert(e.insert{name=ingredient.name,count=ingredient.amount}==ingredient.amount)
		end
		storage.generator=e
	end
end

local function travel(p,tick)
	local name=({"vulcanus","gleba","fulgora","aquilo"})[math.floor(tick/2)-5]
	if name and not (no_aquilo and name=="aquilo") then
		if tick%2==0 then
			p.force.technologies["planet-discovery-"..name].researched=true
			local surface=game.planets[name].create_surface()
			prepare(surface)
			assert(not p.force.recipes[boot.."-"..name].enabled,"early unlock "..name)
			assert(p.teleport({12,12},surface))
		else
			visit(p,name)
		end
	elseif tick==20 then
		assert(p.teleport({12,12},"nauvis"))
		local other=p.force.recipes[dupe.."calcite-vulcanus"]
		assert(other.enabled)
		-- set_recipe can force an invalid recipe. Test the player's own crafting API.
		p.insert{name="calcite",count=5}
		assert((p.get_craftable_count(other.name)>0)==options)
		assert(p.begin_crafting{recipe=other.name,count=1}==(options and 1 or 0))
		local platform=p.force.create_space_platform{planet="nauvis",starter_pack="space-platform-starter-pack"}
		assert(platform.apply_starter_pack())
		local tiles={}
		for x=4,10 do
			for y=-2,2 do tiles[#tiles+1]={name="space-platform-foundation",position={x,y}} end
		end
		platform.surface.set_tiles(tiles)
		local spec={name=generator,position={8,0},force=p.force}
		assert(platform.surface.can_place_entity(spec),"platform placement")
		assert(platform.surface.create_entity(spec))
		log("OC_TEST planet restrictions and platform OK")
	end
end

local function verify(p)
	local total=0
	for id,e in pairs(storage.rigs)do
		local r=p.force.recipes[id]
		local result=r.products[1]
		assert(e.products_finished>0,id.." status "..e.status.." energy "..e.energy)
		if result.type=="fluid" then
			local expected=result.amount*e.products_finished
			assert(e.get_fluid_count(result.name)==expected,id)
			local temp=prototypes.fluid[result.name].default_temperature
			assert(e.extract_fluid{name=result.name,amount=expected,temperature=temp}==expected,id)
		elseif id:find(dupe,1,true)==1 then
			local inv=e.get_output_inventory()
			assert(inv.get_item_count(result.name)==result.amount,id)
			if e.name=="biochamber" then assert(inv[1].spoil_percent<0.1,id) end
		end
		local conditions=prototypes.recipe[id].surface_conditions or {}
		for _,planet in pairs(game.planets)do
			local surface=planet.surface
			if surface then
				local allowed=true
				for _,condition in pairs(conditions)do
					local value=surface.get_property(condition.property)
					if value<condition.min or value>condition.max then allowed=false end
				end
				assert(allowed==(options or surface==e.surface),id.." on "..surface.name)
			end
		end
		total=total+1
	end
	local techs={"oil-processing","uranium-processing"}
	if space then
		for _,id in ipairs{"recycling","agriculture","heating-tower","yumako","jellynut","calcite-processing","tungsten-carbide"}do
			table.insert(techs,id)
		end
		if no_aquilo then
			assert(storage.rigs[dupe.."fluorite-vulcanus"])
			assert(not p.force.recipes[boot.."-aquilo"])
			assert(not p.force.technologies["lithium-processing"].researched)
		else
			table.insert(techs,"lithium-processing")
		end
		assert(storage.rigs[dupe.."wood-gleba"] and storage.rigs[dupe.."scrap-fulgora"])
	end
	for _,id in ipairs(techs)do assert(p.force.technologies[id].researched,id) end
	for id in pairs(p.force.recipes)do
		if id:find(dupe,1,true)==1 or id:find(boot,1,true)==1 then
			assert(storage.rigs[id],"untested recipe "..id)
		end
	end
	log("OC_TEST machines verified "..total.." research "..#techs)
end

script.on_event(defines.events.on_tick,function(ev)
	local p=game.get_player(1)
	if script.test_arg=="migration" then
		local recipes=game.forces.legacy.recipes
		assert(recipes[boot.."-vulcanus"].enabled)
		assert(recipes[dupe.."calcite-vulcanus"].enabled)
		assert(recipes[boot.."-fluid-vulcanus-lava"].enabled)
		assert(not recipes[boot.."-gleba"].enabled)
		assert(not p.force.recipes[boot.."-vulcanus"].enabled)
		log("OC_TEST restored unlock")
		script.finish_test(true)
		return
	end
	if ev.tick==2 then
		assert((p.controller_type==defines.controllers.cutscene)==not options)
		if not options then p.exit_cutscene() end
	elseif ev.tick==5 then
		start(p)
		if script.test_arg=="base" then start_chain(p) end
	elseif ev.tick==10 then production(p)
	elseif space and ev.tick>=12 and ev.tick<=20 then travel(p,ev.tick)
	elseif ev.tick==1200 then
		assert(storage.first.products_finished>0,"starter machine "..storage.first.status)
		verify(p)
	elseif ev.tick>=4000 and ev.tick%100==0 then
		if script.test_arg=="base" and not run_chain() then return end
		if options then assert(storage.generator.get_output_inventory().get_item_count(generator)==1) end
		log("OC_TEST complete")
		script.finish_test(true)
	end
end)

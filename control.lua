-- Persist recipe access by force and grant each new player one starter kit.
local function BootstrapRecipeName(planet_name)
	if(planet_name=="nauvis")then return "orecrafter_bootstrap" end
	return "orecrafter_bootstrap-"..planet_name
end

local function BootstrapFluidRecipePrefix(planet_name)
	return "orecrafter_bootstrap-fluid-"..planet_name.."-"
end

local function EnablePlanetRecipes(force,planet_name)
	local suffix="-"..planet_name
	local fluid_prefix=BootstrapFluidRecipePrefix(planet_name)
	for name,rec in pairs(force.recipes)do
		if(not rec.enabled and name:sub(1,10)=="orecrafter")then
			if(name:sub(-#suffix)==suffix or name:sub(1,#fluid_prefix)==fluid_prefix)then
				rec.enabled=true
			end
		end
	end
end

local function EnsureStorage()
	storage.orecrafter_bootstrap_unlocked=storage.orecrafter_bootstrap_unlocked or {}
	storage.pending_starters=storage.pending_starters or {}
end

local function ApplyBootstrapUnlock(force,planet_name)
	if(not force or not planet_name)then return end
	local recipe_name=BootstrapRecipeName(planet_name)
	local recipe=force.recipes[recipe_name]
	if(recipe and not recipe.enabled)then
		recipe.enabled=true
	end
	EnablePlanetRecipes(force,planet_name)
end

local function MergeBootstrapUnlocksFromRecipes(force,force_table)
	if(not force or not force_table)then return end
	local prefix="orecrafter_bootstrap-"
	local fluid_prefix="orecrafter_bootstrap-fluid-"
	for name,rec in pairs(force.recipes)do
		if(rec.enabled)then
			if(name=="orecrafter_bootstrap")then
				force_table.nauvis=true
			elseif(name:sub(1,#fluid_prefix)==fluid_prefix)then
				-- Ignore fluid bootstrap recipes; base bootstrap is authoritative.
			elseif(name:sub(1,#prefix)==prefix)then
				local planet_name=name:sub(#prefix+1)
				if(planet_name and planet_name~="")then
					force_table[planet_name]=true
				end
			end
		end
	end
end

local function EnsureBootstrapUnlocked(surface,force)
	if(not surface or not force)then return end
	local planet_name=surface.planet and surface.planet.name
	if(not planet_name)then return end
	EnsureStorage()
	local force_table=storage.orecrafter_bootstrap_unlocked[force.name] or {}
	ApplyBootstrapUnlock(force,planet_name)
	force_table[planet_name]=true
	storage.orecrafter_bootstrap_unlocked[force.name]=force_table
end

local function RestoreBootstrapUnlocks()
	EnsureStorage()
	for _,force in pairs(game.forces)do
		local force_table=storage.orecrafter_bootstrap_unlocked[force.name] or {}
		MergeBootstrapUnlocksFromRecipes(force,force_table)
		storage.orecrafter_bootstrap_unlocked[force.name]=force_table
		for planet_name,unlocked in pairs(force_table)do
			if(unlocked)then
				ApplyBootstrapUnlock(force,planet_name)
			end
		end
	end
end

local function UnlockBootstrapForAllPlayers()
	EnsureStorage()
	for _,p in pairs(game.players)do
		EnsureBootstrapUnlocked(p.physical_surface,p.force)
	end
	RestoreBootstrapUnlocks()
end

script.on_init(UnlockBootstrapForAllPlayers)
script.on_configuration_changed(UnlockBootstrapForAllPlayers)

local function StarterInventory(ev)
	local p=game.get_player(ev.player_index)
	local pending=storage.pending_starters
	if(not pending[p.index])then return end
	local inv=p.get_main_inventory()
	if(not inv)then return end -- Freeplay may still be showing the crash site.
	for _,stack in pairs(inv.get_contents())do
		local entity=prototypes.item[stack.name].place_result
		if(entity and (entity.type=="mining-drill" or entity.type=="furnace"))then
			inv.remove(stack)
		end
	end
	inv.insert{name="assembling-machine-2",count=1}
	inv.insert{name="assembling-machine-1",count=4}
	inv.insert{name="small-electric-pole",count=5}
	inv.insert{name="orecrafter-fusiongenerator",count=1}
	pending[p.index]=nil
end

local function UnlockCurrentPlanet(ev)
	local p=game.get_player(ev.player_index)
	EnsureBootstrapUnlocked(p.physical_surface,p.force)
end

script.on_event(defines.events.on_player_created,function(ev)
	storage.pending_starters[ev.player_index]=true
	StarterInventory(ev)
	UnlockCurrentPlanet(ev)
end)
script.on_event(defines.events.on_cutscene_cancelled,StarterInventory)
script.on_event(defines.events.on_player_changed_surface,UnlockCurrentPlanet)
script.on_event(defines.events.on_player_joined_game,function(ev)
	StarterInventory(ev)
	UnlockCurrentPlanet(ev)
	RestoreBootstrapUnlocks()
end)

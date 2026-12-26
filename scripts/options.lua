-- Test alternate startup defaults in an isolated mod directory.
for name,value in pairs{
	allow_water_duplication=false, restrict_planet_resources=false, remove_natural_sources=false,
	fusiongenerator_craftable=true, fusiongenerator_power=2000,
	item_needed=3, item_count=2, item_speed=2, fluid_needed=100, fluid_count=41, fluid_speed=1
}do
	local kind=type(value)=="boolean" and "bool" or (name:match("_speed$") and "double" or "int")
	data.raw[kind.."-setting"]["orecrafter_"..name].default_value=value
end

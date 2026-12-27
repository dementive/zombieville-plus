-- Like flight.lua, but the map can not be finished in time. Run with --mode null --start town
LATE = true
assert(loadfile(ZMOD .. "/tests/core/flight.lua", "t", _ENV))()

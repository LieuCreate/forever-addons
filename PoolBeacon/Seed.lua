-- PoolBeacon: the shared spot list. Places where pools have been seen by people using PoolBeacon, shipped with the
-- addon so the maps aren't empty on day one. Built from players' saved sightings (tools/seed_build.lua); each entry is
-- { pool name, x, y } on a map (0..1). Wowhead has no Classic pool locations, so this list grows as pools are found.
PoolBeaconSeed = {
  version = 1,
  spots = {
  },
}

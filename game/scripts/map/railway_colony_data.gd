class_name RailwayColonyData
extends RefCounted
## Pure layout constants and landmark queries for the Railway Colony map.

const MAP_SIZE: float = 32400.0
const CHUNK_SIZE: float = 5400.0
const CHUNK_COUNT: int = 6

const MAIN_ROAD_WIDTH: float = 420.0
const LANE_WIDTH: float = 220.0

const SPAWN_POINT := Vector2(16200.0, 16200.0)

const RAILWAY_Y: float = 8100.0
const RAILWAY_RECT := Rect2(0.0, 7930.0, 32400.0, 340.0)
const STATION_RECT := Rect2(14900.0, 7380.0, 2600.0, 480.0)

const MARKET_RECT := Rect2(16850.0, 11450.0, 4100.0, 4100.0)
const PARK_RECT := Rect2(11450.0, 16850.0, 4100.0, 4100.0)
const CHOWK_RECT := Rect2(15400.0, 15400.0, 1600.0, 1600.0)

const MAIN_ROADS: Array[float] = [5400.0, 10800.0, 16200.0, 21600.0, 27000.0]


static func get_map_bounds() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(MAP_SIZE, MAP_SIZE))


static func get_zone_name(pos: Vector2) -> String:
	if STATION_RECT.has_point(pos):
		return "Railway Colony Halt"
	if RAILWAY_RECT.grow(140.0).has_point(pos):
		return "Railway Track Crossing"
	if MARKET_RECT.has_point(pos):
		return "Sabzi & Kirana Bazaar"
	if PARK_RECT.has_point(pos):
		return "Colony Park"
	if CHOWK_RECT.has_point(pos):
		return "Central Chowk"
	if pos.y < RAILWAY_Y:
		return "North Colony"
	return "South Colony Gullies"

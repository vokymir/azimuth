package azimuth

/*
Core logic in this package.
*/

import "core:encoding/xml"
import "core:math"
import "core:strconv"

Point :: struct {
	name:     string,
	lat, lon: f64,
}

/* 
Returns:
  - Waypoints of a GPX file in file order. 
Warn:
  - Names point into the XML document, so the result is only valid as long as
  context.allocator isn't freed.
*/
parse_waypoints :: proc(gpx: []u8) -> (points: [dynamic]Point, ok: bool) {
	doc, err := xml.parse_bytes(gpx, {flags = {.Ignore_Unsupported}})
	if err != .None || len(doc.elements) == 0 {return}

	for value in doc.elements[0].value {
		id := value.(xml.Element_ID) or_continue
		if doc.elements[id].ident != "wpt" {continue}

		lat_str := xml.find_attribute_val_by_key(doc, id, "lat") or_continue
		lon_str := xml.find_attribute_val_by_key(doc, id, "lon") or_continue
		name_id := xml.find_child_by_ident(doc, id, "name") or_continue
		lat := strconv.parse_f64(lat_str) or_continue
		lon := strconv.parse_f64(lon_str) or_continue

		name: string
		if text := doc.elements[name_id].value; len(text) > 0 {
			name, _ = text[0].(string)
		}

		append(&points, Point{name, lat, lon})
	}
	return points, true
}

// ref: https://mapmath.dev/reference#bearing-destination
calculate_azimuth :: proc(a, b: Point) -> f64 {
	phi1, phi2 := math.to_radians(a.lat), math.to_radians(b.lat)
	d_lambda := math.to_radians(b.lon - a.lon)

	y := math.sin(d_lambda) * math.cos(phi2)
	x := math.cos(phi1) * math.sin(phi2) - math.sin(phi1) * math.cos(phi2) * math.cos(d_lambda)

	theta := math.atan2(y, x)
	bearing := math.wrap(math.to_degrees(theta) + 360, 360)

	return bearing
}

// distance in km. ref: https://mapmath.dev/reference#distance
calculate_distance :: proc(a, b: Point) -> f64 {
	sin2 :: proc(x: f64) -> f64 {return math.sin(x) * math.sin(x)}

	phi1, phi2 := math.to_radians(a.lat), math.to_radians(b.lat)
	d_phi := phi2 - phi1
	d_lambda := math.to_radians(b.lon - a.lon)

	h := sin2(d_phi / 2) + math.cos(phi1) * math.cos(phi2) * sin2(d_lambda / 2)
	h = math.clamp(h, 0, 1)

	R :: 6371.01
	c := 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h))

	d := R * c

	return d
}

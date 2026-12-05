package azimuth

/* 
Interface to JS: JS copies a GPX file into `input`, calls `process_gpx`
and reads the instructions back from `output`.
*/

import "core:fmt"
import "core:strings"

INPUT_CAPACITY :: 8 << 20
OUTPUT_CAPACITY :: 2 << 20

input: [INPUT_CAPACITY]u8
output: [OUTPUT_CAPACITY]u8

main :: proc() {}

@(export)
input_ptr :: proc() -> rawptr {return &input}

@(export)
output_ptr :: proc() -> rawptr {return &output}

@(export)
input_capacity :: proc() -> int {return len(input)}

// Returns the number of bytes written to `output`, or -1 if the file isn't a
// GPX with at least two waypoints.
// Exports use Odin's calling convention, so JS has to pass
// `default_context_ptr()` as the last argument.
@(export)
process_gpx :: proc(length: int) -> int {
	context.allocator = context.temp_allocator
	defer free_all(context.temp_allocator)

	points, ok := parse_waypoints(input[:length])
	if !ok || len(points) < 2 {return -1}

	out := strings.builder_from_bytes(output[:])
	for a, i in points[:len(points) - 1] {
		b := points[i + 1]
		fmt.sbprintfln(
			&out,
			"%s >> %s: %.2f° %.2f m",
			a.name,
			b.name,
			calculate_azimuth(a, b),
			calculate_distance(a, b) * 1000,
		)
	}
	return strings.builder_len(out)
}

const ERROR = [
	"Došlo k chybě.",
	"Nejspíš máte poškozený soubor.",
	"Zkuste mapu exportovat znovu a pak ji sem znovu nahrát.",
];
const CREDITS =
	"\nVytvořeno pomocí https://jakubvokoun.eu/azimuth/";

const $ = (id) => document.getElementById(id);

// Not odin.runWasm: it calls _end() right after _start().
const memory = new odin.WasmMemoryInterface();
const response = await fetch("app.wasm");
const { instance } = await WebAssembly.instantiate(await response.arrayBuffer(), odin.setupDefaultImports(memory));
const wasm = instance.exports;
memory.setExports(wasm);
memory.setMemory(wasm.memory);
wasm._start();
const context = wasm.default_context_ptr(); // Odin procs take the context as last argument

// Returns the instructions as text, or null if the file is no usable GPX.
function process(bytes) {
	if (bytes.length > wasm.input_capacity()) return null;
	new Uint8Array(wasm.memory.buffer).set(bytes, wasm.input_ptr());
	const length = wasm.process_gpx(bytes.length, context);
	// Create the view after the call, wasm memory may have grown.
	return length < 0 ? null : new TextDecoder().decode(new Uint8Array(wasm.memory.buffer, wasm.output_ptr(), length));
}

let text = "";
let lines = [];

document.forms[0].onsubmit = async (event) => {
	event.preventDefault();
	const file = event.target.file.files[0];
	const result = process(new Uint8Array(await file.arrayBuffer()));

	lines = result?.trim().split("\n") ?? ERROR;
	text = lines.join("\n") + "\n" + CREDITS;
	$("lines").replaceChildren(...lines.map((line) => Object.assign(document.createElement("li"), { textContent: line })));
	$("copied").textContent = "";
	$("copy").hidden = $("download").hidden = result === null;
	$("result").hidden = false;
	$("result-title").focus();
};

$("copy").onclick = async () => {
	$("copied").textContent = await navigator.clipboard
		.writeText(text)
		.then(() => "Zkopírováno!", () => "Kopírování se nezdařilo.");
};

$("download").onclick = () => {
	const first = lines[0].split(">>")[0].trim();
	const last = lines.at(-1).split(">>")[1].split(":")[0].trim();
	const link = document.createElement("a");
	link.href = URL.createObjectURL(new Blob([text], { type: "text/plain;charset=utf-8" }));
	link.download = `azim-${first}_${last}.txt`.replace(/[^\w.-]/g, "");
	link.click();
	URL.revokeObjectURL(link.href);
};

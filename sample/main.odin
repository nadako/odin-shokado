package main

import "core:fmt"
import "base:runtime"
import "core:log"
import "core:slice"
import "core:os"
import skd "../shokado"

heap_alloc :: proc "c" (udata: rawptr, size: skd.Length, alignment: skd.Length) -> rawptr {
	context = (cast(^runtime.Context)udata)^
	bytes, error := runtime.mem_alloc_non_zeroed(int(size), int(alignment), context.allocator)
	ensure(error == nil)
	return raw_data(bytes)
}

heap_realloc :: proc "c" (udata: rawptr, data: rawptr, old_size: skd.Length, new_size: skd.Length, alignment: skd.Length) -> rawptr {
	context = (cast(^runtime.Context)udata)^
	bytes, error := runtime.mem_resize(data, int(old_size), int(new_size), int(alignment), context.allocator)
	ensure(error == nil)
	return raw_data(bytes)
}

heap_free :: proc "c" (udata: rawptr, data: rawptr, size: skd.Length, alignment: skd.Length) {
	context = (cast(^runtime.Context)udata)^
	runtime.mem_free_with_size(data, int(size), context.allocator)
}

random_fill :: proc "c" (udata: rawptr, data: rawptr, size: skd.Length) -> bool {
	context = (cast(^runtime.Context)udata)^
	// TODO: actual random
	slice.fill(slice.bytes_from_ptr(data, int(size)), 42)
	return true
}

display :: proc "c" (udata: rawptr, d: ^skd.Diagnostic) {
	context = (cast(^runtime.Context)udata)^
	kind := skd.diagnostic_kind_name(d.kind)
	if d.line != 0 do fmt.eprintf("%v:%v:%v: ", d.file, d.line, d.column)
	fmt.eprintf("%v: %v\n", kind, d.message)
}

SOURCE :: """
struct In { [[location(0)]] uv: f32x2 }
struct Out { [[color(0)]] color: f32x4 }
	
[[stage(.Fragment)]]
fn main(fs: In) -> Out {
	let cell = (fs.uv * 8.0) as i32x2;
	let odd = (cell.x + cell.y) & 1;
	return { f32x4 { ...fs.uv, odd as f32, 1.0 } };
}
"""

main :: proc() {
	odin_context := context

	target := len(os.args) > 1 ? os.args[1] : "GLSL"

	heap := skd.Allocator { heap_alloc, heap_realloc, heap_free, &odin_context }
	random := skd.Random { random_fill, &odin_context }
	system := skd.System { nil, &heap, &random, nil, nil }
	reporter := skd.Reporter { display, &odin_context }
	skd_context: skd.Context
	ast: skd.BTOAST
	module: skd.IRModule
	out: skd.BufferStream
	code: string

	if !skd.context_init(&skd_context, &system, &reporter) {
		os.exit(1)
	}

	skd.buffer_stream_init(&out, nil, &heap);

	parse := skd.bto_parse_default_options();
	parse.name = "checker.bento"
	parse.source = SOURCE

	status := skd.bto_parse(&parse, &ast, &skd_context);
	if (status == .OK) {
		compile := skd.bto_compile_default_options()
		compile.ast = &ast;
		status = skd.bto_compile(&compile, &module, &skd_context);
		if status == .OK {
			status = skd.opt(nil, &module, nil, &skd_context);
		}
		if (status == .OK) {
			gen := skd.gen_default_options();
			gen.target = target;
			gen.entry = "main";
			gen.opt = skd._OPT_ALL
			status = skd.gen(&gen, &module, &out.stream, &skd_context);
		}
		skd.ir_module_fini(&module);
	}
	skd.bto_ast_fini(&ast);

	if status == .OK {
		status = skd.buffer_stream_result(&out, &code);
	}
	if status == .OK {
		fmt.print(code)
	}

	skd.buffer_stream_fini(&out);
	skd.context_fini(&skd_context);
}
